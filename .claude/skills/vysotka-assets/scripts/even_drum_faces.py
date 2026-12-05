"""Голова-барабан (босс Трёхликая): ставит три лица ровно через 120 градусов, каждое смотрит наружу.

Meshy делает переднее лицо частью тела, а два боковых — отдельными кусками, и боковые смотрят почти вбок
(как профили на концепте), а не наружу, и стоят не через 120 градусов. Тогда при повороте барабана лицо
встаёт вперёд криво. Скрипт:
  1. находит, куда смотрит каждое лицо: голова зеркально симметрична, ищется вертикальная плоскость
     симметрии, сторона носа — перёд;
  2. выбирает ось барабана p и радиус R: переднее лицо остаётся на месте, боковые ставятся на
     p + R * направление(перёд ± 120), так чтобы они сдвинулись меньше всего;
  3. поворачивает каждый боковой кусок вокруг его центра, чтобы он смотрел наружу от p, и переносит
     на место (вершины и нормали, в файле — на месте).

Запускать после fix_meshy_rig.py --drum-head, на каждый файл с анимациями (сетка у них одна):
    python even_drum_faces.py fixed.glb fixed.glb
Печатает ось барабана и углы лиц: их нужно коду поворота (поворот вокруг p, а не вокруг кости головы).
"""
import argparse
import json
import struct
import sys

import numpy as np
import trimesh
from scipy.spatial import cKDTree

sys.path.insert(0, __file__.rsplit("\\", 1)[0] if "\\" in __file__ else __file__.rsplit("/", 1)[0])
from fix_meshy_rig import Rig, acc, find  # noqa: E402


def angle_of(v):
    return float(np.degrees(np.arctan2(v[0], v[1])))


def direction(deg):
    a = np.radians(deg)
    return np.array([np.sin(a), np.cos(a)])


def turn_xz(rel, deg):
    """Turns vectors (n, 3) about the vertical: an angle a = atan2(x, z) becomes a + deg."""
    t = np.radians(deg)
    out = rel.copy()
    out[:, 0] = rel[:, 0] * np.cos(t) + rel[:, 2] * np.sin(t)
    out[:, 2] = -rel[:, 0] * np.sin(t) + rel[:, 2] * np.cos(t)
    return out


