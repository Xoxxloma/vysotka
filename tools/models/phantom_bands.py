"""phantom_bands.py <in.glb> <out.glb> [triangles]: a skinned model made into a phantom's body for game/art/band_shift.gd.

1. Large flat facets: half-edge collapses by the quadric error down to `triangles` (a vertex goes to its neighbour, so its
   skin weights stay true; hands and head cost more). Skeleton and clips untouched.
2. Cuts across the limbs: the trunk and the legs by height, an arm along its own line. Every triangle over a cut is split,
   the two sides share no vertex: a band moves whole and nothing stretches. A band's top edge is flared out and its bottom
   drawn in, so each lower band stands as a cup round the one above it.
3. Written: TEXCOORD_1 = (band + place in it 0.01 .. 0.99 with 1 at the edge nearer the chest, its side -1.5 .. 1.5);
   TANGENT = the limb's axis (skinned with it: the shift goes across it); COLOR_0 = the head's (across, up, front) 0..1, a = head.
The picture of the body goes: a phantom is one even dark grey. Import it with meshes/force_disable_compression=true (the axis
is not square to the normal)."""
import heapq, json, struct, sys
import numpy as np

# The cuts: shares of the height for trunk and legs, of the way shoulder-hand for an arm; the side each band stands to.
# Few and large: with a cut every hand's breadth a figure of 110 px is a zebra. One on the trunk, above the waist: at the
# waist it reads as a belt.
CUTS = [0.17, 0.40, 0.655, 0.868]
SIDES = [0.6, -1.0, 1.2, 0.0, -0.6]                  # foot with the shin, knee, hips with the belly, chest, head
BANDS = [0, 1, 2, 5, 6]                              # their numbers: band_shift.gd knows the head by its own
ARM_CUTS = [0.34, 0.72]
ARM_SIDES = [0.0, 1.0, -0.9]                         # shoulder (with the chest), about the elbow, forearm with the hand
CHEST = 5
FLARE, DRAW_IN = 0.0085, 0.005                       # of the height
HEAD_BOX = 0.075                                     # half the side of the head's box, share of the height
HEAD_GROW = 1.0
EYE = [0.14, 0.73, 0.8]                              # an eye in the head's box (off the middle, up, front): the box is moved so the skin lies there
HAND_COST, HEAD_COST = 6.0, 6.0

args = [a for a in sys.argv[1:] if not a.startswith('--')]
src, dst = args[:2]; aim = int(args[2]) if len(args) > 2 else 1500
for a in sys.argv[1:]:
    if a.startswith('--head='): HEAD_GROW = float(a[7:])
raw = open(src, 'rb').read()
n = struct.unpack('<I', raw[12:16])[0]
j = json.loads(raw[20:20 + n]); B = bytearray(raw[28 + n:])
TYPES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
COMP = {5126: '<f4', 5123: '<u2', 5121: 'u1', 5125: '<u4'}

def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = TYPES[a['type']]
    return np.frombuffer(bytes(B), COMP[a['componentType']], a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)

def put(data, comp, type_, target=34962, lo_hi=False):
    while len(B) % 4: B.append(0)
    data = np.asarray(data, COMP[comp]); at = len(B); B.extend(data.tobytes())
    j['bufferViews'].append({'buffer': 0, 'byteOffset': at, 'byteLength': data.nbytes, 'target': target})
    a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': comp, 'count': len(data), 'type': type_}
    if lo_hi: a['min'] = data.min(0).tolist(); a['max'] = data.max(0).tolist()
    j['accessors'].append(a); return len(j['accessors']) - 1

