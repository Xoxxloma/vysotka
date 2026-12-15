# Task 28, section 2 (the lead after dev1's sheet: the fixer's pack stretched
# +318 %, its lamp box and hose pulled by a thigh): the pack with its antennas
# held whole by Spine2. Every mesh island but the body: behind the back and
# above 0.55 m, or wholly over the head's top - Spine2 alone; a hose island at
# the crotch held by a thigh - the hips alone (rigid, not torn by the legs).
# Only JOINTS_0/WEIGHTS_0 change; meshes, emission, skeleton byte for byte.
#   .venv/Scripts/python.exe tools/models/rig/fixer_pack.py <in glb> <out glb> <plot.png>
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb
from mesh_islands import islands

src, out, plot = sys.argv[1], sys.argv[2], sys.argv[3]
glb = Glb(src)
names = [glb.js['nodes'][j]['name'].replace('mixamorig:', '') for j in glb.js['skins'][0]['joints']]
spine2 = names.index('Spine2')
hips = names.index('Hips')
ibm = glb.read(glb.js['skins'][0]['inverseBindMatrices']).reshape(-1, 4, 4)
head_top = np.linalg.inv(ibm[names.index('HeadTop_End')].T)[1, 3]
print('head top at', round(head_top, 3))
moved = []
for a, v, jt, wt, labels in islands(glb):
    own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
    ids, counts = np.unique(labels, return_counts=True)
    body = ids[np.argmax(counts)]
    to_spine, to_hips = [], []
    for i in ids:
        if i == body:
            continue
        rows = np.nonzero(labels == i)[0]
        p = v[rows]
        centre = p.mean(axis=0)
        thigh = np.mean([names[o].endswith('UpLeg') for o in own[rows]]) > 0.5
        if p[:, 1].min() > head_top - 0.02 or (centre[2] < -0.01 and p[:, 1].max() > 0.55):
            to_spine.append(rows)
            label = 'Spine2'
        elif thigh and centre[1] < 0.9:
            to_hips.append(rows)
            label = 'Hips'
        else:
            continue
        held = ', '.join(sorted({names[o] for o in own[rows]}))
        print(f'  island {i}: {len(rows)} verts y {p[:,1].min():.2f}..{p[:,1].max():.2f} z {p[:,2].min():.2f}..{p[:,2].max():.2f} [{held}] -> {label}')
    # The antennas' feet merged into the body over the head, held by the shoulders.
    feet = np.nonzero((labels == body) & (v[:, 1] > head_top + 0.03)
                      & np.array([not names[o].startswith(('Head', 'Neck', 'headfront')) for o in own]))[0]
    if len(feet):
        p = v[feet]
        print(f'  body over the head (not the head): {len(feet)} verts x {p[:,0].min():.2f}..{p[:,0].max():.2f} '
              f'y {p[:,1].min():.2f}..{p[:,1].max():.2f} [{", ".join(sorted({names[o] for o in own[feet]}))}] -> Spine2')
        to_spine.append(feet)
    for group, joint in ((to_spine, spine2), (to_hips, hips)):
        if group:
            rows = np.concatenate(group)
            glb.write_rows(a['JOINTS_0'], rows, [[joint, 0, 0, 0]] * len(rows))
            glb.write_rows(a['WEIGHTS_0'], rows, [[1.0, 0.0, 0.0, 0.0]] * len(rows))
            moved.append((v[rows], joint))
glb.save(out)
print('saved', out, 'moved', sum(len(m[0]) for m in moved), 'verts')

import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
allv = np.concatenate([p[1] for p in islands(glb)])
fig, axes = plt.subplots(1, 2, figsize=(12, 7))
for ax, (i, j, title) in zip(axes, ((0, 1, 'front'), (2, 1, 'side (front +z)'))):
    ax.scatter(allv[:, i], allv[:, j], s=0.2, c='0.75')
    for points, joint in moved:
        ax.scatter(points[:, i], points[:, j], s=0.8, c='tab:blue' if joint == spine2 else 'tab:red')
    ax.set_aspect('equal')
    ax.set_title(title + ': blue -> Spine2, red -> Hips')
fig.tight_layout()
fig.savefig(plot, dpi=70)
