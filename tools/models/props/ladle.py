# Tier 2 props, batch A, No. 17 (the author: «цепи Meshy слепит в комок: срезать
# в Blender, ковш висит на цепях из Godot»): the foundry ladle without its chains
# and hook - every loose part wholly above CUT_Z (the bail's top: the chains'
# links, the hook and its block, 71 parts, ~325 triangles) cut away; the bail,
# its trunnion arms and the ladle as they were. Two points for Godot's chains at
# the arms' tops (ChainL, ChainR; +Y up), one where they met (Hook).
# A prop has no skeleton: Blender's glTF round trip is safe for it.
#   blender -b --factory-startup -P ladle.py -- <model.glb> <out.glb>
import sys

import bmesh
import bpy
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
src, dst = args[0], args[1]
# Blender's frame (z up), the file's metres: the bail's top 0.03-0.07, the first
# links from 0.043, the trunnion arms' tops 0.08.
CUT_Z = 0.04
# The arms' tops (x, y, z), where the original chains left them, and the hook.
POINTS = {
    "ChainL": Vector((-0.21, -0.08, 0.085)),
    "ChainR": Vector((0.21, -0.08, 0.085)),
    "Hook": Vector((0.0, -0.085, 0.44)),
}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
assert len(meshes) == 1, [o.name for o in meshes]
obj = meshes[0]
mesh = obj.data
world = obj.matrix_world
bm = bmesh.new()
bm.from_mesh(mesh)
bm.verts.ensure_lookup_table()
# Loose parts by connected vertices.
seen = set()
cut = []
kept_tris = 0
for start in bm.verts:
    if start.index in seen:
        continue
    part = []
    stack = [start]
    seen.add(start.index)
    while stack:
        v = stack.pop()
        part.append(v)
        for e in v.link_edges:
            w = e.other_vert(v)
            if w.index not in seen:
                seen.add(w.index)
                stack.append(w)
    low = min((world @ v.co).z for v in part)
    if low > CUT_Z:
        cut.extend(part)
faces = {f for v in cut for f in v.link_faces}
tris = sum(len(f.verts) - 2 for f in faces)
bmesh.ops.delete(bm, geom=list(set(cut)), context="VERTS")
bm.to_mesh(mesh)
bm.free()
mesh.update()
print("CUT %d vertices, %d triangles; left %d triangles" % (len(set(cut)), tris, sum(len(p.vertices) - 2 for p in mesh.polygons)))
for name, at in POINTS.items():
    empty = bpy.data.objects.new(name, None)
    empty.location = at
    bpy.context.scene.collection.objects.link(empty)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=False, export_extras=False, export_apply=True)
print("DONE", dst)
