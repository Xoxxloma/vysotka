# Task 28, section 2: skins a GLB's mesh at a time of its own clip (glTF
# animation sampled linearly) - the joints' matrices, the skinned vertices.
import numpy as np
from gltf_edit import Glb


def _quat_matrix(q):
    x, y, z, w = q
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ])


def _slerp(a, b, t):
    a = np.asarray(a, float)
    b = np.asarray(b, float)
    d = np.dot(a, b)
    if d < 0:
        b = -b
        d = -d
    if d > 0.9995:
        out = a + t * (b - a)
        return out / np.linalg.norm(out)
    th = np.arccos(d)
    return (np.sin((1 - t) * th) * a + np.sin(t * th) * b) / np.sin(th)


def pose(glb: Glb, clip: int, phase: float):
    """Each node's local matrix at `phase` (0-1) of animation `clip`."""
    js = glb.js
    nodes = js['nodes']
    trs = []
    for n in nodes:
        trs.append([np.array(n.get('translation', [0, 0, 0]), float), np.array(n.get('rotation', [0, 0, 0, 1]), float),
                    np.array(n.get('scale', [1, 1, 1]), float)])
    anim = js['animations'][clip]
    length = 0.0
    for s in anim['samplers']:
        length = max(length, glb.read(s['input']).max())
    time = phase * length
    for ch in anim['channels']:
        s = anim['samplers'][ch['sampler']]
        times = glb.read(s['input'])[:, 0]
        values = glb.read(s['output'])
        k = int(np.searchsorted(times, time))
        if k <= 0:
            val = values[0]
        elif k >= len(times):
            val = values[-1]
        else:
            t = (time - times[k - 1]) / max(times[k] - times[k - 1], 1e-9)
            path = ch['target']['path']
            val = _slerp(values[k - 1], values[k], t) if path == 'rotation' else values[k - 1] + t * (values[k] - values[k - 1])
        slot = {'translation': 0, 'rotation': 1, 'scale': 2}[ch['target']['path']]
        trs[ch['target']['node']][slot] = np.asarray(val, float)
    local = []
    for t, q, s in trs:
        m = np.eye(4)
        m[:3, :3] = _quat_matrix(q) * s
        m[:3, 3] = t
        local.append(m)
    return local


def worlds(glb: Glb, local):
    parents = glb.parents()
    out = [None] * len(local)

    def world(i):
        if out[i] is None:
            out[i] = local[i] if i not in parents else world(parents[i]) @ local[i]
        return out[i]
    for i in range(len(local)):
        world(i)
    return out


def joint_matrices(glb: Glb, clip: int = 0, phase: float = 0.0, rest: bool = False):
    local = [glb.local(i) for i in range(len(glb.js['nodes']))] if rest else pose(glb, clip, phase)
    w = worlds(glb, local)
    skin = glb.js['skins'][0]
    ibm = glb.read(skin['inverseBindMatrices']).reshape(-1, 4, 4)
    mesh = np.linalg.inv(w[glb.mesh_node()])
    return [mesh @ w[j] @ ibm[k].T for k, j in enumerate(skin['joints'])]


def skinned(v, jt, wt, mats):
    out = np.zeros_like(v)
    h = np.concatenate([v, np.ones((len(v), 1))], axis=1)
    for k in range(4):
        m = np.stack([mats[j] for j in jt[:, k]])
        out += wt[:, k:k + 1] * np.einsum('nij,nj->ni', m, h)[:, :3]
    return out
