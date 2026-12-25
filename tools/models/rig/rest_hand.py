# Task 118 (the author: «что у него с рукой?»): a hanging hand at rest. Meshy's rigs have no finger bones and its hands
# stand open, the fingers fanned, the thumb out. This closes both a little in the glb itself: the fingers turned toward
# the palm about the knuckles and the middle joints and drawn together, the thumb laid along them. A fist round a held
# thing is fist.py's.
#   .venv/Scripts/python.exe tools/models/rig/rest_hand.py <in.glb> <out.glb> <Left|Right|both>
#       [--knuckle-deg A] [--middle-deg A] [--together S] [--thumb-deg A] [--thumb M] [--normal X,Z]
#       [--thumb-spread M] [--thumb-over A] [--thumb-root M]
import argparse
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from fist import _axis_turn, _frame, _smooth  # noqa: E402
from gltf_edit import Glb  # noqa: E402

# The joints along the hand, shares of its length from the wrist: Meshy's hands all alike.
THUMB_ROOT, KNUCKLE, MIDDLE = 0.27, 0.53, 0.74
# A turn's ramp each side of its joint (m).
RAMP = 0.014


def rest(glb, side, args):
    skin = glb.js['skins'][0]
    names = [glb.js['nodes'][j]['name'] for j in skin['joints']]
    hand = names.index('mixamorig:%sHand' % side)
    to_hand = glb.read(skin['inverseBindMatrices']).reshape(-1, 4, 4)[hand].T
    from_hand = np.linalg.inv(to_hand)
    attrs = glb.js['meshes'][0]['primitives'][0]['attributes']
    v = glb.read(attrs['POSITION'])
    held = np.where(glb.read(attrs['JOINTS_0']).astype(int) == hand, glb.read(attrs['WEIGHTS_0']), 0).sum(1) > 0.5
    at = (to_hand @ np.c_[v, np.ones(len(v))].T).T[:, :3]
    length = at[held, 1].max()
    spread, normal, _ = _frame(at[held], length, [float(x) for x in args.normal.split(',')] if args.normal else None)
    along, out, across = at[:, 1], at @ normal, at @ spread
    knuckle, middle = KNUCKLE * length, MIDDLE * length
    # The thumb stands out of the palm's plane below the fingers' middle joints.
    thumb = np.maximum(_smooth(args.thumb - 0.010, args.thumb + 0.010, out), _smooth(args.thumb_spread - 0.006, args.thumb_spread + 0.006, across)) * (along < middle) * held
    finger = (1.0 - thumb) * held
    by_knuckle = _smooth(knuckle - RAMP, knuckle + RAMP, along) * finger
    by_middle = _smooth(middle - RAMP, middle + RAMP, along) * finger

    def pivot(y):
        row = held & (np.abs(along - y) < 0.012) & (thumb < 0.1)
        return np.array([0.0, y, 0.0]) + normal * np.median(out[row]), np.median(across[row])

    (p_knuckle, _), (p_middle, centre) = pivot(knuckle), pivot(middle)
    p_thumb = normal * min(args.thumb, 0.034) * 0.5 + spread * args.thumb_root + np.array([0.0, THUMB_ROOT * length, 0.0])
    axis = np.cross([0.0, 1.0, 0.0], normal)
    by_thumb = thumb * _smooth(-0.01, 0.03, along - p_thumb[1])
    new, turns = at.copy(), {}
    new -= np.outer((across - centre) * _smooth(knuckle, length, along) * finger * args.together, spread)
    for i in np.flatnonzero((by_knuckle > 0.0) | (by_thumb > 0.0)):
        first = _axis_turn(axis, np.radians(args.knuckle_deg) * by_knuckle[i])
        second = _axis_turn(axis, np.radians(args.middle_deg) * by_middle[i])
        own = _axis_turn(axis, -np.radians(args.thumb_deg) * by_thumb[i]) @ _axis_turn(np.cross(spread, normal), np.radians(args.thumb_over) * by_thumb[i])
        spot = p_middle + second @ (new[i] - p_middle)
        spot = p_knuckle + first @ (spot - p_knuckle)
        new[i] = p_thumb + own @ (spot - p_thumb)
        turns[i] = own @ first @ second
    moved = np.array(sorted(turns))
    glb.write_rows(attrs['POSITION'], moved, (from_hand @ np.c_[new[moved], np.ones(len(moved))].T).T[:, :3])
    for name in ('NORMAL', 'TANGENT'):
        if name in attrs:
            rows = glb.read(attrs[name])
            for i in moved:
                way = from_hand[:3, :3] @ turns[i] @ to_hand[:3, :3] @ rows[i, :3]
                rows[i, :3] = way / max(np.linalg.norm(way), 1e-9)
            glb.write_rows(attrs[name], moved, rows[moved])
    every = glb.read(attrs['POSITION'])
    box = glb.js['accessors'][attrs['POSITION']]
    box['min'], box['max'] = [[float(x) for x in edge] for edge in (every.min(0), every.max(0))]
    print('%s hand %.3f m long, %d vertices turned of %d' % (side, length, len(moved), held.sum()))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('side', choices=('Left', 'Right', 'both'))
    ap.add_argument('--knuckle-deg', type=float, default=26.0)
    ap.add_argument('--middle-deg', type=float, default=42.0)
    ap.add_argument('--together', type=float, default=0.4, help='the fanned fingers drawn to their middle by this share at the tips (0..1)')
    ap.add_argument('--thumb-deg', type=float, default=26.0)
    ap.add_argument('--thumb', type=float, default=0.034, help='a vertex this far out of the palm (m) is the thumb')
    ap.add_argument('--thumb-spread', type=float, default=1.0, help='a vertex this far to the thumb across the fingers (m) is the thumb')
    ap.add_argument('--thumb-over', type=float, default=0.0, help='the thumb turned before the fingers, to hold a thing with them (degrees)')
    ap.add_argument('--thumb-root', type=float, default=0.0, help="the thumb's root across the fingers (m)")
    ap.add_argument('--normal', default='', help="the palm's way x,z in the hand bone's frame (the fingers' widest way misses it on some gloves)")
    args = ap.parse_args()
    glb = Glb(args.src)
    for side in ('Left', 'Right') if args.side == 'both' else (args.side,):
        rest(glb, side, args)
    glb.save(args.out)


if __name__ == '__main__':
    main()
