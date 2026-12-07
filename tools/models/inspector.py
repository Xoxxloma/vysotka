# Task 28, §1: the inspector's stamp «БРАК» and his clipboard. The claw past his
# right wrist cut off the body (what lies beyond the wrist along the forearm); in
# its place the stamp as the concept draws it - two piston rods, a grey housing
# with a yellow-black band, a rod with a collar, a steel plate, a dark pad with
# «БРАК» raised on it (mirrored, as a stamp's face) - rigid to RightHand; the
# point StampFace at the pad's middle, +Z out of the face. In his left hand the
# clipboard - a board, a sheet with lines, a steel clip - rigid to LeftHand.
#   blender -b --factory-startup -P inspector.py -- <fixed.glb> <out dir>
import json
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
arm, body = blib.load(src)
RH, LH, RF = "mixamorig:RightHand", "mixamorig:LeftHand", "mixamorig:RightForeArm"

# --- the claw: past the wrist along the forearm, near its line.
elbow, wrist, _ = blib.bone_world(arm, RF)
axis = (wrist - elbow)
length = axis.length
axis.normalize()
bm = bmesh.new()
bm.from_mesh(body.data)
cut = set()
for v in bm.verts:
    p = body.matrix_world @ v.co
    q = p - elbow
    t = q.dot(axis) / length
    radial = (q - axis * q.dot(axis)).length
    if t > 1.0 and radial < 0.35 and p.x < -0.25:
        cut.add(v.index)
bm.verts.ensure_lookup_table()
claw = [bm.verts[i] for i in cut]
claw_box = (min(v.co.x for v in claw), max(v.co.x for v in claw)) if claw else (0, 0)
bmesh.ops.delete(bm, geom=list({f for v in claw for f in v.link_faces}), context="FACES")
loose = [v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=loose, context="VERTS")
# The claw's stray islands left by the cut: small pieces past the wrist's height.
bm.verts.ensure_lookup_table()
seen = set()
stray = []
for v in bm.verts:
    if v.index in seen:
        continue
    island, todo = [], [v]
    seen.add(v.index)
    while todo:
        x = todo.pop()
        island.append(x)
        for e in x.link_edges:
            o = e.other_vert(x)
            if o.index not in seen:
                seen.add(o.index)
                todo.append(o)
    mid = sum(((body.matrix_world @ x.co) for x in island), Vector()) / len(island)
    if len(island) < 300 and mid.x < -0.25 and mid.z < wrist.z + 0.05:
        stray.extend(island)
if stray:
    bmesh.ops.delete(bm, geom=stray, context="VERTS")
print("STRAY", len(stray))
bm.to_mesh(body.data)
bm.free()
body.data.update()

grey = blib.material("t28_grey", blib.GREY, 0.35, 0.55)
steel = blib.material("t28_steel", (0.5, 0.52, 0.55), 0.7, 0.4)
dark = blib.material("t28_dark", blib.DARK, 0.2, 0.7)
yellow = blib.material("t28_yellow", blib.YELLOW, 0.1, 0.6)
black = blib.material("t28_black", blib.BLACK, 0.1, 0.7)
board_mat = blib.material("t28_board", (0.34, 0.28, 0.22), 0.0, 0.85)
paper = blib.material("t28_paper", blib.PAPER, 0.0, 0.9)
ink = blib.material("t28_ink", (0.2, 0.2, 0.22), 0.0, 0.9)

# --- the stamp, hanging from the wrist along the hand.
hand_head, hand_tail, _ = blib.bone_world(arm, RH)
d = (hand_tail - hand_head).normalized()
F = (Vector((0, -1, 0)) - d * Vector((0, -1, 0)).dot(d)).normalized()   # forward
S = F.cross(d).normalized()                                              # across
rot = Matrix((S, F, d)).transposed()
w = hand_head
G, St, D, Y, K = range(5)
bm = bmesh.new()
for side in (-1, 1):
    blib.cylinder(bm, w - d * 0.03 + S * side * 0.028, w + d * 0.11 + S * side * 0.028, 0.013, mat=St)
blib.box(bm, w + d * 0.02, (0.1, 0.08, 0.05), rot, mat=G)
housing = w + d * 0.155
blib.box(bm, housing, (0.12, 0.095, 0.085), rot, mat=G)
# Its yellow-black band on the front: slanted strips.
for k in range(5):
    x = -0.048 + k * 0.024
    strip = rot @ Matrix.Rotation(0.6, 3, "Y")
    blib.box(bm, housing + F * 0.049 + S * x, (0.012, 0.004, 0.07), strip, mat=Y if k % 2 == 0 else K)
