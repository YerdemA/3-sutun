"""Builds the mother and the sets of the three home videos. Run:
blender --background --factory-startup --python tools/build_memories.py -- <repo root> [name ...]

Her face is never modelled: where it would be there is only skin in shadow.
Parts that move in the film are separate objects, see scripts/longing/memory_film.gd.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from low_poly import COLORS, Shape, build, export  # noqa: E402

ROOT = Path(sys.argv[sys.argv.index("--") + 1])
COLORS.update({
    "skin": (0.66, 0.46, 0.35, 1),
    "hair": (0.06, 0.035, 0.025, 1),
    "dress": (0.36, 0.16, 0.17, 1),
    "cardigan": (0.62, 0.55, 0.42, 1),
    "wood": (0.42, 0.25, 0.13, 1),
    "white": (0.86, 0.83, 0.76, 1),
    "wall": (0.62, 0.56, 0.44, 1),
    "light": (1, 0.86, 0.6, 1),
    "cloth": (0.55, 0.12, 0.1, 1),
    "pajama": (0.3, 0.42, 0.58, 1),
    "ink": (0.05, 0.05, 0.09, 1),
    "tea": (0.4, 0.09, 0.02, 1),
    "pencil": (0.85, 0.55, 0.08, 1),
    "comb": (0.2, 0.11, 0.06, 1),
    "leaf": (0.15, 0.32, 0.13, 1),
})
X = (1, 0, 0)
Y = (0, 1, 0)


def box(s, center, size, paint):
    c, h = Vector(center), Vector(size) / 2
    first = len(s.verts)
    for z in (-1, 1):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            s.verts.append(c + Vector((x * h.x, y * h.y, z * h.z)))
    for face in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        s.add(tuple(first + i for i in face), paint)


def part(name, draw):
    shape = Shape()
    draw(shape)
    return build(name, shape)


def head(s, at, down=0.0):
    """Head and long hair. `down` is how far the hair falls below the chin."""
    x, y, z = at
    s.tube([(x, y - 0.02, z - 0.1), (x, y - 0.012, z - 0.06), (x, y - 0.005, z), (x, y, z + 0.06), (x, y + 0.01, z + 0.1)],
           [(0.026, 0.03), (0.056, 0.068), (0.07, 0.085), (0.068, 0.084), (0.04, 0.05)], "skin", 10, X)
    s.tube([(x, y + 0.05, z - 0.1 - down), (x, y + 0.055, z - 0.12 - down * 0.45), (x, y + 0.05, z - 0.06), (x, y + 0.03, z + 0.03),
            (x, y + 0.015, z + 0.09), (x, y + 0.012, z + 0.125)],
           [(0.07, 0.02), (0.115, 0.042), (0.1, 0.055), (0.092, 0.076), (0.075, 0.088), (0.03, 0.04)], "hair", 10, X)
    for side in (-1, 1):
        s.tube([(x + side * 0.02, y - 0.085, z + 0.09), (x + side * 0.064, y - 0.06, z + 0.03), (x + side * 0.08, y - 0.04, z - 0.06),
                (x + side * 0.075, y - 0.045, z - 0.12 - down * 0.6)],
               [(0.014, 0.02), (0.014, 0.028), (0.016, 0.03), (0.005, 0.012)], "hair", 6, Y)


def body(s):
    s.tube([(0, 0, 0.1), (0, 0, 0.45), (0, 0, 0.8), (0, 0, 0.94)],
           [(0.21, 0.2), (0.2, 0.17), (0.175, 0.14), (0.14, 0.1)], "dress", 10, X)
    s.tube([(0, 0, 0.9), (0, 0, 1.05), (0, 0, 1.2), (0, 0, 1.33), (0, 0, 1.39)],
           [(0.15, 0.11), (0.142, 0.105), (0.17, 0.115), (0.165, 0.085), (0.06, 0.055)], "cardigan", 10, X)
    s.tube([(0, 0, 1.36), (0, -0.005, 1.47)], [(0.042, 0.045), (0.04, 0.045)], "skin", 8, X)
    for side in (-1, 1):
        s.tube([(side * 0.07, 0, 0.12), (side * 0.07, 0, 0.03)], [0.04, 0.034], "skin")
        s.tube([(side * 0.07, 0.04, 0.025), (side * 0.072, -0.11, 0.022)], [(0.036, 0.025), (0.034, 0.02)], "ink")


def arm(s, points):
    s.tube(points, [(0.05, 0.044), 0.05, 0.042, 0.036, 0.032][: len(points)], "cardigan")
    ahead = (Vector(points[-1]) - Vector(points[-2])).normalized()
    end = Vector(points[-1])
    s.tube([end, end + ahead * 0.07, end + ahead * 0.16], [(0.022, 0.018), (0.034, 0.014), (0.018, 0.009)], "skin", 6)


def mother():
    """She stands still with her arms down."""
    def draw(s):
        body(s)
        head(s, (0, -0.012, 1.56), 0.26)
        for side in (-1, 1):
            arm(s, [(side * 0.15, 0, 1.31), (side * 0.2, 0.0, 1.12), (side * 0.205, -0.02, 0.95), (side * 0.19, -0.04, 0.8)])
    part("Mother", draw)


def crib():
    """The lens lies on the pillow at the origin and looks up (+Z). Her side is +Y."""
    def bed(s):
        for side in (-1, 1):
            box(s, (side * 0.36, 0.05, 0.42), (0.035, 1.2, 0.035), "white")
            for i in range(8):
                box(s, (side * 0.36, -0.45 + i * 0.145, 0.18), (0.018, 0.018, 0.46), "white")
        for y in (-0.55, 0.65):
            box(s, (0, y, 0.2), (0.75, 0.035, 0.5), "white")
    def room(s):
        box(s, (0, 0, 2.3), (6, 6, 0.05), "wall")
        box(s, (0, 2.6, 1.1), (6, 0.05, 2.6), "wall")
    def lamp(s):
        s.tube([(0.1, 0.5, 2.28), (0.1, 0.5, 2.0)], [0.01, 0.01], "ink")
        s.tube([(0.1, 0.5, 2.05), (0.1, 0.5, 1.85)], [0.07, 0.2], "light", 10)
    def mobile(s):
        s.tube([(0, 0, 0.5), (0, 0, 0)], [0.004, 0.004], "ink", 4)
        for k in range(4):
            turn = math.tau * k / 4
            x, y = 0.17 * math.cos(turn), 0.17 * math.sin(turn)
            s.tube([(0, 0, 0), (x, y, 0)], [0.006, 0.006], "wood", 4)
            s.tube([(x, y, 0), (x, y, -0.1 - 0.02 * (k % 2))], [0.002, 0.002], "ink", 4)
            low = -0.13 - 0.02 * (k % 2)
            s.tube([(x, y, low - 0.035), (x, y, low), (x, y, low + 0.035)], [0.006, 0.036, 0.006],
                   ("cloth", "pencil", "pajama", "leaf")[k], 6)
    def lean(s):
        # Origin at her hips, so that she can bend over the bed.
        s.tube([(0, 0.05, -0.2), (0, 0, 0.15), (0, -0.12, 0.42), (0, -0.2, 0.52)],
               [(0.15, 0.11), (0.15, 0.11), (0.175, 0.105), (0.07, 0.06)], "cardigan", 10, X)
        s.tube([(0, -0.18, 0.5), (0, -0.27, 0.56)], [0.042, 0.042], "skin", 8, X)
        # The head looks down at the child, the hair hangs to both sides of the picture.
        s.tube([(0, -0.26, 0.47), (0, -0.3, 0.52), (0, -0.33, 0.59), (0, -0.33, 0.66)],
               [(0.045, 0.05), (0.07, 0.085), (0.072, 0.09), (0.045, 0.055)], "skin", 10, X)
        s.tube([(0, -0.27, 0.55), (0, -0.32, 0.62), (0, -0.34, 0.7)], [(0.095, 0.115), (0.09, 0.115), (0.04, 0.06)], "hair", 10, X)
        for side in (-1, 1):
            for i, (out, long) in enumerate(((0.082, 0.3), (0.098, 0.36), (0.09, 0.27))):
                y = -0.37 + i * 0.05
                s.tube([(side * 0.05, y, 0.64), (side * out, y - 0.01, 0.55), (side * (out + 0.015), y - 0.02, 0.4),
                        (side * (out - 0.005), y - 0.015, 0.62 - long)],
                       [(0.02, 0.026), (0.016, 0.03), (0.013, 0.026), (0.003, 0.006)], "hair", 6, Y)
        for side in (-1, 1):
            arm(s, [(side * 0.15, -0.14, 0.42), (side * 0.27, -0.2, 0.3), (side * 0.33, -0.3, 0.1), (side * 0.36, -0.36, -0.02)])
    part("Crib", bed)
    part("Room", room)
    part("Lamp", lamp)
    part("Mobile", mobile).location = (0.2, -0.42, 1.0)
    part("Mother", lean).location = (0, 0.46, 0.3)


def fist(s, at, ahead, paint, scale=1.0):
    """A small hand lying on the table. `ahead` points to the fingers."""
    at, ahead = Vector(at), Vector(ahead).normalized()
    across = Vector((ahead.y, -ahead.x, 0))
    s.tube([at - ahead * 0.62 * scale + Vector((0, 0, 0.05)), at - ahead * 0.3 * scale + Vector((0, 0, 0.02)), at - ahead * 0.05 * scale + Vector((0, 0, 0.012))],
           [0.062 * scale, 0.05 * scale, 0.036 * scale], paint)
    s.tube([at - ahead * 0.06 * scale, at, at + ahead * 0.035 * scale],
           [(0.024 * scale, 0.018 * scale), (0.036 * scale, 0.016 * scale), (0.034 * scale, 0.014 * scale)], "skin", 8)
    for i in range(4):
        side = across * (i - 1.5) * 0.0175 * scale
        s.tube([at + ahead * 0.03 * scale + side, at + ahead * 0.065 * scale + side + Vector((0, 0, 0.006)),
                at + ahead * 0.095 * scale + side - Vector((0, 0, 0.006))],
               [0.0092 * scale, 0.0088 * scale, 0.0065 * scale], "skin", 5)
    s.tube([at - across * 0.03 * scale, at + ahead * 0.03 * scale - across * 0.05 * scale, at + ahead * 0.06 * scale - across * 0.042 * scale],
           [0.013 * scale, 0.01 * scale, 0.0075 * scale], "skin", 5)


def table():
    """The table top is z = 0. The child sits at -Y, the lens looks over a shoulder."""
    def top(s):
        box(s, (0, 0.1, -0.02), (1.5, 1.0, 0.04), "cloth")
        for i in range(6):
            box(s, (-0.6 + i * 0.24, 0.1, 0.001), (0.016, 1.0, 0.002), "white")
        box(s, (0, 0.1, -0.85), (4, 4, 0.02), "wood")
        box(s, (0, 1.7, 0.4), (4, 0.05, 2.6), "wall")
    def paper(s):
        box(s, (0, 0, 0.004), (0.23, 0.31, 0.002), "white")
        for row in range(7):
            for k in range(3 if row < 4 else 1):
                box(s, (-0.075 + k * 0.05, 0.115 - row * 0.034, 0.0055), (0.034, 0.004, 0.001), "ink")
    def glass(s):
        s.tube([(0.36, 0.3, 0.003), (0.36, 0.3, 0.012)], [0.065, 0.07], "white", 10)
        s.tube([(0.36, 0.3, 0.012), (0.36, 0.3, 0.05), (0.36, 0.3, 0.1)], [0.026, 0.022, 0.032], "tea", 8)
        s.tube([(-0.42, 0.34, 0.003), (-0.42, 0.34, 0.02)], [0.07, 0.125], "white", 12)
        s.tube([(-0.42, 0.34, 0.02), (-0.42, 0.34, 0.05)], [0.09, 0.05], "pencil", 8)
    def child(s):
        fist(s, (0.075, -0.1, 0.022), (-0.35, 1, 0), "pajama", 0.72)
    def child_left(s):
        fist(s, (-0.1, -0.06, 0.02), (0.3, 1, 0), "pajama", 0.72)
    def pencil(s):
        s.tube([(0, 0, 0), (0.004, -0.013, 0.012)], [0.0008, 0.004], "ink", 6)
        s.tube([(0.004, -0.013, 0.012), (0.036, -0.105, 0.095)], [0.004, 0.004], "pencil", 6)
    def hand(s):
        # Comes from the right side of the table, palm down.
        fist(s, (0, 0, 0), (-1, -0.25, 0), "cardigan", 1.05)
    def other(s):
        fist(s, (0, 0, 0), (1, -0.3, 0), "cardigan", 1.05)
    part("Table", top)
    part("Paper", paper)
    part("Things", glass)
    part("Child", child)
    part("ChildLeft", child_left)
    part("Pencil", pencil).location = (0.045, -0.022, 0.008)
    part("Hand", hand).location = (0.6, 0.12, 0.09)
    part("OtherHand", other).location = (-0.6, 0.06, 0.05)


def window():
    """She sits with her back to the lens (-Y) in front of a bright window."""
    def room(s):
        box(s, (-1.45, 1.2, 1.3), (1.7, 0.1, 2.6), "wall")
        box(s, (1.45, 1.2, 1.3), (1.7, 0.1, 2.6), "wall")
        box(s, (0, 1.2, 0.4), (1.2, 0.1, 0.8), "wall")
        box(s, (0, 1.2, 2.4), (1.2, 0.1, 0.4), "wall")
        box(s, (0, 0, -0.02), (4.6, 4, 0.04), "wood")
        for x in (-0.6, 0, 0.6):
            box(s, (x, 1.18, 1.5), (0.045, 0.07, 1.4), "white")
        for z in (0.8, 2.2):
            box(s, (0, 1.16, z), (1.3, 0.12, 0.05), "white")
        s.tube([(0.42, 1.12, 0.825), (0.42, 1.12, 0.95)], [0.05, 0.07], "cloth", 8)
        for k in range(5):
            turn = math.tau * k / 5
            s.tube([(0.42, 1.12, 0.94), (0.42 + 0.07 * math.cos(turn), 1.12 + 0.05 * math.sin(turn), 1.06), (0.42 + 0.13 * math.cos(turn), 1.12 + 0.05 * math.sin(turn), 1.02)],
                   [0.008, 0.022, 0.003], "leaf", 5)
    def pane(s):
        box(s, (0, 1.24, 1.5), (1.2, 0.01, 1.4), "light")
    def curtain(s):
        for side in (-1, 1):
            for i in range(5):
                x = side * (0.42 + i * 0.075)
                s.tube([(x, 1.08, 0.7), (x, 1.06, 1.5), (x, 1.08, 2.3)], [(0.045, 0.022)] * 3, "white", 6, X)
    def seated(s):
        s.tube([(0, 0.35, 0.42), (0, 0.35, 0.47)], [0.2, 0.2], "wood", 10)
        for x, y in ((-0.13, 0.22), (0.13, 0.22), (-0.13, 0.48), (0.13, 0.48)):
            box(s, (x, y, 0.21), (0.035, 0.035, 0.42), "wood")
        s.tube([(0, 0.4, 0.2), (0, 0.38, 0.47), (0, 0.35, 0.62)], [(0.25, 0.24), (0.22, 0.2), (0.15, 0.11)], "dress", 10, X)
        s.tube([(0, 0.35, 0.58), (0, 0.35, 0.75), (0, 0.35, 0.9), (0, 0.35, 1.0), (0, 0.35, 1.06)],
               [(0.15, 0.11), (0.143, 0.105), (0.17, 0.112), (0.165, 0.085), (0.06, 0.055)], "cardigan", 10, X)
        s.tube([(0, 0.35, 1.03), (0, 0.355, 1.14)], [0.042, 0.042], "skin", 8, X)
        s.tube([(0, 0.37, 1.13), (0, 0.365, 1.2), (0, 0.36, 1.29)], [(0.055, 0.07), (0.07, 0.085), (0.045, 0.05)], "skin", 10, X)
        # The hair seen from behind, parted into strands.
        s.tube([(0, 0.3, 1.13), (0, 0.32, 1.22), (0, 0.345, 1.3), (0, 0.35, 1.335)],
               [(0.098, 0.075), (0.097, 0.09), (0.07, 0.08), (0.025, 0.03)], "hair", 10, X)
        for i in range(6):
            x = -0.085 + i * 0.034
            s.tube([(x * 0.9, 0.27, 1.2), (x, 0.235, 1.08), (x * 1.12, 0.225, 0.92), (x * 1.05, 0.222, 0.72 + 0.02 * (i % 3))],
                   [(0.024, 0.02), (0.025, 0.022), (0.023, 0.018), (0.006, 0.006)], "hair", 6, X)
        arm(s, [(-0.15, 0.35, 0.98), (-0.21, 0.33, 0.8), (-0.15, 0.4, 0.66), (-0.05, 0.5, 0.6)])
    def combing(s):
        # Origin at the shoulder.
        arm(s, [(0, 0, 0), (0.15, -0.05, -0.02), (0.13, -0.17, 0.08), (0.06, -0.19, 0.16)])
        box(s, (-0.055, -0.19, 0.2), (0.12, 0.012, 0.02), "comb")
        for i in range(9):
            box(s, (-0.105 + i * 0.0125, -0.18, 0.18), (0.004, 0.006, 0.04), "comb")
    def strand(s):
        s.tube([(0, 0, 0), (0.012, -0.004, -0.07), (-0.004, 0, -0.15), (0.01, 0.002, -0.23)], [0.0024] * 4, "hair", 4)
    def child(s):
        fist(s, (0, 0, 0), (0.15, 1, 0), "pajama", 0.7)
    part("Room", room)
    part("Pane", pane)
    part("Curtain", curtain)
    part("Mother", seated)
    part("Combing", combing).location = (0.15, 0.35, 0.98)
    part("Strand", strand)
    part("Child", child).location = (0.1, -0.7, 0.75)


wanted = sys.argv[sys.argv.index("--") + 2 :]
for name, make in {"mother": mother, "memory_crib": crib, "memory_table": table, "memory_window": window}.items():
    if wanted and name not in wanted:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make()
    export(ROOT, name)
