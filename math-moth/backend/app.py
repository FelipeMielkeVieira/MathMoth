from __future__ import annotations

import base64
import io
import json
import logging
import os
import threading
from datetime import datetime, timezone
from functools import lru_cache
from pathlib import Path
from time import perf_counter
from typing import Any

import numpy as np
try:
	import cv2
except Exception:  # pragma: no cover - optional dependency
	cv2 = None

try:
	import onnxruntime as ort
except Exception:  # pragma: no cover - optional dependency
	ort = None

from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import PlainTextResponse
from pydantic import BaseModel, Field
from PIL import Image


try:
	import tesserocr  # type: ignore[import-not-found]
except ImportError:  # pragma: no cover - optional faster backend
	tesserocr = None

try:
	import pytesseract
except ImportError:  # pragma: no cover - handled at runtime with a clear error
	pytesseract = None


_WINDOWS_TESSERACT_PATH = r"C:\Program Files\Tesseract-OCR\tesseract.exe"
_TESSERACT_CONFIGS = (
	"--oem 1 --psm 7 -c tessedit_char_whitelist=0123456789 -c classify_bln_numeric_mode=1 -c preserve_interword_spaces=0",
	"--oem 1 --psm 8 -c tessedit_char_whitelist=0123456789 -c classify_bln_numeric_mode=1 -c preserve_interword_spaces=0",
	"--oem 1 --psm 10 -c tessedit_char_whitelist=0123456789 -c classify_bln_numeric_mode=1 -c preserve_interword_spaces=0",
)
_MIN_UPSCALE_WIDTH = 160
_MIN_UPSCALE_HEIGHT = 64
_MNIST_MEAN = 0.1307
_MNIST_STD = 0.3081
_ONNX_MIN_CONFIDENCE = 0.70

try:
	_RESAMPLE_BILINEAR = Image.Resampling.BILINEAR
except AttributeError:  # pragma: no cover - Pillow compatibility
	_RESAMPLE_BILINEAR = Image.BILINEAR


logger = logging.getLogger(__name__)
_thread_local = threading.local()

if pytesseract is not None and os.name == "nt" and os.path.exists(_WINDOWS_TESSERACT_PATH):
	pytesseract.pytesseract.tesseract_cmd = _WINDOWS_TESSERACT_PATH


app = FastAPI(title="MathMoth OCR API", version="1.0.0")

app.add_middleware(
	CORSMiddleware,
	allow_origins=["*"],
	allow_credentials=True,
	allow_methods=["*"],
	allow_headers=["*"],
)


class RecognizeRequest(BaseModel):
	image: str = Field(..., description="Image encoded as base64, with or without data URI prefix")


class FeedbackRequest(BaseModel):
	image: str = Field(..., description="Same base64 image sent to /recognize")
	predicted: str = Field(..., description="What the API returned")
	correct: str = Field(..., description="The true digit(s) informed by the player")


def _extract_base64_payload(value: str) -> str:
	prefix, separator, encoded = value.partition(",")
	if separator and prefix.lower().startswith("data:image/") and ";base64" in prefix.lower():
		return encoded
	return value


def _decode_base64_payload(value: str) -> bytes:
	encoded = _extract_base64_payload(value)

	try:
		return base64.b64decode(encoded, validate=True)
	except Exception as exc:
		raise HTTPException(status_code=400, detail="Invalid base64 image payload") from exc


def _decode_base64_image(value: str) -> Image.Image:
	return _decode_image_bytes(_decode_base64_payload(value))


def _decode_image_bytes(raw_bytes: bytes) -> Image.Image:
	try:
		image = Image.open(io.BytesIO(raw_bytes))
		return image.convert("L")
	except Exception as exc:
		raise HTTPException(status_code=400, detail="Unable to open decoded image") from exc


def _prepare_digit_image(image: Image.Image) -> Image.Image:
	if image.width < _MIN_UPSCALE_WIDTH or image.height < _MIN_UPSCALE_HEIGHT:
		return image.resize((image.width * 2, image.height * 2), _RESAMPLE_BILINEAR)
	return image


def _prepare_fallback_digit_image(image: Image.Image) -> Image.Image:
	return image.point(lambda pixel: 255 if pixel > 175 else 0)


def _digits_only(text: str) -> str:
	return "".join(character for character in text if character.isdigit())


