"""Builds the first-person right arm. Run:
blender --background --factory-startup --python tools/build_arm.py -- <repo root>

Each pose has its origin at the point that touches things: the fingertip or the pencil tip.
"""

import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ROOT = Path(sys.argv[sys.argv.index("--") + 1])
COLORS = {
    "skin": (0.62, 0.42, 0.31, 1),
    "nail": (0.74, 0.55, 0.46, 1),
    "sleeve": (0.13, 0.17, 0.2, 1),
    "cuff": (0.09, 0.12, 0.145, 1),
    "pencil": (0.5, 0.06, 0.035, 1),
    "wood": (0.7, 0.5, 0.3, 1),
    "lead": (0.05, 0.05, 0.06, 1),
    "scarf": (0.62, 0.02, 0.025, 1),
    "heart": (0.05, 0.06, 0.2, 1),
    "pouch": (0.3, 0.07, 0.1, 1),
    "cord": (0.7, 0.55, 0.25, 1),
    "strand": (0.05, 0.03, 0.02, 1),
    "leather": (0.2, 0.09, 0.045, 1),
    "lining": (0.3, 0.17, 0.09, 1),
    "paper": (0.72, 0.68, 0.56, 1),
}


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    shader = next(n for n in made.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = COLORS[name]
    shader.inputs["Roughness"].default_value = 0.95
    return made


def tube(points, sizes, paint, sides=6):
    """A closed tube through `points`. A size is a radius or (half width, half height)."""
    points = [Vector(p) for p in points]
    verts, faces = [], []
    for i, point in enumerate(points):
        ahead = points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]
        ahead.normalize()
        across = ahead.cross(Vector((0, 0, 1)))
        if across.length < 0.05:
            across = Vector((1, 0, 0))
        across.normalize()
        up = across.cross(ahead)
        size = sizes[i] if isinstance(sizes[i], tuple) else (sizes[i], sizes[i])
        for k in range(sides):
            turn = math.tau * (k + 0.5) / sides
            verts.append(point + across * math.cos(turn) * size[0] + up * math.sin(turn) * size[1])
    for i in range(len(points) - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            faces.append((a, b, b + sides, a + sides))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple(range(len(verts) - sides, len(verts))))
    mesh = bpy.data.meshes.new(paint)
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material(paint))
    part = bpy.data.objects.new(paint, mesh)
    bpy.context.collection.objects.link(part)
    bpy.context.view_layer.objects.active = part
    part.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    part.select_set(False)
    return part


def sleeve(wrist, elbow):
    wrist, elbow = Vector(wrist), Vector(elbow)
    along = (elbow - wrist).normalized()
    tube([wrist, wrist + along * 0.03], [(0.036, 0.033), (0.038, 0.035)], "cuff", 8)
    start = wrist + along * 0.026
    mid = start.lerp(elbow, 0.45)
    tube([start, start + along * 0.02, mid, elbow], [0.036, 0.043, 0.048, 0.058], "sleeve", 8)


def press():
    tube(
        [(0, 0, 0), (0, -0.006, 0.001), (0, -0.028, 0.004), (0, -0.054, 0.008), (0, -0.09, 0.005)],
        [0.004, 0.0075, 0.0082, 0.009, 0.01],
        "skin",
    )
    tube([(0, -0.004, 0.0075), (0, -0.016, 0.0105)], [(0.0045, 0.0015), (0.005, 0.0015)], "nail", 4)
    for x, back in ((0.021, 0.0), (0.041, 0.004), (0.058, 0.01)):
        tube(
            [
                (x, -0.092 - back, 0.004),
                (x, -0.058 - back, 0.001),
                (x, -0.056 - back, -0.024),
                (x, -0.08 - back, -0.032),
            ],
            [0.0105, 0.0098, 0.009, 0.0075],
            "skin",
        )
    tube(
        [(0.028, -0.08, 0.002), (0.03, -0.12, 0.002), (0.031, -0.165, 0), (0.032, -0.2, -0.002)],
        [(0.038, 0.013), (0.04, 0.017), (0.03, 0.018), (0.027, 0.02)],
        "skin",
        8,
    )
    tube(
        [(0.008, -0.15, -0.006), (-0.018, -0.12, -0.016), (-0.017, -0.09, -0.024), (0.004, -0.07, -0.028)],
        [0.015, 0.012, 0.0098, 0.007],
        "skin",
    )
    sleeve((0.032, -0.185, -0.001), (0.08, -1.3, -0.1))


