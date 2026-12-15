# Task 28: where the hands are (the vertices a hand bone moves: their middle and
# principal axes) and the back's pack (vertices behind the spine), in Blender world.
#   blender -b --factory-startup -P measure.py -- <glb>
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
import blib  # noqa: E402

src = sys.argv[sys.argv.index("--") + 1]
arm, body = blib.load(src)
P = np.array([body.matrix_world @ v.co for v in body.data.vertices])
groups = {g.index: g.name for g in body.vertex_groups}
W = {}
for v in body.data.vertices:
    for g in v.groups:
        W.setdefault(groups[g.group], {})[v.index] = g.weight


def region(names, least=0.5):
    idx = set()
    for name in names:
        for i, w in W.get(name, {}).items():
            if w >= least:
                idx.add(i)
    return np.array(sorted(idx))


for side in ("Right", "Left"):
    idx = region([f"mixamorig:{side}Hand"] + [n for n in W if n.startswith(f"mixamorig:{side}Hand")])
    pts = P[idx]
    c = pts.mean(0)
    u, s, vt = np.linalg.svd(pts - c, full_matrices=False)
    head, tail, _ = blib.bone_world(arm, f"mixamorig:{side}Hand")
    print(f"HAND {side} n={len(idx)} centre={np.round(c, 3).tolist()} spread={np.round(s / np.sqrt(len(idx)), 3).tolist()}")
    for k in range(3):
        print(f"  axis{k} {np.round(vt[k], 3).tolist()}")
    print(f"  bone head={[round(x, 3) for x in head]} tail={[round(x, 3) for x in tail]}")
    lo, hi = pts.min(0), pts.max(0)
    print(f"  box {np.round(lo, 3).tolist()} .. {np.round(hi, 3).tolist()}")
    fa = region([f"mixamorig:{side}ForeArm"])
    print(f"  forearm n={len(fa)} box {np.round(P[fa].min(0), 3).tolist()} .. {np.round(P[fa].max(0), 3).tolist()}")
spine = [n for n in W if "Spine" in n]
for name in spine:
    idx = region([name], 0.9)
    if len(idx) == 0:
        continue
    back = idx[P[idx][:, 1] > 0.08]
    if len(back):
        print(f"BACK {name} n={len(back)} box {np.round(P[back].min(0), 3).tolist()} .. {np.round(P[back].max(0), 3).tolist()}")
print("BODY box", np.round(P.min(0), 3).tolist(), np.round(P.max(0), 3).tolist())
