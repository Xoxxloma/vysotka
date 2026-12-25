"""Task 118: the fifth from the left's own short skirt drawn in to her thighs, a pair of dark tights under the full skirt
fifth_left.py puts on her (one mesh with her body: cut out it would leave two holes for thighs).
  python fifth_skirt.py <fixed.glb> <out glb>"""
import io
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from glbtool import Glb  # noqa: E402

# The skirt's cloth: from its hem to the cardigan's (metres, the figure's height along y), darker than this.
HEM, WAIST, DARK = 0.575, 0.768, 0.28
# A thigh: its axis at the knee's end and at the hip, its radius there.
KNEE, HIP = np.array([0.062, 0.0]), np.array([0.078, 0.0])
THIN, THICK = 0.056, 0.074

src, out = sys.argv[1:3]
g = Glb(src)
prim = g.j["meshes"][0]["primitives"][0]
a = g.prim_arrays(prim)
at, uv = a["POSITION"], a["TEXCOORD_0"]
picture = np.asarray(Image.open(io.BytesIO(g.view_bytes(g.j["images"][0]["bufferView"]))).convert("L")) / 255.0
high, wide = picture.shape
dark = picture[np.clip((uv[:, 1] % 1 * high).astype(int), 0, high - 1), np.clip((uv[:, 0] % 1 * wide).astype(int), 0, wide - 1)] < DARK
side = np.where(at[:, 0] >= 0.0, 1.0, -1.0)
up = np.clip((at[:, 1] - HEM) / (WAIST - HEM), 0.0, 1.0)[:, None]
axis = (KNEE * (1.0 - up) + HIP * up) * np.stack([side, np.ones(len(at))], 1)
off = at[:, [0, 2]] - axis
length = np.linalg.norm(off, axis=1, keepdims=True)
# The hem's light edge is no darker than her skin: it is told by how far from a thigh it hangs.
cloth = (dark | (length[:, 0] > THICK * 1.15)) & (at[:, 1] > HEM - 0.02) & (at[:, 1] < WAIST) & (abs(at[:, 0]) < 0.24)
drawn = axis + off / np.maximum(length, 1e-5) * np.minimum(length, THIN * (1.0 - up) + THICK * up)
at[cloth, 0], at[cloth, 2] = drawn[cloth, 0], drawn[cloth, 1]
normal = np.concatenate([off / np.maximum(length, 1e-5), np.zeros((len(at), 1))], 1)[:, [0, 2, 1]]
a["NORMAL"][cloth] = normal[cloth]
names = [n.split(":")[-1].split("_")[-1] for n in g.joint_names()]
rise = np.clip((at[:, 1] - 0.70) / 0.12, 0.0, 1.0) * 0.5
for i in np.flatnonzero(cloth):
    a["JOINTS_0"][i] = [names.index("LeftUpLeg" if side[i] > 0 else "RightUpLeg"), names.index("Hips"), 0, 0]
    a["WEIGHTS_0"][i] = [1.0 - rise[i], rise[i], 0.0, 0.0]
# No web of cloth between the two.
faces = a["indices"].reshape(-1, 3)
web = cloth[faces].any(1) & (abs(side[faces].sum(1)) < 3) & (at[faces, 1].max(1) < WAIST)
a["indices"] = faces[~web].reshape(-1)
g.j["meshes"][0]["primitives"][0] = g.add_prim(a, prim["material"])
g.save(out)
print("SKIRT", int(cloth.sum()), "points drawn in,", int(web.sum()), "faces out")