@lru_cache(maxsize=1)
def _ensure_tesseract_available() -> None:
	if pytesseract is None:
		raise HTTPException(
			status_code=500,
			detail="pytesseract is not installed. Install backend dependencies and Tesseract OCR.",
		)

	try:
		pytesseract.get_tesseract_version()
	except Exception as exc:
		raise HTTPException(
			status_code=500,
			detail="Tesseract OCR binary was not found. Install Tesseract and add it to PATH.",
		) from exc


def _get_tesserocr_api() -> Any:
	api = getattr(_thread_local, "tesserocr_api", None)
	if api is None:
		api = tesserocr.PyTessBaseAPI(psm=tesserocr.PSM.SINGLE_WORD, oem=tesserocr.OEM.LSTM_ONLY)
		api.SetVariable("tessedit_char_whitelist", "0123456789")
		api.SetVariable("classify_bln_numeric_mode", "1")
		api.SetVariable("preserve_interword_spaces", "0")
		_thread_local.tesserocr_api = api
	return api


def _recognize_with_tesseract(image: Image.Image) -> tuple[str, str, str] | None:
	_ensure_tesseract_available()
	images = (
		(image, "original"),
		(_prepare_fallback_digit_image(image), "threshold"),
	)
	last_error: Exception | None = None
	for candidate_image, image_variant in images:
		for config in _TESSERACT_CONFIGS:
			try:
				text = pytesseract.image_to_string(candidate_image, config=config, timeout=0.45)
				if _digits_only(text):
					return text, "pytesseract", f"{image_variant}+{config}"
			except RuntimeError as exc:
				last_error = exc
				break
			except Exception as exc:
				last_error = exc

	if last_error is not None:
		logger.info("pytesseract variants failed: %s", last_error)
	return None


def _recognize_digits(image: Image.Image) -> tuple[str, str, str]:
	# Tesseract reads the complete number and is less sensitive to digit spacing.
	try:
		tesseract_result = _recognize_with_tesseract(image)
		if tesseract_result is not None:
			return tesseract_result
		
		# Use the MNIST CNN as a segmented fallback for images Tesseract cannot read.
		session = _load_onnx_session()
		if session is not None:
			# Convert PIL image back to bytes and use OpenCV pipeline which also segments multiple digits
			buf = io.BytesIO()
			image.save(buf, format="PNG")
			raw = buf.getvalue()
			digits, confidence = _onnx_recognize_digits_with_confidence(raw, session)
			logger.debug("ONNX path produced digits=%r confidence=%.3f", digits, confidence)
			if digits and confidence >= _ONNX_MIN_CONFIDENCE:
				return digits, "onnxruntime", "mnist_cnn+segmentation"
			if digits:
				logger.info("ONNX prediction below confidence threshold: digits=%s confidence=%.3f", digits, confidence)
	except Exception as exc:  # pragma: no cover - keep robust fallback
 		logger.info("ONNX runtime path failed: %s", exc)

	raise HTTPException(status_code=422, detail="Nenhum dígito reconhecido na imagem")


# ---- ONNX + OpenCV helpers ----
MODEL_FILENAME = os.path.join(os.path.dirname(__file__), "model", "digit_mnist.onnx")


@lru_cache(maxsize=1)
def _load_onnx_session():
	if ort is None:
		return None
	if not os.path.exists(MODEL_FILENAME):
		return None
	# Use CPUExecutionProvider for portability; providers list allows faster providers when available
	session = ort.InferenceSession(MODEL_FILENAME, providers=["CPUExecutionProvider"])
	return session


def _resize_and_center(img: np.ndarray, size: int = 28) -> np.ndarray:
	# img: binary (0 background, 255 foreground) single-channel
	h, w = img.shape
	# compute scaling to fit into 20x20 box (similar to classic MNIST preprocessing)
	new_h, new_w = h, w
	if h > w:
		new_h = 20
		new_w = int(round((w * 20) / h))
	else:
		new_w = 20
		new_h = int(round((h * 20) / w))
	if new_h <= 0:
		new_h = 1
	if new_w <= 0:
		new_w = 1
	resized = cv2.resize(img, (new_w, new_h), interpolation=cv2.INTER_AREA)
	# create blank 28x28
	canvas = np.zeros((size, size), dtype=np.uint8)
	# center
	start_y = (size - new_h) // 2
	start_x = (size - new_w) // 2
	canvas[start_y:start_y + new_h, start_x:start_x + new_w] = resized
	return canvas


