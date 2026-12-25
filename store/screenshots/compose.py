"""Ghép ảnh màn hình thô (render_test.dart) thành ảnh 1080x1920 có chú thích, đúng cỡ Google Play khuyên dùng.

    python store/screenshots/compose.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "store/screenshots/raw"
OUT = ROOT / "store/play/2-Do-hoa/anh-man-hinh"
FONT = ROOT / "assets/fonts/BeVietnamPro-Bold.ttf"

W, H = 1080, 1920
# Cùng bảng màu với lib/theme.dart.
FOREST, LEAF, SUN, WHITE = (15, 77, 59), (30, 138, 99), (255, 194, 61), (255, 255, 255)

# Thứ tự trên Google Play: ba ảnh đầu là thứ người xem thấy trước.
SHOTS = [
    ("3-locked", "Hết giờ chơi,", "màn hình tự khoá"),
    ("4-read", "Bé đọc to,", "ứng dụng nghe và chấm"),
    ("5-done", "Làm đúng 3 bài", "là được chơi tiếp"),
    ("7-child", "Bố mẹ xem giờ chơi", "và từng câu bé trả lời"),
    ("9-screen", "Bố mẹ xem màn hình", "máy của bé từ xa"),
    ("8-settings", "Bố mẹ chỉnh số phút,", "số bài và trình độ"),
    ("6-children", "Quản lý nhiều bé,", "mỗi bé nhiều máy"),
    ("2-home", "Bé luôn biết", "mình còn mấy phút chơi"),
]


def background() -> Image.Image:
    top, bottom = FOREST, (9, 52, 40)
    image = Image.new("RGB", (W, H))
    draw = ImageDraw.Draw(image)
    for y in range(H):
        t = y / (H - 1)
        draw.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)))
    # Hai vòng sáng nhẹ cho đỡ phẳng.
    glow = Image.new("L", (W, H), 0)
    ImageDraw.Draw(glow).ellipse((-260, -320, 620, 520), fill=70)
    ImageDraw.Draw(glow).ellipse((640, 1300, 1460, 2120), fill=45)
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    return Image.composite(Image.new("RGB", (W, H), LEAF), image, glow)


def phone(screen: Image.Image, height: int) -> Image.Image:
    """Màn hình bo góc trong viền máy mỏng, kèm bóng đổ."""
    width = round(screen.width * height / screen.height)
    screen = screen.convert("RGB").resize((width, height), Image.LANCZOS)
    bezel, radius = 14, 56
    frame = Image.new("RGBA", (width + 2 * bezel, height + 2 * bezel), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle(
        (0, 0, frame.width - 1, frame.height - 1), radius=radius + bezel, fill=(16, 24, 22, 255))
    mask = Image.new("L", screen.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, width - 1, height - 1), radius=radius, fill=255)
    frame.paste(screen, (bezel, bezel), mask)
    return frame


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Xoá bộ ảnh cũ để không lẫn ảnh đã bỏ hoặc đổi thứ tự.
    for old in OUT.glob("*.png"):
        old.unlink()
    title = ImageFont.truetype(str(FONT), 68)
    for index, (name, line1, line2) in enumerate(SHOTS, start=1):
        canvas = background()
        draw = ImageDraw.Draw(canvas)
        draw.text((W / 2, 150), line1, font=title, fill=WHITE, anchor="mm")
        draw.text((W / 2, 250), line2, font=title, fill=SUN, anchor="mm")

        device = phone(Image.open(RAW / f"{name}.png"), 1500)
        x, y = (W - device.width) // 2, 360
        shadow = Image.new("L", (W, H), 0)
        shadow.paste(device.getchannel("A"), (x, y + 24))
        shadow = shadow.filter(ImageFilter.GaussianBlur(28)).point(lambda v: v * 0.55)
        canvas = Image.composite(Image.new("RGB", (W, H), (0, 0, 0)), canvas, shadow)
        canvas.paste(device, (x, y), device)
        canvas.save(OUT / f"{index:02d}-{name}.png", optimize=True)
        print(OUT / f"{index:02d}-{name}.png")


if __name__ == "__main__":
    main()