def facing(q, guess):
    """Where a head looks (degrees): the best vertical mirror plane through its centre near `guess`, nose side."""
    cen = q.mean(0)
    band = q[(q[:, 1] > cen[1] - 0.09) & (q[:, 1] < cen[1] + 0.05)]
    tree = cKDTree(band)
    rel = band - cen
    best = (np.inf, guess)
    for deg in np.arange(guess - 70.0, guess + 70.1, 0.5):
        a = np.radians(deg)
        n = np.array([np.cos(a), 0.0, -np.sin(a)])
        err = tree.query(band - 2.0 * np.outer(rel @ n, n))[0].mean()
        if err < best[0]:
            best = (err, deg)
    deg = best[1]
    t = rel @ np.array([np.sin(np.radians(deg)), 0.0, np.cos(np.radians(deg))])
    if np.percentile(t, 99) < -np.percentile(-t, 99):
        deg += 180.0
    return ((deg + 180.0) % 360.0) - 180.0, best[0]


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("src")
    ap.add_argument("dst")
    a = ap.parse_args()
    r = Rig(a.src)
    jp = r.joint_pos()
    h = find(r.names, "Head")
    if h is None:
        sys.exit("нет кости головы: нужен скелет с именами Mixamo")
    axis = jp[h][[0, 2]]
    prim = r.prims[0]
    P = acc(r.j, r.b, prim["attributes"]["POSITION"]).astype(float)
    N = acc(r.j, r.b, prim["attributes"]["NORMAL"]).astype(float) if "NORMAL" in prim["attributes"] else None
    I = acc(r.j, r.b, prim["indices"]).reshape(-1, 3)
    m = trimesh.Trimesh(P, I, process=False)
    m.merge_vertices(merge_tex=True, merge_norm=True)
    cc = sorted(trimesh.graph.connected_components(m.face_adjacency, min_len=1), key=len, reverse=True)
    body = np.unique(I[cc[0]])
    q = P[body]
    in_drum = (q[:, 1] > jp[h][1] + 0.05) & (np.hypot(q[:, 0] - axis[0], q[:, 2] - axis[1]) < 0.2)
    front_q = q[in_drum & (q[:, 2] > axis[1] - 0.02)]
    front_look, front_err = facing(front_q, 0.0)
    front_c = front_q.mean(0)
    sides = []
    for k in (1, 2):
        v = np.unique(I[cc[k]])
        c = P[v].mean(0)
        if c[1] < jp[h][1]:
            sys.exit(f"кусок {k} ниже кости головы: это не боковое лицо")
        look, err = facing(P[v], angle_of(c[[0, 2]] - axis))
        sides.append({"v": v, "c": c, "look": look, "err": err, "at": angle_of(c[[0, 2]] - axis)})
    # each side face goes to the slot (front + 120 or front - 120) nearer to where it is
    for s in sides:
        s["slot"] = front_look + (120.0 if ((s["at"] - front_look) % 360.0) < 180.0 else -120.0)
    if abs(sides[0]["slot"] - sides[1]["slot"]) < 1.0:
        sys.exit("оба боковых лица с одной стороны: проверьте модель")
    # the axis behind the front face: front centre minus R along its look; R moves the side faces least
    best = None
    for R in np.arange(0.06, 0.24, 0.005):
        p = front_c[[0, 2]] - R * direction(front_look)
        cost = sum(np.linalg.norm(p + R * direction(s["slot"]) - s["c"][[0, 2]]) for s in sides)
        if best is None or cost < best[0]:
            best = (cost, R, p)
    _, R, p = best
    pos = P.copy()
    nrm = N.copy() if N is not None else None
    print(f"переднее лицо: смотрит {front_look:6.1f}°, ошибка симметрии {front_err * 1000:.1f} мм")
    for s in sides:
        v, c = s["v"], s["c"]
        spin = s["slot"] - s["look"]
        target = np.array([p[0], c[1], p[1]]) + np.array([R * direction(s["slot"])[0], 0.0, R * direction(s["slot"])[1]])
        pos[v] = turn_xz(P[v] - c, spin) + target
        if nrm is not None:
            nrm[v] = turn_xz(N[v], spin)
        print(f"боковое лицо ({len(v)} вершин): было в {s['at']:6.1f}°, смотрело {s['look']:6.1f}° "
              f"(ошибка {s['err'] * 1000:.1f} мм) -> в {s['slot']:6.1f}°, смотрит наружу; повернуто на {spin:+.1f}°, "
              f"сдвинуто на {np.linalg.norm(target - c) * 100:.1f} см")
    for name, arr in (("POSITION", pos), ("NORMAL", nrm)):
        if arr is None:
            continue
        ai = r.j["accessors"][prim["attributes"][name]]
        bv = r.j["bufferViews"][ai["bufferView"]]
        if bv.get("byteStride", 0) not in (0, 12) or ai["componentType"] != 5126:
            sys.exit(f"неожиданный формат {name}: исправьте в Blender вручную")
        raw = arr.astype(np.float32).tobytes()
        off = r.base + bv.get("byteOffset", 0) + ai.get("byteOffset", 0)
        r.raw[off:off + len(raw)] = raw
        if name == "POSITION":
            ai["min"] = [float(x) for x in pos.min(0)]
            ai["max"] = [float(x) for x in pos.max(0)]
    # the JSON chunk changed (min/max): rewrite it padded to its old length
    old_len = struct.unpack("<I", bytes(r.raw[12:16]))[0]
    js = json.dumps(r.j, separators=(",", ":")).encode("utf-8")
    if len(js) > old_len:
        sys.exit("JSON вырос: перепишите файл через Blender")
    r.raw[20:20 + old_len] = js + b" " * (old_len - len(js))
    open(a.dst, "wb").write(r.raw)
    print(f"ось барабана (x, z): {p[0]:.4f}, {p[1]:.4f}; радиус лиц {R:.3f} м; кость головы: {axis[0]:.4f}, {axis[1]:.4f}")
    print(f"углы лиц (куда смотрят): перёд {front_look:.1f}°, боковые {', '.join(f'{s['slot']:.1f}°' for s in sides)}")
    print(f"Готово: {a.dst}")


if __name__ == "__main__":
    main()
