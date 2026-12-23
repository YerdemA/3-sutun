"""Builds Defne and the red scarf around her neck. Run:
blender --background --factory-startup --python tools/build_defne.py -- <repo root>

She faces -Y, stands on the origin and is 1.63 m tall. Shape key "Open" lifts her head
and stretches the arm with the pencil, "Smile" moves her mouth.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from low_poly import COLORS, Shape, build, export  # noqa: E402

ROOT = Path(sys.argv[sys.argv.index("--") + 1])
COLORS.update({
    "skin": (0.66, 0.47, 0.37, 1),
    "hair": (0.075, 0.042, 0.03, 1),
    "knit": (0.36, 0.43, 0.5, 1),
    "hem": (0.27, 0.33, 0.4, 1),
    "jeans": (0.1, 0.14, 0.23, 1),
    "boot": (0.13, 0.075, 0.05, 1),
    "ink": (0.03, 0.022, 0.022, 1),
    "white": (0.75, 0.72, 0.68, 1),
    "lip": (0.45, 0.2, 0.18, 1),
    "scarf": (0.62, 0.02, 0.025, 1),
    "pencil": (0.5, 0.06, 0.035, 1),
})


def mix(a, b, t):
    return Vector(a).lerp(Vector(b), t)


def girl(t, smile):
    s = Shape()
    x_axis = (1, 0, 0)
    for side in (-1, 1):
        s.tube(
            [(side * 0.078, 0.005, 0.9), (side * 0.086, -0.004, 0.68), (side * 0.083, -0.012, 0.48),
             (side * 0.082, 0.012, 0.28), (side * 0.08, 0.016, 0.13)],
            [(0.07, 0.08), (0.076, 0.084), (0.056, 0.06), (0.055, 0.062), (0.052, 0.056)],
            "jeans", side=x_axis,
        )
        s.tube([(side * 0.08, 0.016, 0.19), (side * 0.08, 0.014, 0.045)],
               [(0.058, 0.064), (0.05, 0.062)], "boot", side=x_axis)
        s.tube([(side * 0.08, 0.07, 0.036), (side * 0.082, -0.04, 0.042), (side * 0.086, -0.13, 0.034),
                (side * 0.087, -0.165, 0.026)],
               [(0.044, 0.036), (0.048, 0.042), (0.046, 0.034), (0.03, 0.024)], "boot")
    lean = 0.035 * (1 - t)
    s.tube([(0, 0, 0.79), (0, 0, 0.84)], [(0.166, 0.122), (0.168, 0.122)], "hem", 10, x_axis)
    s.tube(
        [(0, 0, 0.83), (0, 0, 0.98), (0, -lean * 0.3, 1.12), (0, -lean * 0.7, 1.25),
         (0, -lean, 1.345), (0, -lean, 1.4)],
        [(0.172, 0.124), (0.15, 0.108), (0.158, 0.113), (0.172, 0.112), (0.165, 0.088), (0.075, 0.065)],
        "knit", 10, x_axis,
    )
    # Hugging herself, then one hand under his and the other drawing.
    right = [
        mix((-0.132, -lean, 1.325), (-0.132, 0, 1.33), t),
        mix((-0.222, -0.045, 1.2), (-0.212, -0.055, 1.22), t),
        mix((-0.208, -0.115, 1.06), (-0.216, -0.13, 1.1), t),
        mix((-0.09, -0.178, 1.09), (-0.15, -0.26, 1.125), t),
        mix((0.035, -0.19, 1.13), (-0.085, -0.385, 1.16), t),
    ]
    left = [
        mix((0.132, -lean, 1.325), (0.132, 0, 1.33), t),
        mix((0.222, -0.045, 1.19), (0.212, -0.05, 1.21), t),
        mix((0.205, -0.115, 1.04), (0.21, -0.12, 1.06), t),
        mix((0.09, -0.155, 1.035), (0.165, -0.25, 1.045), t),
        mix((-0.03, -0.155, 1.04), (0.11, -0.37, 1.05), t),
    ]
    sleeve = [(0.052, 0.045), 0.056, 0.05, 0.044, 0.038]
    fingers = {
        "right": (mix((0.075, -0.186, 1.15), (-0.066, -0.44, 1.165), t),
                  mix((0.125, -0.165, 1.165), (-0.05, -0.49, 1.142), t)),
        "left": (mix((-0.075, -0.15, 1.045), (0.085, -0.425, 1.05), t),
                 mix((-0.13, -0.14, 1.05), (0.055, -0.485, 1.053), t)),
    }
    for name, arm in (("right", right), ("left", left)):
        s.tube(arm, sleeve, "knit")
        ahead = (arm[4] - arm[3]).normalized()
        s.tube([arm[4] - ahead * 0.012, arm[4] + ahead * 0.012], [0.041, 0.039], "hem")
        s.tube([arm[4], fingers[name][0], fingers[name][1]],
               [(0.024, 0.02), (0.034, 0.016), (0.02, 0.011)], "skin", 6)
        across = Vector((0, 0, 1)) if t < 0.5 else Vector((1, 0, 0))
        thumb = fingers[name][0] + across * 0
        s.tube([thumb + Vector((0, 0, 0.012)), thumb + Vector((0, 0, 0.026)) + ahead * 0.028],
               [0.011, 0.008], "skin", 5)
    neck = Vector((0, -lean, 1.37))
    s.tube([neck, neck + Vector((0, -lean * 0.6, 0.1))], [(0.047, 0.05), (0.045, 0.05)], "skin", 8, x_axis)

    turn = Matrix.Rotation(math.radians(24 * (1 - t) - 2 * t), 4, "X")
    center = Vector((0, -lean * 1.4, 1.43))

    def head(point):
        return center + turn @ Vector(point)

    first = len(s.verts)
    rings = [(-0.012, -0.034, 0.024, 0.026), (0.004, -0.022, 0.046, 0.058), (0.035, -0.01, 0.062, 0.078),
             (0.075, -0.004, 0.07, 0.086), (0.115, 0.0, 0.072, 0.088), (0.155, 0.006, 0.066, 0.082),
             (0.185, 0.01, 0.042, 0.054)]
    s.tube([(0, y, z) for z, y, _, _ in rings], [(w, d) for _, _, w, d in rings], "skin", 10, x_axis)
    # The hair leaves the face free: its front is pushed back behind the cheeks.
    hair = [(-0.21, 0.045, 0.088, 0.034), (-0.12, 0.05, 0.1, 0.045), (-0.03, 0.045, 0.094, 0.052),
            (0.05, 0.036, 0.09, 0.066), (0.115, 0.026, 0.088, 0.08), (0.155, 0.012, 0.082, 0.096),
            (0.19, 0.008, 0.062, 0.076), (0.207, 0.01, 0.03, 0.04)]
    s.tube([(0, y, z) for z, y, _, _ in hair], [(w, d) for _, _, w, d in hair], "hair", 10, x_axis)
    for side in (-1, 1):
        s.tube([(side * 0.03, -0.083, 0.168), (side * 0.066, -0.066, 0.125), (side * 0.08, -0.045, 0.06),
                (side * 0.083, -0.036, -0.03), (side * 0.076, -0.05, -0.13), (side * 0.07, -0.052, -0.17)],
               [(0.014, 0.018), (0.013, 0.024), (0.014, 0.028), (0.016, 0.028), (0.014, 0.022), (0.004, 0.008)],
               "hair", 6, (0, 1, 0))
    front = -0.0935
    for side in (-1, 1):
        x = side * 0.031
        lid = 0.011 * (0.55 + 0.45 * t) * (1 - 0.35 * smile)
        s.plate([(x - 0.015, front + 0.004, 0.079), (x + 0.015, front + 0.004, 0.079),
                 (x + 0.011, front + 0.002, 0.079 + lid), (x - 0.011, front + 0.002, 0.079 + lid)], "white")
        s.plate([(x - 0.0075, front, 0.0785), (x + 0.0075, front, 0.0785),
                 (x + 0.0075, front - 0.001, 0.079 + lid), (x - 0.0075, front - 0.001, 0.079 + lid)], "ink")
        inner, outer = 0.104 + 0.004 * (1 - t), 0.101 - 0.002 * (1 - t)
        s.plate([(x - side * 0.016, front, inner), (x + side * 0.018, front + 0.008, outer),
                 (x + side * 0.018, front + 0.008, outer + 0.004), (x - side * 0.016, front, inner + 0.006)], "hair")
    s.tube([(0, front + 0.006, 0.076), (0, front - 0.006, 0.055), (0, front + 0.006, 0.049)],
           [(0.006, 0.008), (0.0105, 0.012), (0.008, 0.006)], "skin", 6, x_axis)
    wide, lift = 0.018 + 0.008 * smile, 0.0085 * smile - 0.002 * (1 - t)
    mouth = front + 0.0055
    for a, b in ((-1, 0), (0, 1)):
        s.plate([(a * wide, mouth + abs(a) * 0.007, 0.026 + abs(a) * lift),
                 (b * wide, mouth + abs(b) * 0.007, 0.026 + abs(b) * lift),
                 (b * wide, mouth + abs(b) * 0.007, 0.031 + abs(b) * lift),
                 (a * wide, mouth + abs(a) * 0.007, 0.031 + abs(a) * lift)], "lip")
    for i in range(first, len(s.verts)):
        s.verts[i] = head(s.verts[i])
    return s


def scarf():
    s = Shape()
    for z, wide, deep, tilt, thick in ((1.362, 0.112, 0.102, 0.01, 0.03), (1.392, 0.094, 0.09, -0.01, 0.026)):
        loop = []
        for k in range(13):
            turn = math.tau * k / 12
            loop.append((math.sin(turn) * wide, -0.004 - math.cos(turn) * deep, z + math.cos(turn) * -tilt))
        s.tube(loop, [(0.024, thick)] * 13, "scarf", 6)
    s.tube([(0.05, -0.1, 1.385), (0.062, -0.145, 1.325), (0.07, -0.152, 1.22), (0.074, -0.146, 1.1), (0.076, -0.144, 1.02)],
           [(0.03, 0.02), (0.044, 0.013), (0.05, 0.01), (0.052, 0.009), (0.054, 0.008)], "scarf", 6, (1, 0, 0))
    s.tube([(-0.04, 0.095, 1.385), (-0.05, 0.138, 1.315), (-0.055, 0.146, 1.2), (-0.058, 0.142, 1.12)],
           [(0.03, 0.018), (0.044, 0.013), (0.05, 0.01), (0.052, 0.008)], "scarf", 6, (1, 0, 0))
    for i in range(6):
        x = 0.031 + i * 0.018
        s.tube([(x, -0.144, 1.022), (x + 0.002, -0.143, 0.985)], [0.004, 0.0025], "scarf", 4)
    return s


def pencil():
    s = Shape()
    tip, back = Vector((-0.045, -0.535, 1.115)), Vector((0.02, 0.09, 0.075)).normalized()
    s.tube([tip, tip + back * 0.012], [0.0008, 0.0042], "ink", 6)
    s.tube([tip + back * 0.012, tip + back * 0.15], [0.0042, 0.0042], "pencil", 6)
    return s


bpy.ops.wm.read_factory_settings(use_empty=True)
base = girl(0, 0)
smiling = girl(1, 1)
opened = girl(1, 0)
# "Smile" is added on top of "Open", so it only holds the difference.
for i, point in enumerate(smiling.verts):
    smiling.verts[i] = base.verts[i] + point - opened.verts[i]
build("Defne", base, {"Open": opened, "Smile": smiling})
build("Scarf", scarf())
build("Pencil", pencil())
export(ROOT, "defne")
