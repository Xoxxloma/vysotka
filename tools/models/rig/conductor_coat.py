"""The conductor's tailcoat on bones of its own: the auto-rig hung it on his shins, feet and a hand.
  python tools/models/rig/conductor_coat.py <in fixed.glb> <out.glb>
COLUMNS x SEGMENTS short bones Coat<column>_<segment> under the hips, round his back from the left
front edge to the right one; +Y of each runs down the cloth, +Z out of it. Every vertex of the coat
below the waist goes to them (two columns x two segments), blended into the hips at the waist; the
trousers keep their own weights. The old bones, their rest and the walk stay as they are.
"""
import heapq
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from gltf_edit import Glb  # noqa: E402

# Degrees round him: 0 his back, + his left.
COLUMNS = [115.0, 66.0, 22.0, -22.0, -66.0, -115.0]
# The segments' heads (m) and the hem.
LEVELS = [1.05, 0.74, 0.42, 0.04]
CENTRE_Z = 0.15
# The seed: below it the coat and the trousers do not touch.
CUT = 0.88
WAIST = 1.2
# Half the height a joint is blended over (m).
SOFT = 0.09


def components(count, edges):
    parent = np.arange(count)

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for a, b in edges:
        parent[find(a)] = find(b)
    return np.array([find(i) for i in range(count)])


def nearest_seed(points, near, seeds):
    """The label of the seed nearest over the mesh's edges."""
    far = np.full(len(points), np.inf)
    label = np.full(len(points), -1)
    heap = []
    for index, mark in seeds.items():
        far[index] = 0.0
        label[index] = mark
        heap.append((0.0, index))
    heapq.heapify(heap)
    while heap:
        d, i = heapq.heappop(heap)
        if d > far[i]:
            continue
        for k in near[i]:
            to = d + float(np.linalg.norm(points[i] - points[k]))
            if to < far[k]:
                far[k] = to
                label[k] = label[i]
                heapq.heappush(heap, (to, k))
    return label


def smooth(x):
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


