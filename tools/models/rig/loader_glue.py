# Task 30.4 (the author after playing task-28: «очень странные растягивающиеся
# руки у тяжёлого крипа на втором уровне - будто текстура ломается»): the
# loader's forks (LeftFork / RightFork, loader_forks.py) hold their vertices
# whole, but Meshy laid triangles between each fork and the hand or forearm
# gripping it (269: 153 left, 116 right). ForkHold slides the forks out along the
# thrust's strip (up to ~4 m) and turns them over the head in the lift's toss:
# those triangles stretched from the hands to the forks. They are cut, as the
# fused's cart's (fused_cart.py); everything else stays byte for byte.
#   .venv/Scripts/python.exe tools/models/rig/loader_glue.py <in fixed_t28.glb> <out fixed_t30.glb>
import sys
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
from gltf_edit import Glb

src, out = sys.argv[1], sys.argv[2]
glb = Glb(src)
js = glb.js
skin = js['skins'][0]
names = [js['nodes'][j]['name'] for j in skin['joints']]
cut_all = 0
for mesh in js['meshes']:
    for prim in mesh['primitives']:
        a = prim['attributes']
        if 'JOINTS_0' not in a:
            continue
        jt = glb.read(a['JOINTS_0']).astype(int)
        wt = glb.read(a['WEIGHTS_0'])
        own = jt[np.arange(len(jt)), np.argmax(wt, axis=1)]
        on_fork = np.array([names[j].endswith('Fork') for j in own])
        tri = glb.read(prim['indices']).astype(int).reshape(-1, 3)
        # A triangle with a corner on a fork and one off it: the glue.
        glue = on_fork[tri].any(axis=1) & ~on_fork[tri].all(axis=1)
        if not glue.any():
            continue
        keep = tri[~glue].reshape(-1)
        acc = js['accessors'][prim['indices']]
        prim['indices'] = glb.append_accessor(keep, acc['componentType'], 'SCALAR')
        cut_all += int(glue.sum())
        print(f'glue cut: {glue.sum()} of {len(tri)} triangles')
glb.save(out)
print('saved', out, 'cut', cut_all)
