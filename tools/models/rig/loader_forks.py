# Task 28, section 2: the loader's forks get bones of their own. Each fork (the
# mast down from the hand and the tine forward along the floor) is held whole
# by LeftFork / RightFork - children of the hands, their heads at the mast's
# top, their axes the model's - so the game can tilt (lower, the ram) and
# slide (lift) them. Everything else stays byte for byte.
#   .venv/Scripts/python.exe tools/models/rig/loader_forks.py <in fixed.glb> <out fixed_t28.glb> <plot.png>
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb

src, out, plot = sys.argv[1], sys.argv[2], sys.argv[3]
glb = Glb(src)
js = glb.js
skin = js['skins'][0]
names = [js['nodes'][j]['name'] for j in skin['joints']]
ibm = glb.read(skin['inverseBindMatrices']).reshape(-1, 4, 4)
place = {n.replace(':', '_'): np.linalg.inv(ibm[k].T)[:3, 3] for k, n in enumerate(names)}
mesh_world = glb.world(glb.mesh_node())

# The vertices (mesh space) and their weights, primitive by primitive.
prims = []
for mesh in js['meshes']:
    for prim in mesh['primitives']:
        a = prim['attributes']
        prims.append((a, glb.read(a['POSITION']), glb.read(a['JOINTS_0']).astype(int), glb.read(a['WEIGHTS_0'])))

# Sanity: the old binds match the nodes' rest (so new joints may be put by the nodes).
for joint in ('mixamorig:LeftHand', 'mixamorig:RightHand'):
    k = names.index(joint)
    expect = np.linalg.inv(glb.world(skin['joints'][k])) @ mesh_world
    print(joint, 'bind matches rest:', np.allclose(expect, ibm[k].T, atol=1e-4))

forks = {}
for side, sign in (('Left', 1.0), ('Right', -1.0)):
    hand = place[f'mixamorig_{side}Hand']
    picked = []
    for a, v, jt, wt in prims:
        own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
        side_arm = np.array([names[o].startswith(f'mixamorig:{side}') and any(p in names[o] for p in ('ForeArm', 'Hand')) for o in own])
        below = v[:, 1] < hand[1] - 0.06
        outward = v[:, 0] * sign > abs(hand[0]) - 0.35
        picked.append(side_arm & below & outward)
    allv = np.concatenate([p[1][m] for p, m in zip(prims, picked)])
    top = allv[allv[:, 1] > np.percentile(allv[:, 1], 90)]
    head = np.array([np.median(top[:, 0]), allv[:, 1].max(), np.median(top[:, 2])])
    print(side, 'fork verts', len(allv), 'x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f' % (
        allv[:, 0].min(), allv[:, 0].max(), allv[:, 1].min(), allv[:, 1].max(), allv[:, 2].min(), allv[:, 2].max()),
        'head', head.round(3))
    forks[side] = (picked, head)

# The joints: their world rest = the mesh's frame moved to the head (axes the model's).
joint_of = {}
for side, (picked, head) in forks.items():
    world = mesh_world.copy()
    world[:3, 3] = (mesh_world @ np.append(head, 1.0))[:3]
    parent = glb.node_named(f'mixamorig:{side}Hand')
    joint_of[side] = glb.add_joint(f'{side}Fork', parent, world)
    print(side, 'joint index', joint_of[side])

# Re-weight: each fork's vertices wholly to its joint.
for side, (picked, head) in forks.items():
    for (a, v, jt, wt), mask in zip(prims, picked):
        rows = np.nonzero(mask)[0]
        if len(rows) == 0:
            continue
        glb.write_rows(a['JOINTS_0'], rows, [[joint_of[side], 0, 0, 0]] * len(rows))
        glb.write_rows(a['WEIGHTS_0'], rows, [[1.0, 0.0, 0.0, 0.0]] * len(rows))
glb.save(out)
print('saved', out)

# A look: the forks' vertices over the rest of the body, three views.
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
fig, axes = plt.subplots(1, 3, figsize=(18, 7))
body = np.concatenate([p[1] for p in prims])
for ax, (i, j, title) in zip(axes, ((0, 1, 'front'), (2, 1, 'side (front +z)'), (0, 2, 'above (front +z)'))):
    ax.scatter(body[:, i], body[:, j], s=0.2, c='0.75')
    for side, colour in (('Left', 'tab:orange'), ('Right', 'tab:green')):
        picked, head = forks[side]
        fv = np.concatenate([p[1][m] for p, m in zip(prims, picked)])
        ax.scatter(fv[:, i], fv[:, j], s=0.6, c=colour)
        ax.plot(head[i], head[j], 'k*', ms=12)
    ax.set_aspect('equal')
    ax.set_title(title)
fig.tight_layout()
fig.savefig(plot, dpi=70)
