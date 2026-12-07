# Tier 2 props, batch A, No. 55 (the author: «колпак прозрачный, цвет задаёт
# Godot; красный крутящийся — только пока опасность активна»): the warning
# beacon's dome (its loose parts above the ring, CAP_FROM up) a mesh of its own,
# Cap - Godot puts its glass on it and lights it red only while its danger is
# on - the rest Body (the ring, the housing, the bracket) as Meshy made it; a
# point Lamp in the dome's middle for the turning light.
#   blender -b --factory-startup -P beacon.py -- <model.glb> <out.glb>
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
# The file's units (z up): the ring tops at 0.032, the dome from 0.029.
CAP_FROM = 0.025

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
obj = next(o for o in bpy.context.scene.objects if o.type == "MESH")
obj.data.transform(obj.matrix_world)
obj.matrix_world = Matrix.Identity(4)
bm = bmesh.new()
bm.from_mesh(obj.data)
bm.verts.ensure_lookup_table()
seen = set()
cap = set()
for start in bm.verts:
    if start.index in seen:
        continue
    part = [start]
    seen.add(start.index)
    stack = [start]
    while stack:
        v = stack.pop()
        for e in v.link_edges:
            w = e.other_vert(v)
            if w.index not in seen:
                seen.add(w.index)
                part.append(w)
                stack.append(w)
    if min(v.co.z for v in part) >= CAP_FROM:
        cap.update(v.index for v in part)
bm.free()


def piece(name, keep_cap):
    copy = obj.copy()
    copy.data = obj.data.copy()
    copy.name = name
    copy.data.name = name
    bpy.context.scene.collection.objects.link(copy)
    pbm = bmesh.new()
    pbm.from_mesh(copy.data)
    pbm.verts.ensure_lookup_table()
    gone = [v for v in pbm.verts if (v.index in cap) != keep_cap]
    bmesh.ops.delete(pbm, geom=gone, context="VERTS")
    pbm.to_mesh(copy.data)
    pbm.free()
    return copy


dome = piece("Cap", True)
body = piece("Body", False)
bpy.data.objects.remove(obj, do_unlink=True)
pts = [v.co for v in dome.data.vertices]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
lamp = bpy.data.objects.new("Lamp", None)
lamp.location = Vector(((lo.x + hi.x) * 0.5, (lo.y + hi.y) * 0.5, lo.z + (hi.z - lo.z) * 0.4))
bpy.context.scene.collection.objects.link(lamp)
print("CAP %d vertices, x %.3f..%.3f y %.3f..%.3f z %.3f..%.3f; lamp (%.3f %.3f %.3f)" % (len(pts), lo.x, hi.x, lo.y, hi.y, lo.z, hi.z, *lamp.location))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_apply=True)
print("DONE", dst)
