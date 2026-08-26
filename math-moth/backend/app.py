from __future__ import annotations

import base64
import io
import os
import re
from typing import Literal

from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field
from PIL import Image, ImageFilter, ImageOps

try:
	import pytesseract
except ImportError:  # pragma: no cover - handled at runtime with a clear error
	pytesseract = None


_WINDOWS_TESSERACT_PATH = r"C:\Program Files\Tesseract-OCR\tesseract.exe"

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
	expected: Literal["auto", "numbers", "letters"] = "auto"


class RecognizeResponse(BaseModel):
	text: str
	cleaned_text: str
	confidence: float | None = None
	mode: str
	strategy: str | None = None


def _decode_base64_image(value: str) -> Image.Image:
	match = re.match(r"^data:image/[^;]+;base64,(.+)$", value, re.IGNORECASE)
	encoded = match.group(1) if match else value

	try:
		raw_bytes = base64.b64decode(encoded, validate=True)
	except Exception as exc:
		raise HTTPException(status_code=400, detail="Invalid base64 image payload") from exc

	try:
		return Image.open(io.BytesIO(raw_bytes))
	except Exception as exc:
		raise HTTPException(status_code=400, detail="Unable to open decoded image") from exc


def _preprocess_image(image: Image.Image) -> Image.Image:
	grayscale = ImageOps.grayscale(image)
	autocontrast = ImageOps.autocontrast(grayscale)
	resized = autocontrast.resize((autocontrast.width * 3, autocontrast.height * 3))
	denoised = resized.filter(ImageFilter.MedianFilter(size=3))
	sharpened = denoised.filter(ImageFilter.SHARPEN)
	threshold = sharpened.point(lambda pixel: 255 if pixel > 180 else 0)
	return threshold


def _preprocess_variants(image: Image.Image) -> list[tuple[str, Image.Image]]:
	base = ImageOps.grayscale(image)
	variants: list[tuple[str, Image.Image]] = []

	variants.append(("raw", base))

	autocontrast = ImageOps.autocontrast(base)
	variants.append(("autocontrast", autocontrast))

	resized = autocontrast.resize((autocontrast.width * 3, autocontrast.height * 3))
	variants.append(("resized", resized))

	denoised = resized.filter(ImageFilter.MedianFilter(size=3))
	variants.append(("denoised", denoised))

	sharpened = denoised.filter(ImageFilter.SHARPEN)
	variants.append(("sharpened", sharpened))

	threshold_175 = sharpened.point(lambda pixel: 255 if pixel > 175 else 0)
	variants.append(("threshold_175", threshold_175))

	threshold_190 = sharpened.point(lambda pixel: 255 if pixel > 190 else 0)
	variants.append(("threshold_190", threshold_190))

	return variants


def _normalize_text(text: str) -> str:
	return re.sub(r"\s+", " ", text).strip()


def _digits_only(text: str) -> str:
	return re.sub(r"\D+", "", text)


def _ocr_with_config(image: Image.Image, config: str) -> tuple[str, float | None]:
	data = pytesseract.image_to_data(image, config=config, output_type=pytesseract.Output.DICT)
	words = [word for word in data.get("text", []) if word and word.strip()]
	text = _normalize_text(" ".join(words))

	confidence_values = []
	for confidence in data.get("conf", []):
		try:
			numeric_confidence = float(confidence)
		except (TypeError, ValueError):
			continue
		if numeric_confidence >= 0:
			confidence_values.append(numeric_confidence)

	confidence = sum(confidence_values) / len(confidence_values) if confidence_values else None
	return text, confidence


def _score_digit_result(text: str, confidence: float | None) -> tuple[int, float, int]:
	digits = _digits_only(text)
	confidence_value = confidence if confidence is not None else -1.0
	return len(digits), confidence_value, len(text)


def _recognize_text(image: Image.Image, expected: str) -> tuple[str, float | None]:
	if pytesseract is None:
		raise HTTPException(
			status_code=500,
			detail="pytesseract is not installed. Install backend dependencies and Tesseract OCR.",
		)

	if not getattr(pytesseract, "tesseract_cmd", None):
		# Let pytesseract discover the binary if possible, but fail with a clear message if not.
		pass

	try:
		pytesseract.get_tesseract_version()
	except Exception as exc:
		raise HTTPException(
			status_code=500,
			detail="Tesseract OCR binary was not found. Install Tesseract and add it to PATH.",
		) from exc

	if expected == "numbers":
		configs = [
			"--psm 10 -c tessedit_char_whitelist=0123456789",
			"--psm 7 -c tessedit_char_whitelist=0123456789",
			"--psm 6 -c tessedit_char_whitelist=0123456789",
			"--psm 11 -c tessedit_char_whitelist=0123456789",
		]
		best_text = ""
		best_confidence = None
		best_strategy = ""
		best_score = (-1, -1.0, 9999)

		for variant_name, variant_image in _preprocess_variants(image):
			for config in configs:
				try:
					text, confidence = _ocr_with_config(variant_image, config)
				except Exception:
					continue

				digits_text = _digits_only(text)
				score = _score_digit_result(digits_text, confidence)
				if score > best_score:
					best_score = score
					best_text = digits_text
					best_confidence = confidence
					best_strategy = f"{variant_name}:{config}"

				if best_text and len(best_text) >= 2 and (best_confidence or 0) >= 30:
					return best_text, best_confidence, best_strategy

		return best_text, best_confidence, best_strategy

	config = "--psm 7"
	if expected == "letters":
		config += " -c tessedit_char_whitelist=ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"

	try:
		text, confidence = _ocr_with_config(image, config)
	except Exception as exc:
		raise HTTPException(status_code=500, detail=f"OCR processing failed: {exc}") from exc
	return text, confidence, f"single:{config}"


@app.get("/health")
def health() -> dict[str, str]:
	return {"status": "ok"}


@app.post("/recognize", response_model=RecognizeResponse)
def recognize_from_json(payload: RecognizeRequest) -> RecognizeResponse:
	image = _decode_base64_image(payload.image_base64)
	processed = _preprocess_image(image)
	text, confidence, strategy = _recognize_text(processed, payload.expected)
	cleaned_text = _normalize_text(text)
	return RecognizeResponse(text=text, cleaned_text=cleaned_text, confidence=confidence, mode="json", strategy=strategy)


@app.post("/recognize-file", response_model=RecognizeResponse)
async def recognize_from_file(image_file: UploadFile = File(...), expected: Literal["auto", "numbers", "letters"] = "auto") -> RecognizeResponse:
	raw_bytes = await image_file.read()

	try:
		image = Image.open(io.BytesIO(raw_bytes))
	except Exception as exc:
		raise HTTPException(status_code=400, detail="Uploaded file is not a valid image") from exc

	processed = _preprocess_image(image)
	text, confidence, strategy = _recognize_text(processed, expected)
	cleaned_text = _normalize_text(text)
	return RecognizeResponse(text=text, cleaned_text=cleaned_text, confidence=confidence, mode="file", strategy=strategy)
