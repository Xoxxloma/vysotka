# Task 28, section 2: every vertex of a model's body (material 0) inside a box
# (mesh units), optionally only those some joints held, put wholly on one joint
# - a pack or tanks behind a back that the auto-rig hung on the head or a thigh.
# Only JOINTS_0/WEIGHTS_0 change.
#   .venv/Scripts/python.exe tools/models/rig/box_to_bone.py <in> <out> --box x0 x1 y0 y1 z0 z1 --bone Spine2 [--from Head,Neck]
import argparse
import sys
from collections import Counter
from pathlib import Path

import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb

ap = argparse.ArgumentParser()
ap.add_argument('src')
ap.add_argument('out')
ap.add_argument('--box', type=float, nargs=6, required=True)
ap.add_argument('--bone', required=True)
ap.add_argument('--from', dest='source', default='', help='only vertices these joints held most')
ap.add_argument('--mesh', default='', help='only this mesh (by name)')
ap.add_argument('--cut', default='', help='cut the triangles joining the moved vertices to vertices these joints hold most (glue)')
args = ap.parse_args()
glb = Glb(args.src)
names = [glb.js['nodes'][j]['name'].replace('mixamorig:', '') for j in glb.js['skins'][0]['joints']]
target = names.index(args.bone)
source = {names.index(n) for n in args.source.split(',') if n}
cut = {names.index(n) for n in args.cut.split(',') if n}
x0, x1, y0, y1, z0, z1 = args.box
total = 0
for mesh in glb.js['meshes']:
    if args.mesh and mesh.get('name') != args.mesh:
        continue
    for prim in mesh['primitives']:
        a = prim['attributes']
        v = glb.read(a['POSITION'])
        jt = glb.read(a['JOINTS_0']).astype(int)
        wt = glb.read(a['WEIGHTS_0'])
        own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
        inside = (v[:, 0] >= x0) & (v[:, 0] <= x1) & (v[:, 1] >= y0) & (v[:, 1] <= y1) & (v[:, 2] >= z0) & (v[:, 2] <= z1)
        if source:
            inside &= np.isin(own, list(source))
        rows = np.nonzero(inside)[0]
        if len(rows) == 0:
            continue
        print(f'{mesh.get("name")}: {len(rows)} verts, were held by', Counter(names[o] for o in own[rows]).most_common(6))
        glb.write_rows(a['JOINTS_0'], rows, [[target, 0, 0, 0]] * len(rows))
        glb.write_rows(a['WEIGHTS_0'], rows, [[1.0, 0.0, 0.0, 0.0]] * len(rows))
        total += len(rows)
        if cut and 'indices' in prim:
            tri = glb.read(prim['indices']).astype(int).reshape(-1, 3)
            joined = inside[tri].any(axis=1) & np.isin(own, list(cut))[tri].any(axis=1) & ~inside[tri].all(axis=1)
            keep = tri[~joined].reshape(-1)
            acc = glb.js['accessors'][prim['indices']]
            prim['indices'] = glb.append_accessor(keep, acc['componentType'], 'SCALAR')
            print(f'  glue cut: {joined.sum()} of {len(tri)} triangles')
glb.save(args.out)
print('saved', args.out, total, 'verts on', args.bone)
