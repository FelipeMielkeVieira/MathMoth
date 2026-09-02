from __future__ import annotations

import base64
import io
import logging
import os
import threading
from functools import lru_cache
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
	"--oem 1 --psm 8 -c tessedit_char_whitelist=0123456789 -c classify_bln_numeric_mode=1 -c preserve_interword_spaces=0",
	"--oem 1 --psm 7 -c tessedit_char_whitelist=0123456789 -c classify_bln_numeric_mode=1 -c preserve_interword_spaces=0",
	"--oem 1 --psm 10 -c tessedit_char_whitelist=0123456789 -c classify_bln_numeric_mode=1 -c preserve_interword_spaces=0",
)
_MIN_UPSCALE_WIDTH = 160
_MIN_UPSCALE_HEIGHT = 64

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
	image_base64: str = Field(..., description="Image encoded as base64, with or without data URI prefix")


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


def _recognize_digits(image: Image.Image) -> tuple[str, str, str]:
	# Prefer a lightweight ONNX CNN trained on MNIST-like digits when available.
	# The ONNX model should expect a single-channel (1,28,28) float32 input in [0,1].
	try:
		session = _load_onnx_session()
		if session is not None:
			# Convert PIL image back to bytes and use OpenCV pipeline which also segments multiple digits
			buf = io.BytesIO()
			image.save(buf, format="PNG")
			raw = buf.getvalue()
			digits = _onnx_recognize_digits(raw, session)
			logger.debug("ONNX path produced digits: %r", digits)
			if digits:
				return digits, "onnxruntime", "mnist_cnn+segmentation"
	except Exception as exc:  # pragma: no cover - keep robust fallback
		logger.info("onnx runtime path failed, falling back to Tesseract: %s", exc)

	# Fallback: tesserocr then pytesseract (existing behavior)
	if tesserocr is not None:
		try:
			api = _get_tesserocr_api()
			api.SetImage(image)
			return api.GetUTF8Text() or "", "tesserocr", "--psm single_word"
		except Exception as exc:
			logger.warning("tesserocr backend failed, falling back to pytesseract: %s", exc)

	_ensure_tesseract_available()
	last_error: Exception | None = None
	for config in _TESSERACT_CONFIGS:
		try:
			text = pytesseract.image_to_string(image, config=config, timeout=0.45)
			return text or "", "pytesseract", config
		except RuntimeError as exc:
			last_error = exc
			break
		except Exception as exc:
			last_error = exc

	raise HTTPException(
		status_code=503,
		detail="OCR timed out before the 500 ms budget. Deploy the tesserocr backend for lower latency.",
	) from last_error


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


def _prepare_roi_for_model(roi: np.ndarray) -> np.ndarray:
	# roi: grayscale image containing the digit; expect white digit on black background
	# ensure binary inverted foreground (white on black)
	_, bw = cv2.threshold(roi, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
	# invert so digit is white
	bw = 255 - bw
	# optional morphological operations to strengthen strokes
	kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2, 2))
	bw = cv2.morphologyEx(bw, cv2.MORPH_OPEN, kernel)
	# crop to bounding box of non-zero
	ys, xs = np.where(bw > 0)
	if ys.size == 0 or xs.size == 0:
		# empty ROI -> return blank image
		canvas = np.zeros((28, 28), dtype=np.float32)
		return canvas.reshape(1, 1, 28, 28).astype(np.float32)
	y0, y1 = ys.min(), ys.max()
	x0, x1 = xs.min(), xs.max()
	digit = bw[y0:y1 + 1, x0:x1 + 1]
	digit = _resize_and_center(digit, 28)
	# normalize to [0,1]
	arr = (digit.astype(np.float32) / 255.0).reshape(1, 1, 28, 28)
	return arr


def _onnx_recognize_digits(raw_bytes: bytes, session) -> str:
	if cv2 is None:
		# If OpenCV not available, skip ONNX path
		raise RuntimeError("cv2 is required for ONNX preprocessing")

	arr = np.frombuffer(raw_bytes, np.uint8)
	img = cv2.imdecode(arr, cv2.IMREAD_GRAYSCALE)
	if img is None:
		raise HTTPException(status_code=400, detail="Unable to decode image for ONNX pipeline")

	# adaptive threshold + invert so digits are white on black
	thresh = cv2.threshold(img, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)[1]
	# invert so foreground is white
	thresh = 255 - thresh
	# close small holes
	kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (3, 3))
	thresh = cv2.morphologyEx(thresh, cv2.MORPH_CLOSE, kernel)

	# find contours (external) which should correspond to digits or components
	contours, _ = cv2.findContours(thresh.copy(), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
	if not contours:
		return ""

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
		return ""

	# sort left-to-right
	rois = sorted(rois, key=lambda b: b[0])

	input_name = session.get_inputs()[0].name
	digits_out = []
	for (x, y, w, h) in rois:
		pad = 4
		x0 = max(0, x - pad)
		y0 = max(0, y - pad)
		x1 = min(img.shape[1], x + w + pad)
		y1 = min(img.shape[0], y + h + pad)
		roi = img[y0:y1, x0:x1]
		model_in = _prepare_roi_for_model(roi)
		# run
		res = session.run(None, {input_name: model_in})
		# assume classification output is shape (1,10)
		scores = res[0]
		if scores.ndim == 2:
			pred = int(np.argmax(scores, axis=1)[0])
		else:
			pred = int(np.argmax(scores))
		digits_out.append(str(pred))
		logger.debug("ROI %s -> pred=%s", (x, y, w, h), pred)
	out = "".join(digits_out)
	logger.debug("ONNX preds concatenated -> %s", out)
	# if model is uninitialized or predicts only zeros for multi-digit inputs,
	# treat as failure so the code falls back to Tesseract for robustness.
	if len(out) > 1 and set(out) == {"0"}:
		logger.warning("ONNX model appears uninitialized or predicting only zeros; falling back")
		return ""
	return out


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
	raw_bytes = _decode_base64_payload(payload.image_base64)
	digits, timings, backend = _recognize_number_payload(raw_bytes)
	return _digits_response(digits, timings, backend)


@app.post("/recognize-file", response_class=PlainTextResponse)
async def recognize_from_file(image_file: UploadFile = File(...)) -> PlainTextResponse:
	raw_bytes = await image_file.read()
	digits, timings, backend = _recognize_number_payload(raw_bytes)
	return _digits_response(digits, timings, backend)
