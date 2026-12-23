"""Builds the cafeteria of the dorm, its chair and its tray. Run:
blender --background --factory-startup --python tools/build_canteen.py -- <repo root>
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
    "plaster": (0.5, 0.49, 0.42, 1),
    "tile": (0.36, 0.45, 0.42, 1),
    "grout": (0.2, 0.25, 0.24, 1),
    "floor": (0.27, 0.26, 0.24, 1),
    "floor_dark": (0.2, 0.195, 0.185, 1),
    "ceiling": (0.42, 0.41, 0.38, 1),
    "steel": (0.42, 0.44, 0.46, 1),
    "steel_dark": (0.2, 0.21, 0.23, 1),
    "shutter": (0.33, 0.34, 0.35, 1),
    "wood": (0.36, 0.2, 0.11, 1),
    "top": (0.62, 0.58, 0.48, 1),
    "leg": (0.12, 0.13, 0.14, 1),
    "glass": (0.012, 0.018, 0.035, 1),
    "frame": (0.55, 0.55, 0.52, 1),
    "lamp": (0.7, 0.7, 0.64, 1),
    "seat": (0.42, 0.17, 0.08, 1),
    "tray": (0.27, 0.12, 0.07, 1),
    "plate": (0.78, 0.76, 0.7, 1),
    "soup": (0.5, 0.2, 0.06, 1),
    "bread": (0.6, 0.38, 0.17, 1),
    "napkin": (0.75, 0.74, 0.72, 1),
})
W, D, H = 6.0, 4.5, 3.0
DOOR = (4.0, 5.0, 2.14)
TABLES = [(x, z) for z in (-1.2, 2.1) for x in (-4.0, -0.9, 2.2)]


def box(s, low, high, paint):
    """Corners in the axes of the game: x to the right, y up, z to the viewer."""
    first = len(s.verts)
    for y in (low[1], high[1]):
        for x, z in ((low[0], high[2]), (high[0], high[2]), (high[0], low[2]), (low[0], low[2])):
            s.verts.append(Vector((x, -z, y)))
    for f in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        s.add(tuple(first + i for i in f), paint)


def disc(s, at, radii, paint, sides=10):
    """Rings on top of each other: (radius, height)."""
    x, y, z = at
    s.tube([(x, -z, y + h) for _, h in radii], [r for r, _ in radii], paint, sides, (1, 0, 0))


def part(name, draw):
    shape = Shape()
    draw(shape)
    return build(name, shape)


def shell(s):
    for i in range(12):
        for k in range(9):
            box(s, (i - W, -0.1, k - D), (i + 1 - W, 0, k + 1 - D), "floor" if (i + k) % 2 else "floor_dark")
    box(s, (-W, H, -D), (W, H + 0.1, D), "ceiling")

    def wall(low, high):
        """A strip of wall in tiles up to 1.35 m."""
        bottom, top = low[1], high[1]
        if bottom < 1.35:
            box(s, low, (high[0], min(1.35, top), high[2]), "tile")
        if top > 1.35:
            box(s, (low[0], max(1.35, bottom), low[2]), high, "plaster")

    wall((-W - 0.12, 0, -D), (-W, H, D))
    wall((W, 0, -D), (W + 0.12, H, D))
    wall((-W - 0.12, 0, -D - 0.12), (W + 0.12, H, -D))
    wall((-W - 0.12, 0, D), (DOOR[0], H, D + 0.12))
    wall((DOOR[1], 0, D), (W + 0.12, H, D + 0.12))
    wall((DOOR[0], DOOR[2], D), (DOOR[1], H, D + 0.12))


def trim(s):
    # Grout lines and the rail above the tiles.
    for y in (0.27, 0.54, 0.81, 1.08):
        box(s, (-W, y, -D), (-W + 0.004, y + 0.012, D), "grout")
        box(s, (W - 0.004, y, -D), (W, y + 0.012, D), "grout")
        box(s, (-W, y, D - 0.004), (DOOR[0], y + 0.012, D), "grout")
        box(s, (DOOR[1], y, D - 0.004), (W, y + 0.012, D), "grout")
    box(s, (-W, 1.33, -D), (-W + 0.025, 1.38, D), "wood")
    box(s, (W - 0.025, 1.33, -D), (W, 1.38, D), "wood")
    box(s, (-W, 1.33, D - 0.025), (DOOR[0] - 0.07, 1.38, D), "wood")
    box(s, (DOOR[1] + 0.07, 1.33, D - 0.025), (W, 1.38, D), "wood")
    for x in (DOOR[0] - 0.07, DOOR[1]):
        box(s, (x, 0, D - 0.03), (x + 0.07, DOOR[2] + 0.07, D + 0.12), "wood")
    box(s, (DOOR[0], DOOR[2], D - 0.03), (DOOR[1], DOOR[2] + 0.07, D + 0.12), "wood")


def windows(s):
    for z in (-2.9, 0.0, 2.9):
        box(s, (-W, 1.5, z - 0.85), (-W + 0.02, 2.6, z + 0.85), "glass")
        for a, b in ((-0.9, -0.82), (-0.03, 0.03), (0.82, 0.9)):
            box(s, (-W, 1.45, z + a), (-W + 0.05, 2.65, z + b), "frame")
        for y in (1.45, 2.57):
            box(s, (-W, y, z - 0.9), (-W + 0.05, y + 0.08, z + 0.9), "frame")
        box(s, (-W, 1.4, z - 0.95), (-W + 0.14, 1.45, z + 0.95), "plaster")


LEFT, RIGHT = -4.6, 2.6


def counter(s):
    left, right = LEFT, RIGHT
    box(s, (left, 0, -3.95), (right, 0.86, -3.25), "steel")
    box(s, (left - 0.03, 0.86, -4.0), (right + 0.03, 0.9, -3.2), "steel_dark")
    for i in range(7):
        x = left + 0.35 + i * 0.98
        box(s, (x, 0.9, -3.82), (x + 0.62, 0.905, -3.4), "leg")
        box(s, (x - 0.2, 0.1, -3.25), (x + 0.7, 0.78, -3.235), "shutter")


def rail(s):
    """For the trays, on brackets."""
    left, right = LEFT, RIGHT
    for z in (-3.12, -3.0, -2.88):
        s.tube([(left, -z, 0.8), (right, -z, 0.8)], [0.014, 0.014], "steel", 6, (0, 0, 1))
    for i in range(5):
        x = left + 0.2 + i * (right - left - 0.4) / 4
        box(s, (x - 0.015, 0.75, -3.25), (x + 0.015, 0.79, -2.86), "steel_dark")


def guard(s):
    """The shelf over the food."""
    left, right = LEFT, RIGHT
    for i in range(5):
        x = left + 0.05 + i * (right - left - 0.1) / 4
        s.tube([(x, 3.35, 0.9), (x, 3.35, 1.3), (x, 3.65, 1.42)], [0.013] * 3, "steel", 5, (1, 0, 0))
    box(s, (left + 0.05, 1.415, -3.72), (right - 0.05, 1.43, -3.3), "frame")


def hatch(s):
    """The way to the kitchen is shut."""
    left, right = LEFT, RIGHT
    box(s, (left, 0.95, -D), (right, 2.45, -D + 0.05), "shutter")
    for i in range(15):
        box(s, (left, 0.98 + i * 0.1, -D + 0.05), (right, 1.0 + i * 0.1, -D + 0.062), "steel_dark")
    box(s, (left - 0.08, 2.4, -D), (right + 0.08, 2.65, -D + 0.22), "steel_dark")
    for x in (left - 0.08, right):
        box(s, (x, 0, -D), (x + 0.08, 2.4, -D + 0.09), "steel_dark")


def rack(s):
    """For used trays."""
    for x in (3.3, 4.2):
        for z in (-4.35, -3.85):
            box(s, (x, 0, z), (x + 0.03, 1.7, z + 0.03), "steel")
    for i in range(7):
        box(s, (3.3, 0.15 + i * 0.24, -4.35), (4.23, 0.165 + i * 0.24, -3.82), "steel_dark")


def tables(s):
    for x, z in TABLES:
        box(s, (x - 1.2, 0.72, z - 0.4), (x + 1.2, 0.75, z + 0.4), "top")
        box(s, (x - 1.12, 0.67, z - 0.32), (x + 1.12, 0.72, z + 0.32), "leg")
        for side in (-1.0, 1.0):
            box(s, (x + side - 0.025, 0.03, z - 0.03), (x + side + 0.025, 0.67, z + 0.03), "leg")
            box(s, (x + side - 0.03, 0, z - 0.34), (x + side + 0.03, 0.03, z + 0.34), "leg")


def lamps(s):
    for x, z in TABLES:
        box(s, (x - 0.62, H - 0.07, z - 0.09), (x + 0.62, H, z + 0.09), "lamp")


def chair():
    def draw(s):
        box(s, (-0.2, 0.435, -0.2), (0.2, 0.465, 0.2), "seat")
        for x in (-0.18, 0.156):
            box(s, (x, 0, -0.18), (x + 0.024, 0.435, -0.156), "leg")
            box(s, (x, 0, 0.18), (x + 0.024, 0.86, 0.204), "leg")
        box(s, (-0.17, 0.62, 0.182), (0.17, 0.84, 0.2), "seat")
    part("Chair", draw)


def tray():
    def draw(s):
        box(s, (-0.21, 0, -0.15), (0.21, 0.008, 0.15), "tray")
        for low, high in (((-0.21, -0.15), (0.21, -0.14)), ((-0.21, 0.14), (0.21, 0.15)),
                          ((-0.21, -0.14), (-0.2, 0.14)), ((0.2, -0.14), (0.21, 0.14))):
            box(s, (low[0], 0.008, low[1]), (high[0], 0.02, high[1]), "tray")
        disc(s, (-0.06, 0.008, 0.015), [(0.055, 0), (0.09, 0.02), (0.095, 0.03)], "plate", 12)
        disc(s, (-0.06, 0.036, 0.015), [(0.08, 0), (0.08, 0.003)], "soup", 12)
        disc(s, (0.13, 0.008, -0.08), [(0.026, 0), (0.032, 0.085)], "frame", 8)
        box(s, (0.09, 0.008, 0.02), (0.17, 0.042, 0.075), "bread")
        box(s, (0.055, 0.008, 0.0), (0.075, 0.012, 0.12), "steel")
        disc(s, (0.065, 0.008, -0.015), [(0.014, 0), (0.018, 0.006)], "steel", 7)
        box(s, (-0.19, 0.008, -0.13), (-0.09, 0.012, -0.075), "napkin")
    part("Tray", draw)


def hall():
    for name, draw in (("Shell", shell), ("Trim", trim), ("Windows", windows),
                       ("Counter", counter), ("Rail", rail), ("Guard", guard),
                       ("Hatch", hatch), ("Rack", rack), ("Tables", tables), ("Lamps", lamps)):
        part(name, draw)


for name, make in {"canteen": hall, "canteen_chair": chair, "canteen_tray": tray}.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    make()
    export(ROOT, name)
