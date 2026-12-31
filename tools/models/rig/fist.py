# Task 40.10 (the author on the tour: «ключ не лежит в руке»): Meshy's rigs have
# no finger bones - a held thing stood by an open hand. This closes a hand into a
# fist in the glb itself: the four fingers' vertices turned toward the palm about
# the knuckles' line (MCP) and again about the middle joints' (PIP), the thumb
# left; a joint <Side>Grip added under the hand in the fist's hole (no vertices of
# its own): its +Y along the hole to the little finger's side, its +X out of the
# palm - the game hangs the held thing on it. Every other node, the old inverse
# binds, the weights and the clips stay byte for byte; the moved vertices' normals
# and tangents turn with them.
#   .venv/Scripts/python.exe tools/models/rig/fist.py <in.glb> <out.glb> <Left|Right> <plot.png>
#       [--mcp Y] [--pip Y] [--mcp-deg A] [--pip-deg A] [--thumb-over A] [--point A]
# Y: metres along the hand's bone from the wrist (its bind frame; the slices this
# prints show where the fingers part); the defaults are the foreman's.
import argparse
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb  # noqa: E402

# A turn's ramp each side of its line (m): the skin over a knuckle bends, not tears.
RAMP = 0.012
# A vertex this far toward the palm's normal from the palm's middle is the thumb's.
THUMB_FROM = 0.045
THUMB_RAMP = 0.02


def _axis_turn(axis, angle):
    axis = axis / np.linalg.norm(axis)
    x, y, z = axis
    c, s = np.cos(angle), np.sin(angle)
    return np.array([
        [c + x * x * (1 - c), x * y * (1 - c) - z * s, x * z * (1 - c) + y * s],
        [y * x * (1 - c) + z * s, c + y * y * (1 - c), y * z * (1 - c) - x * s],
        [z * x * (1 - c) - y * s, z * y * (1 - c) + x * s, c + z * z * (1 - c)],
    ])


