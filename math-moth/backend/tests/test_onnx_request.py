import io

import requests
from PIL import Image, ImageDraw, ImageFont

# Create white background image and draw a digit '7'
img = Image.new('L', (200, 80), color=255)
d = ImageDraw.Draw(img)
# Try to use a truetype font if available, otherwise draw manual lines
try:
    font = ImageFont.truetype('arial.ttf', 72)
    d.text((10, 0), '7', fill=0, font=font)
except Exception:
    d.line((20, 10, 180, 10), fill=0, width=12)
    d.line((100, 10, 60, 70), fill=0, width=12)

buf = io.BytesIO()
img.save(buf, format='PNG')
buf.seek(0)
files = {'image_file': ('digit.png', buf, 'image/png')}
resp = requests.post('http://127.0.0.1:8009/recognize-file', files=files)
print('Status:', resp.status_code)
print('Body:', resp.text)
print('Headers:', resp.headers)
