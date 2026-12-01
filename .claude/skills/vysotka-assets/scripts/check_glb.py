#!/usr/bin/env python3
"""
Проверка GLB для «Высотки»: цифры + картинка, которую агент открывает и смотрит.

  python3 check_glb.py модель.glb отчёт.png
      треугольники, отдельные куски, скелет, анимации;
      ракурсы: спереди, сбоку, сзади, сверху как в игре, отдельные куски цветом.

  python3 check_glb.py персонаж_fixed.glb кадры.png --anim
      по 4 кадра каждой анимации (до 8 анимаций), вид сверху-сбоку.

Нужно: numpy, trimesh, matplotlib, pillow.
"""
import argparse, io, json, struct, sys
import numpy as np
import trimesh
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.collections import PolyCollection
from PIL import Image

sys.path.insert(0, __file__.rsplit('/', 1)[0])
from fix_meshy_rig import Rig, acc, skin  # noqa: E402


def load_any(path):
    b = open(path, 'rb').read()
    l = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + l]); o = 20 + l
    bl = struct.unpack('<I', b[o:o + 4])[0]
    return j, bytes(b[o + 8:o + 8 + bl])


def face_colors(j, b, prim, I):
    try:
        mat = j['materials'][prim.get('material', 0)]
        ti = mat['pbrMetallicRoughness']['baseColorTexture']['index']
        img = j['images'][j['textures'][ti]['source']]; bv = j['bufferViews'][img['bufferView']]
        off = bv.get('byteOffset', 0)
        im = np.asarray(Image.open(io.BytesIO(b[off:off + bv['byteLength']])).convert('RGB')).astype(float) / 255
        uv = acc(j, b, prim['attributes']['TEXCOORD_0'])
        H, W, _ = im.shape
        vc = im[np.clip((uv[:, 1] * (H - 1)).astype(int), 0, H - 1), np.clip((uv[:, 0] * (W - 1)).astype(int), 0, W - 1)]
        return vc[I].mean(1), True
    except Exception:
        return np.tile([0.75, 0.75, 0.73], (len(I), 1)), False


def ry(a): c, s = np.cos(a), np.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def rx(a): c, s = np.cos(a), np.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def draw(ax, V, I, col, yaw, pitch, lim, title, bg):
    v = V @ (rx(np.radians(pitch)) @ ry(np.radians(yaw))).T
    tri = v[I]; n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-12
    vis = n[:, 2] > 0; order = np.argsort(tri[vis][:, :, 2].mean(1))
    light = np.array([0.3, 0.5, 0.8]); light /= np.linalg.norm(light)
    sh = np.clip(0.45 + 0.7 * (n[vis] @ light), 0.25, 1.2)[:, None]
    cols = np.clip(col[vis] * sh, 0, 1)
    ax.add_collection(PolyCollection(tri[vis][order][:, :, :2], facecolors=cols[order], edgecolors=cols[order], linewidths=0.2))
    ax.set_xlim(-lim, lim); ax.set_ylim(-lim, lim); ax.set_aspect('equal')
    ax.set_xticks([]); ax.set_yticks([]); ax.set_facecolor(bg); ax.set_title(title, fontsize=10)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('glb'); ap.add_argument('png'); ap.add_argument('--anim', action='store_true')
    a = ap.parse_args()
    j, b = load_any(a.glb)
    prim = j['meshes'][0]['primitives'][0]
    P = acc(j, b, prim['attributes']['POSITION']).astype(float)
    I = acc(j, b, prim['indices']).reshape(-1, 3) if 'indices' in prim else np.arange(len(P)).reshape(-1, 3)
    m = trimesh.Trimesh(P, I, process=False); m.merge_vertices(merge_tex=True, merge_norm=True)
    cc = sorted(trimesh.graph.connected_components(m.face_adjacency, min_len=1), key=len, reverse=True)
    fc, textured = face_colors(j, b, prim, I)
    ext = P.max(0) - P.min(0)
    anims = [x.get('name') for x in j.get('animations', [])]
    print(json.dumps({'файл': a.glb, 'треугольники': int(len(I)), 'отдельных кусков': len(cc),
                      'размеры куска (треугольники)': [len(c) for c in cc[:12]],
                      'габариты xyz': [round(float(x), 3) for x in ext], 'текстура': textured,
                      'скелет': bool(j.get('skins')), 'кости': len(j['skins'][0]['joints']) if j.get('skins') else 0,
                      'анимации': anims}, ensure_ascii=False, indent=1))

    if not a.anim:
        fcomp = np.zeros(len(I), int)
        for k, c in enumerate(cc): fcomp[c] = k
        pal = plt.get_cmap('tab20')(np.arange(20))[:, :3]
        pc = np.where((fcomp == 0)[:, None], np.array([0.82, 0.82, 0.8]), pal[(fcomp - 1) % 20])
        V = P - (P.max(0) + P.min(0)) / 2; lim = np.abs(V).max() * 1.05
        fig, axes = plt.subplots(1, 5, figsize=(22, 5.5), dpi=90)
        for ax, (t, yw, pt, col, bg) in zip(axes, [('спереди', 0, 8, fc, '#3a3f48'), ('сбоку', 90, 8, fc, '#3a3f48'),
                                                ('сзади', 180, 8, fc, '#3a3f48'), ('сверху, как в игре', 25, 55, fc, '#3a3f48'),
                                                ('отдельные куски', 0, 8, pc, '#f2f2f0')]):
            draw(ax, V, I, col, yw, pt, lim, t, bg)
        plt.tight_layout(); plt.savefig(a.png); print('картинка:', a.png); return

    if not j.get('skins') or not anims:
        sys.exit('Для --anim нужен GLB со скелетом и анимациями')
    r = Rig(a.glb)
    J = acc(r.j, r.b, prim['attributes']['JOINTS_0']).astype(int)
    W = acc(r.j, r.b, prim['attributes']['WEIGHTS_0']).astype(float)
    rows = []
    for over in r.frames(per_anim=4):
        rows.append(skin(P, J, W, r.mats(over)))
    na = min(len(anims), 8)
    fig, axes = plt.subplots(na, 4, figsize=(13, 3.4 * na), dpi=80, squeeze=False)
    for i in range(na):
        for k in range(4):
            S = rows[i * 4 + k]; V = S - S.mean(0); lim = 1.0
            draw(axes[i, k], V, I, fc, -35, 20, lim, f'{anims[i]} · кадр {k + 1}', '#e9e9e6')
    plt.tight_layout(); plt.savefig(a.png); print('картинка:', a.png)


if __name__ == '__main__':
    main()