def main(source, out):
    g = Glb(source)
    prim = g.js['meshes'][0]['primitives'][0]
    P = g.read(prim['attributes']['POSITION'])
    F = g.read(prim['indices']).astype(int).reshape(-1, 3)
    names = [g.js['nodes'][j]['name'].replace('mixamorig:', '') for j in g.js['skins'][0]['joints']]
    J = g.read(prim['attributes']['JOINTS_0']).astype(int)
    W = g.read(prim['attributes']['WEIGHTS_0'])
    points, weld = np.unique(np.round(P, 5), axis=0, return_inverse=True)
    weld = weld.ravel()
    T = weld[F]
    edges = np.unique(np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), axis=1), axis=0)
    near = [[] for _ in points]
    for a, b in edges:
        near[a].append(b)
        near[b].append(a)
    # Below CUT: the legs are the parts whose cross-section stays inside the coat's.
    low = points[:, 1] < CUT
    part = components(len(points), [e for e in edges if low[e[0]] and low[e[1]]])
    seeds = {}
    for label in np.unique(part[low]):
        ids = np.where(low & (part == label))[0]
        # A leg reaches the toes in front and never the coat's width.
        coat = np.abs(points[ids, 0]).max() > 0.2
        print('part below the cut', len(ids), 'coat' if coat else 'trousers', points[ids].min(0).round(2), points[ids].max(0).round(2))
        for i in ids:
            seeds[i] = 1 if coat else 0
    # The torso is the hips' too: above the waist nobody's.
    mark = nearest_seed(points, near, seeds)
    hands = np.zeros(len(points), bool)
    arm = np.isin(J, [k for k, n in enumerate(names) if 'Arm' in n or 'Hand' in n])
    held = (W * arm).sum(1)
    for v, i in enumerate(weld):
        if held[v] > 0.5 and points[i, 1] > 0.9 and abs(points[i, 0]) > 0.24:
            hands[i] = True
    coat = (mark == 1) & (points[:, 1] < WAIST) & ~hands
    print('coat vertices', int(coat.sum()), 'of', len(points))

    # The bones: each column's line down the cloth (its outer side).
    angle = np.degrees(np.arctan2(points[:, 0], -(points[:, 2] - CENTRE_Z)))
    radius = np.hypot(points[:, 0], points[:, 2] - CENTRE_Z)
    hips = g.node_named('mixamorig:Hips')
    index = {}
    for c, a in enumerate(COLUMNS):
        way = np.array([np.sin(np.radians(a)), 0.0, -np.cos(np.radians(a))])
        line = []
        for y in LEVELS:
            close = coat & (np.abs(points[:, 1] - y) < 0.09) & (np.abs((angle - a + 180) % 360 - 180) < 14)
            r = float(np.median(radius[close])) if close.any() else line[-1][3]
            line.append((*(way * r + np.array([0.0, y, CENTRE_Z])), r))
        spots = [np.array(p[:3]) for p in line]
        parent = hips
        for s in range(len(LEVELS) - 1):
            y = spots[s + 1] - spots[s]
            y /= np.linalg.norm(y)
            z = way - y * way.dot(y)
            z /= np.linalg.norm(z)
            m = np.eye(4)
            m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = np.cross(y, z), y, z, spots[s]
            index[c, s] = g.add_joint(f'Coat{c}_{s}', parent, m)
            parent = g.node_named(f'Coat{c}_{s}')
        print('column', c, a, 'r', [round(p[3], 3) for p in line])

    # The weights of the welded points.
    count = len(g.js['skins'][0]['joints'])
    full = np.zeros((len(points), count))
    seen = np.zeros(len(points))
    for v, i in enumerate(weld):
        for k in range(4):
            full[i, J[v, k]] += W[v, k]
        seen[i] += 1
    full /= seen[:, None]
    hip = names.index('Hips')
    order = np.array(COLUMNS[::-1])
    for i in np.where(coat)[0]:
        y = points[i, 1]
        a = float(np.clip(angle[i], order[0], order[-1]))
        k = int(np.clip(np.searchsorted(order, a) - 1, 0, len(order) - 2))
        t = (a - order[k]) / (order[k + 1] - order[k])
        around = {len(order) - 1 - k: 1 - t, len(order) - 2 - k: t}
        down = [1.0, 0.0, 0.0]
        for s in (1, 2):
            into = smooth((LEVELS[s] + SOFT - y) / (2 * SOFT))
            down[s] = down[s - 1] * into
            down[s - 1] *= 1 - into
        hang = smooth((WAIST - y) / (WAIST - 0.98))
        row = np.zeros(count)
        row[hip] = 1 - hang
        for c, wc in around.items():
            for s, ws in enumerate(down):
                row[index[c, s]] += hang * wc * ws
        full[i] = row
    # The seam of the coat and the trousers under the waistcoat: no step in it.
    band = np.where((points[:, 1] > 0.86) & (points[:, 1] < 1.26) & ~hands & (np.abs(points[:, 0]) < 0.24))[0]
    for _ in range(6):
        mixed = np.array([0.5 * full[i] + 0.5 * full[near[i]].mean(0) for i in band])
        full[band] = mixed
    # No arm bone holds anything under the waist but the arms.
    legs = np.where((points[:, 1] < WAIST) & ~hands)[0]
    arms = [k for k, n in enumerate(names) if 'Arm' in n or 'Hand' in n or 'Shoulder' in n]
    full[np.ix_(legs, arms)] = 0.0
    changed = np.zeros(len(points), bool)
    changed[legs] = True
    changed[band] = True
    rows = np.where(changed[weld])[0]
    nj, nw = [], []
    for v in rows:
        row = full[weld[v]]
        top = np.argsort(row)[::-1][:4]
        w = row[top] / row[top].sum()
        nj.append(top)
        nw.append(w)
    g.write_rows(prim['attributes']['JOINTS_0'], rows, np.array(nj))
    g.write_rows(prim['attributes']['WEIGHTS_0'], rows, np.array(nw))
    g.save(out)
    print('WROTE', out, 'joints', count)


if __name__ == '__main__':
    main(*sys.argv[1:3])
