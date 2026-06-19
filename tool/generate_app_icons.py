import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[1]
BASE_ICON = ROOT / "assets" / "branding" / "app_icon.png"


def rounded_rectangle(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def add_shadow(base, layer, blur=22, offset=(0, 10), alpha=95):
    shadow = Image.new("RGBA", base.size, (0, 0, 0, 0))
    shadow.alpha_composite(layer)
    shadow_alpha = shadow.getchannel("A").filter(ImageFilter.GaussianBlur(blur))
    colored_shadow = Image.new("RGBA", base.size, (0, 0, 0, alpha))
    colored_shadow.putalpha(shadow_alpha)
    result = Image.new("RGBA", base.size, (0, 0, 0, 0))
    result.alpha_composite(colored_shadow, offset)
    result.alpha_composite(layer)
    base.alpha_composite(result)


def pie_slice(size, start, end, color):
    image = Image.new("RGBA", size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    draw.pieslice((0, 0, size[0] - 1, size[1] - 1), start=start, end=end, fill=color)
    return image


def generate_base_icon():
    size = 1024
    image = Image.new("RGBA", (size, size), (255, 255, 255, 255))
    draw = ImageDraw.Draw(image)

    # Dark app tile.
    bg_layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    bg_draw = ImageDraw.Draw(bg_layer)
    rounded_rectangle(
        bg_draw,
        (80, 40, 944, 1000),
        190,
        (8, 18, 32, 255),
        outline=(20, 33, 51, 255),
        width=2,
    )
    add_shadow(image, bg_layer, blur=18, offset=(0, 8), alpha=70)

    # White financial report.
    report = Image.new("RGBA", image.size, (0, 0, 0, 0))
    report_draw = ImageDraw.Draw(report)
    rounded_rectangle(report_draw, (410, 240, 820, 760), 72, (248, 250, 252, 255))
    report_draw.text((482, 320), "$", fill=(18, 28, 42, 255), font_size=104)
    add_shadow(image, report, blur=18, offset=(0, 12), alpha=90)

    # Pie chart.
    pie_size = (245, 245)
    cx, cy = 732, 352
    green = pie_slice(pie_size, -88, 34, (76, 175, 80, 255))
    red = pie_slice(pie_size, 47, 135, (231, 57, 50, 255))
    amber = pie_slice(pie_size, 147, 267, (249, 168, 37, 255))
    for part in (green, red, amber):
        part = part.filter(ImageFilter.GaussianBlur(0.2))
        image.alpha_composite(part, (cx - pie_size[0] // 2, cy - pie_size[1] // 2))
    draw.line((cx, cy - 118, cx, cy - 12), fill=(8, 18, 32, 255), width=8)
    draw.line((cx, cy, cx + 78, cy + 78), fill=(8, 18, 32, 255), width=8)
    draw.line((cx, cy, cx - 82, cy + 82), fill=(8, 18, 32, 255), width=8)

    # Report list.
    for y, color in [
        (518, (76, 175, 80, 255)),
        (588, (249, 168, 37, 255)),
        (660, (231, 57, 50, 255)),
    ]:
        draw.ellipse((598, y - 14, 626, y + 14), fill=color, outline=(15, 23, 42, 95), width=2)
        rounded_rectangle(draw, (650, y - 9, 782, y + 9), 9, (45, 55, 72, 255))

    # Credit card.
    card = Image.new("RGBA", image.size, (0, 0, 0, 0))
    card_draw = ImageDraw.Draw(card)
    rounded_rectangle(card_draw, (190, 475, 575, 775), 48, (28, 40, 52, 255))
    rounded_rectangle(card_draw, (225, 568, 320, 642), 14, (245, 171, 37, 255))
    card_draw.line((225, 605, 320, 605), fill=(178, 112, 16, 160), width=3)
    card_draw.line((270, 568, 270, 642), fill=(178, 112, 16, 160), width=3)
    for box in [(225, 675, 288, 692), (306, 675, 369, 692), (225, 714, 330, 731)]:
        rounded_rectangle(card_draw, box, 8, (129, 140, 153, 255), outline=(225, 232, 240, 70))
    card_draw.ellipse((430, 650, 500, 720), fill=(229, 45, 39, 245))
    card_draw.ellipse((475, 650, 545, 720), fill=(245, 158, 11, 245))
    add_shadow(image, card, blur=22, offset=(0, 16), alpha=110)

    image = image.convert("RGB")
    BASE_ICON.parent.mkdir(parents=True, exist_ok=True)
    image.save(BASE_ICON, "PNG")
    return image


def resize_icon(source, target, size):
    target.parent.mkdir(parents=True, exist_ok=True)
    source.resize((size, size), Image.Resampling.LANCZOS).save(target, "PNG")


def generate_ios(source):
    appicon = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    sizes = {
        "Icon-App-20x20@1x.png": 20,
        "Icon-App-20x20@2x.png": 40,
        "Icon-App-20x20@3x.png": 60,
        "Icon-App-29x29@1x.png": 29,
        "Icon-App-29x29@2x.png": 58,
        "Icon-App-29x29@3x.png": 87,
        "Icon-App-40x40@1x.png": 40,
        "Icon-App-40x40@2x.png": 80,
        "Icon-App-40x40@3x.png": 120,
        "Icon-App-60x60@2x.png": 120,
        "Icon-App-60x60@3x.png": 180,
        "Icon-App-76x76@1x.png": 76,
        "Icon-App-76x76@2x.png": 152,
        "Icon-App-83.5x83.5@2x.png": 167,
        "Icon-App-1024x1024@1x.png": 1024,
    }
    for filename, size in sizes.items():
        resize_icon(source, appicon / filename, size)


def generate_android(source):
    sizes = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, size in sizes.items():
        resize_icon(source, ROOT / "android" / "app" / "src" / "main" / "res" / folder / "ic_launcher.png", size)


def generate_web(source):
    web = ROOT / "web" / "icons"
    resize_icon(source, web / "Icon-192.png", 192)
    resize_icon(source, web / "Icon-maskable-192.png", 192)
    resize_icon(source, web / "Icon-512.png", 512)
    resize_icon(source, web / "Icon-maskable-512.png", 512)
    resize_icon(source, ROOT / "web" / "favicon.png", 32)


def generate_macos(source):
    appicon = ROOT / "macos" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
    sizes = {
        "app_icon_16.png": 16,
        "app_icon_32.png": 32,
        "app_icon_64.png": 64,
        "app_icon_128.png": 128,
        "app_icon_256.png": 256,
        "app_icon_512.png": 512,
        "app_icon_1024.png": 1024,
    }
    for filename, size in sizes.items():
        resize_icon(source, appicon / filename, size)


def load_source_icon():
    if len(sys.argv) < 2:
        return generate_base_icon()

    source_path = Path(sys.argv[1]).expanduser()
    icon = Image.open(source_path).convert("RGB")
    icon = icon.resize((1024, 1024), Image.Resampling.LANCZOS)
    BASE_ICON.parent.mkdir(parents=True, exist_ok=True)
    icon.save(BASE_ICON, "PNG")
    return icon


if __name__ == "__main__":
    icon = load_source_icon()
    generate_ios(icon)
    generate_android(icon)
    generate_web(icon)
    generate_macos(icon)
    print(f"Generated app icons from {BASE_ICON}")