skin = j['skins'][0]; names = [j['nodes'][i]['name'].split(':')[-1] for i in skin['joints']]
rest = np.linalg.inv(acc(skin['inverseBindMatrices']).astype(float).reshape(-1, 4, 4).transpose(0, 2, 1))[:, :3, 3]
bone = {m: rest[k] for k, m in enumerate(names)}
prim = j['meshes'][0]['primitives'][0]; A = prim['attributes']
pos = acc(A['POSITION']).astype(float); tri = acc(prim['indices']).reshape(-1, 3).astype(int)
jo, we = acc(A['JOINTS_0']).astype(int), acc(A['WEIGHTS_0']).astype(float)
# One vertex a place: the picture's seams go with the picture.
_, first, same = np.unique(np.round(pos, 5), axis=0, return_index=True, return_inverse=True); same = same.reshape(-1)
pos, jo, we = pos[first], jo[first], we[first]; tri = same[tri]
tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 0] != tri[:, 2])]
W = np.zeros((len(pos), len(names))); np.add.at(W, (np.arange(len(pos))[:, None], jo), we); W /= W.sum(1, keepdims=True)
share = lambda *part: W[:, [k for k, m in enumerate(names) if any(m.endswith(p) or m == p for p in part)]].sum(1)
hand, head = share('LeftHand', 'RightHand', 'HandMiddle4'), share('Head', 'HeadTop_End', 'headfront')
start = len(tri)

# --- 1. facets ---------------------------------------------------------------
faces = [list(t) for t in tri]; live = [True] * len(faces); of = [set() for _ in pos]
for k, t in enumerate(faces):
    for v in t: of[v].add(k)
def plane(t):
    a, b, c = pos[t[0]], pos[t[1]], pos[t[2]]; m = np.cross(b - a, c - a); area = np.linalg.norm(m)
    return (m / area if area > 1e-12 else m), a, area
Q = np.zeros((len(pos), 4, 4)); edges = {}
for t in faces:
    m, a, area = plane(t); p = np.r_[m, -m @ a]
    for v in t: Q[v] += np.outer(p, p) * area
    for u, v in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])): edges.setdefault((min(u, v), max(u, v)), []).append((m, u, v, area))
for (u, v), sides in edges.items():
    if len(sides) == 1:   # an open rim keeps its line
        m, _, _, area = sides[0]; side = np.cross(m, pos[v] - pos[u]); side /= max(np.linalg.norm(side), 1e-12)
        p = np.r_[side, -side @ pos[u]]; Q[u] += np.outer(p, p) * area * 10; Q[v] += np.outer(p, p) * area * 10
dear = 1 + HAND_COST * hand + HEAD_COST * head
stamp = [0] * len(pos)
def cost(u, v):   # u goes into v
    h = np.r_[pos[v], 1.0]; return float(h @ (Q[u] + Q[v]) @ h) * dear[u] + 1e-9 * np.linalg.norm(pos[u] - pos[v]) * dear[u]
heap = []
def push(u, v): heapq.heappush(heap, (cost(u, v), u, v, stamp[u], stamp[v]))
around = lambda u: {w for k in of[u] for w in faces[k]} - {u}
for u, v in edges: push(u, v); push(v, u)
count = len(faces)
while count > aim and heap:
    c, u, v, su, sv = heapq.heappop(heap)
    if su != stamp[u] or sv != stamp[v] or not of[u]: continue
    if len(around(u) & around(v)) > 2: continue
    bad = False
    for k in of[u]:
        if v in faces[k]: continue
        before, _, _ = plane(faces[k]); after, _, area = plane([v if w == u else w for w in faces[k]])
        if area < 1e-10 or before @ after < 0.25: bad = True; break
    if bad: continue
    for k in list(of[u]):
        if v in faces[k]:
            for w in faces[k]: of[w].discard(k)
            live[k] = False; count -= 1
        else:
            faces[k] = [v if w == u else w for w in faces[k]]; of[v].add(k)
    of[u] = set(); Q[v] += Q[u]; stamp[v] += 1; stamp[u] += 1
    for w in around(v): push(v, w); push(w, v)
tri = np.array([t for t, on in zip(faces, live) if on]); print('facets: %d -> %d triangles' % (start, len(tri)))

# --- 2. cuts -----------------------------------------------------------------
lo, hi = pos[:, 1].min(), pos[:, 1].max(); tall = hi - lo
if HEAD_GROW != 1.0:
    root = bone['Head']; pos = pos + (pos - root) * (HEAD_GROW - 1) * np.clip(head * 1.5 - 0.5, 0, 1)[:, None]
