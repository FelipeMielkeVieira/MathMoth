from __future__ import annotations

import base64
import io
import logging
import os
import threading
from functools import lru_cache
from time import perf_counter
from typing import Any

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
