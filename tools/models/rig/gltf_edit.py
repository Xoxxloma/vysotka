# Task 28, section 2: a small GLB editor for the rigs - new joints added to the
# skin (their inverse bind matrices appended), vertices re-weighted in place.
# Every old node, its rest, the old inverse binds and the clips stay byte for byte.
import json, struct
import numpy as np

COMP = {5126: ('f', 4), 5123: ('H', 2), 5125: ('I', 4), 5121: ('B', 1)}
NUM = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


class Glb:
    def __init__(self, path):
        data = open(path, 'rb').read()
        ln = struct.unpack('<I', data[12:16])[0]
        self.js = json.loads(data[20:20 + ln])
        off = 20 + ln
        bln = struct.unpack('<I', data[off:off + 4])[0]
        self.bin = bytearray(data[off + 8:off + 8 + bln])

    # --- reading ---
    def _view(self, index):
        acc = self.js['accessors'][index]
        view = self.js['bufferViews'][acc['bufferView']]
        fmt, size = COMP[acc['componentType']]
        n = NUM[acc['type']]
        start = view.get('byteOffset', 0) + acc.get('byteOffset', 0)
        stride = view.get('byteStride', size * n)
        return acc, fmt, size, n, start, stride

    def read(self, index):
        acc, fmt, size, n, start, stride = self._view(index)
        out = np.empty((acc['count'], n))
        for i in range(acc['count']):
            out[i] = struct.unpack_from('<' + fmt * n, self.bin, start + i * stride)
        return out

    def write_rows(self, index, rows, values):
        """Writes `values` (len(rows) x n) over the accessor's rows `rows`, in place."""
        acc, fmt, size, n, start, stride = self._view(index)
        for row, value in zip(rows, values):
            struct.pack_into('<' + fmt * n, self.bin, start + int(row) * stride, *value)

    def append_accessor(self, array, component, kind):
        """A new bufferView + accessor at the end of the buffer; its index."""
        while len(self.bin) % 4:
            self.bin.append(0)
        fmt, size = COMP[component]
        flat = np.asarray(array).reshape(-1)
        raw = struct.pack('<' + fmt * len(flat), *[float(x) if fmt == 'f' else int(x) for x in flat])
        start = len(self.bin)
        self.bin.extend(raw)
        self.js['bufferViews'].append({'buffer': 0, 'byteOffset': start, 'byteLength': len(raw)})
        n = NUM[kind]
        self.js['accessors'].append({
            'bufferView': len(self.js['bufferViews']) - 1, 'componentType': component,
            'count': len(flat) // n, 'type': kind,
        })
        return len(self.js['accessors']) - 1

    # --- nodes ---
    def local(self, node):
        n = self.js['nodes'][node]
        if 'matrix' in n:
            return np.array(n['matrix']).reshape(4, 4).T
        t = np.array(n.get('translation', [0, 0, 0]))
        x, y, z, w = n.get('rotation', [0, 0, 0, 1])
        s = np.array(n.get('scale', [1, 1, 1]))
        r = np.array([
            [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
            [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
            [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
        ])
        m = np.eye(4)
        m[:3, :3] = r * s
        m[:3, 3] = t
        return m

    def parents(self):
        out = {}
        for index, n in enumerate(self.js['nodes']):
            for child in n.get('children', []):
                out[child] = index
        return out

    def world(self, node):
        parents = self.parents()
        m = self.local(node)
        while node in parents:
            node = parents[node]
            m = self.local(node) @ m
        return m

    def node_named(self, name):
        for index, n in enumerate(self.js['nodes']):
            if n.get('name') == name:
                return index
        raise KeyError(name)

    def mesh_node(self):
        for index, n in enumerate(self.js['nodes']):
            if 'mesh' in n and 'skin' in n:
                return index
        raise KeyError('skinned mesh')

    def add_joint(self, name, parent, world_matrix):
        """A joint `name` under `parent` whose world transform at rest is
        `world_matrix`; appended to skin 0 with its inverse bind. Its index in
        the skin's joints."""
        local = np.linalg.inv(self.world(parent)) @ world_matrix
        t = local[:3, 3]
        r = local[:3, :3]
        scale = np.linalg.norm(r, axis=0)
        r = r / scale
        q = _quat(r)
        node = {'name': name, 'translation': [float(v) for v in t], 'rotation': [float(v) for v in q],
                'scale': [float(v) for v in scale]}
        self.js['nodes'].append(node)
        index = len(self.js['nodes']) - 1
        self.js['nodes'][parent].setdefault('children', []).append(index)
        skin = self.js['skins'][0]
        old = self.read(skin['inverseBindMatrices']).reshape(-1, 4, 4)
        mesh = self.world(self.mesh_node())
        ibm = np.linalg.inv(world_matrix) @ mesh
        stacked = np.concatenate([old, ibm.T.reshape(1, 4, 4)])
        skin['inverseBindMatrices'] = self.append_accessor(stacked, 5126, 'MAT4')
        skin['joints'].append(index)
        return len(skin['joints']) - 1

    def save(self, path):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.js['buffers'][0]['byteLength'] = len(self.bin)
        text = json.dumps(self.js, separators=(',', ':')).encode('utf-8')
        while len(text) % 4:
            text += b' '
        total = 12 + 8 + len(text) + 8 + len(self.bin)
        with open(path, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, total))
            f.write(struct.pack('<II', len(text), 0x4E4F534A))
            f.write(text)
            f.write(struct.pack('<II', len(self.bin), 0x004E4942))
            f.write(self.bin)


def _quat(r):
    tr = r[0, 0] + r[1, 1] + r[2, 2]
    if tr > 0:
        s = np.sqrt(tr + 1.0) * 2
        return [(r[2, 1] - r[1, 2]) / s, (r[0, 2] - r[2, 0]) / s, (r[1, 0] - r[0, 1]) / s, 0.25 * s]
    if r[0, 0] > r[1, 1] and r[0, 0] > r[2, 2]:
        s = np.sqrt(1.0 + r[0, 0] - r[1, 1] - r[2, 2]) * 2
        return [0.25 * s, (r[0, 1] + r[1, 0]) / s, (r[0, 2] + r[2, 0]) / s, (r[2, 1] - r[1, 2]) / s]
    if r[1, 1] > r[2, 2]:
        s = np.sqrt(1.0 + r[1, 1] - r[0, 0] - r[2, 2]) * 2
        return [(r[0, 1] + r[1, 0]) / s, 0.25 * s, (r[1, 2] + r[2, 1]) / s, (r[0, 2] - r[2, 0]) / s]
    s = np.sqrt(1.0 + r[2, 2] - r[0, 0] - r[1, 1]) * 2
    return [(r[0, 2] + r[2, 0]) / s, (r[1, 2] + r[2, 1]) / s, 0.25 * s, (r[1, 0] - r[0, 1]) / s]
