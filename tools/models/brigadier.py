# Task 28, §1: the brigadier's board apart - the board over his head (its faces in
# the box over the head's top, behind it, the flag's stick out) cut off the body into
# a mesh of its own, «Board», rigid to Spine2 (its weights were the shoulders': it
# bent with them); its frame's posts under it rigid to Spine2 as well; the point
# BoardFace at its face's middle, +Z out of its face, for the House's live text.
#   blender -b --factory-startup -P brigadier.py -- <fixed.glb> <out dir>
import json
import os
import sys

import bmesh
import bpy
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
arm, body = blib.load(src)
SPINE = "mixamorig:Spine2"
BOARD_Z = 2.095
POSTS_Z = 1.96


def on_board(p):
    return p.z >= BOARD_Z and 0.12 <= p.y <= 0.37 and -0.52 <= p.x <= 0.345


bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
mw = body.matrix_world
faces = [f for f in bm.faces if all(on_board(mw @ v.co) for v in f.verts)]
board_verts = {v.index for f in faces for v in f.verts}
# The board's faces into a mesh of their own (its UVs and material kept).
board_bm = bmesh.new()
uv_src = bm.loops.layers.uv.active
uv_dst = board_bm.loops.layers.uv.new("UVMap")
made = {}
for f in faces:
    vs = []
    for v in f.verts:
        if v.index not in made:
            made[v.index] = board_bm.verts.new(mw @ v.co)
        vs.append(made[v.index])
    nf = board_bm.faces.new(vs)
    for l_src, l_dst in zip(f.loops, nf.loops):
        l_dst[uv_dst].uv = l_src[uv_src].uv
bmesh.ops.delete(bm, geom=faces, context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.to_mesh(body.data)
bm.free()
board = blib.new_object("Board", board_bm, [body.data.materials[0]])
blib.finish(board)
blib.bind(board, arm, SPINE)

# The frame's posts under the board (behind the head, up to it): rigid to Spine2.
spine = body.vertex_groups[SPINE]
posts = 0
for v in body.data.vertices:
    p = mw @ v.co
    if POSTS_Z <= p.z < BOARD_Z + 0.02 and 0.15 <= p.y <= 0.37 and -0.52 <= p.x <= 0.345:
        for g in list(v.groups):
            body.vertex_groups[g.group].remove([v.index])
        spine.add([v.index], 1.0, "REPLACE")
        posts += 1

pts = [board.matrix_world @ v.co for v in board.data.vertices]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
face = Vector(((lo.x + hi.x) / 2, lo.y - 0.005, (lo.z + hi.z) / 2))
blib.export(os.path.join(out, "props.glb"), [body, board])
spec = {
    "body": body.name,
    "meshes": ["Board"],
    "body_material_overrides": {"Board": "board"},
    "points": [{"name": "BoardFace", "bone": SPINE, "position": list(face), "forward": [0, -1, 0], "up": [0, 0, 1]}],
    "board_size": [hi.x - lo.x, hi.z - lo.z],
    "tris": {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (body, board)},
}
json.dump(spec, open(os.path.join(out, "spec.json"), "w"), indent=1)
print("DONE", spec["tris"], "board verts", len(board_verts), "posts", posts, "board", [round(x, 3) for x in lo], [round(x, 3) for x in hi])
