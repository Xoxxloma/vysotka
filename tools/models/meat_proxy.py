# Task 28, §1 and §3: the meat proxy's cable cut off - from its nape's connector
# (kept) down to the floor and its coils there; the cut's end capped; then the body
# brought under 6000 triangles (decimate, its weights interpolated). The cable is the
# vertices reached from its long piece (the UV island from the floor to the nape)
# through shared positions, staying under CUT_Z and behind the back or on the floor.
#   blender -b --factory-startup -P meat_proxy.py -- <fixed.glb> <out dir> [debug]
import json
import os
import sys

import bmesh
import bpy

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
src, out = args[0], args[1]
debug = len(args) > 2
os.makedirs(out, exist_ok=True)
arm, body = blib.load(src)
CUT_Z = 1.5
FLOOR_Z = 0.3
TARGET_TRIS = 5800
DARK = 0.22
mw = body.matrix_world
head, head_top, _ = blib.bone_world(arm, "mixamorig:Head")
neck, _, _ = blib.bone_world(arm, "mixamorig:Neck")
hips, _, _ = blib.bone_world(arm, "mixamorig:Hips")
BACK_Y = hips.y + 0.12        # behind the back (the figure faces -Y)
SKULL = head.lerp(head_top, 0.35)
SKULL_R = 0.115
NAPE = head + (head - head_top).normalized() * 0.0
NAPE.y += 0.08
CONNECTOR_R = 0.035

bm = bmesh.new()
bm.from_mesh(body.data)
bm.verts.ensure_lookup_table()
P = [mw @ v.co for v in bm.verts]
key = lambda p: (round(p.x, 4), round(p.y, 4), round(p.z, 4))
same = {}
for v in bm.verts:
    same.setdefault(key(P[v.index]), []).append(v.index)

# Islands by edges; the cable's long piece: the island from near the floor to the
# nape that reaches farthest behind.
seen = set()
islands = []
for v in bm.verts:
    if v.index in seen:
        continue
    island, todo = [], [v]
    seen.add(v.index)
    while todo:
        x = todo.pop()
        island.append(x.index)
        for e in x.link_edges:
            o = e.other_vert(x)
            if o.index not in seen:
                seen.add(o.index)
                todo.append(o)
    islands.append(island)
island_of = {i: k for k, isl in enumerate(islands) for i in isl}
long_piece = max(islands, key=lambda isl: (max(P[i].z for i in isl) - min(P[i].z for i in isl)) * (max(P[i].y for i in isl) > BACK_Y + 0.2))


# The cable, two ways together (each alone left a piece): (1) reached from its
# long piece through edges and shared positions, behind the back or on the floor;
# (2) the islands dark in the texture (black rubber) behind the body's middle line
# (the dark undershirt is in front) or on the floor - the arc over the right
# shoulder is one of these. Never the skull, the connector, the feet.
import numpy as np  # noqa: E402
from mathutils import Vector  # noqa: E402

image = next(n.image for n in body.data.materials[0].node_tree.nodes if n.type == "TEX_IMAGE")
iw, ih = image.size
px = np.array(image.pixels[:], dtype=np.float32).reshape(ih, iw, 4)
uv_layer = bm.loops.layers.uv.active
vertex_value = {}
for f in bm.faces:
    for loop in f.loops:
        u, v = loop[uv_layer].uv
        c = px[min(ih - 1, max(0, int(v * ih))), min(iw - 1, max(0, int(u * iw)))]
        vertex_value.setdefault(loop.vert.index, []).append(float(c[:3].max()))
feet = [blib.bone_world(arm, f"mixamorig:{side}Foot")[0] for side in ("Left", "Right")]


def kept(p):
    # The connector is kept afterwards (where the cable meets the skull).
    if (p - SKULL).length < SKULL_R:
        return True
    return p.z < 0.2 and min((Vector((p.x, p.y, 0)) - Vector((f.x, f.y, 0))).length for f in feet) < 0.22


def behind_or_floor(p):
    return p.y > BACK_Y or p.z < FLOOR_Z


cable = set()
todo = [i for i in long_piece if not kept(P[i]) and behind_or_floor(P[i])]
cable.update(todo)
while todo:
    i = todo.pop()
    for o in [e.other_vert(bm.verts[i]).index for e in bm.verts[i].link_edges] + same[key(P[i])]:
        if o not in cable and not kept(P[o]) and behind_or_floor(P[o]):
            cable.add(o)
            todo.append(o)
reached = len(cable)
for isl in islands:
    mid = sum((P[i] for i in isl), Vector()) / len(isl)
    value = np.mean([np.mean(vertex_value.get(i, [1.0])) for i in isl])
    if value < DARK and (mid.y > hips.y + 0.05 or mid.z < FLOOR_Z):
        cable.update(i for i in isl if not kept(P[i]))
cable.update(i for i in long_piece if not kept(P[i]))
# The cable's arc over the right shoulder (its UV island lighter than the rubber's
# threshold, in front of the middle line): the one island more than half of whose
# vertices lie within ARC of the cable found - one pass (the collar, a quarter of
# it near the arc, must not follow).
from mathutils.kdtree import KDTree  # noqa: E402

