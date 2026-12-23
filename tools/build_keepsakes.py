"""Builds the things that were left beside a door on each floor. Run:
blender --background --factory-startup --python tools/build_keepsakes.py -- <repo root> [name ...]

The wall is at z = 0, the corridor lies in front of it.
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
    "wood": (0.33, 0.17, 0.08, 1), "wood_light": (0.55, 0.34, 0.17, 1), "dark": (0.05, 0.05, 0.055, 1),
    "plastic": (0.3, 0.06, 0.045, 1), "metal": (0.4, 0.41, 0.42, 1), "dial": (0.75, 0.68, 0.45, 1),
    "glass": (0.62, 0.68, 0.68, 1), "tea": (0.42, 0.09, 0.02, 1), "white": (0.74, 0.72, 0.66, 1),
    "red": (0.5, 0.05, 0.04, 1), "towel": (0.32, 0.45, 0.5, 1), "blue": (0.06, 0.15, 0.36, 1),
    "green": (0.07, 0.24, 0.15, 1), "tile": (0.78, 0.72, 0.58, 1), "leather": (0.24, 0.12, 0.06, 1),
    "rust": (0.24, 0.12, 0.08, 1), "feather": (0.42, 0.43, 0.46, 1), "straw": (0.4, 0.3, 0.16, 1), "wet": (0.17, 0.165, 0.13, 1),
})
X = (1, 0, 0)


def box(s, low, high, paint):
    """Corners in the axes of the game: x to the right, y up, z to the viewer."""
    first = len(s.verts)
    for y in (low[1], high[1]):
        for x, z in ((low[0], high[2]), (high[0], high[2]), (high[0], low[2]), (low[0], low[2])):
            s.verts.append(Vector((x, -z, y)))
    for f in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        s.add(tuple(first + i for i in f), paint)


def tube(s, points, sizes, paint, sides=7, side=None):
    s.tube([(x, -z, y) for x, y, z in points], sizes, paint, sides, side)


def disc(s, at, rings, paint, sides=10):
    x, y, z = at
    s.tube([(x, -z, y + h) for _, h in rings], [r for r, _ in rings], paint, sides, X)


def stool(s, x, z, height=0.42):
    box(s, (x - 0.17, height - 0.03, z - 0.17), (x + 0.17, height, z + 0.17), "wood_light")
    for i in (-1, 1):
        for k in (-1, 1):
            box(s, (x + i * 0.14 - 0.015, 0, z + k * 0.14 - 0.015),
                (x + i * 0.14 + 0.015, height - 0.03, z + k * 0.14 + 0.015), "wood")


def radio(s):
    stool(s, 0, 0.24)
    box(s, (-0.16, 0.42, 0.17), (0.16, 0.6, 0.28), "plastic")
    box(s, (-0.145, 0.435, 0.28), (0.02, 0.585, 0.284), "dark")
    for i in range(6):
        box(s, (-0.135, 0.45 + i * 0.022, 0.284), (0.01, 0.458 + i * 0.022, 0.287), "metal")
    box(s, (0.035, 0.53, 0.28), (0.145, 0.575, 0.284), "dial")
    for x in (0.06, 0.12):
        tube(s, [(x, 0.48, 0.28), (x, 0.48, 0.3)], [0.018, 0.018], "metal", 8, X)
    tube(s, [(-0.13, 0.6, 0.2), (-0.02, 0.9, 0.17)], [0.004, 0.003], "metal", 5)


def tea(s):
    disc(s, (0, 0, 0.3), [(0.17, 0), (0.18, 0.012)], "metal", 14)
    for x, z in ((-0.06, 0.27), (0.075, 0.34)):
        disc(s, (x, 0.012, z), [(0.035, 0), (0.052, 0.012)], "white", 10)
        disc(s, (x, 0.024, z), [(0.02, 0), (0.024, 0.02), (0.017, 0.04), (0.026, 0.075)], "glass", 9)
        disc(s, (x, 0.0985, z), [(0.0225, 0), (0.0225, 0.001)], "tea", 9)
    tube(s, [(-0.1, 0.03, 0.31), (-0.03, 0.03, 0.33)], [0.004, 0.007], "metal", 5)
    for i, (x, z) in enumerate(((0.0, 0.4), (0.03, 0.41), (0.015, 0.425))):
        box(s, (x, 0.012, z), (x + 0.018, 0.028, z + 0.016), "white")


def saz(s):
    lean = [(0, 0.03, 0.27), (0, 0.12, 0.248), (0, 0.24, 0.219), (0, 0.36, 0.19), (0, 0.42, 0.176)]
    s_sizes = [(0.05, 0.04), (0.13, 0.085), (0.14, 0.09), (0.07, 0.05), (0.025, 0.02)]
    tube(s, lean, s_sizes, "wood", 9, X)
    tube(s, [(0, 0.4, 0.2), (0, 1.08, 0.04)], [(0.02, 0.011)] * 2, "wood_light", 6, X)
    tube(s, [(0, 1.06, 0.045), (0, 1.2, 0.012)], [(0.024, 0.012), (0.018, 0.008)], "wood", 6, X)
    for i in range(3):
        x = -0.009 + i * 0.009
        tube(s, [(x, 0.1, 0.345), (x, 1.08, 0.056)], [0.0014, 0.0014], "metal", 4)
    box(s, (-0.03, 0.1, 0.325), (0.03, 0.115, 0.342), "dark")
    for i in range(3):
        tube(s, [(-0.04, 1.1 + i * 0.03, 0.036 - i * 0.007), (0.04, 1.1 + i * 0.03, 0.036 - i * 0.007)],
             [0.005, 0.005], "dark", 5)


def slippers(s):
    for x, turn in ((-0.08, 0.1), (0.07, -0.16)):
        z = 0.2 + turn * 0.1
        for part, (w, a, b) in enumerate(((0.042, -0.13, 0.0), (0.05, 0.0, 0.13))):
            box(s, (x - w + turn * 0.1 * part, 0, z + a), (x + w + turn * 0.1 * part, 0.022, z + b), "blue")
        tube(s, [(x - 0.05, 0.02, z + 0.055), (x - 0.02, 0.065, z + 0.05), (x + 0.03, 0.065, z + 0.05), (x + 0.058, 0.02, z + 0.055)],
             [(0.036, 0.007)] * 4, "white", 6, (0, 1, 0))
    # A towel on a hook.
    box(s, (0.28, 1.5, 0), (0.34, 1.56, 0.02), "metal")
    tube(s, [(0.31, 1.53, 0.0), (0.31, 1.52, 0.06), (0.31, 1.56, 0.075)], [0.007] * 3, "metal", 5, X)
    tube(s, [(0.31, 1.545, 0.055), (0.31, 1.3, 0.055), (0.32, 0.95, 0.05), (0.315, 0.82, 0.05)],
         [(0.03, 0.028), (0.1, 0.034), (0.125, 0.03), (0.12, 0.024)], "towel", 9, X)
    disc(s, (0.02, 0, 0.5), [(0.1, 0), (0.09, 0.002)], "wet", 11)
    disc(s, (0.3, 0, 0.16), [(0.13, 0), (0.12, 0.002)], "wet", 12)


def ball(s):
    rings = [(max(0.012, 0.11 * math.sin(math.pi * i / 8)), 0.11 - 0.11 * math.cos(math.pi * i / 8)) for i in range(9)]
    first = len(s.faces)
    disc(s, (0, -0.11, 0), rings, "white", 12)
    for i in range(first, len(s.faces)):
        k = i - first
        if (k // 12 + (k % 12) // 2 * 2) % 4 == 1 and k < 96:
            s.paints[i] = "dark"


def okey(s):
    box(s, (-0.36, 0.4, 0.06), (0.36, 0.43, 0.66), "green")
    for x in (-0.33, 0.3):
        for z in (0.09, 0.6):
            box(s, (x, 0, z), (x + 0.03, 0.4, z + 0.03), "wood")
    for z, back in ((0.12, -1), (0.6, 1)):
        box(s, (-0.26, 0.43, z - 0.02), (0.26, 0.445, z + 0.02), "wood_light")
        box(s, (-0.26, 0.445, z + back * 0.02 - 0.006), (0.26, 0.49, z + back * 0.02 + 0.006), "wood_light")
    for i in range(11):
        if i in (4, 8):
            continue
        box(s, (-0.23 + i * 0.042, 0.445, 0.115), (-0.195 + i * 0.042, 0.492, 0.126), "tile")
    for i in range(9):
        x, z = -0.2 + (i * 0.083) % 0.4, 0.25 + (i * 0.137) % 0.22
        box(s, (x, 0.43, z), (x + 0.034, 0.44, z + 0.046), "tile")
        box(s, (x + 0.011, 0.44, z + 0.012), (x + 0.023, 0.441, z + 0.03), "red" if i % 2 else "dark")
    for i in range(3):
        box(s, (0.2, 0.43 + i * 0.011, 0.34), (0.235, 0.44 + i * 0.011, 0.386), "tile")


def bed(s):
    """The end and the springs of an iron bed, on edge against the wall."""
    for x in (-0.75, 0.75):
        tube(s, [(x, 0, 0.13), (x, 0.9, 0.05)], [0.018, 0.018], "rust", 6)
    for t in (0.06, 0.95):
        tube(s, [(-0.75, 0.9 * t, 0.13 - 0.08 * t), (0.75, 0.9 * t, 0.13 - 0.08 * t)], [0.016, 0.016], "rust", 6)
    for i in range(13):
        x = -0.66 + i * 0.11
        tube(s, [(x, 0.055, 0.125), (x, 0.855, 0.053)], [0.005, 0.005], "metal", 4)
    for t in (0.25, 0.5, 0.75):
        tube(s, [(-0.75, 0.9 * t, 0.13 - 0.08 * t), (0.75, 0.9 * t, 0.13 - 0.08 * t)], [0.005, 0.005], "metal", 4)


def suitcase(s):
    box(s, (-0.33, 0, 0.07), (0.33, 0.44, 0.27), "leather")
    box(s, (-0.332, 0.0, 0.162), (0.332, 0.442, 0.17), "dark")
    for x in (-0.24, 0.19):
        box(s, (x, 0, 0.066), (x + 0.05, 0.444, 0.274), "straw")
        box(s, (x + 0.005, 0.39, 0.274), (x + 0.045, 0.43, 0.282), "metal")
    tube(s, [(-0.08, 0.44, 0.17), (-0.07, 0.48, 0.17), (0.07, 0.48, 0.17), (0.08, 0.44, 0.17)],
         [0.011] * 4, "dark", 6, (0, 1, 0))
    box(s, (0.1, 0.2, 0.27), (0.17, 0.3, 0.273), "tile")


def feathers(s):
    for i in range(19):
        turn = i * 2.4
        x, z = 0.33 * math.sin(i * 1.7) * (0.4 + i * 0.04), 0.3 + 0.2 * math.cos(i * 2.3)
        dx, dz = math.sin(turn) * 0.1, math.cos(turn) * 0.1
        tube(s, [(x - dx, 0.002, z - dz), (x, 0.008, z), (x + dx, 0.004, z + dz)],
             [(0.002, 0.002), (0.026, 0.002), (0.004, 0.002)], "feather" if i % 3 else "white", 5)


wanted = sys.argv[sys.argv.index("--") + 2 :]
for name, draw in {
    "keep_radio": radio, "keep_tea": tea, "keep_saz": saz, "keep_slippers": slippers, "keep_ball": ball,
    "keep_okey": okey, "keep_bed": bed, "keep_suitcase": suitcase, "keep_feathers": feathers,
}.items():
    if wanted and name not in wanted:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    shape = Shape()
    draw(shape)
    build("Thing", shape)
    export(ROOT, name)
