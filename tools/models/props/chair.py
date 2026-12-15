# Tier 2 props, batch B, No. 9: the worker's connection chair - its points for
# dev1's seated meat proxy (MeatProxies): Seat (its seat's top, the middle), Port
# (its head unit's socket side: the proxy's cable goes in there) and Floor (where
# its own cable down its back meets its base: Godot's cable to the machine from
# there). The model as Meshy made it. Its front -y (Blender), glTF +z.
#   blender -b --factory-startup -P chair.py -- <model.glb> <out.glb>
import sys

import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
obj.data.transform(obj.matrix_world)
obj.matrix_world = Matrix.Identity(4)
pts = [v.co for v in obj.data.vertices]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
height = hi.z - lo.z
# The seat: the broad up-facing plateau near the middle of its height, in front.
best = None
for poly in obj.data.polygons:
    if poly.normal.z < 0.9:
        continue
    c = poly.center
    if not (lo.z + height * 0.3 < c.z < lo.z + height * 0.6):
        continue
    if best is None or poly.area > best[0]:
        best = (poly.area, c.copy())
seat = best[1] if best else Vector((0.0, lo.y + (hi.y - lo.y) * 0.3, lo.z + height * 0.45))
# The head unit: the top tenth; its socket on its +x side, mid-height of it.
top = [p for p in pts if p.z > hi.z - height * 0.12]
head_lo = Vector((min(p.x for p in top), min(p.y for p in top), min(p.z for p in top)))
head_hi = Vector((max(p.x for p in top), max(p.y for p in top), max(p.z for p in top)))
port = Vector((head_hi.x, (head_lo.y + head_hi.y) * 0.5, (head_lo.z + head_hi.z) * 0.5))
# Its own cable down its back to the base: the back's lowest middle.
floor = Vector((0.0, hi.y - (hi.y - lo.y) * 0.15, lo.z + height * 0.05))
for name, at in (("Seat", seat), ("Port", port), ("Floor", floor)):
    empty = bpy.data.objects.new(name, None)
    empty.location = at
    bpy.context.scene.collection.objects.link(empty)
    print("POINT %s (%.3f %.3f %.3f)" % (name, at.x, at.y, at.z))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=True)
print("DONE", dst)
