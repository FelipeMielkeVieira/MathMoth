import io

import numpy as np
from PIL import Image, ImageDraw

from backend import app


def test_prepare_roi_matches_mnist_normalization():
    image = Image.new("L", (80, 80), color=255)
    ImageDraw.Draw(image).rectangle((35, 10, 44, 70), fill=0)

    prepared = app._prepare_roi_for_model(np.asarray(image))

    assert prepared.shape == (1, 1, 28, 28)
    assert prepared.dtype == np.float32
    assert float(prepared.min()) < -0.4
    assert float(prepared.max()) > 2.8


def test_onnx_confidence_is_returned_per_sequence():
    class FakeSession:
        def get_inputs(self):
            return [type("Input", (), {"name": "input"})()]

        def run(self, _outputs, _inputs):
            logits = np.full((1, 10), -4.0, dtype=np.float32)
            logits[0, 6] = 4.0
            return [logits]

    image = Image.new("L", (120, 80), color=255)
    ImageDraw.Draw(image).rectangle((50, 10, 70, 70), fill=0)
    buffer = io.BytesIO()
    image.save(buffer, format="PNG")

    digits, confidence = app._onnx_recognize_digits_with_confidence(
        buffer.getvalue(), FakeSession()
    )

    assert digits == "6"
    assert confidence > 0.99
