"""phantom.py <fixed.glb> <fixed_v2.glb>: the phantom's head by hand - its ears (two closed islands of the mesh, nothing
under them to close) dropped, the profile of the face evened (the vertices of the head's front pulled to their neighbours'
middle and back, Taubin). Skeleton, clips and everything else stay."""
import json, struct, sys
import numpy as np

EAR_TRIS = range(700, 1000)   # an ear's triangles; the body is thousands
FACE_FROM = 0.02              # how far ahead of the head's middle the face begins (m)
ROUNDS, IN, OUT = 12, 0.5, -0.53

src, dst = sys.argv[1:3]
raw = open(src, 'rb').read()
n = struct.unpack('<I', raw[12:16])[0]
j = json.loads(raw[20:20 + n]); B = bytearray(raw[28 + n:])
COMP = {5126: '<f4', 5123: '<u2', 5121: 'u1', 5125: '<u4'}; SIZE = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}
def acc(i):
    a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; k = SIZE[a['type']]
    return np.frombuffer(B, COMP[a['componentType']], a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, k)
prim = j['meshes'][0]['primitives'][0]; A = prim['attributes']
pos = acc(A['POSITION']); tri = acc(prim['indices']).reshape(-1, 3)
places, weld = np.unique(np.round(pos, 5), axis=0, return_inverse=True); weld = weld.ravel(); face = weld[tri.astype(int)]
root = list(range(len(places)))
def find(x):
    while root[x] != x: root[x] = root[root[x]]; x = root[x]
    return x
for a, b, c in face: root[find(a)] = find(b); root[find(b)] = find(c)
island = np.array([find(t[0]) for t in face]); ids, count = np.unique(island, return_counts=True)
ears = [i for i, c in zip(ids, count) if c in EAR_TRIS]
assert len(ears) == 2, dict(zip(ids, count))
keep = ~np.isin(island, ears)
kept = tri[keep].reshape(-1, 1)
a = j['accessors'][prim['indices']]; v = j['bufferViews'][a['bufferView']]; at = v.get('byteOffset', 0) + a.get('byteOffset', 0)
B[at:at + kept.nbytes] = kept.tobytes(); a['count'] = len(kept)

names = [j['nodes'][i]['name'].split(':')[-1] for i in j['skins'][0]['joints']]
jo, we = acc(A['JOINTS_0']).astype(int), acc(A['WEIGHTS_0'])
head = (we * np.isin(jo, [names.index(m) for m in ('Head', 'HeadTop_End', 'headfront')])).sum(1)
on = np.zeros(len(places)); np.maximum.at(on, weld, head)
move = (on > 0.9) & (places[:, 2] > FACE_FROM)
near = [set() for _ in places]
for t in face[keep]:
    for x, y in ((0, 1), (1, 2), (2, 0)): near[t[x]].add(t[y]); near[t[y]].add(t[x])
now = places.astype(float).copy()
for _ in range(ROUNDS):
    for step in (IN, OUT):
        new = now.copy()
        for k in np.flatnonzero(move):
            if near[k]: new[k] += step * (now[list(near[k])].mean(0) - now[k])
        now = new
out = (pos + (now - places)[weld]).astype('<f4')
a = j['accessors'][A['POSITION']]; v = j['bufferViews'][a['bufferView']]; at = v.get('byteOffset', 0) + a.get('byteOffset', 0)
assert 'byteStride' not in v or v['byteStride'] == 12
B[at:at + out.nbytes] = out.tobytes(); a['min'], a['max'] = out.min(0).tolist(), out.max(0).tolist()
js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
open(dst, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(B)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(B), b'BIN\0') + bytes(B))
print('ears', [int((island == e).sum()) for e in ears], 'triangles', len(tri), '->', len(kept) // 3, '; face vertices', int(move.sum()), 'moved at most %.1f mm' % (np.linalg.norm(now - places, axis=1).max() * 1000))
