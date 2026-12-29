"""Bakes the sheets and the handwritten words of the pause menu from data/pause_text.tres."""

import re
from pathlib import Path

import build_handwriting as pen
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "textures" / "pause"
WIDE, HIGH = 384, 512
RULE = 29
# These stand in front of a slider, without room beside them.
LABELS = ("volume", "mouse", "fullscreen", "light", "head")
pen.S = 6
# The words of the menu, with the height of a letter.
WORDS = {"resume": 2.5, "save": 2.5, "saved": 2.5, "save_failed": 2.5, "story": 2.5, "new": 2.5}
WORDS |= {"new_sure": 2.5, "quit": 2.5, "back": 1.9, "saved_note": 1.2}
WORDS |= {"settings": 2.5, "volume": 2.0, "mouse": 2.0, "fullscreen": 2.0, "light": 2.0, "head": 2.0}


def texts():
    raw = (ROOT / "data" / "pause_text.tres").read_text(encoding="utf8")
    return {k: v.replace("\\n", "\n") for k, v in re.findall(r'metadata/(\w+) = "([^"]*)"', raw)}


def canvas(high=HIGH, color="white"):
    image = Image.new("RGB", (WIDE * pen.S, high * pen.S), color)
    pen.draw = ImageDraw.Draw(image, "RGBA")
    return image


def small(image):
    return image.resize((image.width * 2 // pen.S, image.height * 2 // pen.S), Image.Resampling.LANCZOS)


def write(text, first, left, size):
    """Ruled paper: every row stands on its line."""
    for row, words in enumerate(text.split("\n")):
        if words:
            wide = size * sum(5 if c == " " else 4 if c in "ıi.l·," else 9.6 for c in words)
            pen.script(words, 42 + RULE * (first + row) - 9 * size, size, "biro", 0, left + wide / 2, 1.45)


def pillars(x, y, high):
    """Three pillars in biro, as somebody draws them while thinking of something else."""
    for k in range(3):
        at = x + k * 58
        for side in (-11, 11):
            for _ in range(3):
                pen.line([(at + side, y + high * j / 6) for j in range(7)], pen.BIRO, 1.1, 110, 0.9)
        for edge, reach in ((0, 17), (-6, 17), (high, 17), (high + 6, 19)):
            pen.line([(at - reach, y + edge), (at, y + edge), (at + reach, y + edge)], pen.BIRO, 1.2, 150, 0.8)
        for j in range(16):
            up = y + high * pen.rand(0.03, 0.97)
            pen.line([(at + 2, up + 5), (at + 10, up - 4)], pen.BIRO, 0.8, 90, 0.8)
    for _ in range(3):
        pen.line([(x - 40, y + high + 9), (x + 58, y + high + 8), (x + 156, y + high + 10)], pen.BIRO, 1, 110, 1)


def aged(image):
    pixels = image.load()
    for y in range(image.height):
        for x in range(image.width):
            edge = max(abs(x / image.width - 0.5), abs(y / image.height - 0.5)) * 2
            noise = int(pen.R.gauss(0, 3) - 46 * edge**7)
            pixels[x, y] = tuple(v + noise for v in pixels[x, y])
    return image


def page(is_left=False):
    image = canvas()
    pen.paper()
    if is_left:
        image = image.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        pen.draw = ImageDraw.Draw(image, "RGBA")
    return image


def ink(image):
    mask = image.convert("L").point(lambda v: min(255, int((255 - v) * 1.4)))
    word = Image.new("RGBA", image.size, pen.BIRO)
    word.putalpha(mask)
    return word


def spread(name, said, is_drawn):
    """Two pages of the open notebook."""
    left = page(True)
    write(said[name + "_left"], 1, 24, 1.27)
    right = page()
    write(said[name + "_right"], 1, 44, 1.27)
    if is_drawn:
        pillars(150, 340, 112)
    both = Image.new("RGB", (WIDE * 4, HIGH * 2))
    both.paste(small(left), (0, 0))
    both.paste(small(right), (WIDE * 2, 0))
    fold = ImageDraw.Draw(both, "RGBA")
    for k in range(34):
        for side in (-1, 1):
            at = WIDE * 2 + side * k
            fold.line([(at, 0), (at, HIGH * 2)], (40, 28, 18, int(96 * (1 - k / 34) ** 2)))
    return aged(both)


def marks():
    """The knob of a slider and the box to tick, in ink."""
    for name in ("knob", "box", "box_on"):
        size = 13 if name == "knob" else 18
        image = Image.new("RGB", (size * pen.S, size * pen.S), "white")
        pen.draw = ImageDraw.Draw(image, "RGBA")
        if name == "knob":
            for _ in range(9):
                pen.line(pen.curve(6.5, 6.5, pen.rand(0.5, 4), pen.rand(1, 4.5)), pen.BIRO, 1.6, 190, 0.5)
        else:
            for _ in range(2):
                pen.line([(3, 3), (15, 3), (15, 15), (3, 15), (3, 3)], pen.BIRO, 1.3, 170, 0.6)
        if name == "box_on":
            for _ in range(3):
                pen.line([(4, 8), (8, 13), (17, 1)], pen.BIRO, 1.8, 190, 0.6)
        ink(small(image)).save(OUT / f"{name}.png")


def bake():
    OUT.mkdir(parents=True, exist_ok=True)
    said = texts()
    sheet = page()
    pen.script(said["title"], 34, 3.6, "biro", 0, 200)
    pillars(142, 398, 66)
    aged(small(sheet)).save(OUT / "sheet.png")

    spread("story", said, True).save(OUT / "story_page.png")
    spread("credits", said, False).save(OUT / "credits_page.png")
    marks()
    for name, size in WORDS.items():
        high = round(size * 14 + 6)
        image = canvas(high)
        pen.script(said[name], 3 + size, size, "biro")
        word = ink(small(image))
        if name in LABELS:
            left, _, right, _ = word.getbbox()
            word = word.crop((left - 4, 0, right + 4, word.height))
        word.save(OUT / f"word_{name}.png")
    image = canvas(14)
    for _ in range(3):
        pen.line([(96, pen.rand(5, 8)), (170, pen.rand(5, 9)), (290, pen.rand(4, 8))], pen.BIRO, 1.4, 170, 1)
    ink(small(image)).save(OUT / "underline.png")


if __name__ == "__main__":
    bake()
