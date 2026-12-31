# Task 121 - the pianist's piano (game/art/characters/pianist/piano.glb, piano_legs.py's): its lid as a node of its own.
#   blender -b --factory-startup -P piano_lid.py -- <in.glb> <out.glb>
# The loose parts of Body wholly over LID_FROM are the lid: node Lid, its origin on the hinge at the back.
import bpy, sys
from mathutils import Vector
args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
LID_FROM = 0.135
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
body = bpy.data.objects["Body"]
bpy.ops.object.select_all(action="DESELECT")
body.select_set(True); bpy.context.view_layer.objects.active = body
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.separate(type="LOOSE"); bpy.ops.object.mode_set(mode="OBJECT")
parts = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.name.startswith("Body")]
groups = {"Lid": [], "Body": []}
for o in parts:
    # glTF +Y is Blender +Z.
    groups["Lid" if min((o.matrix_world @ v.co).z for v in o.data.vertices) > LID_FROM else "Body"].append(o)
for o in parts: o.name = "part"
for key, objs in groups.items():
    print("PART", key, len(objs), sum(len(o.data.polygons) for o in objs))
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = key; joined.data.name = key
    if key == "Lid":
        points = [joined.matrix_world @ v.co for v in joined.data.vertices]
        # Its back is Blender's +Y (glTF -Z); the hinge - the lowest of its back edge.
        back = max(p.y for p in points)
        low = min(p.z for p in points if p.y > back - 0.04)
        bpy.context.scene.cursor.location = Vector((sum(p.x for p in points) / len(points), back - 0.01, low))
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
        print("PART hinge", tuple(round(v, 3) for v in joined.location))
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
