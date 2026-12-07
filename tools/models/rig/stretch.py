# Task 28, section 2: how much a rig stretches the skin in a few made-up poses
# (a joint turned about the model's up or front axis) - each triangle edge's
# length posed / at rest, and where the worst are (the joints holding them).
# A check without Godot of what dev1's sheet measures in clips ("skin +N %").
#   .venv/Scripts/python.exe tools/models/rig/stretch.py <glb> <joint:axis:deg> [...]
#   axis: up (the model's +y), front (+z), side (+x); e.g. mixamorig:Spine:up:25
import sys
from collections import Counter
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb
from skin_eval import worlds, skinned

AXES = {'up': (0, 1, 0), 'front': (0, 0, 1), 'side': (1, 0, 0)}


def rotation(axis, deg):
    axis = np.asarray(axis, float) / np.linalg.norm(axis)
    a = np.radians(deg)
    k = np.array([[0, -axis[2], axis[1]], [axis[2], 0, -axis[0]], [-axis[1], axis[0], 0]])
    return np.eye(3) + np.sin(a) * k + (1 - np.cos(a)) * k @ k


def posed_mats(glb, turns):
    n = len(glb.js['nodes'])
    rest_local = [glb.local(i) for i in range(n)]
    rest_world = worlds(glb, rest_local)
    local = [m.copy() for m in rest_local]
    for name, axis, deg in turns:
        node = glb.node_named(name)
        # The model's axis in the joint's own frame at rest.
        r = rest_world[node][:3, :3]
        r = r / np.linalg.norm(r, axis=0)
        axis_local = np.linalg.inv(r) @ np.asarray(AXES[axis], float)
        turn = np.eye(4)
        turn[:3, :3] = rotation(axis_local, deg)
        local[node] = local[node] @ turn
    w = worlds(glb, local)
    skin = glb.js['skins'][0]
    ibm = glb.read(skin['inverseBindMatrices']).reshape(-1, 4, 4)
    mesh = np.linalg.inv(w[glb.mesh_node()])
    return [mesh @ w[j] @ ibm[k].T for k, j in enumerate(skin['joints'])]


def stretch(glb, turns):
    names = [glb.js['nodes'][j]['name'].replace('mixamorig:', '') for j in glb.js['skins'][0]['joints']]
    mats = posed_mats(glb, turns)
    out = []
    for mesh in glb.js['meshes']:
        for prim in mesh['primitives']:
            a = prim['attributes']
            v = glb.read(a['POSITION'])
            jt = glb.read(a['JOINTS_0']).astype(int)
            wt = glb.read(a['WEIGHTS_0'])
            s = skinned(v, jt, wt, mats)
            tri = glb.read(prim['indices']).astype(int).reshape(-1, 3)
            edges = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
            rest = np.linalg.norm(v[edges[:, 0]] - v[edges[:, 1]], axis=1)
            now = np.linalg.norm(s[edges[:, 0]] - s[edges[:, 1]], axis=1)
            ok = rest > 1e-4
            ratio = now[ok] / rest[ok]
            e = edges[ok]
            own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
            worst = np.argsort(-ratio)[:60]
            where = Counter(f'{names[own[e[k, 0]]]}/{names[own[e[k, 1]]]}' for k in worst).most_common(5)
            out.append((ratio, where, v[e[worst, 0]]))
    return out


if __name__ == '__main__':
    glb = Glb(sys.argv[1])
    for spec in sys.argv[2:]:
        name, axis, deg = spec.rsplit(':', 2)
        for ratio, where, places in stretch(glb, [(name, axis, float(deg))]):
            print(f'{spec:32s} edges >+50 %: {(ratio > 1.5).sum():5d}  >+100 %: {(ratio > 2.0).sum():4d}  max +{(ratio.max() - 1) * 100:.0f} %  '
                  f'worst at y {np.median(places[:, 1]):.2f} z {np.median(places[:, 2]):.2f}: {where}')
