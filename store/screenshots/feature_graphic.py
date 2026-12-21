"""Ảnh bìa 1024x500 cho trang Google Play.

    python store/screenshots/feature_graphic.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
ICON = ROOT / "store/play-icon-512.png"
BOLD = ROOT / "assets/fonts/Andika-Bold.ttf"
OUT = ROOT / "store/play/feature-graphic-1024x500.png"

W, H = 1024, 500
FOREST, DEEP, LEAF, SUN, WHITE = (20, 82, 63), (12, 58, 44), (46, 139, 104), (255, 201, 60), (255, 255, 255)


def main() -> None:
    canvas = Image.new("RGB", (W, H))
    draw = ImageDraw.Draw(canvas)
    for x in range(W):
        t = x / (W - 1)
        draw.line([(x, 0), (x, H)], fill=tuple(round(a + (b - a) * t) for a, b in zip(FOREST, DEEP)))
    glow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(glow).ellipse((-120, -200, 520, 520), fill=90)
    canvas = Image.composite(Image.new("RGB", (W, H), LEAF), canvas, glow.filter(ImageFilter.GaussianBlur(90)))

    # Icon bo góc như trên Play, có bóng đổ.
    size, radius = 300, 66
    icon = Image.open(ICON).convert("RGB").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size - 1, size - 1), radius=radius, fill=255)
    x, y = 70, (H - size) // 2
    shadow = Image.new("L", (W, H), 0)
    shadow.paste(mask, (x, y + 14))
    shadow = shadow.filter(ImageFilter.GaussianBlur(18)).point(lambda v: v * 0.5)
    canvas = Image.composite(Image.new("RGB", (W, H), (0, 0, 0)), canvas, shadow)
    canvas.paste(icon, (x, y), mask)

    draw = ImageDraw.Draw(canvas)
    left = 420
    draw.text((left, 150), "Quản Lý Bé", font=ImageFont.truetype(str(BOLD), 84), fill=WHITE, anchor="lm")
    text = ImageFont.truetype(str(BOLD), 36)
    draw.text((left, 238), "Hết giờ chơi game, xem video,", font=text, fill=SUN, anchor="lm")
    draw.text((left, 286), "bé làm bài để chơi tiếp", font=text, fill=SUN, anchor="lm")

    chip = ImageFont.truetype(str(BOLD), 26)
    cx = left
    for label in ["Đọc số", "Đọc chữ", "Phép tính"]:
        width = draw.textlength(label, font=chip) + 40
        draw.rounded_rectangle((cx, 352, cx + width, 400), radius=24, fill=(255, 255, 255))
        draw.text((cx + width / 2, 376), label, font=chip, fill=FOREST, anchor="mm")
        cx += width + 14

    OUT.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(OUT, optimize=True)
    print(OUT)


if __name__ == "__main__":
    main()
