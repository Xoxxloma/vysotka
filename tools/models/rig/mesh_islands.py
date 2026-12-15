# Task 28, section 2: a model's mesh islands (vertices joined by triangles):
# each one's size, box, centre and the bones holding it - to find a pack, a cart,
# a hose as whole pieces.
#   .venv/Scripts/python.exe tools/models/rig/mesh_islands.py <glb> [min verts]
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb


def islands(glb):
    """Per primitive: (attributes, positions, joints, weights, labels) - labels
    the island index of each vertex (by shared triangles and shared positions)."""
    out = []
    for mesh in glb.js['meshes']:
        for prim in mesh['primitives']:
            a = prim['attributes']
            v = glb.read(a['POSITION'])
            jt = glb.read(a['JOINTS_0']).astype(int)
            wt = glb.read(a['WEIGHTS_0'])
            idx = glb.read(prim['indices']).astype(int).reshape(-1) if 'indices' in prim else np.arange(len(v))
            parent = np.arange(len(v))

            def find(x):
                while parent[x] != x:
                    parent[x] = parent[parent[x]]
                    x = parent[x]
                return x

            def join(x, y):
                rx, ry = find(x), find(y)
                if rx != ry:
                    parent[rx] = ry
            tris = idx.reshape(-1, 3)
            for t in tris:
                join(t[0], t[1])
                join(t[1], t[2])
            # Seams: vertices at the same place are one piece.
            keys = {}
            for i, p in enumerate(np.round(v, 5)):
                k = tuple(p)
                if k in keys:
                    join(i, keys[k])
                else:
                    keys[k] = i
            labels = np.array([find(i) for i in range(len(v))])
            out.append((a, v, jt, wt, labels))
    return out


if __name__ == '__main__':
    glb = Glb(sys.argv[1])
    least = int(sys.argv[2]) if len(sys.argv) > 2 else 20
    names = [glb.js['nodes'][j]['name'].replace('mixamorig:', '') for j in glb.js['skins'][0]['joints']]
    for pi, (a, v, jt, wt, labels) in enumerate(islands(glb)):
        own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
        ids, counts = np.unique(labels, return_counts=True)
        print(f'primitive {pi}: {len(v)} verts, {len(ids)} islands')
        for i in ids[np.argsort(-counts)]:
            m = labels == i
            if m.sum() < least:
                continue
            p = v[m]
            bones, bc = np.unique(own[m], return_counts=True)
            top = ', '.join(f'{names[b]} {c}' for b, c in sorted(zip(bones, bc), key=lambda x: -x[1])[:4])
            print(f'  island {i}: {m.sum():5d} verts  x {p[:,0].min():.2f}..{p[:,0].max():.2f}  y {p[:,1].min():.2f}..{p[:,1].max():.2f}  '
                  f'z {p[:,2].min():.2f}..{p[:,2].max():.2f}  | {top}')