def _prepare_roi_for_model(roi: np.ndarray, bbox_pad: int = 6) -> np.ndarray:
	"""Prepare a grayscale ROI for the MNIST model.

	Improvements vs the original:
	- Dilate slightly before thresholding so thin curves on 6/9 don't break.
	- Use THRESH_BINARY_INV directly (digit dark on light background) to avoid
	  a separate inversion step that can go wrong when the ROI polarity differs.
	- Extra bounding-box padding preserves the top curve of 9 and base of 6.
	"""
	# Mild dilation to reinforce thin strokes before binarising
	dilate_kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (3, 3))
	roi_dilated = cv2.dilate(roi, dilate_kernel, iterations=1)

	# Binarise: digits drawn dark on light background → THRESH_BINARY_INV puts digit white on black
	_, bw = cv2.threshold(roi_dilated, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)

	# Remove isolated noise specks
	open_kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2, 2))
	bw = cv2.morphologyEx(bw, cv2.MORPH_OPEN, open_kernel)

	# Crop to bounding box with generous extra padding to preserve digit topology
	ys, xs = np.where(bw > 0)
	if ys.size == 0 or xs.size == 0:
		canvas = np.zeros((28, 28), dtype=np.float32)
		return canvas.reshape(1, 1, 28, 28).astype(np.float32)

	h_img, w_img = bw.shape
	y0 = max(0, ys.min() - bbox_pad)
	y1 = min(h_img, ys.max() + bbox_pad + 1)
	x0 = max(0, xs.min() - bbox_pad)
	x1 = min(w_img, xs.max() + bbox_pad + 1)
	digit = bw[y0:y1, x0:x1]
	digit = _resize_and_center(digit, 28)

	# Normalise to match MNIST training distribution
	arr = digit.astype(np.float32) / 255.0
	arr = ((arr - _MNIST_MEAN) / _MNIST_STD).reshape(1, 1, 28, 28)
	return arr


def _rotate_image_28(arr_28: np.ndarray, angle_deg: float) -> np.ndarray:
	"""Rotate a (1,1,28,28) normalised array and return same shape."""
	# Denormalise → uint8 for OpenCV rotation
	img = (arr_28[0, 0] * _MNIST_STD + _MNIST_MEAN) * 255.0
	img = np.clip(img, 0, 255).astype(np.uint8)
	cx, cy = 14.0, 14.0
	M = cv2.getRotationMatrix2D((cx, cy), angle_deg, 1.0)
	rotated = cv2.warpAffine(img, M, (28, 28), flags=cv2.INTER_LINEAR, borderValue=0)
	arr = rotated.astype(np.float32) / 255.0
	arr = ((arr - _MNIST_MEAN) / _MNIST_STD).reshape(1, 1, 28, 28)
	return arr


_ROTATION_ANGLES = (-8.0, 0.0, 8.0)


def _predict_roi_with_ensemble(roi: np.ndarray, session, input_name: str) -> tuple[int, float]:
	"""Run the ONNX model on a ROI at several rotations and return the
	digit with the highest softmax confidence across all angles."""
	base_input = _prepare_roi_for_model(roi)

	best_pred = 0
	best_conf = -1.0
	for angle in _ROTATION_ANGLES:
		if angle == 0.0:
			model_in = base_input
		else:
			model_in = _rotate_image_28(base_input, angle)
		res = session.run(None, {input_name: model_in})
		scores = res[0]
		logits = scores[0] if scores.ndim == 2 else scores
		probs = np.exp(logits - np.max(logits))
		probs /= probs.sum()
		pred = int(np.argmax(probs))
		conf = float(probs[pred])
		logger.debug("  angle=%.0f° pred=%s conf=%.3f", angle, pred, conf)
		if conf > best_conf:
			best_conf = conf
			best_pred = pred
	return best_pred, best_conf



def _onnx_recognize_digits(raw_bytes: bytes, session) -> str:
	digits, _ = _onnx_recognize_digits_with_confidence(raw_bytes, session)
	return digits