def write():
    back = Vector((0.03, -0.055, 0.1)).normalized()
    tube([(0, 0, 0), back * 0.006], [0.0006, 0.0015], "lead")
    tube([back * 0.006, back * 0.02], [0.0015, 0.0042], "wood")
    tube([back * 0.02, back * 0.165], [0.0042, 0.0042], "pencil")
    grip = back * 0.034
    tube(
        [grip + Vector((0.002, 0.004, 0.004)), (0.013, -0.026, 0.05), (0.022, -0.052, 0.064), (0.034, -0.088, 0.05)],
        [0.0065, 0.008, 0.009, 0.0105],
        "skin",
    )
    tube(
        [grip + Vector((-0.006, -0.002, 0)), (-0.004, -0.045, 0.036), (0.012, -0.09, 0.03), (0.034, -0.13, 0.028)],
        [0.0068, 0.009, 0.0115, 0.015],
        "skin",
    )
    tube(
        [(0.014, -0.02, 0.022), (0.034, -0.036, 0.036), (0.05, -0.062, 0.05), (0.054, -0.094, 0.044)],
        [0.0068, 0.008, 0.009, 0.0105],
        "skin",
    )
    for x, low in ((0.066, 0.0), (0.08, 0.006)):
        tube(
            [(x - 0.022, -0.052, 0.009), (x - 0.006, -0.04, 0.019 - low), (x, -0.066, 0.039 - low), (x + 0.004, -0.1, 0.036 - low)],
            [0.0075, 0.0088, 0.0095, 0.0105],
            "skin",
        )
    tube(
        [(0.057, -0.086, 0.042), (0.061, -0.125, 0.036), (0.066, -0.17, 0.03), (0.07, -0.2, 0.03)],
        [(0.034, 0.013), (0.036, 0.018), (0.029, 0.019), (0.026, 0.02)],
        "skin",
        8,
    )
    sleeve((0.068, -0.186, 0.032), (0.12, -0.62, 0.06))


def palm():
    """The flat hand Defne draws on. The origin is the middle of its back."""
    tube(
        [(0, 0.045, -0.013), (0, 0.01, -0.014), (0.002, -0.05, -0.016), (0.004, -0.088, -0.02)],
        [(0.039, 0.011), (0.043, 0.0135), (0.034, 0.0165), (0.027, 0.02)],
        "skin",
        8,
    )
    for x, length, spread in ((-0.03, 0.07, -0.05), (-0.01, 0.082, -0.01), (0.011, 0.076, 0.03), (0.03, 0.058, 0.08)):
        reach = [Vector((x, 0.036, -0.013))]
        reach += [reach[0] + Vector((spread * d, d, -0.16 * d)) for d in (length * 0.45, length * 0.8, length)]
        tube(reach, [(0.0102, 0.0095), (0.0095, 0.0088), (0.0085, 0.0078), (0.005, 0.0045)], "skin")
        nail = reach[2] + Vector((0, 0.002, 0.0072))
        tube([nail, nail + Vector((0, 0.013, -0.0025))], [(0.0055, 0.0012), (0.005, 0.0012)], "nail", 4)
    tube(
        [(-0.026, -0.05, -0.018), (-0.05, -0.02, -0.02), (-0.063, 0.012, -0.022), (-0.066, 0.034, -0.024)],
        [0.0155, 0.0125, 0.0105, 0.006],
        "skin",
    )
    sleeve((0.005, -0.082, -0.02), (0.1, -0.72, -0.12))


def heart():
    """One pencil line over the back of the hand. U runs along the line."""
    verts, faces, along = [], [], []
    steps = 40
    for i in range(steps + 1):
        # The line overshoots a little, as drawn by hand.
        turn = math.tau * (0.02 + 1.02 * i / steps)
        x = 16 * math.sin(turn) ** 3
        y = 13 * math.cos(turn) - 5 * math.cos(2 * turn) - 2 * math.cos(3 * turn) - math.cos(4 * turn)
        shake = 0.35 * math.sin(i * 1.9)
        point = Vector(((x + shake) * 0.00118, (y + shake + 2) * 0.00142 - 0.002, 0))
        for width in (-0.0016, 0.0016):
            spot = point * (1 + width / max(point.length, 0.004))
            across = min(abs(spot.x) / 0.043, 1)
            spot.z = -0.0135 + 0.0138 * math.sqrt(1 - 0.55 * across**2) + 0.0006
            verts.append(spot)
            along.append(i / steps)
        if i:
            faces.append((i * 2 - 2, i * 2, i * 2 + 1, i * 2 - 1))
    mesh = bpy.data.meshes.new("heart")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material("heart"))
    layer = mesh.uv_layers.new(name="Along")
    for loop in mesh.loops:
        layer.data[loop.index].uv = (along[loop.vertex_index], 0.5)
    part = bpy.data.objects.new("Heart", mesh)
    bpy.context.collection.objects.link(part)


