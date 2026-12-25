# Task 118: the chief accountant's implants, built by hand: Meshy glues small things together. A fan of brain chips on
# steel adapters behind her head (the head's bone), a chip in every pocket of her apron (each its spot of the apron's own
# weights), one between her right hand's fingers. Three meshes, a material each: ChipsDark, ChipsSteel, ChipsLight.
# Her gloves first: rig/close_holes.py; the right hand bent to hold the chip, rig/rest_hand.py ... Right --knuckle-deg 40
# --middle-deg 25 --thumb-over 75 --thumb-deg=-5 --thumb 0.06 --thumb-spread 0.042 --thumb-root 0.03, the left at rest,
# ... Left --normal=1,-0.1. Then
#   blender -b --factory-startup -P chip_keeper.py -- <hand.glb> <out dir>       and inject.py over <hand.glb>
import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
arm, body = blib.load(src)
HEAD, HAND = "mixamorig:Head", "mixamorig:RightHand"
world = body.matrix_world
names = {g.index: g.name for g in body.vertex_groups}
bm = bmesh.new()
bm.from_mesh(body.data)
bm.transform(world)
skin = BVHTree.FromBMesh(bm)
tree = KDTree(len(bm.verts))
for v in bm.verts:
    tree.insert(v.co, v.index)
tree.balance()

parts = {key: bmesh.new() for key in ("dark", "steel", "light")}
# Whose each vertex is, in the order they are made: the piece's weights whole, so no chip bends.
owners = {key: [] for key in parts}


def piece(key, weights, centre, size, turn):
    blib.box(parts[key], centre, size, turn)
    owners[key] += [weights] * 8


def frame(up, front):
    """Axes of a chip: x across, y up its length, z out of its face."""
    up = up.normalized()
    front = (front - up * front.dot(up)).normalized()
    return Matrix((up.cross(front), up, front)).transposed()


def chip(weights, at, turn, width, length, thick, light, pins=True, plate=False):
    across, up, front = turn.col[0], turn.col[1], turn.col[2]
    piece("dark", weights, at, (width, length, thick), turn)
    # A steel plate behind it, wider all round: its outline on a dark wall.
    if plate:
        piece("steel", weights, at - front * thick * 0.42, (width * 1.16, length * 1.08, thick * 0.3), turn)
    # A step on its top end and its light on the face, near that end.
    piece("dark", weights, at + up * (length * 0.5 + thick * 0.2), (width * 0.72, thick * 0.5, thick * 0.8), turn)
    piece("light", weights, at + up * length * 0.24 + front * thick * 0.5, (light, light, 0.004), turn)
    if pins:
        for k in range(4):
            piece("steel", weights, at - up * (length * 0.5 + 0.005) + across * width * (k - 1.5) * 0.21, (width * 0.1, 0.012, 0.004), turn)


# --- the fan: two rows round a centre behind her ears, leaning back so the game's camera sees it whole
CENTRE = Vector((0.0, 0.045, 1.445))
LEAN = math.radians(24.0)
rise = Vector((0.0, math.sin(LEAN), math.cos(LEAN)))
face_way = Vector((0.0, -math.cos(LEAN), math.sin(LEAN)))
side = Vector((1.0, 0.0, 0.0))
head = {HEAD: 1.0}
# How many, the spread each side of straight up (degrees), the chip's middle's radius, its width, length, light, how far forward.
ROWS = [(17, 114.0, 0.325, 0.052, 0.104, 0.027, 0.0), (12, 104.0, 0.205, 0.034, 0.060, 0.016, 0.014)]
for count, spread, radius, width, length, light, forward in ROWS:
    for k in range(count):
        angle = math.radians(-spread + 2.0 * spread * k / (count - 1))
        way = side * math.sin(angle) + rise * math.cos(angle)
        turn = frame(way, face_way)
        middle = CENTRE + way * radius + face_way * forward
        chip(head, middle, turn, width, length, 0.02, light, pins=False)
        foot = radius - length * 0.5
        # The adapter: a socket under the chip, a neck, a steel root in her hair.
        piece("steel", head, CENTRE + way * (foot - 0.010) + face_way * forward, (width * 0.55, 0.020, 0.014), turn)
        piece("steel", head, CENTRE + way * (foot - 0.032) + face_way * forward, (width * 0.34, 0.03, 0.010), turn)
        root = 0.085
        piece("dark", head, CENTRE + way * ((foot - 0.04 + root) * 0.5) + face_way * forward, (0.009, max(foot - 0.04 - root, 0.01), 0.009), turn)
