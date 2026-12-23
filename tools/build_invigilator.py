"""Run in a fresh background Blender session. Blender +Y becomes Godot -Z."""
import math
import random
from pathlib import Path

import bpy

root = Path(__file__).resolve().parents[1]
models = root / "assets/models/exam_hall"
textures = root / "assets/textures/exam_hall"
for folder in (models, textures):
    folder.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
rng = random.Random(714)
verts, faces, colors = [], [], []
palette = []
for name, tint in zip(("Undercoat", "Peat", "Matted", "Ash", "Hide", "Pad", "Horn"),
                      ("100f13", "211c21", "302b2d", "413937", "514340", "362e2e", "756557")):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = [pow(int(tint[i:i+2], 16)/255, 2.2) for i in (0, 2, 4)] + [1]
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = mat.diffuse_color
    bsdf.inputs["Roughness"].default_value = .96
    palette.append(mat)


def skin(rows, dye):
    n = len(rows[0])
    for i, row in enumerate(rows):
        start = len(verts)
        verts.extend(row)
        if i:
            for j in range(n):
                a, b = start+j, start+(j+1)%n
                faces.append((a-n, b-n, b, a))
                colors.append(dye[i-1])
        else:
            faces.append(tuple(reversed(range(start, start+n))))
            colors.append(dye[0])
    faces.append(tuple(range(start, start+n)))
    colors.append(dye[-1])


def ring(x, y, z, w, d, n=10, angle=0):
    return [(x+w*math.cos(angle+i*math.tau/n), y+d*math.sin(angle+i*math.tau/n), z)
            for i in range(n)]


# Inward toe longest. Reuse the same metatarsal spread for the wet print.
toes = [(-.094, .353, .046), (.0, .337, .043), (.092, .296, .039)]
for s in (-1, 1):
    x, y = s*.177, .055*s
    skin([ring(x, y+cy, h, w, d) for cy,h,w,d in [
        (.023,0,.125,.165), (.035,.052,.147,.186), (.042,.103,.141,.168),
        (-.008,.17,.106,.125), (-.022,.22,.088,.09)]], [5,4,4,5])
    for dx, tip, width in toes:
        rows = []
        for length, spread, radius, height in [
            (.109,.72,1,.121), (.20,.92,1,.103), (tip-.058,1.09,.94,.084),
            (tip-.018,1.15,.84,.066), (tip,1.15,.53,.045)]:
            cx, cy, w = x+s*dx*spread, y+length, width*radius
            rows.append([(cx+w*a, cy, height*b) for a,b in
                         [(-.7,0),(-1,.44),(-.64,.89),(0,1),(.7,.84),(1,.41),(.7,0)]])
        skin(rows, [4,5,4,6])
    # The planted leg sits closer to the centre of mass at the hip.
    knots = [(.11,0,0,.089),(.28,.002,-.021,.103),(.50,.008,-.054,.126),
             (.71,.002,-.023,.119),(.84,-.006,.046,.122),
             (1.05,-.022,.004,.137),(1.32,-.038,-.044,.148),(1.55,-.044,-.064,.146)]
    def profile(h):
        for a,b in zip(knots, knots[1:]):
            if h <= b[0]:
                f = (h-a[0])/(b[0]-a[0])
                u,v,r = [p+(q-p)*f for p,q in zip(a[1:],b[1:])]
                return x+s*u-.023*h, y+v*s*.35+v-.036*h*s, r
    base = []
    for h,*_ in knots:
        u,v,r = profile(h)
        base.append(ring(u,v,h,r,r*1.14,8))
    skin(base,[1,1,1,1,1,0,0])
    for k in range(8):
        for j in range(10):
            h = min(1.545, .369+k*.167+rng.uniform(-.035,.035))
            angle = (j+k*.48+rng.uniform(-.15,.15))*math.tau/10
            drift = rng.uniform(-.29,.29)
            drop = rng.uniform(.215,.322) if k else rng.uniform(.16,.238)
            rows = []
            for f, depth, width in [(1,.034,.004),(.47,.017,.053),(0,-.027,.037)]:
                u,v,r = profile(h-f*drop)
                a = angle+drift*f
                rows.append([(u+(r+depth+p)*math.cos(a)-q*math.sin(a),
                              v+(r*1.14+depth+p)*math.sin(a)+q*math.cos(a),h-f*drop)
                             for p,q in [(-.021,-width),(.016 if f<1 else 0,0),(-.021,width)]])
            shade = rng.choice([1,2,2,3]) if k<7 else 1
            skin(rows[1:], [max(0,shade-1)])
            cap = faces.pop()
            colors.pop()
            tip = len(verts)
            verts.append(rows[0][1])
            for m in range(3):
                faces.append((cap[m], cap[(m+1)%3], tip))
                colors.append(shade)
mesh = bpy.data.meshes.new("Invigilator")
mesh.from_pydata(verts, [], faces)
mesh.update()
for mat in palette:
    mesh.materials.append(mat)
for poly, dye in zip(mesh.polygons,colors):
    poly.material_index = dye
obj = bpy.data.objects.new("Invigilator",mesh)
bpy.context.collection.objects.link(obj)
print("Dimensions",tuple(obj.dimensions),"triangles",len(mesh.loop_triangles))
assert obj.dimensions.x <= .75 and len(mesh.loop_triangles)<2500
bpy.ops.wm.save_as_mainfile(filepath=str(root/"assets/source/invigilator_legs.blend"))
bpy.ops.export_scene.gltf(filepath=str(models/"invigilator_legs.glb"),export_yup=True)

# The left foot's inside edge is on the right as seen from above.
pads = [(.008,-.055,.099,.092),(.032,.029,.064,.113),(0,.122,.131,.065)]
for dx,tip,w in toes:
    pads.extend([(-dx*1.13,tip-.046,w*.87,.051),(-dx,.197,w*.62,.04)])
image = bpy.data.images.new("WetPrint",128,128,alpha=True)
pixels = []
for j in range(128):
    for i in range(128):
        u,v = (i-63.5)*.00435,(j-63.5)*.00435+.102
        d = min(((u-x)/w)**2+((v-y)/h)**2 for x,y,w,h in pads)
        d += .084*math.sin(i*.69+j*.28)+rng.uniform(-.14,.14)
        wet = min(1,max(0,(1.08-d)*5))*(.47+.4*d+.13*rng.random())
        if rng.random()<.035:
            wet *= .19
        pixels.extend((.105,.088,.083,min(1,wet)))
image.pixels[:] = pixels
image.filepath_raw = str(textures/"invigilator_print.png")
image.file_format = "PNG"
image.save()


