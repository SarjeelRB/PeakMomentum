import qrcode
from PIL import Image, ImageDraw, ImageFont

url = "http://10.225.6.87:3000/app.html"

# Generate QR code
qr = qrcode.QRCode(version=1, error_correction=qrcode.constants.ERROR_CORRECT_H, box_size=12, border=2)
qr.add_data(url)
qr.make(fit=True)

qr_img = qr.make_image(fill_color="#ff906a", back_color="#0e0e0e").convert("RGBA")
W, H = qr_img.size

# Add padding + label
pad = 40
label_h = 100
canvas = Image.new("RGBA", (W + pad*2, H + pad*2 + label_h), "#0e0e0e")
canvas.paste(qr_img, (pad, pad))

draw = ImageDraw.Draw(canvas)

# Try to load a font
try:
    font_big = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 22)
    font_small = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 15)
except:
    font_big = ImageFont.load_default()
    font_small = font_big

# Title
title = "PeakMomentum"
tb = draw.textbbox((0, 0), title, font=font_big)
tx = (W + pad*2 - (tb[2]-tb[0])) // 2
draw.text((tx, H + pad + 10), title, fill="#ff906a", font=font_big)

# URL
ub = draw.textbbox((0, 0), url, font=font_small)
ux = (W + pad*2 - (ub[2]-ub[0])) // 2
draw.text((ux, H + pad + 42), url, fill="#adaaaa", font=font_small)

# Instruction
inst = "Scan to install on your phone"
ib = draw.textbbox((0, 0), inst, font=font_small)
ix = (W + pad*2 - (ib[2]-ib[0])) // 2
draw.text((ix, H + pad + 66), inst, fill="#666666", font=font_small)

out = "C:/Users/SARJEEL/Desktop/PeakMomentum/qr_install.png"
canvas.save(out)
print(f"QR code saved to: {out}")
print(f"URL: {url}")
