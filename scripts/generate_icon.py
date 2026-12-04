#!/usr/bin/env python3
"""生成 Skills 管理器的 macOS 应用图标：蓝紫底色 + 多层磨砂玻璃面板。"""
from pathlib import Path
import math
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "Resources"
ICONSET = ROOT / "build" / "AppIcon.iconset"
SIZE = 1024


def rounded_mask(size: int, box: tuple, radius: int) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(box, radius=radius, fill=255)
    return mask


def outer_mask(size: int, radius: int, inset: int = 18) -> Image.Image:
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (inset, inset, size - inset, size - inset), radius=radius, fill=255
    )
    return mask


def background() -> Image.Image:
    """深色渐变 + 模糊光斑，作为玻璃后面的景物。"""
    image = Image.new("RGBA", (SIZE, SIZE))
    pixels = image.load()
    top, bottom = (19, 28, 68), (76, 38, 132)
    for y in range(SIZE):
        t = y / (SIZE - 1)
        color = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(SIZE):
            pixels[x, y] = color + (255,)

    blobs = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blobs)
    bd.ellipse((30, 20, 470, 460), fill=(56, 140, 255, 225))
    bd.ellipse((610, 60, 1060, 510), fill=(174, 84, 247, 205))
    bd.ellipse((230, 620, 800, 1110), fill=(34, 211, 238, 165))
    bd.ellipse((-140, 520, 300, 940), fill=(255, 120, 190, 140))
    blobs = blobs.filter(ImageFilter.GaussianBlur(125))
    image.alpha_composite(blobs)
    image.putalpha(outer_mask(SIZE, 224))
    return image


def glass_panel(
    source: Image.Image,
    box: tuple,
    radius: int,
    veil: int = 85,
    blur: int = 44,
    border: int = 165,
    inner_border: bool = True,
) -> Image.Image:
    """取 source 对应区域模糊后叠白色薄纱，生成一块磨砂玻璃。"""
    mask = rounded_mask(SIZE, box, radius)
    x0, y0, x1, y1 = box

    frosted = source.filter(ImageFilter.GaussianBlur(blur))
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    layer.paste(frosted, (0, 0), mask)

    veil_layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(veil_layer).rounded_rectangle(
        box, radius=radius, fill=(255, 255, 255, veil)
    )
    layer = Image.alpha_composite(layer, veil_layer)

    highlight = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(highlight).rounded_rectangle(
        (x0 + 16, y0 + 12, x1 - 16, y0 + (y1 - y0) * 0.40),
        radius=max(12, radius - 16),
        fill=(255, 255, 255, 46),
    )
    highlight = highlight.filter(ImageFilter.GaussianBlur(26))
    layer.alpha_composite(highlight)

    draw = ImageDraw.Draw(layer)
    draw.rounded_rectangle(box, radius=radius, outline=(255, 255, 255, border), width=3)
    if inner_border:
        draw.rounded_rectangle(
            (x0 + 9, y0 + 9, x1 - 9, y1 - 9),
            radius=max(8, radius - 8),
            outline=(255, 255, 255, 40),
            width=2,
        )
    layer.putalpha(mask)
    return layer


def sparkle(draw: ImageDraw.ImageDraw, cx: float, cy: float, radius: float,
            fill: tuple) -> None:
    points = []
    for i in range(8):
        angle = math.pi / 2 + i * math.pi / 4
        r = radius if i % 2 == 0 else radius * 0.28
        points.append((cx + r * math.cos(angle), cy - r * math.sin(angle)))
    draw.polygon(points, fill=fill)


def build_master() -> Image.Image:
    base = background()

    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (188, 302, 872, 812), radius=84, fill=(8, 12, 38, 135)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(38))
    base.alpha_composite(shadow)

    panel = glass_panel(base, (176, 266, 848, 776), radius=82, veil=82, blur=52)
    base = Image.alpha_composite(base, panel)

    chips = [
        (300, 386, 724, 464),
        (300, 494, 668, 572),
        (300, 602, 592, 680),
    ]
    for box in chips:
        chip = glass_panel(
            base, box, radius=34, veil=72, blur=20,
            border=125, inner_border=False
        )
        base = Image.alpha_composite(base, chip)
        x0, y0, x1, _ = box
        detail = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        dd = ImageDraw.Draw(detail)
        dd.rounded_rectangle(
            (x0 + 34, y0 + 26, x1 - 46, y0 + 44),
            radius=9,
            fill=(255, 255, 255, 195),
        )
        dd.rounded_rectangle(
            (x0 + 34, y0 + 52, x1 - 108, y0 + 64),
            radius=6,
            fill=(255, 255, 255, 125),
        )
        base.alpha_composite(detail)

    glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sparkle(ImageDraw.Draw(glow), 742, 318, 86, (255, 255, 255, 110))
    glow = glow.filter(ImageFilter.GaussianBlur(24))
    base.alpha_composite(glow)
    sparkle(ImageDraw.Draw(base), 742, 318, 72, (255, 255, 255, 245))

    base.putalpha(outer_mask(SIZE, 224))
    return base


def main() -> None:
    RES.mkdir(parents=True, exist_ok=True)
    ICONSET.mkdir(parents=True, exist_ok=True)
    master = build_master()
    master.save(RES / "AppIcon.png")

    pairs = [
        (16, 1), (16, 2), (32, 1), (32, 2),
        (128, 1), (128, 2), (256, 1), (256, 2),
        (512, 1), (512, 2),
    ]
    for base, multiplier in pairs:
        pixel = base * multiplier
        name = f"icon_{base}x{base}" + ("@2x" if multiplier == 2 else "") + ".png"
        master.resize((pixel, pixel), Image.Resampling.LANCZOS).save(ICONSET / name)

    print(f"已生成：{RES / 'AppIcon.png'}")
    print(f"已生成：{ICONSET}")


if __name__ == "__main__":
    main()