# The band the roots stand in, round the back of her head.
for k in range(24):
    angle = math.radians(-118.0 + 236.0 * (k + 0.5) / 24)
    way = side * math.sin(angle) + rise * math.cos(angle)
    piece("steel", head, CENTRE + way * 0.118 + face_way * 0.004, (0.026, 0.016, 0.026), frame(way, face_way))

# --- a chip in every pocket: the pockets' rows of her apron (heights, half widths), a chip standing on the cloth
POCKETS = [(0.985, 0.118, 4), (0.855, 0.138, 5), (0.728, 0.145, 5), (0.592, 0.145, 5), (0.462, 0.145, 5)]
missed = 0
for height, half, count in POCKETS:
    for k in range(count):
        x = -half + 2.0 * half * k / (count - 1)
        hit, normal, _, _ = skin.ray_cast(Vector((x, -1.0, height)), Vector((0.0, 1.0, 0.0)))
        if hit is None:
            missed += 1
            continue
        _, index, _ = tree.find(hit)
        own = {names[g.group]: g.weight for g in body.data.vertices[index].groups if g.weight > 0.01}
        whole = sum(own.values())
        normal = (normal + Vector((0.0, -1.0, 0.0))).normalized()
        turn = frame(Vector((0.0, 0.0, 1.0)), normal)
        chip({b: w / whole for b, w in own.items()}, hit + normal * 0.006, turn, 0.038, 0.056, 0.016, 0.016)

# --- the one she holds up: flat between her thumb and the first fingers, its lower end inside her hand
hand = [body.matrix_world @ v.co for v in body.data.vertices if sum(g.weight for g in v.groups if names[g.group].startswith(HAND)) > 0.5]
# Her hand at rest: along the fingers' roots, out of the palm, across to the thumb.
ALONG, PALM, ACROSS = Vector((-0.42, -0.42, -0.80)).normalized(), Vector((0.864, 0.083, -0.494)).normalized(), Vector((0.268, -0.904, 0.323)).normalized()
# The fingers' ends lean this much out of the palm (GRIP's two turns).
CURL = math.radians(65.0)
up, face = ALONG * math.cos(CURL) + PALM * math.sin(CURL), PALM * math.cos(CURL) - ALONG * math.sin(CURL)
tips = max(p.dot(up) for p in hand)
ends = [p for p in hand if p.dot(up) > tips - 0.012]
LONG, THICK, INSIDE = 0.108, 0.016, 0.044
pads = max(p.dot(face) for p in ends)
middle = sum((p.dot(ACROSS) for p in ends)) / len(ends) + 0.012
at = up * (tips - INSIDE + LONG * 0.5) + face * (pads + THICK * 0.5 - 0.002) + ACROSS * middle
print("HELD tips %.3f pads %.3f across %.3f" % (tips, pads, middle))
chip({HAND: 1.0}, at, frame(up, face), 0.062, LONG, THICK, 0.034, plate=True)
piece("light", {HAND: 1.0}, at + up * LONG * 0.24 - face * (THICK * 0.5 + 0.001), (0.034, 0.034, 0.004), frame(up, face))

mats = {"dark": blib.material("t118_dark", (0.095, 0.097, 0.105), 0.0, 0.7), "steel": blib.material("t118_steel", (0.5, 0.51, 0.53), 0.0, 0.6),
        "light": blib.material("t118_light", (0.96, 0.96, 0.96), 0.0, 0.6)}
made = []
for key in parts:
    ob = blib.new_object("Chips" + key.capitalize(), parts[key], [mats[key]])
    blib.finish(ob)
    ob.parent = arm
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    for v, weights in zip(ob.data.vertices, owners[key]):
        for bone, value in weights.items():
            (ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)).add([v.index], value, "REPLACE")
    made.append(ob)
blib.export(os.path.join(out, "props.glb"), made)
json.dump({"meshes": [ob.name for ob in made]}, open(os.path.join(out, "spec.json"), "w"), indent=1)
print("DONE", {ob.name: sum(len(p.vertices) - 2 for p in ob.data.polygons) for ob in made}, "MISSED", missed)
