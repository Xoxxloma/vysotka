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

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
debug = len(args) > 2
os.makedirs(out, exist_ok=True)
arm, body = blib.load(src)
SPINE = "mixamorig:Spine2"
BOARD_Z = 2.095


def on_board(p):
    return p.z >= BOARD_Z and 0.12 <= p.y <= 0.37 and -0.52 <= p.x <= 0.345


# The author: the flag's stick (what is left of the flag) off - the thin stick over
# his left shoulder, right of the board, behind, over the shoulder.
def on_stick(p):
    return p.x > 0.355 and p.y > 0.30 and p.z > 1.70


bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
mw = body.matrix_world
stick = [f for f in bm.faces if all(on_stick(mw @ v.co) for v in f.verts)]
if debug and (len(args) < 4 or args[3] == "stick"):
    dbg = bmesh.new()
    made = {}
    for f in stick:
        vs = []
        for v in f.verts:
            if v.index not in made:
                p = mw @ v.co
                made[v.index] = dbg.verts.new(p + Vector((0.004, 0.004, 0.0)))
            vs.append(made[v.index])
        dbg.faces.new(vs)
    cut_ob = blib.new_object("Cut", dbg, [])
    blib.bind(cut_ob, arm, SPINE)
    blib.export(os.path.join(out, "props.glb"), [body, cut_ob])
    json.dump({"meshes": ["Cut"], "points": []}, open(os.path.join(out, "spec.json"), "w"))
    print("DEBUG stick faces", len(stick))
    sys.exit(0)
stick_tris = sum(len(f.verts) - 2 for f in stick)
bmesh.ops.delete(bm, geom=stick, context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.verts.ensure_lookup_table()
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
# The author: its front a flat dark panel, no dots (the live text lies on a clean
# field): a quad over the display, in the board's plane, just before its front.
import numpy as np  # noqa: E402

PANEL_FRAME = 0.045
pts = np.array([v.co[:] for v in board_bm.verts])
centre = pts.mean(0)
_, _, axes = np.linalg.svd(pts - centre, full_matrices=False)
across, up, normal = axes[0], axes[1], axes[2]
if normal[1] > 0:
    normal = -normal                                       # its front faces -Y
if up[2] < 0:
    up = -up
across = np.cross(up, normal)
rel = pts - centre
a_lo, a_hi = (rel @ across).min() + PANEL_FRAME, (rel @ across).max() - PANEL_FRAME
b_lo, b_hi = (rel @ up).min() + PANEL_FRAME, (rel @ up).max() - PANEL_FRAME
front = (rel @ normal).max() + 0.003
corners = [centre + across * a + up * b + normal * front for a, b in ((a_lo, b_lo), (a_hi, b_lo), (a_hi, b_hi), (a_lo, b_hi))]
panel_verts = [board_bm.verts.new(Vector(c)) for c in corners]
panel = board_bm.faces.new(panel_verts)
panel.material_index = 1
board_bm.normal_update()
if Vector(panel.normal).dot(Vector(normal)) < 0:
    panel.normal_flip()
PANEL_CENTRE = Vector(centre + across * (a_lo + a_hi) / 2 + up * (b_lo + b_hi) / 2 + normal * (front + 0.002))
PANEL_NORMAL, PANEL_UP = Vector(normal), Vector(up)
PANEL_SIZE = [float(a_hi - a_lo), float(b_hi - b_lo)]
panel_mat = blib.material("t28_board_panel", (0.03, 0.03, 0.035), 0.0, 0.92)
board = blib.new_object("Board", board_bm, [body.data.materials[0], panel_mat])
blib.finish(board)
blib.bind(board, arm, SPINE)

# The frame's posts under the board: the two thin struts at its ends, up to it
# (islands narrow across, reaching the board's foot, behind the head) - rigid to
# Spine2 as the board is. Only them: a wide box took the coils and the shoulder
# plates' rims too, and their seam with the shoulders tore in the rope's pull
# (dev1's sheet: Spine2 +267 % in pulling_rope).
STRUT_WIDE = 0.12
bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
seen, struts = set(), []
for v in bm.verts:
    if v.index in seen:
        continue
    isl, todo = [], [v]
    seen.add(v.index)
    while todo:
        x = todo.pop()
        isl.append(x.index)
        for e in x.link_edges:
            o = e.other_vert(x)
            if o.index not in seen:
                seen.add(o.index)
                todo.append(o)
    ps = [mw @ bm.verts[i].co for i in isl]
    xs, ys, zs = [q.x for q in ps], [q.y for q in ps], [q.z for q in ps]
    mid_x = sum(xs) / len(xs)
    if (max(xs) - min(xs) < STRUT_WIDE and max(zs) >= BOARD_Z - 0.06 and min(zs) < BOARD_Z - 0.04
            and min(ys) > 0.05 and 0.15 < abs(mid_x + 0.075) < 0.5):
        struts.append(isl)
bm.free()
spine = body.vertex_groups[SPINE]
posts = 0
for isl in struts:
    for i in isl:
        v = body.data.vertices[i]
        for g in list(v.groups):
            body.vertex_groups[g.group].remove([v.index])
        spine.add([v.index], 1.0, "REPLACE")
        posts += 1
if debug and len(args) > 3 and args[3] == "posts":
    dbg = bmesh.new()
    made = {}
    chosen = {i for isl in struts for i in isl}
    for poly in body.data.polygons:
        if all(i in chosen for i in poly.vertices):
            vs = []
            for i in poly.vertices:
                if i not in made:
                    made[i] = dbg.verts.new(mw @ body.data.vertices[i].co + Vector((0, 0.004, 0)))
                vs.append(made[i])
            dbg.faces.new(vs)
    cut_ob = blib.new_object("Cut", dbg, [])
    blib.bind(cut_ob, arm, SPINE)
    blib.export(os.path.join(out, "props.glb"), [body, cut_ob])
    json.dump({"meshes": ["Cut"], "points": []}, open(os.path.join(out, "spec.json"), "w"))
    print("DEBUG struts", len(struts), "verts", posts)
    sys.exit(0)

pts = [board.matrix_world @ v.co for v in board.data.vertices]
lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
face = PANEL_CENTRE
blib.export(os.path.join(out, "props.glb"), [body, board])
spec = {
    "body": body.name,
    "meshes": ["Board"],
    "body_material_overrides": {"Board": "board"},
    "points": [{"name": "BoardFace", "bone": SPINE, "position": list(face), "forward": list(PANEL_NORMAL), "up": list(PANEL_UP)}],
    "board_size": [hi.x - lo.x, hi.z - lo.z],
    "panel_size": PANEL_SIZE,
    "tris": {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (body, board)},
}
json.dump(spec, open(os.path.join(out, "spec.json"), "w"), indent=1)
print("DONE", spec["tris"], "stick tris", stick_tris, "board verts", len(board_verts), "posts", posts, "board", [round(x, 3) for x in lo], [round(x, 3) for x in hi])
