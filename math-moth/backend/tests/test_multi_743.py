import io

import requests
from PIL import Image, ImageDraw

# create an image with three handwritten-like digits (7 4 3)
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
buf.seek(0)
files = {'image_file': ('digits.png', buf, 'image/png')}
resp = requests.post('http://127.0.0.1:8009/recognize-file', files=files)
print('Status:', resp.status_code)
print('Body:', resp.text)
print('Headers:', dict(resp.headers))
