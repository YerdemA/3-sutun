"""Shared helpers of the Blender scripts that build people and small sets."""

import math

import bpy
from mathutils import Vector

COLORS = {}


class Shape:
    def __init__(self):
        self.verts, self.faces, self.paints = [], [], []

    def tube(self, points, sizes, paint, sides=8, side=None):
        points = [Vector(p) for p in points]
        first = len(self.verts)
        for i, point in enumerate(points):
            ahead = (points[min(i + 1, len(points) - 1)] - points[max(i - 1, 0)]).normalized()
            across = Vector(side) if side else ahead.cross(Vector((0, 0, 1)))
            across = across - ahead * across.dot(ahead)
            if across.length < 0.05:
                across = Vector((1, 0, 0))
            across.normalize()
            up = across.cross(ahead)
            size = sizes[i] if isinstance(sizes[i], tuple) else (sizes[i], sizes[i])
            for k in range(sides):
                turn = math.tau * (k + 0.5) / sides
                self.verts.append(
                    point + across * math.cos(turn) * size[0] + up * math.sin(turn) * size[1]
                )
        for i in range(len(points) - 1):
            for k in range(sides):
                a, b = first + i * sides + k, first + i * sides + (k + 1) % sides
                self.add((a, b, b + sides, a + sides), paint)
        self.add(tuple(reversed(range(first, first + sides))), paint)
        self.add(tuple(range(len(self.verts) - sides, len(self.verts))), paint)

    def add(self, face, paint):
        self.faces.append(face)
        self.paints.append(paint)

    def plate(self, corners, paint, depth=0.004):
        """A flat piece on the face. `corners` run around it in the XZ plane."""
        first, n = len(self.verts), len(corners)
        self.verts += [Vector(c) for c in corners]
        self.verts += [Vector(c) + Vector((0, depth + 0.012, 0)) for c in corners]
        self.add(tuple(range(first, first + n)), paint)
        for i in range(n):
            j = (i + 1) % n
            self.add((first + i, first + n + i, first + n + j, first + j), paint)


def paint(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    shader = next(n for n in made.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    shader.inputs["Base Color"].default_value = COLORS[name]
    shader.inputs["Roughness"].default_value = 0.95
    return made


def build(name, shape, keys=None):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(shape.verts, [], shape.faces)
    names = list(dict.fromkeys(shape.paints))
    for item in names:
        mesh.materials.append(paint(item))
    for polygon, item in zip(mesh.polygons, shape.paints):
        polygon.material_index = names.index(item)
    part = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(part)
    bpy.context.view_layer.objects.active = part
    part.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    part.select_set(False)
    if keys:
        part.shape_key_add(name="Basis")
        for key, target in keys.items():
            block = part.shape_key_add(name=key)
            for i, point in enumerate(target.verts):
                block.data[i].co = point
    return part


def export(root, name):
    bpy.ops.wm.save_as_mainfile(filepath=str(root / "assets/source" / f"{name}.blend"))
    bpy.ops.export_scene.gltf(
        filepath=str(root / "assets/models" / f"{name}.glb"), export_format="GLB", export_yup=True
    )
    print("BUILT", name, sum(len(o.data.polygons) for o in bpy.data.objects))