def offer():
    """Both hands with the scarf between them. The origin is the middle of the scarf."""
    for side in (-1, 1):
        for k in range(4):
            y = -0.012 - k * 0.0195
            tube(
                [(side * 0.225, y, -0.022), (side * 0.19, y + 0.002, -0.032), (side * 0.168, y + 0.003, -0.006),
                 (side * 0.18, y, 0.022), (side * 0.205, y - 0.004, 0.022)],
                [0.0098, 0.0098, 0.0098, 0.0092, 0.008],
                "skin",
            )
        tube(
            [(side * 0.215, -0.005, -0.012), (side * 0.217, -0.05, -0.016), (side * 0.226, -0.105, -0.026), (side * 0.232, -0.14, -0.034)],
            [(0.018, 0.024), (0.02, 0.034), (0.02, 0.029), (0.02, 0.026)],
            "skin",
            8,
        )
        tube(
            [(side * 0.206, -0.06, 0.012), (side * 0.19, -0.03, 0.03), (side * 0.18, -0.006, 0.033)],
            [0.014, 0.0115, 0.008],
            "skin",
        )
        sleeve((side * 0.231, -0.13, -0.032), (side * 0.3, -0.75, -0.22))
        tube(
            [(side * 0.185, -0.03, 0.004), (side * 0.2, -0.03, -0.06), (side * 0.196, -0.032, -0.18), (side * 0.2, -0.03, -0.3)],
            [(0.036, 0.012), (0.044, 0.011), (0.047, 0.009), (0.05, 0.008)],
            "scarf",
        )
    band = [(x, -0.03 + 0.02 * (1 - (x / 0.2) ** 2), 0.006 - 0.075 * (1 - (x / 0.2) ** 2)) for x in (-0.2, -0.14, -0.07, 0, 0.07, 0.14, 0.2)]
    tube(band, [(0.03, 0.013), (0.04, 0.012), (0.047, 0.01), (0.048, 0.01), (0.047, 0.01), (0.04, 0.012), (0.03, 0.013)], "scarf")


def page():
    """The left hand holding a sheet by its lower edge. The origin is the grip."""
    tube(
        [(-0.03, -0.022, -0.075), (-0.016, -0.024, -0.036), (0.0, -0.0145, -0.004), (0.013, -0.0095, 0.024)],
        [0.0165, 0.0135, 0.0115, 0.0075],
        "skin",
    )
    tube([(0.003, -0.0265, 0.003), (0.0105, -0.0195, 0.018)], [(0.0062, 0.0014), (0.0055, 0.0014)], "nail", 4)
    for x, top in ((0.026, 0.03), (0.008, 0.042), (-0.011, 0.04), (-0.029, 0.026)):
        tube(
            [(x * 0.8 - 0.012, 0.012, -0.075), (x - 0.004, 0.026, -0.036), (x, 0.021, 0.004), (x + 0.003, 0.0105, top)],
            [0.0115, 0.0105, 0.0095, 0.0068],
            "skin",
        )
    tube(
        [(-0.01, 0.008, -0.058), (-0.017, 0.0, -0.1), (-0.028, -0.014, -0.145), (-0.036, -0.026, -0.175)],
        [(0.036, 0.0155), (0.037, 0.02), (0.029, 0.021), (0.026, 0.021)],
        "skin",
        8,
    )
    sleeve((-0.032, -0.02, -0.16), (-0.17, -0.3, -0.7))


def hair():
    """The right hand has taken the hair out of the pouch.
    The origin is where the fingers of the right hand hold the hair."""
    tube([(0.002, 0.0, 0.002), (0.02, 0.012, 0.014), (0.045, 0.012, 0.012), (0.075, -0.004, 0.0)],
         [0.0062, 0.0082, 0.0092, 0.011], "skin")
    tube([(0.001, -0.004, -0.004), (0.018, -0.02, -0.004), (0.044, -0.034, -0.008), (0.078, -0.035, -0.016)],
         [0.0068, 0.0098, 0.012, 0.015], "skin")
    for i, (y, z) in enumerate(((0.028, 0.008), (0.04, -0.004), (0.046, -0.018))):
        tube([(0.026 + i * 0.006, y * 0.7, z - 0.018), (0.024 + i * 0.006, y, z), (0.05, y, z + 0.006), (0.082, y * 0.5, z)],
             [0.0072, 0.0088, 0.0095, 0.0108], "skin")
    tube([(0.068, 0.004, -0.004), (0.1, -0.004, -0.012), (0.14, -0.018, -0.026), (0.165, -0.026, -0.036)],
         [(0.016, 0.034), (0.02, 0.036), (0.021, 0.029), (0.02, 0.026)], "skin", 8)
    sleeve((0.155, -0.023, -0.032), (0.58, -0.8, -0.46))