blib.cylinder(bm, w + d * 0.195, w + d * 0.29, 0.02, mat=St)
blib.cylinder(bm, w + d * 0.23, w + d * 0.245, 0.03, mat=K)
plate = w + d * 0.31
blib.box(bm, plate, (0.18, 0.13, 0.035), rot, mat=St)
pad = w + d * 0.333
blib.box(bm, pad, (0.165, 0.115, 0.012), rot, mat=D)
stamp = blib.new_object("Stamp", bm, [grey, steel, dark, yellow, black])

# «БРАК» raised on the pad, mirrored (a stamp's face prints it the right way).
curve = bpy.data.curves.new("brak", "FONT")
curve.body = "БРАК"
curve.size = 0.045
curve.extrude = 0.003
curve.align_x = "CENTER"
curve.align_y = "CENTER"
text = bpy.data.objects.new("brak", curve)
bpy.context.scene.collection.objects.link(text)
face = pad + d * 0.006
text.matrix_world = Matrix.Translation(face) @ Matrix((-S, F, d)).transposed().to_4x4() @ Matrix.Rotation(np.pi, 4, "X")
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = text
text.select_set(True)
bpy.ops.object.convert(target="MESH")
text = bpy.context.view_layer.objects.active
# The letters' mesh is heavy (1500 triangles) for a face never seen from above.
dec = text.modifiers.new("Decimate", "DECIMATE")
dec.ratio = 0.12
bpy.ops.object.modifier_apply(modifier="Decimate")
text.data.materials.clear()
text.data.materials.append(black)
bpy.ops.object.select_all(action="DESELECT")
for ob in (stamp, text):
    ob.select_set(True)
bpy.context.view_layer.objects.active = stamp
bpy.ops.object.join()
stamp = bpy.context.view_layer.objects.active
blib.finish(stamp)
blib.bind(stamp, arm, RH)

# --- the clipboard in the left hand: its face forward, beside the fist, inward.
groups = {g.index: g.name for g in body.vertex_groups}
pts = np.array([body.matrix_world @ v.co for v in body.data.vertices if any(groups[g.group].startswith(LH) and g.weight >= 0.5 for g in v.groups)])
c = Vector(pts.mean(0))
lh_head, lh_tail, _ = blib.bone_world(arm, LH)
down = (lh_tail - lh_head).normalized()
front = (Vector((0, -1, 0)) - down * Vector((0, -1, 0)).dot(down)).normalized()
inward = front.cross(down).normalized()
if inward.x > 0:
    inward = -inward
brot = Matrix((inward, front, -down)).transposed()
centre = c + front * 0.045 + inward * 0.07 + down * 0.05
bm = bmesh.new()
blib.box(bm, centre, (0.22, 0.014, 0.3), brot, mat=0)
blib.box(bm, centre + front * 0.009 + down * 0.012, (0.19, 0.003, 0.25), brot, mat=1)
for k in range(6):
    blib.box(bm, centre + front * 0.0115 - down * (0.07 - 0.032 * k) + inward * (0.01 if k % 2 else 0.0),
             (0.13 if k % 2 else 0.15, 0.002, 0.006), brot, mat=2)
blib.box(bm, centre - down * 0.135 + front * 0.012, (0.085, 0.02, 0.035), brot, mat=3)
blib.cylinder(bm, centre - down * 0.155 + front * 0.012 - inward * 0.02, centre - down * 0.155 + front * 0.012 + inward * 0.02, 0.008, mat=3)
board = blib.new_object("Clipboard", bm, [board_mat, paper, ink, steel])
blib.finish(board)
blib.bind(board, arm, LH)

blib.export(os.path.join(out, "props.glb"), [body, stamp, board])
spec = {
    "body": body.name,
    "meshes": ["Stamp", "Clipboard"],
    "points": [{"name": "StampFace", "bone": RH, "position": list(pad + d * 0.006), "forward": list(d), "up": list(F)}],
    "tris": {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (body, stamp, board)},
    "claw_vertices": len(cut),
}
json.dump(spec, open(os.path.join(out, "spec.json"), "w"), indent=1)
print("DONE", spec["tris"], "claw", len(cut), "claw x", [round(x, 3) for x in claw_box])
