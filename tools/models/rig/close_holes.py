# Task 118 (the lead: «чёрные треугольные дырки у запястий»): Meshy leaves pinholes of three or four edges in a hand's
# skin. This closes them in the glb itself: triangles over each closed loop of open edges no wider than --size, of the
# vertices already there (of a seam's copies the ones whose texture spots lie nearest). A sleeve's end is wider and stays.
#   .venv/Scripts/python.exe tools/models/rig/close_holes.py <in.glb> <out.glb> [--size M] [--joints LeftHand,RightHand,...]
import argparse
import itertools
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb  # noqa: E402

# Vertices this near (m) are one spot of the skin: a texture seam's copies.
SAME = 1e-4
# A loop of more corners is no pinhole.
MOST = 8


def loops(faces):
    """Closed loops of the edges no other face shares, each in the way its lid winds."""
    count = defaultdict(int)
    for a, b, c in faces:
        if len({a, b, c}) == 3:
            for edge in ((a, b), (b, c), (c, a)):
                count[edge] += 1
    after = {b: a for (a, b), n in count.items() if count.get((b, a), 0) < n}
    seen = set()
    for start in list(after):
        loop = []
        spot = start
        while spot is not None and spot not in seen:
            seen.add(spot)
            loop.append(spot)
            spot = after.get(spot)
        if spot == start and len(loop) >= 3:
            yield loop


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('--size', type=float, default=0.02)
    ap.add_argument('--joints', default='LeftHand,RightHand,LeftForeArm,RightForeArm')
    args = ap.parse_args()
    glb = Glb(args.src)
    part = glb.js['meshes'][0]['primitives'][0]
    attrs = part['attributes']
    v, uv = glb.read(attrs['POSITION']), glb.read(attrs['TEXCOORD_0'])
    names = [glb.js['nodes'][j]['name'].split(':')[-1] for j in glb.js['skins'][0]['joints']]
    most = glb.read(attrs['WEIGHTS_0']).argmax(1)
    held = glb.read(attrs['JOINTS_0']).astype(int)[np.arange(len(v)), most]
    wanted = np.isin(held, [i for i, name in enumerate(names) if name in args.joints.split(',')])
    faces = glb.read(part['indices']).astype(int).reshape(-1, 3)
    spots = {}
    of = np.array([spots.setdefault(tuple(np.round(p / SAME).astype(int)), len(spots)) for p in v])
    copies = defaultdict(list)
    for i, spot in enumerate(of):
        copies[spot].append(i)
    lids = []
    for loop in loops(of[faces]):
        at = np.array([v[copies[spot][0]] for spot in loop])
        if len(loop) > MOST or np.ptp(at, axis=0).max() > args.size or not all(wanted[copies[spot][0]] for spot in loop):
            continue
        corners = min(itertools.islice(itertools.product(*[copies[spot] for spot in loop]), 4096), key=lambda row: np.ptp(uv[list(row)], axis=0).sum())
        lids += [(corners[0], corners[k], corners[k + 1]) for k in range(1, len(corners) - 1)]
        print('closed %d corners at %s, %.3f m' % (len(loop), at.mean(0).round(3), np.ptp(at, axis=0).max()))
    if lids:
        kind = glb.js['accessors'][part['indices']]['componentType']
        part['indices'] = glb.append_accessor(np.vstack([faces, lids]), kind, 'SCALAR')
    glb.save(args.out)
    print('%d triangles added' % len(lids))


if __name__ == '__main__':
    main()