def _onnx_recognize_digits_with_confidence(raw_bytes: bytes, session) -> tuple[str, float]:
	if cv2 is None:
		# If OpenCV not available, skip ONNX path
		raise RuntimeError("cv2 is required for ONNX preprocessing")

	arr = np.frombuffer(raw_bytes, np.uint8)
	img = cv2.imdecode(arr, cv2.IMREAD_GRAYSCALE)
	if img is None:
		raise HTTPException(status_code=400, detail="Unable to decode image for ONNX pipeline")

	# Binarise for contour detection: dark digit on light background → invert
	thresh = cv2.threshold(img, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)[1]
	# Close small holes to help connect the circular parts of 6/9
	kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (3, 3))
	thresh = cv2.morphologyEx(thresh, cv2.MORPH_CLOSE, kernel)

	# find contours (external) which should correspond to digits or components
	contours, _ = cv2.findContours(thresh.copy(), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
	if not contours:
		return "", 0.0

	rois = []
	for c in contours:
		x, y, w, h = cv2.boundingRect(c)
		# ignore tiny specks
		if w * h < 100:
			continue
		rois.append((x, y, w, h))

	logger.debug("ONNX pipeline found %d ROIs", len(rois))
	if not rois:
		logger.debug("ONNX pipeline found no ROIs")
		return "", 0.0

	# sort left-to-right
	rois = sorted(rois, key=lambda b: b[0])

	input_name = session.get_inputs()[0].name
	digits_out = []
	confidences = []
	for (x, y, w, h) in rois:
		pad = 4
		x0 = max(0, x - pad)
		y0 = max(0, y - pad)
		x1 = min(img.shape[1], x + w + pad)
		y1 = min(img.shape[0], y + h + pad)
		roi = img[y0:y1, x0:x1]
		# Rotation ensemble: pick digit + confidence across -8°, 0°, +8°
		pred, conf = _predict_roi_with_ensemble(roi, session, input_name)
		confidences.append(conf)
		digits_out.append(str(pred))
		logger.debug("ROI %s -> pred=%s confidence=%.3f", (x, y, w, h), pred, conf)
	out = "".join(digits_out)
	logger.debug("ONNX preds concatenated -> %s", out)
	# if model is uninitialized or predicts only zeros for multi-digit inputs,
	# treat as failure so the code falls back to Tesseract for robustness.
	if len(out) > 1 and set(out) == {"0"}:
		logger.warning("ONNX model appears uninitialized or predicting only zeros; falling back")
		return "", 0.0
	return out, min(confidences)


def _recognize_number_payload(raw_bytes: bytes) -> tuple[str, dict[str, float], str]:
	pipeline_started = perf_counter()
	image = _decode_image_bytes(raw_bytes)
	decoded_ms = (perf_counter() - pipeline_started) * 1000

	preprocess_started = perf_counter()
	prepared_image = _prepare_digit_image(image)
	preprocess_ms = (perf_counter() - preprocess_started) * 1000

	ocr_started = perf_counter()
	text, backend, strategy = _recognize_digits(prepared_image)
	digits = _digits_only(text)

	if not digits:
		fallback_started = perf_counter()
		fallback_image = _prepare_fallback_digit_image(prepared_image)
		fallback_text, fallback_backend, fallback_strategy = _recognize_digits(fallback_image)
		fallback_digits = _digits_only(fallback_text)
		fallback_ms = (perf_counter() - fallback_started) * 1000
		ocr_ms = (perf_counter() - ocr_started) * 1000
		if fallback_digits:
			digits = fallback_digits
			backend = fallback_backend
			strategy = f"{fallback_strategy}+threshold"
			logger.info(
				"ocr fallback used backend=%s strategy=%s fallback=%.1fms digits=%s",
				backend,
				strategy,
				fallback_ms,
				digits,
			)
	else:
		ocr_ms = (perf_counter() - ocr_started) * 1000

	total_ms = (perf_counter() - pipeline_started) * 1000
	timings = {
		"decode_ms": decoded_ms,
		"preprocess_ms": preprocess_ms,
		"ocr_ms": ocr_ms,
		"total_ms": total_ms,
	}
	logger.info(
		"ocr backend=%s strategy=%s total=%.1fms decode=%.1fms preprocess=%.1fms ocr=%.1fms digits=%s",
		backend,
		strategy,
		total_ms,
		decoded_ms,
		preprocess_ms,
		ocr_ms,
		digits,
	)
	if not digits:
		raise HTTPException(status_code=422, detail="Nenhum dígito reconhecido na imagem")
	return digits, timings, backend


def _timing_headers(timings: dict[str, float], backend: str) -> dict[str, str]:
	return {
		"X-OCR-Backend": backend,
		"X-OCR-Decode-Ms": f"{timings['decode_ms']:.1f}",
		"X-OCR-Preprocess-Ms": f"{timings['preprocess_ms']:.1f}",
		"X-OCR-Ocr-Ms": f"{timings['ocr_ms']:.1f}",
		"X-OCR-Total-Ms": f"{timings['total_ms']:.1f}",
	}


def _digits_response(digits: str, timings: dict[str, float], backend: str) -> PlainTextResponse:
	return PlainTextResponse(content=digits, headers=_timing_headers(timings, backend))


@app.get("/health")
def health() -> dict[str, str]:
	return {"status": "ok"}


@app.post("/recognize", response_class=PlainTextResponse)
def recognize_from_json(payload: RecognizeRequest) -> PlainTextResponse:
	raw_bytes = _decode_base64_payload(payload.image)
	digits, timings, backend = _recognize_number_payload(raw_bytes)
	return _digits_response(digits, timings, backend)


@app.post("/recognize-file", response_class=PlainTextResponse)
async def recognize_from_file(image_file: UploadFile = File(...)) -> PlainTextResponse:
	raw_bytes = await image_file.read()
	digits, timings, backend = _recognize_number_payload(raw_bytes)
	return _digits_response(digits, timings, backend)


# ---- Feedback / fine-tuning data collection ----

_FEEDBACK_DIR = Path(os.path.dirname(__file__)) / "feedback_data"
_FEEDBACK_LOG = _FEEDBACK_DIR / "log.jsonl"


@app.post("/feedback")
def receive_feedback(payload: FeedbackRequest) -> dict:
	"""Save a corrected sample so the model can be fine-tuned later.

	The caller sends the same base64 image it sent to /recognize, along with
	what the API predicted and what the correct value actually is.
	Images are saved under feedback_data/<correct_digit>/ and every correction
	is appended as one JSON line to feedback_data/log.jsonl.
	"""
	correct = _digits_only(payload.correct)
	if not correct:
		raise HTTPException(status_code=400, detail="'correct' must contain at least one digit")

	raw_bytes = _decode_base64_payload(payload.image)

	# One folder per correct label (e.g. feedback_data/6/, feedback_data/9/)
	label_dir = _FEEDBACK_DIR / correct
	label_dir.mkdir(parents=True, exist_ok=True)

	timestamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%f")
	img_filename = label_dir / f"sample_{timestamp}.png"

	# Save the raw image bytes as PNG (re-encode via Pillow to normalise format)
	try:
		pil_img = _decode_image_bytes(raw_bytes)
		pil_img.save(img_filename, format="PNG")
	except Exception as exc:
		raise HTTPException(status_code=400, detail=f"Could not save image: {exc}") from exc

	# Count total samples in the label folder
	count = sum(1 for _ in label_dir.glob("*.png"))

	# Append log entry
	log_entry = {
		"timestamp": timestamp,
		"predicted": payload.predicted,
		"correct": correct,
		"image_path": str(img_filename),
	}
	with _FEEDBACK_LOG.open("a", encoding="utf-8") as fh:
		fh.write(json.dumps(log_entry) + "\n")

	logger.info(
		"feedback saved predicted=%s correct=%s path=%s total_for_label=%d",
		payload.predicted, correct, img_filename, count,
	)
	return {"saved": True, "correct": correct, "count": count}


@app.get("/feedback/stats")
def feedback_stats() -> dict:
	"""Return how many corrected samples exist per label."""
	if not _FEEDBACK_DIR.exists():
		return {"total": 0, "per_label": {}}
	per_label: dict[str, int] = {}
	for label_dir in sorted(_FEEDBACK_DIR.iterdir()):
		if label_dir.is_dir():
			per_label[label_dir.name] = sum(1 for _ in label_dir.glob("*.png"))
	total = sum(per_label.values())
	return {"total": total, "per_label": per_label}
