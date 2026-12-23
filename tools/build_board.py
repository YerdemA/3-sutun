"""Builds the notice board of the floor, which carries the exam calendar. Run:
blender --background --factory-startup --python tools/build_board.py -- <repo root>
"""

import sys
from pathlib import Path

import bpy

sys.path.insert(0, str(Path(__file__).resolve().parent))
from low_poly import COLORS, Shape, build, export  # noqa: E402

ROOT = Path(sys.argv[sys.argv.index("--") + 1])
COLORS.update({
    "frame": (0.2, 0.11, 0.05, 1),
    "cork": (0.36, 0.22, 0.12, 1),
    "paper": (0.62, 0.6, 0.5, 1),
    "ink": (0.07, 0.07, 0.11, 1),
    "pin": (0.5, 0.05, 0.05, 1),
    "metal": (0.12, 0.13, 0.13, 1),
    "bulb": (0.95, 0.85, 0.6, 1),
})


def box(s, low, high, paint):
    first = len(s.verts)
    for z in (low[2], high[2]):
        for x, y in ((low[0], low[1]), (high[0], low[1]), (high[0], high[1]), (low[0], high[1])):
            s.verts.append((x, y, z))
    for face in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        s.add(tuple(first + i for i in face), paint)


bpy.ops.wm.read_factory_settings(use_empty=True)
s = Shape()
# The origin is the middle of the back, the front looks along -Y (+Z in Godot).
W, H = 0.72, 0.52
box(s, (-W, -0.02, -H), (W, 0, H), "cork")
for low, high in (((-W, H - 0.05), (W, H)), ((-W, -H), (W, -H + 0.05)), ((-W, -H), (-W + 0.05, H)), ((W - 0.05, -H), (W, H))):
    box(s, (low[0], -0.045, low[1]), (high[0], 0, high[1]), "frame")
for x, z, w, h, lines in ((0.3, 0.17, 0.13, 0.18, 6), (0.52, 0.05, 0.1, 0.15, 5), (0.34, -0.25, 0.17, 0.12, 3)):
    box(s, (x - w, -0.024, z - h), (x + w, -0.019, z + h), "paper")
    for k in range(lines):
        y = z + h * (0.68 - 1.4 * k / lines)
        box(s, (x - w * 0.78, -0.0255, y - 0.006), (x + w * (0.78 - 0.3 * (k % 2)), -0.023, y + 0.006), "ink")
    box(s, (x - 0.009, -0.034, z + h * 0.88), (x + 0.009, -0.023, z + h * 0.88 + 0.018), "pin")
# A small lamp on an arm over the board.
box(s, (-0.015, -0.2, H + 0.1), (0.015, 0, H + 0.125), "metal")
box(s, (-0.05, -0.012, H + 0.06), (0.05, 0, H + 0.165), "metal")
box(s, (-0.24, -0.25, H + 0.09), (0.24, -0.19, H + 0.135), "metal")
box(s, (-0.21, -0.24, H + 0.075), (0.21, -0.2, H + 0.092), "bulb")
build("Board", s)
export(ROOT, "floor_board")