def open_hand():
    """The left hand below, palm up."""
    x, y, z = -0.05, 0.0, -0.17
    tube([(x + 0.03, y + 0.02, z), (x, y - 0.005, z - 0.004), (x - 0.045, y - 0.03, z - 0.01), (x - 0.08, y - 0.05, z - 0.018)],
         [(0.038, 0.011), (0.043, 0.0135), (0.034, 0.0165), (0.027, 0.02)], "skin", 8)
    for k, side in enumerate((-0.028, -0.009, 0.01, 0.028)):
        base = Vector((x + 0.026 - side * 0.5, y + 0.018 + side, z))
        tube([base, base + Vector((0.03, 0.018, 0.004)), base + Vector((0.05, 0.03, 0.018)), base + Vector((0.058, 0.034, 0.034))],
             [0.0102, 0.0095, 0.0085, 0.006], "skin")
    tube([(x - 0.03, y - 0.05, z), (x + 0.005, y - 0.058, z + 0.014), (x + 0.032, y - 0.048, z + 0.024)], [0.015, 0.0115, 0.0075], "skin")
    sleeve((x - 0.072, y - 0.046, z - 0.017), (-0.6, -0.72, -0.64))


def bag(x, y, z):
    """The open pouch, standing on (x, y, z)."""
    tube([(x, y, z + 0.012), (x, y, z + 0.03), (x, y, z + 0.055), (x, y, z + 0.066), (x, y, z + 0.08)],
         [0.026, 0.034, 0.026, 0.017, 0.024], "pouch", 9)
    tube([(x, y, z + 0.063), (x, y, z + 0.069)], [0.0195, 0.0195], "cord", 9)
    tube([(x, y, z + 0.079), (x, y, z + 0.0815)], [0.019, 0.019], "lead", 9)


def pouch():
    """The left hand with the open pouch on it. A part of its own."""
    open_hand()
    bag(-0.046, 0.0, -0.17)


def wallet():
    """The left hand with the open wallet. The pouch is not in it any more."""
    open_hand()
    x, y, z = -0.045, 0.004, -0.15
    for side, lean in ((-1, 0.18), (1, 0.18)):
        inner, outer = Vector((x, y, z)), Vector((x + side * 0.088, y, z + 0.088 * lean))
        tube([inner, outer], [(0.052, 0.0035)] * 2, "leather", 4)
        lift = Vector((0, 0, 0.0046))
        tube([inner.lerp(outer, 0.12) + lift, inner.lerp(outer, 0.93) + lift], [(0.045, 0.0016)] * 2, "lining", 4)
        for k in range(2):
            at = inner.lerp(outer, 0.5) + Vector((0, -0.012 - 0.014 * k, 0.0065 + 0.001 * (1 - k)))
            tube([at - (outer - inner) * 0.36, at + (outer - inner) * 0.36], [(0.016, 0.0007)] * 2, ("paper", "cord")[k], 4)


def fingers():
    """The right hand turns the empty pouch upside down. The origin is the grip."""
    hair()
    bag(0.0, 0.0, -0.085)


def strand():
    """The hair of the mother. It hangs from the fingers and lies flat later."""
    points = [(0.0035 * math.sin(i * 1.3), 0.002 * math.cos(i * 0.9), 0.006 - i * 0.0125) for i in range(12)]
    part = tube(points, [0.0009] + [0.0015] * 10 + [0.0007], "strand", 4)
    part.name = "Strand"


def extra(build_part, name):
    """Builds a part that can move on its own."""
    before = set(bpy.data.objects)
    build_part()
    bpy.ops.object.select_all(action="DESELECT")
    for part in set(bpy.data.objects) - before:
        part.select_set(True)
        bpy.context.view_layer.objects.active = part
    bpy.ops.object.join()
    bpy.context.view_layer.objects.active.name = name


# With a name after the folder, only that pose is written.
wanted = sys.argv[sys.argv.index("--") + 2 :]
for pose in (press, write, palm, offer, page, hair, wallet):
    if wanted and pose.__name__ not in wanted:
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pose()
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    arm = bpy.context.view_layer.objects.active
    arm.name = arm.data.name = "Arm"
    if pose is palm:
        heart()
    if pose is hair:
        extra(pouch, "Left")
        strand()
    if pose is wallet:
        extra(fingers, "Right")
    name = f"arm_{pose.__name__}"
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "assets/source" / f"{name}.blend"))
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / "assets/models" / f"{name}.glb"), export_format="GLB", export_yup=True
    )
    print("BUILT", name, len(arm.data.polygons))
