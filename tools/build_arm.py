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


for pose in (press, write):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pose()
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0]
    bpy.ops.object.join()
    arm = bpy.context.view_layer.objects.active
    arm.name = arm.data.name = "Arm"
    name = f"arm_{pose.__name__}"
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / "assets/source" / f"{name}.blend"))
    bpy.ops.export_scene.gltf(
        filepath=str(ROOT / "assets/models" / f"{name}.glb"), export_format="GLB", export_yup=True
    )
    print("BUILT", name, len(arm.data.polygons))