normal = np.zeros_like(pos)
for t in tri:
    m = np.cross(pos[t[1]] - pos[t[0]], pos[t[2]] - pos[t[0]])
    for v in t: normal[v] += m
normal /= np.maximum(np.linalg.norm(normal, axis=1, keepdims=True), 1e-12)
high = (pos[:, 1] - lo) / tall
# A pack or a collar as high as the head is no head.
high = np.where(head < 0.3, np.minimum(high, CUTS[-1] - 0.002), high)
# What hangs on the chest hangs whole (the shooter's pack), and so does every part apart from the body (a hose, a gun).
high = np.where(share('Spine2') > 0.9, np.maximum(high, CUTS[-2] + 0.002), high)
part = np.arange(len(pos))
while True:
    least = part.copy()
    for a, b in ((0, 1), (1, 2), (2, 0)): np.minimum.at(least, tri[:, a], part[tri[:, b]]); np.minimum.at(least, tri[:, b], part[tri[:, a]])
    least = least[least]
    if (least == part).all(): break
    part = least
held_parts = [k for k in np.unique(part[tri]) if k != np.bincount(part[tri[:, 0]]).argmax()]
def whole(field):
    out = field.copy()
    for k in held_parts: out[part == k] = np.median(field[part == k])
    return out
high = whole(high)
arm = {}
for s in ('Left', 'Right'):
    a, b = bone[s + 'Arm'], bone[s + 'Hand']; axis = b - a
    along = (pos - a) @ axis / (axis @ axis); held = share(s + 'Hand', s + 'HandMiddle4')
    arm[s] = (share(s + 'Arm', s + 'ForeArm', s + 'Hand', s + 'HandMiddle4'), whole(along * (1 - held) + np.maximum(along, 1.0) * held), -axis / np.linalg.norm(axis))
box = np.zeros((len(pos), 3)); top = pos[head > 0.9]; mid = (top.min(0) + top.max(0)) / 2
print('head box', top.min(0).round(3), top.max(0).round(3)); box = np.clip((pos - mid) / (2 * HEAD_BOX * HEAD_GROW * tall) + 0.5, 0, 1)
near = np.hypot(np.abs(box[:, 0] - 0.5) - EYE[0], box[:, 1] - EYE[1]) + 9 * (head < 0.9)
front = box[np.argsort(near)[:8], 2].max(); box[:, 2] += EYE[2] - front; print('eye depth %.3f' % front)
V = np.c_[pos, normal, box, head, W]
verts, info, idx, seen = [], [], [], {}
def clip(T, field, cuts, number, sides, axis):
    """The triangle over the bands of `field`, growing to the chest; `number(band)` the band's own number."""
    f = field[list(T)]; edge = [-99.0] + cuts + [99.0]
    for band in range(len(cuts) + 1):
        lowest, highest = edge[band], edge[band + 1]
        if f.max() <= lowest or f.min() >= highest and not (band == 0 and f.max() == f.min()): continue
        poly = [(np.eye(3)[k], f[k]) for k in range(3)]
        for h, up in ((lowest, True), (highest, False)):
            res = []
            for (p, fp), (q, fq) in zip(poly, poly[1:] + poly[:1]):
                ip, iq = (fp >= h, fq >= h) if up else (fp <= h, fq <= h)
                if ip: res.append((p, fp))
                if ip != iq and fp != h and fq != h:
                    t = (h - fp) / (fq - fp); res.append((p * (1 - t) + q * t, h))
            poly = res
            if len(poly) < 3: break
        if len(poly) < 3: continue
        a = cuts[band - 1] if band else min(field.min(), 0.0); b = cuts[band] if band < len(cuts) else max(field.max(), 1.0)
        ids = []
        for bary, fh in poly:
            key = (number(band),) + tuple(sorted((T[c], round(float(bary[c]), 6)) for c in range(3) if bary[c] > 1e-9))
            if key not in seen:
                seen[key] = len(verts); v = bary @ V[list(T)]
                m = v[3:6] / max(np.linalg.norm(v[3:6]), 1e-9); flat = m - axis * (m @ axis)
                if band < len(cuts) and fh == cuts[band]: v[:3] += flat * FLARE * tall      # the cup's rim
                elif band and fh == cuts[band - 1]: v[:3] -= flat * DRAW_IN * tall
                verts.append(v); info.append((number(band), min(max((fh - a) / (b - a), 0), 1), sides[band], *axis))
            ids.append(seen[key])
        for c in range(1, len(ids) - 1):
            if len({ids[0], ids[c], ids[c + 1]}) == 3: idx.append((ids[0], ids[c], ids[c + 1]))
