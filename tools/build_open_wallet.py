"""Run in background Blender with -- <repo root>. Reuse the original palm and fingers."""
import math
import runpy
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

root = Path(sys.argv[sys.argv.index("--") + 1])
# Select no old pose. This generator writes a separate asset.
sys.argv = [sys.argv[0], "--", str(root), "open_wallet"]
arm = runpy.run_path(str(root / "tools/build_arm.py"))
bpy.ops.wm.read_factory_settings(use_empty=True)
arm["COLORS"].update({
    "welt": (.083, .027, .014, 1), "thread": (.56, .34, .16, 1),
    "slip": (.74, .67, .51, 1), "card": (.13, .23, .26, 1),
    "film": (.74, .88, .95, .17), "fibre": (.017, .009, .006, 1),
    "glint": (.95, .91, .8, 1),
})
material = arm["material"]
glass = material("film")
shader = next(n for n in glass.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
shader.inputs["Alpha"].default_value = .16
shader.inputs["Roughness"].default_value = .28
arm["extra"](arm["open_hand"], "Arm")
arm["extra"](arm["hair"], "Right")
bpy.data.objects["Right"].data.transform(Matrix.Translation((.053, -.029, -.14)))
seat = Matrix.Translation((-.045, .006, -.142)) @ Matrix.Rotation(.61, 4, "X")


def piece(name, xyz, size, paint, radius=.001):
    bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.object
    ob.name = name
    ob.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if radius:
        bevel = ob.modifiers.new(name="Round", type="BEVEL")
        bevel.width = radius
        bevel.segments = 2
        bpy.ops.object.modifier_apply(modifier=bevel.name)
    ob.data.materials.append(material(paint))
    ob.matrix_world = fold @ Matrix.Translation(xyz)
    return ob


fold = seat
piece("Spine", (0,0,.003), (.023,.102,.007), "welt", .003)
for q in (-1,1):
    fold = seat @ Matrix.Rotation(-q*.14,4,"Y")
    piece("Leather", (.053*q,0,.003), (.105,.106,.006), "leather",.003)
    piece("Piping", (.054*q,0,.006), (.099,.101,.003), "welt")
    piece("Lining", (.054*q,0,.008), (.092,.093,.002), "lining")
    for i in range(15):
        for y in [-.048,.048]:
            piece("Stitch",(q*(.012+i*.006),y,.0077),(.0036,.00065,.00065),"thread",0)
        piece("Stitch",(q*.101,-.042+i*.006,.0077),(.00065,.0037,.00065),"thread",0)
    if q<0:
        for j,col in enumerate(["slip","card","welt"]):
            piece("Insert",(-.055,.015-j*.014,.0095+j*.0016),(.078,.042,.0012),col)
            piece("Pocket",(-.055,.005-j*.014,.0102+j*.0016),(.086,.043,.0015),"leather")
            piece("Binding",(-.055,.026-j*.014,.011+j*.0016),(.086,.002,.0012),"welt")
    else:
        piece("Backing",(.055,0,.0095),(.079,.081,.001),"slip")
        piece("Window",(.055,0,.0118),(.078,.08,.00045),"film",0)
        for gap, width in [(0,.0006), (.003,.0016)]:
            highlight = piece("Glint",(.031+gap,.025,.0121),(width,.027,.0002),"glint",0)
            highlight.matrix_world @= Matrix.Rotation(-.72,4,"Z")
        for sign in [-1,1]:
            piece("Border",(.055,sign*.041,.011),(.087,.007,.005),"welt")
            piece("Border",(.055+sign*.040,0,.011),(.007,.078,.005),"welt")
        points = []
        for i in range(54):
            t = i/53
            a = t * math.tau
            points.append((.027+.055*t+.009*math.sin(a+.5),
                           -.033+.061*t+.009*math.sin(a*1.35),.01074))
        radii = [.00023+.00057*math.sin(math.pi*i/53)**.48 for i in range(54)]
        strand = arm["tube"](points,radii,"fibre",6)
        strand.name = "Hair"
        strand.matrix_world = fold

# Batch the leatherwork, leaving the moving hand, film and removable hair separate.
bpy.ops.object.select_all(action='DESELECT')
for ob in bpy.context.scene.objects:
    if ob.name not in {"Arm","Right","Hair","Window"}:
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
bpy.ops.object.join()
bpy.context.object.name = "Wallet"
bpy.ops.wm.save_as_mainfile(filepath=str(root/"assets/source/open_wallet.blend"))
bpy.ops.export_scene.gltf(filepath=str(root/"assets/models/open_wallet.glb"),export_format="GLB")
