from __future__ import annotations

import importlib.util
import io
import os
import sys

from PIL import Image, ImageDraw


BASE_DIR = os.path.dirname(os.path.dirname(__file__))
APP_PATH = os.path.join(BASE_DIR, 'app.py')

# load backend.app as module
spec = importlib.util.spec_from_file_location('app', APP_PATH)
app = importlib.util.module_from_spec(spec)
sys.modules['app'] = app
spec.loader.exec_module(app)

# create image with 7 4 3 similar to test_multi_743
img = Image.new('L', (600, 200), color=255)
d = ImageDraw.Draw(img)
# draw crude '7'
d.line((30, 30, 300, 30), fill=0, width=30)
d.line((250, 30, 120, 170), fill=0, width=30)
# draw '4'
d.line((330, 20, 420, 130), fill=0, width=30)
d.line((470, 20, 470, 170), fill=0, width=30)
d.line((330, 110, 470, 110), fill=0, width=30)
# draw '3'
d.arc((520, 20, 600, 100), 270, 90, fill=0, width=28)
d.arc((520, 100, 600, 180), 270, 90, fill=0, width=28)

buf = io.BytesIO()
img.save(buf, format='PNG')
b = buf.getvalue()

sess = app._load_onnx_session()
print('session loaded?', sess is not None)
res = app._onnx_recognize_digits(b, sess)
print('onnx res ->', repr(res))
# run full payload path
digits, timings, backend_name = app._recognize_number_payload(b)
print('full pipeline ->', digits, timings, backend_name)