UP = np.array([0.0, 1.0, 0.0])
for T in tri.tolist():
    s = next((s for s in arm if arm[s][0][T].mean() > 0.5), None)
    if s:
        # Along the arm, the hand first: the band's top is its end nearer the chest. The shoulder rides with the chest.
        cuts = [1 - c for c in reversed(ARM_CUTS)]; base = 7 if s == 'Left' else 10
        clip(T, 1 - arm[s][1], cuts, lambda b, base=base: CHEST if b == 2 else base + b, list(reversed(ARM_SIDES)), arm[s][2])
    else:
        clip(T, high, CUTS, lambda b: BANDS[b], SIDES, UP)
X = np.array(verts); info = np.array(info); idx = np.array(idx)
print('cuts: %d triangles, %d vertices, bands %s' % (len(idx), len(X), sorted(set(info[:, 0].astype(int)))))

# --- 3. the file --------------------------------------------------------------
weights = X[:, 10:]; lead = np.argsort(-weights, 1)[:, :4]; w = np.take_along_axis(weights, lead, 1); w /= w.sum(1, keepdims=True); lead[w == 0] = 0
m = X[:, 3:6] / np.maximum(np.linalg.norm(X[:, 3:6], axis=1, keepdims=True), 1e-9)
# No line round the neck: the head is told from the body by its static.
place = info[:, 0] + 0.01 + 0.98 * info[:, 1] * np.where(info[:, 0] == CHEST, 0.5, 1.0)
prim['attributes'] = {'POSITION': put(X[:, :3], 5126, 'VEC3', lo_hi=True), 'NORMAL': put(m, 5126, 'VEC3'),
    'TANGENT': put(np.c_[info[:, 3:6], np.ones(len(X))], 5126, 'VEC4'), 'TEXCOORD_0': put(np.zeros((len(X), 2)), 5126, 'VEC2'),
    'TEXCOORD_1': put(np.c_[place, info[:, 2]], 5126, 'VEC2'), 'COLOR_0': put(np.clip(X[:, 6:10], 0, 1), 5126, 'VEC4'),
    'JOINTS_0': put(lead, 5123, 'VEC4'), 'WEIGHTS_0': put(w, 5126, 'VEC4')}
prim['indices'] = put(idx.reshape(-1, 1), 5125, 'SCALAR', 34963)
for made in j.get('materials', []):
    for t in ('normalTexture', 'emissiveTexture', 'occlusionTexture'): made.pop(t, None)
    for t in ('baseColorTexture', 'metallicRoughnessTexture'): made.get('pbrMetallicRoughness', {}).pop(t, None)
for gone in ('images', 'textures', 'samplers'): j.pop(gone, None)
# Only what is still read stays in the file.
reads = [(prim['attributes'], k) for k in prim['attributes']] + [(prim, 'indices'), (j['skins'][0], 'inverseBindMatrices')]
reads += [(s, k) for a in j.get('animations', []) for s in a['samplers'] for k in ('input', 'output')]
left = sorted({o[k] for o, k in reads})
for o, k in reads: o[k] = left.index(o[k])
j['accessors'] = [j['accessors'][i] for i in left]
used = sorted({a['bufferView'] for a in j['accessors']}); held = B; B = bytearray(); views = []
for old in used:
    v = dict(j['bufferViews'][old]); part = held[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]
    while len(B) % 4: B.append(0)
    v['byteOffset'] = len(B); B.extend(part); views.append(v)
for a in j['accessors']: a['bufferView'] = used.index(a['bufferView'])
j['bufferViews'] = views
while len(B) % 4: B.append(0)
j['buffers'][0]['byteLength'] = len(B)
js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(dst, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(B)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(B), b'BIN\0') + bytes(B))
