# Tier 2 props, batch A, Nos. 4 and 5 (the author: the conveyor is made of two
# parts, its belt's width and its frame's height fitted so they join with no gap):
# a conveyor model's belt - the up-facing faces by height (area-weighted, the
# file's metres, Blender's frame: z up), the broadest high plateau taken as the
# belt; its width (y) and length (x), its height over the model's foot; and the
# model's cross-section at its ends (y and z extents of the vertices within END of
# each x end).
#   blender -b --factory-startup -P conveyor_measure.py -- <model.glb>
import sys
from collections import defaultdict

import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src = args[0]
END = 0.03
STEP = 0.005
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
world = obj.matrix_world
mesh = obj.data
pts = [world @ v.co for v in mesh.vertices]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
print("BOUNDS lo (%.3f %.3f %.3f) hi (%.3f %.3f %.3f)" % (*lo, *hi))
bins = defaultdict(float)
spans = defaultdict(lambda: [1e9, -1e9, 1e9, -1e9])
for poly in mesh.polygons:
    normal = (world.to_3x3() @ poly.normal).normalized()
    if normal.z < 0.9:
        continue
    corners = [world @ mesh.vertices[i].co for i in poly.vertices]
    z = sum(c.z for c in corners) / len(corners)
    key = round(z / STEP)
    bins[key] += poly.area
    s = spans[key]
    s[0] = min(s[0], min(c.y for c in corners))
    s[1] = max(s[1], max(c.y for c in corners))
    s[2] = min(s[2], min(c.x for c in corners))
    s[3] = max(s[3], max(c.x for c in corners))
top = sorted(bins.items(), key=lambda kv: -kv[1])[:6]
for key, area in top:
    s = spans[key]
    print("UP z %.3f (over foot %.3f) area %.4f  y %.3f..%.3f (%.3f)  x %.3f..%.3f (%.3f)" % (key * STEP, key * STEP - lo.z, area, s[0], s[1], s[1] - s[0], s[2], s[3], s[3] - s[2]))
for name, x in (("X-", lo.x), ("X+", hi.x)):
    near = [p for p in pts if abs(p.x - x) <= END]
    if near:
        print("END %s y %.3f..%.3f z %.3f..%.3f (%d vertices)" % (name, min(p.y for p in near), max(p.y for p in near), min(p.z for p in near), max(p.z for p in near), len(near)))
