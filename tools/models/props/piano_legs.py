# Task 105.2 - the pianist's piano (assets/characters/piano/piano_prop.glb -> game/art/characters/pianist/piano.glb, cut 0.42):
# CUT of its height go to the leg of their quadrant (x, y signs), the rest is the body.
#   blender -b --factory-startup -P piano_legs.py -- <in.glb> <out.glb> <cut>
# Writes a glb with nodes Body, LegFL, LegFR, LegBL, LegBR, each leg's origin at the top of its parts.
import bpy, sys
from mathutils import Vector
args = sys.argv[sys.argv.index("--") + 1:]
src, out, cut = args[0], args[1], float(args[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
bpy.ops.object.select_all(action="DESELECT")
for o in meshes: o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
if len(meshes) > 1: bpy.ops.object.join()
whole = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.separate(type="LOOSE"); bpy.ops.object.mode_set(mode="OBJECT")
parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
allz = [v.co.z for o in parts for v in o.data.vertices]
lo, hi = min(allz), max(allz)
xs = [v.co.x for o in parts for v in o.data.vertices]; ys = [v.co.y for o in parts for v in o.data.vertices]
cx, cy = (min(xs)+max(xs))/2, (min(ys)+max(ys))/2
groups = {"Body": [], "LegFL": [], "LegFR": [], "LegBL": [], "LegBR": []}
for o in parts:
    zs = [v.co.z for v in o.data.vertices]
    top = (max(zs) - lo) / (hi - lo)
    c = sum((v.co for v in o.data.vertices), Vector()) / len(o.data.vertices)
    if top < cut:
        # glTF +Z (front) is Blender -Y.
        key = ("LegF" if c.y < cy else "LegB") + ("R" if c.x > cx else "L")
        groups[key].append(o)
    else:
        groups["Body"].append(o)
for key, objs in groups.items():
    print(key, len(objs), sum(len(p.polygons) for o in objs for p in [o.data]))
    if not objs: continue
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    j = bpy.context.view_layer.objects.active
    j.name = key; j.data.name = key
    if key != "Body":
        vs = [v.co for v in j.data.vertices]
        top = max(v.z for v in vs)
        mx = sum(v.x for v in vs)/len(vs); my = sum(v.y for v in vs)/len(vs)
        bpy.context.scene.cursor.location = (mx, my, top)
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        print(key, "pivot", round(mx,3), round(my,3), round(top,3))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
