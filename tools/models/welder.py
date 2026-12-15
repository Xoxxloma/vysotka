# Task 28, §1: the welder's torch - a gun-grip torch in his right fist (rubber grip,
# a yellow-black collar, a valve block, a bent steel neck, a brass nozzle), rigid to
# mixamorig:RightHand; its hose from the grip's butt along the forearm's back to the
# tanks' foot, skinned hand -> forearm -> arm -> Spine2 (the tanks' bone); the beam's
# point TorchTip at the nozzle's mouth. Exports the props (skinned to the same
# armature) and spec.json for glbtool's inject.
#   blender -b --factory-startup -P welder.py -- <fixed.glb> <out dir>
import json
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

src, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
arm, body = blib.load(src)
HAND = "mixamorig:RightHand"
FOREARM = "mixamorig:RightForeArm"
ARMB = "mixamorig:RightArm"
BACK = "mixamorig:Spine2"

# The fist: the hand's vertices' middle and axes (measure.py).
groups = {g.index: g.name for g in body.vertex_groups}
pts = np.array([body.matrix_world @ v.co for v in body.data.vertices if any(groups[g.group].startswith(HAND) and g.weight >= 0.5 for g in v.groups)])
c = Vector(pts.mean(0))
_, _, vt = np.linalg.svd(pts - pts.mean(0), full_matrices=False)
L = Vector(vt[0]) if vt[0][2] < 0 else -Vector(vt[0])          # along the hand, down
W = Vector(vt[1]) if vt[1][1] < 0 else -Vector(vt[1])          # across the palm, forward (-Y)
N = W.cross(L).normalized()

rubber = blib.material("t28_rubber", blib.RUBBER, 0.0, 0.85)
grey = blib.material("t28_grey", blib.GREY, 0.3, 0.6)
steel = blib.material("t28_steel", (0.38, 0.4, 0.42), 0.7, 0.45)
yellow = blib.material("t28_yellow", blib.YELLOW, 0.1, 0.6)
black = blib.material("t28_black", blib.BLACK, 0.1, 0.7)
brass = blib.material("t28_brass", blib.BRASS, 0.6, 0.45)
mats = [rubber, grey, steel, yellow, black, brass]
R, G, S, Y, K, B = range(6)

bm = bmesh.new()
grip = c + L * 0.005
blib.cylinder(bm, grip - W * 0.06, grip + W * 0.07, 0.021, mat=R)
for k in range(4):
    a = grip + W * (0.07 + 0.012 * k)
    blib.cylinder(bm, a, a + W * 0.012, 0.025, mat=Y if k % 2 == 0 else K)
valve = grip + W * 0.125
blib.box(bm, valve, (0.045, 0.045, 0.045), mat=G)
blib.cylinder(bm, valve - L * 0.022, valve - L * 0.05, 0.012, mat=S)
blib.cylinder(bm, valve - L * 0.05, valve - L * 0.06, 0.022, mat=K)
q0 = valve + W * 0.022
q1 = q0 + W * 0.05
q2 = q1 + W * 0.04 + L * 0.03
q3 = q2 + W * 0.025 + L * 0.045
blib.tube_along(bm, [q0, q1, (q1 + q2) / 2 + L * 0.004, q2, q3], 0.012, 10, mat=S)
nozzle = (q3 - q2).normalized()
blib.cylinder(bm, q3, q3 + nozzle * 0.045, 0.019, 0.014, mat=B)
blib.cylinder(bm, q3 + nozzle * 0.045, q3 + nozzle * 0.053, 0.0145, 0.013, mat=K)
tip = q3 + nozzle * 0.053
torch = blib.new_object("Torch", bm, mats)
blib.finish(torch)
blib.bind(torch, arm, HAND)

# The hose: grip's butt, the forearm's back, the elbow, down to the tanks' foot.
fa_head, fa_tail, _ = blib.bone_world(arm, FOREARM)
back = [body.matrix_world @ v.co for v in body.data.vertices if any(groups[g.group] == BACK and g.weight >= 0.9 for g in v.groups) and (body.matrix_world @ v.co).y > 0.08]
foot = min(back, key=lambda p: p.z)
foot_side = Vector((min(-0.12, foot.x), max(p.y for p in back) - 0.05, min(p.z for p in back) + 0.02))
butt = grip - W * 0.065
path = [
    (butt, {HAND: 1.0}),
    (butt - W * 0.03 + Vector((0.0, 0.0, 0.05)), {HAND: 1.0}),
    (fa_tail.lerp(fa_head, 0.25) + Vector((0.0, 0.065, 0.0)), {HAND: 0.3, FOREARM: 0.7}),
    (fa_tail.lerp(fa_head, 0.6) + Vector((0.0, 0.07, 0.0)), {FOREARM: 1.0}),
    (fa_head + Vector((0.0, 0.075, -0.02)), {FOREARM: 0.5, ARMB: 0.5}),
    (fa_head.lerp(foot_side, 0.45) + Vector((0.0, 0.05, -0.04)), {ARMB: 0.4, BACK: 0.6}),
    (fa_head.lerp(foot_side, 0.8) + Vector((0.0, 0.02, -0.02)), {BACK: 1.0}),
    (foot_side, {BACK: 1.0}),
]
# Smooth it: a Catmull-Rom of the path, the weights blended between neighbours.
smooth = []
for i in range(len(path) - 1):
    p0 = path[max(i - 1, 0)][0]
    p1, w1 = path[i]
    p2, w2 = path[i + 1]
    p3 = path[min(i + 2, len(path) - 1)][0]
    for s in range(4):
        t = s / 4
        point = 0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t)
        weights = {k: (1 - t) * w1.get(k, 0.0) + t * w2.get(k, 0.0) for k in set(w1) | set(w2)}
        smooth.append((point, weights))
smooth.append(path[-1])
bm = bmesh.new()
rings = blib.tube_along(bm, [p for p, _ in smooth], 0.014, 10, mat=0)
hose = blib.new_object("TorchHose", bm, [rubber])
blib.finish(hose)
hose.parent = arm
mod = hose.modifiers.new("Armature", "ARMATURE")
mod.object = arm
# Vertices were made ring by ring (10 each), then the two caps reuse the rings.
for v in hose.data.vertices:
    weights = smooth[min(v.index // 10, len(smooth) - 1)][1]
    for bone, value in weights.items():
        if value > 0:
            (hose.vertex_groups.get(bone) or hose.vertex_groups.new(name=bone)).add([v.index], value, "REPLACE")

blib.export(os.path.join(out, "props.glb"), [torch, hose])
spec = {
    "meshes": ["Torch", "TorchHose"],
    "points": [{"name": "TorchTip", "bone": HAND, "position": list(tip), "forward": list(nozzle), "up": list(-L.cross(nozzle).cross(nozzle).normalized())}],
    "tris": {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in (torch, hose)},
}
json.dump(spec, open(os.path.join(out, "spec.json"), "w"), indent=1)
print("DONE", spec["tris"], "tip", [round(x, 3) for x in tip])
