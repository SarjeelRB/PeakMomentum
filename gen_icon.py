from PIL import Image, ImageDraw, ImageFont
import os

def make_icon(size, path):
    img = Image.new('RGBA', (size, size), (14, 14, 14, 255))
    draw = ImageDraw.Draw(img)

    # Rounded square background (orange)
    margin = size // 10
    r = size // 5  # corner radius
    draw.rounded_rectangle([margin, margin, size-margin, size-margin], radius=r, fill='#ff906a')

    # Draw ⚡ emoji using a large font
    font_size = int(size * 0.52)
    # Try system emoji font paths
    font_paths = [
        "C:/Windows/Fonts/seguiemj.ttf",   # Segoe UI Emoji (Windows)
        "C:/Windows/Fonts/segoeui.ttf",
        "arial.ttf",
    ]
    font = None
    for fp in font_paths:
        try:
            font = ImageFont.truetype(fp, font_size)
            break
        except:
            continue
    if font is None:
        font = ImageFont.load_default()

    text = "\u26A1"  # ⚡
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    x = (size - tw) // 2 - bbox[0]
    y = (size - th) // 2 - bbox[1] - size // 20
    draw.text((x, y), text, fill='#591700', font=font)

    img.save(path)
    print(f"Icon {size}x{size} saved to {path}")

make_icon(192, 'C:/Users/SARJEEL/Desktop/PeakMomentum/icon-192.png')
make_icon(512, 'C:/Users/SARJEEL/Desktop/PeakMomentum/icon-512.png')
print("Done!")