ARC = 0.03
tree = KDTree(len(cable))
for n, i in enumerate(cable):
    tree.insert(P[i], n)
tree.balance()
arc = []
for isl in islands:
    rest = [i for i in isl if i not in cable and not kept(P[i])]
    if not rest:
        continue
    near = sum(1 for i in isl if tree.find(P[i])[2] < ARC)
    if near > 0.5 * len(isl):
        arc.append(len(isl))
        cable.update(rest)
print("ARC islands", arc)
# The connector: the cable's point nearest the skull, a small ball round it kept.
entry = min(cable, key=lambda i: (P[i] - SKULL).length)
CONNECTOR = P[entry].copy()
# Where the cable left the connector: the cut's vertices just past the ball.
leaving = [P[i] for i in cable if CONNECTOR_R <= (P[i] - CONNECTOR).length < CONNECTOR_R + 0.08]
OUT_DIR = ((sum(leaving, Vector()) / len(leaving)) - CONNECTOR).normalized() if leaving else Vector((0, 1, -1)).normalized()
cable = {i for i in cable if (P[i] - CONNECTOR).length >= CONNECTOR_R}
print("CONNECTOR", [round(x, 3) for x in CONNECTOR])
print("CABLE verts", len(cable), "reached", reached, "of", len(bm.verts), "long piece", len(long_piece))
if len(cable) > 2000:
    sys.exit("the cable's search took too much")
faces = [f for f in bm.faces if all(v.index in cable for v in f.verts)]
cut_tris = sum(len(f.verts) - 2 for f in faces)
if debug and len(args) > 3:
    # Islands by number, each an object of its own (render.py colours "Isl*").
    objs = []
    for k in [int(x) for x in args[3].split(",")]:
        dbg = bmesh.new()
        made = {}
        for f in bm.faces:
            if all(island_of[v.index] == k for v in f.verts):
                vs = []
                for v in f.verts:
                    if v.index not in made:
                        made[v.index] = dbg.verts.new(mw @ v.co + (mw @ v.co - SKULL).normalized() * 0.003)
                    vs.append(made[v.index])
                dbg.faces.new(vs)
        ob = blib.new_object(f"Isl{k}", dbg, [])
        blib.bind(ob, arm, "mixamorig:Spine2")
        objs.append(ob)
    blib.export(os.path.join(out, "props.glb"), [body] + objs)
    json.dump({"meshes": [o.name for o in objs], "points": []}, open(os.path.join(out, "spec.json"), "w"))
    print("DEBUG islands", [o.name for o in objs])
    sys.exit(0)
if debug:
    # The cut as an object of its own (rendered highlighted), the body whole.
    dbg = bmesh.new()
    made = {}
    for f in faces:
        vs = []
        for v in f.verts:
            if v.index not in made:
                made[v.index] = dbg.verts.new(mw @ v.co + (mw @ v.co - SKULL).normalized() * 0.004)
            vs.append(made[v.index])
        dbg.faces.new(vs)
    cut_ob = blib.new_object("Cut", dbg, [])
    blib.bind(cut_ob, arm, "mixamorig:Spine2")
    blib.export(os.path.join(out, "props.glb"), [body, cut_ob])
    json.dump({"meshes": ["Cut"], "points": []}, open(os.path.join(out, "spec.json"), "w"))
    print("DEBUG", len(faces))
    sys.exit(0)
bmesh.ops.delete(bm, geom=faces, context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
# Cap the cut's open end (the stub under the connector): small holes only.
bm.edges.ensure_lookup_table()
edges = [e for e in bm.edges if e.is_boundary and all(((mw @ v.co) - CONNECTOR).length < CONNECTOR_R + 0.04 for v in e.verts)]
capped = bmesh.ops.holes_fill(bm, edges=edges, sides=40)
bm.to_mesh(body.data)
bm.free()
body.data.update()
before = sum(len(p.vertices) - 2 for p in body.data.polygons)

# Decimate under the target, its weights interpolated by the modifier.
ratio = min(1.0, TARGET_TRIS / max(before, 1))
if ratio < 1.0:
    dec = body.modifiers.new("Decimate", "DECIMATE")
    dec.decimate_type = "COLLAPSE"
    dec.ratio = ratio
    dec.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = body
    while body.modifiers[0].name != "Decimate":
        bpy.ops.object.modifier_move_up(modifier="Decimate")
    bpy.ops.object.modifier_apply(modifier="Decimate")
after = sum(len(p.vertices) - 2 for p in body.data.polygons)
blib.export(os.path.join(out, "props.glb"), [body])
spec = {"body": body.name, "meshes": [],
        "points": [{"name": "CablePort", "bone": "mixamorig:Head", "position": list(CONNECTOR), "forward": list(OUT_DIR), "up": [0, 0, 1]}], "tris": {"cut": cut_tris, "before_decimate": before, "after": after},
        "connector": [round(x, 3) for x in CONNECTOR]}
json.dump(spec, open(os.path.join(out, "spec.json"), "w"), indent=1)
print("DONE", spec["tris"], "capped", len(capped.get("faces", [])))