def _smooth(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def _frame(hv, length, normal=None):
    """The hand's spread axis (index to little finger: +toward the thumb's side)
    and its palm's normal (toward the thumb's side of the palm), both across the
    bone's +Y: the spread the fingers' widest way across (their tips' quarter),
    or across `normal` given (x and z of the bone's frame, toward the palm) where
    the fingers fan along their curl and the widest way is not their spread."""
    middle = hv[(hv[:, 1] > 0.3 * length) & (hv[:, 1] < 0.65 * length)]
    # The thumb: the hand's middle third, its vertex furthest off the bone.
    off = middle[np.argmax(np.linalg.norm(middle[:, [0, 2]], axis=1))]
    if normal is not None:
        normal = np.array([normal[0], 0.0, normal[1]])
        normal = normal / np.linalg.norm(normal)
        spread = np.cross([0.0, 1.0, 0.0], normal)
    else:
        fingers = hv[hv[:, 1] > 0.75 * length]
        flat = fingers[:, [0, 2]] - fingers[:, [0, 2]].mean(0)
        _, _, vt = np.linalg.svd(flat, full_matrices=False)
        spread = np.array([vt[0, 0], 0.0, vt[0, 1]])
        normal = np.cross(spread, [0.0, 1.0, 0.0])
        if off @ normal < 0:
            normal = -normal
    if off @ spread < 0:
        spread = -spread
    return spread, normal, off


def _index(hv, faces, on_hand, by, thumb_side, above):
    """1 on the finger by the thumb (`thumb_side` along the spread `by`), 0 on the rest: the
    fingers part past `above`, each a piece of the mesh of its own; under that the finger's strip."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    _, weld = np.unique(np.round(hv, 5), axis=0, return_inverse=True)
    weld = weld.ravel()
    past = on_hand & (hv[:, 1] > above)
    inside = faces[past[faces].all(1)]
    edges = weld[np.r_[inside[:, :2], inside[:, 1:]]]
    size = weld.max() + 1
    _, piece = connected_components(coo_matrix((np.ones(len(edges)), (edges[:, 0], edges[:, 1])), shape=(size, size)), directed=False)
    piece = piece[weld]
    fingers = [k for k in np.unique(piece[past]) if (past & (piece == k)).sum() > 60]
    middles = {k: by[past & (piece == k)].mean() for k in fingers}
    own = min(fingers, key=lambda k: abs(middles[k] - thumb_side))
    row = past & (piece == own) & (hv[:, 1] < above + RAMP)
    low, high = by[row].min(), by[row].max()
    print('the index finger: piece of %d at %.3f, %.3f..%.3f' % ((past & (piece == own)).sum(), middles[own], low, high))
    strip = on_hand & ~past & (hv[:, 1] > above - 4 * RAMP) & (by > low - 0.002) & (by < high + 0.002)
    return np.where(past, piece == own, strip).astype(float)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('out')
    ap.add_argument('side')
    ap.add_argument('plot')
    ap.add_argument('--mcp', type=float, default=0.14)
    ap.add_argument('--pip', type=float, default=0.195)
    ap.add_argument('--mcp-deg', type=float, default=80.0)
    ap.add_argument('--pip-deg', type=float, default=95.0)
    ap.add_argument('--normal', type=str, default='', help='the palm normal x,z (the bone frame, toward the palm); default: across the fingers widest way')
    ap.add_argument('--thumb', type=float, default=THUMB_FROM, help='a vertex this far along the normal is the thumb (m)')
    ap.add_argument('--thumb-spread', type=float, default=1.0, help='a vertex this far along the spread (to the index side) is the thumb (m)')
    ap.add_argument('--thumb-over', type=float, default=0.0, help='the thumb laid over the closed fingers: its turn about the hand (degrees)')
    ap.add_argument('--together', type=float, default=0.0, help='the fanned fingers drawn to their middle by this share at the tips (0..1)')
    ap.add_argument('--point', type=float, default=None, help='the index finger left out of the fist, straightened by this at its middle joint (degrees)')
    a = ap.parse_args()
    glb = Glb(a.src)
    js = glb.js
    skin = js['skins'][0]
    names = [js['nodes'][j]['name'] for j in skin['joints']]
    ibm = glb.read(skin['inverseBindMatrices']).reshape(-1, 4, 4)
    hand = names.index('mixamorig:%sHand' % a.side)
    to_hand = ibm[hand].T
    from_hand = np.linalg.inv(to_hand)
    prim = js['meshes'][0]['primitives'][0]
    attrs = prim['attributes']
    v = glb.read(attrs['POSITION'])
    jt = glb.read(attrs['JOINTS_0']).astype(int)
    wt = glb.read(attrs['WEIGHTS_0'])
    w_hand = np.where(jt == hand, wt, 0).sum(1)
    on_hand = w_hand > 0.5
    hv = (to_hand @ np.c_[v, np.ones(len(v))].T).T[:, :3]
    length = hv[on_hand, 1].max()
    given = [float(x) for x in a.normal.split(',')] if a.normal else None
    spread, normal, thumb = _frame(hv[on_hand], length, given)
    thumb_from = a.thumb
    print('hand length %.3f  spread %s  palm normal %s  thumb at %s' % (length, spread.round(2), normal.round(2), thumb.round(3)))
    for y0 in np.arange(0.0, length, 0.01):
        s = on_hand & (hv[:, 1] >= y0) & (hv[:, 1] < y0 + 0.01)
        if s.any():
            n = hv[s] @ normal
            p = hv[s] @ spread
            print('  y %.2f  n %3d  normal %+.3f..%+.3f  spread %+.3f..%+.3f' % (y0, s.sum(), n.min(), n.max(), p.min(), p.max()))
    # The fingers' middle across the palm's normal at each joint: the turns' pivots.
    def pivot(y):
        s = on_hand & (np.abs(hv[:, 1] - y) < 0.01) & (hv @ normal < thumb_from) & (hv @ spread < a.thumb_spread)
        n = hv[s] @ normal
        return np.array([0.0, y, 0.0]) + normal * (n.min() + n.max()) * 0.5
    p_mcp, p_pip = pivot(a.mcp), pivot(a.pip)
    # Fingertips toward the palm: +Y turned toward +normal about the spread axis.
    axis = np.cross([0.0, 1.0, 0.0], normal)
    thumbness = np.maximum(_smooth(thumb_from, thumb_from + THUMB_RAMP, hv @ normal), _smooth(a.thumb_spread, a.thumb_spread + THUMB_RAMP * 0.5, hv @ spread))
    not_thumb = 1.0 - thumbness * (hv[:, 1] < a.mcp + RAMP * 3)
    pointing = np.zeros(len(hv))
    if a.point is not None:
        faces = glb.read(prim['indices']).reshape(-1, 3).astype(int)
        thumb_side = (hv @ spread)[on_hand & (hv @ normal > thumb_from + 0.01)].mean()
        pointing = _index(hv, faces, on_hand & (hv @ normal < thumb_from - 0.02), hv @ spread, thumb_side, a.mcp + RAMP * 1.7)
        not_thumb = not_thumb * (1.0 - pointing)
    w_mcp = _smooth(a.mcp - RAMP, a.mcp + RAMP, hv[:, 1]) * not_thumb * on_hand
    w_pip = _smooth(a.pip - RAMP, a.pip + RAMP, hv[:, 1]) * not_thumb * on_hand
    moved = np.flatnonzero(w_mcp > 0.0)
    new = hv.copy()
    if a.together:
        by = hv @ spread
        middle = np.median(by[on_hand & (np.abs(hv[:, 1] - a.pip) < RAMP) & (not_thumb > 0.9)])
        new -= np.outer((by - middle) * _smooth(a.mcp - RAMP, length, hv[:, 1]) * not_thumb * on_hand * a.together, spread)
    drawn = new.copy()
    turns = {}
    for i in moved:
        r_pip = _axis_turn(axis, np.radians(a.pip_deg) * w_pip[i])
        r_mcp = _axis_turn(axis, np.radians(a.mcp_deg) * w_mcp[i])
        at = p_pip + r_pip @ (drawn[i] - p_pip)
        new[i] = p_mcp + r_mcp @ (at - p_mcp)
        turns[i] = r_mcp @ r_pip
    # The index finger straightened, the thumb over the fist.
    if a.point is not None:
        w_out = _smooth(a.pip - RAMP, a.pip + RAMP, hv[:, 1]) * pointing
        for i in np.flatnonzero(w_out > 0.0):
            turns[i] = _axis_turn(axis, -np.radians(a.point) * w_out[i])
            new[i] = p_pip + turns[i] @ (hv[i] - p_pip)
    if a.thumb_over:
        w_thumb = _smooth(thumb_from - 0.022, thumb_from + 0.004, hv @ normal) * (hv[:, 1] < a.mcp + RAMP * 3) * on_hand * (1.0 - pointing)
        by = hv @ spread
        root = normal * 0.018 + spread * np.median(by[w_thumb > 0.5])
        for i in np.flatnonzero(w_thumb > 0.0):
            over = _axis_turn(np.cross(normal, spread), -np.radians(a.thumb_over) * w_thumb[i])
            new[i] = root + over @ (new[i] - root)
            turns[i] = over @ turns.get(i, np.eye(3))
    moved = np.array(sorted(turns))
    print('vertices turned: %d (of %d on the hand)' % (len(moved), on_hand.sum()))
    # The hole: in front of the palm (past its face, the unmoved skin's furthest
    # along the normal), with the curled fingers beyond it and under it - the point
    # with the most room to the nearest vertex, across the middle two fingers (the
    # thumb sits by the index finger's end).
    across = on_hand & (hv @ normal < thumb_from) & (hv @ spread < a.thumb_spread)
    lo, hi = (hv[across] @ spread).min(), (hv[across] @ spread).max()
    middle = (lo + hi) * 0.5
    keep = on_hand & (np.abs(new @ spread - middle) < (hi - lo) * 0.25)
    curled = keep & (w_mcp > 0.5)
    palm = keep & (w_mcp == 0.0) & (hv @ normal < thumb_from) & (hv @ spread < a.thumb_spread)
    plane = np.c_[new[keep] @ normal, new[keep][:, 1]]
    fingers = np.c_[new[curled] @ normal, new[curled][:, 1]]
    face = np.c_[new[palm] @ normal, new[palm][:, 1]]
    best, room = None, -1.0
    band = 0.012
    for n in np.linspace(p_mcp @ normal - 0.01, p_mcp @ normal + 0.08, 46):
        for y in np.linspace(a.mcp - 0.08, a.mcp + 0.02, 51):
            row_palm = face[np.abs(face[:, 1] - y) < band]
            if len(row_palm) == 0 or n <= row_palm[:, 0].max():
                continue
            row = np.abs(fingers[:, 1] - y) < band
            column = np.abs(fingers[:, 0] - n) < band
            if not (np.any(row & (fingers[:, 0] > n)) and np.any(column & (fingers[:, 1] < y))):
                continue
            d = np.min(np.hypot(plane[:, 0] - n, plane[:, 1] - y))
            if d > room:
                best, room = (n, y), d
    hole = None if best is None else np.array([0.0, best[1], 0.0]) + normal * best[0] + spread * middle
    print('no hole: the hand is half open' if hole is None else 'hole at %s (hand frame), room %.3f m' % (hole.round(3), room))
    # Write the moved vertices (mesh space), their normals and tangents.
    mesh_new = (from_hand @ np.c_[new[moved], np.ones(len(moved))].T).T[:, :3]
    glb.write_rows(attrs['POSITION'], moved, mesh_new)
    rot_to_mesh = from_hand[:3, :3]
    rot_to_hand = to_hand[:3, :3]
    if 'NORMAL' in attrs:
        nrm = glb.read(attrs['NORMAL'])
        out = []
        for i in moved:
            m = rot_to_mesh @ turns[i] @ rot_to_hand @ nrm[i]
            out.append(m / max(np.linalg.norm(m), 1e-9))
        glb.write_rows(attrs['NORMAL'], moved, out)
    if 'TANGENT' in attrs:
        tng = glb.read(attrs['TANGENT'])
        out = []
        for i in moved:
            m = rot_to_mesh @ turns[i] @ rot_to_hand @ tng[i, :3]
            m = m / max(np.linalg.norm(m), 1e-9)
            out.append([m[0], m[1], m[2], tng[i, 3]])
        glb.write_rows(attrs['TANGENT'], moved, out)
    acc = js['accessors'][attrs['POSITION']]
    every = glb.read(attrs['POSITION'])
    acc['min'] = [float(x) for x in every.min(0)]
    acc['max'] = [float(x) for x in every.max(0)]
    # The grip joint: +Y to the little finger's side along the hole, +X out of the palm (none in a half open hand).
    if hole is not None:
        y_axis = -spread
        x_axis = normal
        z_axis = np.cross(x_axis, y_axis)
        grip_hand = np.eye(4)
        grip_hand[:3, 0], grip_hand[:3, 1], grip_hand[:3, 2], grip_hand[:3, 3] = x_axis, y_axis, z_axis, hole
        mesh_world = glb.world(glb.mesh_node())
        grip_world = mesh_world @ from_hand @ grip_hand
        hand_node = skin['joints'][hand]
        glb.add_joint('mixamorig:%sGrip' % a.side, hand_node, grip_world)
    glb.save(a.out)
    print('saved', a.out)
    if hole is not None:
        _plot(a.plot, hv, new, on_hand, js, glb, attrs, normal, spread, hole, room)


def _plot(path, before, after, on_hand, js, glb, attrs, normal, spread, hole, room):
    import matplotlib
    matplotlib.use('Agg')
    import matplotlib.pyplot as plt
    idx = glb.read(js['meshes'][0]['primitives'][0]['indices']).astype(int).reshape(-1, 3)
    tris = idx[on_hand[idx].all(1)]
    fig, axes = plt.subplots(2, 3, figsize=(15, 10))
    up = np.array([0.0, 1.0, 0.0])
    views = [(normal, up, 'palm normal ->, fingers ^'), (spread, up, 'index ->, fingers ^'), (normal, spread, 'palm normal ->, index ^')]
    for row, pts in enumerate((before, after)):
        for ax, (u, w, title) in zip(axes[row], views):
            for t in tris:
                p = pts[t]
                ax.fill(p @ u, p @ w, facecolor=(0.8, 0.7, 0.6), edgecolor='k', linewidth=0.2, alpha=0.5)
            if row == 1:
                ax.add_patch(plt.Circle((hole @ u, hole @ w), room, fill=False, color='r'))
            ax.set_aspect('equal')
            ax.set_title(('before: ' if row == 0 else 'after: ') + title)
            ax.grid(True)
    fig.tight_layout()
    fig.savefig(path, dpi=70)


if __name__ == '__main__':
    main()
