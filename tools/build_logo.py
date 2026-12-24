"""Bakes the icon, the start picture and the cover from an unlit photo of the entrance."""

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "textures" / "logo"
R = random.Random(306)
NIGHT = (7, 9, 15)
PALE = (222, 206, 178)
BRICK = (112, 46, 40)
FONT = "C:/Windows/Fonts/timesbd.ttf"
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def dither(image, step=14):
    """Few colours in a grid of dots, like the picture of the game."""
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            add = (BAYER[y % 4][x % 4] / 16 - 0.5) * step
            pixels[x, y] = tuple(max(0, min(255, round((v + add) / step) * step)) for v in pixels[x, y][:3])
    return image


def emblem(size=64, back=NIGHT):
    """Three pillars in the light of the entrance, a crack runs through the middle one."""
    image = Image.new("RGB", (size, size), back)
    draw = ImageDraw.Draw(image)
    glow = Image.new("RGB", (size, size), back)
    ImageDraw.Draw(glow).rectangle((11, 14, 52, 50), fill=(74, 62, 40))
    image.paste(glow.filter(ImageFilter.GaussianBlur(6)))
    dither(image, 10)
    draw.rectangle((5, 8, 58, 12), fill=PALE)
    draw.rectangle((5, 12, 58, 13), fill=BRICK)
    for left in (9, 27, 45):
        for k in range(10):
            light = 1 - 0.55 * (k / 9) ** 1.3
            draw.line((left + k, 14, left + k, 50), fill=tuple(int(v * light) for v in PALE))
        draw.line((left + 4, 18, left + 4, 46), fill=BRICK)
        draw.rectangle((left - 1, 14, left + 10, 16), fill=PALE)
        draw.rectangle((left - 2, 50, left + 11, 55), fill=BRICK)
    crack = [(35, 17), (33, 21), (35, 24), (31, 29), (33, 32), (29, 37), (32, 41), (28, 46)]
    draw.line(crack, fill=NIGHT, width=2)
    draw.line([(31, 29), (28, 27)], fill=NIGHT)
    draw.line([(32, 41), (35, 43)], fill=NIGHT)
    return image


def title(height):
    """The name in worn letters, light on nothing."""
    font = ImageFont.truetype(FONT, height)
    words = "3 SÜTUN"
    gap = height * 0.1
    wide = sum(font.getlength(c) + gap for c in words) - gap
    mask = Image.new("L", (math.ceil(wide) + 8, round(height * 1.35)), 0)
    draw = ImageDraw.Draw(mask)
    at = 4
    for c in words:
        draw.text((at, 0), c, font=font, fill=255)
        at += font.getlength(c) + gap
    for _ in range(round(mask.width * 1.6)):
        x, y = R.uniform(0, mask.width), R.uniform(0, mask.height)
        r = R.uniform(0.3, height / 60)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=0)
    box = mask.getbbox()
    return mask.crop(box)


def night():
    """The photo of the evening, as it looks at 03:33."""
    photo = Image.open(ROOT / "assets/source/entrance_photo.png").convert("RGB")
    photo = photo.resize((427, 240), Image.Resampling.BOX)
    pixels = photo.load()
    for y in range(240):
        for x in range(427):
            r, g, b = pixels[x, y]
            if r > 235 and g > 235 and b < 215 and y < 70:
                pixels[x, y] = (255, 236, 168)
                continue
            grey = 0.35 * r + 0.45 * g + 0.2 * b
            # The lamps under the roof light the pillars, everything else is lost.
            near = max(0.0, *(1 - math.hypot((x - at) / 105, (y - 78) / 125) for at in (113, 213, 313)))
            power = 0.07 + 0.95 * near**1.25
            cold = (0.55, 0.68, 1.0)
            warm = (1.12, 0.94, 0.68)
            tint = [c + (w - c) * min(1, near * 1.7) for c, w in zip(cold, warm)]
            mixed = [(0.55 * grey + 0.45 * v) * t * power for v, t in zip((r, g, b), tint)]
            pixels[x, y] = tuple(min(255, int(v)) for v in mixed)
    return dither(photo, 12)


def cover():
    image = Image.new("RGB", (1280, 640), NIGHT)
    view = night().crop((0, 6, 427, 220)).resize((1281, 642), Image.Resampling.NEAREST)
    image.paste(view, (0, 0))
    shade = Image.new("L", (1280, 640), 0)
    draw = ImageDraw.Draw(shade)
    for y in range(640):
        draw.line((0, y, 1280, y), fill=int(235 * max(0, (y - 380) / 260) ** 0.6))
    image.paste(Image.new("RGB", image.size, NIGHT), (0, 0), shade)
    words = title(128)
    image.paste(Image.new("RGB", words.size, PALE), ((1280 - words.width) // 2, 474), words)
    return image


def splash():
    """The picture while the game starts: only the mark and the name."""
    image = Image.new("RGB", (960, 540), "black")
    mark = emblem(back=(0, 0, 0)).resize((192, 192), Image.Resampling.NEAREST)
    image.paste(mark, (384, 100))
    words = title(74)
    image.paste(Image.new("RGB", words.size, PALE), ((960 - words.width) // 2, 340), words)
    return image


def printed():
    """Mark and name in ink, for the paper on the board at the gate."""
    words = title(150)
    image = Image.new("RGBA", (words.width + 190, 160), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    ink = (33, 28, 38, 255)
    draw.rectangle((4, 14, 148, 28), fill=ink)
    for left in (14, 62, 110):
        draw.rectangle((left, 36, left + 28, 128), fill=ink)
        draw.rectangle((left - 6, 134, left + 34, 148), fill=ink)
    draw.line([(84, 36), (74, 58), (82, 76), (68, 98), (76, 128)], fill=(0, 0, 0, 0), width=5)
    image.paste(ink, (190, (160 - words.height) // 2), words)
    return image


def bake():
    OUT.mkdir(parents=True, exist_ok=True)
    mark = emblem()
    mark.resize((256, 256), Image.Resampling.NEAREST).save(OUT / "icon.png")
    sizes = [16, 24, 32, 48, 64, 128, 256]
    images = [mark.resize((n, n), Image.Resampling.NEAREST if n >= 64 else Image.Resampling.LANCZOS) for n in sizes]
    images[-1].save(OUT / "icon.ico", sizes=[(n, n) for n in sizes], append_images=images[:-1])
    splash().save(OUT / "splash.png")
    printed().save(OUT / "printed.png")
    cover().save(OUT / "cover.png")


if __name__ == "__main__":
    bake()
