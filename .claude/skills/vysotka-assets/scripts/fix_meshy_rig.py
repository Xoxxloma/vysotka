#!/usr/bin/env python3
"""
Исправление привязки к костям после автоскелета Meshy («Высотка»).

Что делает:
  1. Кости, которые не двигает ни одна анимация (Meshy добавляет их в руки),
     заменяются ближайшей настоящей костью.
  2. Отдельные куски сетки (пластины, шланги, оружие, бляхи) жёстко
     привязываются к одной кости, чтобы железо не гнулось.
  3. Кулаки целиком привязываются к кисти, без смятия у запястья.
  4. Детали на плече (ключице) едут с грудью, даже со стороны механической руки.
  5. С --backpack: всё, что за спиной в пределах торса (баллон, ранец), едет
     с грудью целиком; у спины — плавный переход 4 см.
Геометрию, текстуры и анимации не трогает, меняет только JOINTS_0/WEIGHTS_0.

Запуск:
  python3 fix_meshy_rig.py вход.glb выход.glb
  python3 fix_meshy_rig.py вход.glb выход.glb --mechanical-arm Right
      (механическая рука: все детали руки и кулак едут с предплечьем,
       запястье зафиксировано — так сделан громила с поршнем)
  python3 fix_meshy_rig.py вход.glb выход.glb --mechanical-arm Right --backpack
      (так сделан стрелок: баллон на спине, ящик бутылок на баллоне)

--forearm Left|Right (задание 25, раздел 8): рукав или бинты предплечья едут с костью предплечья
(у громилы бинты левого предплечья тянулись к плечу на 9 см); у локтя — переход к плечу, кисть не трогает.

Нужно: Python 3.9+, numpy, trimesh  (pip install numpy trimesh)
"""
import argparse, json, struct, sys
import numpy as np
import trimesh

CT = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def load(path):
    b = open(path, 'rb').read()
    if b[:4] != b'glTF':
        sys.exit('Это не GLB-файл')
    l = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + l])
    o = 20 + l
    bl = struct.unpack('<I', b[o:o + 4])[0]
    return bytearray(b), j, o + 8, bytes(b[o + 8:o + 8 + bl])


def acc(j, binc, i):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    dt = np.dtype(CT[a['componentType']]); n = NC[a['type']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    stride = bv.get('byteStride', 0)
    if stride and stride != dt.itemsize * n:
        raw = np.frombuffer(binc, np.uint8, count=stride * a['count'], offset=off).reshape(a['count'], stride)
        arr = raw[:, :dt.itemsize * n].copy().view(dt).reshape(a['count'], n)
    else:
        arr = np.frombuffer(binc, dt, count=a['count'] * n, offset=off).reshape(a['count'], n)
    if a.get('normalized'):
        arr = arr.astype(np.float32) / np.iinfo(dt).max
    return arr


def quat(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                     [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def local(node, over=None):
    over = over or {}
    if 'matrix' in node and not over:
        return np.array(node['matrix']).reshape(4, 4).T
    t = over.get('translation', node.get('translation', [0, 0, 0]))
    r = over.get('rotation', node.get('rotation', [0, 0, 0, 1]))
    s = over.get('scale', node.get('scale', [1, 1, 1]))
    M = np.eye(4); M[:3, :3] = quat(r) * np.array(s)[None, :]; M[:3, 3] = t
    return M


class Rig:
    def __init__(self, path):
        self.raw, self.j, self.base, self.b = load(path)
        j = self.j
        if not j.get('skins'):
            sys.exit('В файле нет скелета: сначала автоскелет в Meshy')
        self.par = {c: i for i, n in enumerate(j['nodes']) for c in n.get('children', [])}
        sk = j['skins'][0]; self.joints = sk['joints']
        self.ibm = acc(j, self.b, sk['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
        self.names = [j['nodes'][i].get('name', f'node{i}') for i in self.joints]
        self.prims = [p for m in j['meshes'] for p in m['primitives'] if 'JOINTS_0' in p['attributes']]

    def glob(self, i, over, cache):
        if i in cache: return cache[i]
        M = local(self.j['nodes'][i], over.get(i))
        if i in self.par: M = self.glob(self.par[i], over, cache) @ M
        cache[i] = M; return M

    def mats(self, over):
        cache = {}
        return np.stack([self.glob(jn, over, cache) @ self.ibm[k] for k, jn in enumerate(self.joints)])

    def joint_pos(self):
        cache = {}
        return np.array([self.glob(jn, {}, cache)[:3, 3] for jn in self.joints])

    def frames(self, per_anim=12):
        for a in self.j.get('animations', []):
            data = []
            for ch in a['channels']:
                s = a['samplers'][ch['sampler']]
                data.append((ch['target']['node'], ch['target']['path'], acc(self.j, self.b, s['input'])[:, 0], acc(self.j, self.b, s['output'])))
            dur = max(d[2][-1] for d in data)
            for t in np.linspace(0, dur, per_anim):
                over = {}
                for node, path, T, V in data:
                    k = min(np.searchsorted(T, t), len(T) - 1)
                    over.setdefault(node, {})[path] = list(V[k])
                yield over

    def animated(self):
        s = set()
        for a in self.j.get('animations', []):
            for ch in a['channels']: s.add(ch['target']['node'])
        return s


def skin(P, J, W, M):
    Ph = np.c_[P, np.ones(len(P))]; out = np.zeros((len(P), 3))
    for c in range(J.shape[1]):
        out += W[:, c:c + 1] * np.einsum('nij,nj->ni', M[J[:, c]], Ph)[:, :3]
    return out


def find(names, *keys):
    for k in keys:
        for i, n in enumerate(names):
            if n.lower().endswith(k.lower()): return i
    return None


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('src'); ap.add_argument('dst')
    ap.add_argument('--mechanical-arm', choices=['Right', 'Left'], action='append', default=[],
                    help='рука с механизмом: детали и кулак жёстко едут с предплечьем')
    ap.add_argument('--keep-parts', action='store_true', help='не делать отдельные куски жёсткими')
    ap.add_argument('--backpack', action='store_true',
                    help='баллон или ранец за спиной едет с грудью целиком (персонаж смотрит в +Z)')
    ap.add_argument('--fingers', action='store_true',
                    help='скелет с костями пальцев (rig --fingers): кисть не делать жёсткой, пальцы сжимает код')
    ap.add_argument('--forearm', choices=['Right', 'Left'], action='append', default=[],
                    help='предплечье (рукав, бинты) едет со своей костью: вершины руки между локтем и кистью '
                         'целиком на предплечье, у локтя — плавный переход к плечу; кисть не трогает')
    ap.add_argument('--drum-head', action='store_true',
                    help='голова-барабан (босс Трёхликая): всё в цилиндре головы выше подбородка едет с костью '
                         'головы целиком, чтобы код мог повернуть её на 120° без растяжки; ниже — переход к шее')
    a = ap.parse_args()

    r = Rig(a.src); names = r.names; NJ = len(names)
    jp = r.joint_pos()
    anim_nodes = r.animated()
    if not anim_nodes:
        sys.exit('В файле нет анимаций: скачайте GLB вместе с анимациями')
    animated = np.array([jn in anim_nodes for jn in r.joints])

    # 1. неподвижные кости -> ближайшая анимированная
    remap = np.arange(NJ)
    for k in np.where(~animated)[0]:
        d = np.linalg.norm(jp - jp[k], axis=1); d[~animated] = np.inf
        best = int(np.argmin(d))
        # ближайший анимированный предок выигрывает, если он почти так же близко
        node = r.joints[k]; idx = {jn: i for i, jn in enumerate(r.joints)}
        while node in r.par:
            node = r.par[node]
            if node in idx and animated[idx[node]]:
                if d[idx[node]] <= 1.5 * d[best] + 0.02: best = idx[node]
                break
        remap[k] = best
    moved = {names[k]: names[remap[k]] for k in range(NJ) if remap[k] != k}

    bone = {s: {p: find(names, f'{s}{p}') for p in ['Shoulder', 'Arm', 'ForeArm', 'Hand']} for s in ['Right', 'Left']}
    chest = find(names, 'Spine2', 'Spine1', 'Spine')
    for s_ in ['Right', 'Left']:
        if bone[s_]['Hand'] is None or bone[s_]['ForeArm'] is None:
            print(f'ВНИМАНИЕ: не нашёл кости {s_}ForeArm/{s_}Hand — кулаки и механическая рука не исправлены. '
                  'Нужен скелет с именами Mixamo.')
    report = {'кости заменены': moved, 'куски': []}

    for prim in r.prims:
        P = acc(r.j, r.b, prim['attributes']['POSITION']).astype(float)
        J = acc(r.j, r.b, prim['attributes']['JOINTS_0']).astype(int)
        W = acc(r.j, r.b, prim['attributes']['WEIGHTS_0']).astype(float)
        I = acc(r.j, r.b, prim['indices']).reshape(-1, 3) if 'indices' in prim else np.arange(len(P)).reshape(-1, 3)
        dense = np.zeros((len(P), NJ))
        for c in range(J.shape[1]):
            np.add.at(dense, (np.arange(len(P)), remap[J[:, c]]), W[:, c])
        orig = dense.copy()

        m = trimesh.Trimesh(P, I, process=False); m.merge_vertices(merge_tex=True, merge_norm=True)
        cc = sorted(trimesh.graph.connected_components(m.face_adjacency, min_len=1), key=len, reverse=True)
        comps = [np.unique(I[c]) for c in cc]
        body = comps[0]

        # 3. кулаки
        fists = {}
        for s in ['Right', 'Left']:
            fa, h = bone[s]['ForeArm'], bone[s]['Hand']
            if fa is None or h is None or a.fingers: continue
            d = jp[h] - jp[fa]; d /= np.linalg.norm(d)
            Q = P[body] - jp[h]; t = Q @ d
            rad = np.linalg.norm(Q - np.outer(t, d), axis=1)
            sel = (t > -0.04) & (rad < 0.16) & (np.linalg.norm(Q, axis=1) < 0.25)
            # только вершины, которые и так принадлежат этой руке
            arm_ids = [x for x in bone[s].values() if x is not None]
            # плюс все кости пальцев (потомки кисти)
            for k, jn in enumerate(r.joints):
                node = jn
                while node in r.par:
                    node = r.par[node]
                    if node == r.joints[h]:
                        arm_ids.append(k); break
            sel &= orig[body][:, arm_ids].sum(1) > 0.5
            hw = np.clip((t[sel] + 0.04) / 0.07, 0, 1)
            if s in a.mechanical_arm: hw[:] = 0
            v = body[sel]; dense[v] = 0; dense[v, h] = hw; dense[v, fa] = 1 - hw
            fists[s] = v[(hw >= 1) | (s in a.mechanical_arm)]

        # 4. предплечье по кости (задание 25, раздел 8: бинты громилы тянулись к плечу на 9 см):
        # вершины руки от локтя до кисти — на предплечье, у локтя (t от -0.08 до 0.18 длины) — переход
        # к плечу; кисть и кулак (t > 0.88) не трогаем. Радиус — по вершинам, которые Meshy уже отдал
        # предплечью, с запасом 2 см.
        for s in a.forearm:
            ar, fa, h = bone[s]['Arm'], bone[s]['ForeArm'], bone[s]['Hand']
            if ar is None or fa is None or h is None:
                sys.exit(f'--forearm {s}: нет костей {s}Arm/{s}ForeArm/{s}Hand — нужен скелет с именами Mixamo')
            d = jp[h] - jp[fa]; length = np.linalg.norm(d); d /= length
            Q = P[body] - jp[fa]; t = (Q @ d) / length
            rad = np.linalg.norm(Q - np.outer(t * length, d), axis=1)
            own = orig[body][:, [ar, fa, h]].sum(1) > 0.9
            core = own & (orig[body][:, fa] > 0.5) & (t > 0.2) & (t < 0.9)
            R = float(np.percentile(rad[core], 98)) + 0.02 if core.any() else 0.16
            sel = own & (t > -0.08) & (t < 0.88) & (rad < R)
            x = np.clip((t[sel] + 0.08) / 0.26, 0, 1); fw = x * x * (3 - 2 * x)
            v = body[sel]; dense[v] = 0; dense[v, fa] = fw; dense[v, ar] = 1 - fw
            report['предплечье ' + s] = (R, int((fw >= 1).sum()), int(((fw > 0) & (fw < 1)).sum()))
            print(f'Предплечье {s}: радиус {R:.3f} м; {int((fw >= 1).sum())} вершин на {names[fa]}, '
                  f'{int(((fw > 0) & (fw < 1)).sum())} в переходе к {names[ar]}')

        # 5. ранец: вершины тела за плоскостью спины, между тазом и шеей, в ширину плеч
        if a.backpack and chest is not None:
            hips = find(names, 'Hips'); neck = find(names, 'Neck', 'Head')
            sh = [bone[s]['Shoulder'] for s in ['Right', 'Left'] if bone[s]['Shoulder'] is not None]
            spine_z = jp[chest][2]
            plane = spine_z - 0.14                       # спина — 14 см за позвоночником
            half = max(abs(jp[k][0] - jp[chest][0]) for k in sh) + 0.25 if sh else 0.3
            lo = (jp[hips][1] - 0.15) if hips is not None else jp[chest][1] - 0.5
            hi = (jp[neck][1] + 0.15) if neck is not None else jp[chest][1] + 0.3
            Q = P[body]
            inside = (Q[:, 1] > lo) & (Q[:, 1] < hi) & (np.abs(Q[:, 0] - jp[chest][0]) < half)
            w = np.clip((plane - Q[:, 2]) / 0.04, 0, 1) * inside
            v = body[w > 0]; wv = w[w > 0][:, None]
            hard = np.zeros_like(dense[v]); hard[:, chest] = 1
            dense[v] = (1 - wv) * dense[v] + wv * hard
            report['ранец'] = int((w >= 1).sum())
            print(f'Ранец: {int((w >= 1).sum())} вершин жёстко на {names[chest]}, {int(((w > 0) & (w < 1)).sum())} в переходе')

        # 6. голова-барабан: цилиндр вокруг вертикали через кость головы. Радиус — по вершинам, которые Meshy
        # уже отдал голове выше её кости; выше среза (3 см под костью головы) — голова целиком,
        # от кости шеи до среза — плавный переход (шея скручивается под барабаном, сверху её не видно)
        if a.drum_head:
            head = find(names, 'Head'); neck = find(names, 'Neck')
            if head is None or neck is None:
                sys.exit('--drum-head: нет костей Head/Neck — нужен скелет с именами Mixamo')
            Q = P[body]
            hd = np.hypot(Q[:, 0] - jp[head][0], Q[:, 2] - jp[head][2])
            own = (orig[body][:, head] > 0.9) & (Q[:, 1] > jp[head][1])
            R = float(np.percentile(hd[own], 98)) + 0.01 if own.any() else 0.25
            cut = jp[head][1] - 0.03
            w = np.clip((Q[:, 1] - jp[neck][1]) / max(cut - jp[neck][1], 0.01), 0, 1) * (hd < R)
            v = body[w > 0]; wv = w[w > 0][:, None]
            hard = np.zeros_like(dense[v]); hard[:, head] = 1
            dense[v] = (1 - wv) * dense[v] + wv * hard
            report['барабан'] = (R, cut, int((w >= 1).sum()), int(((w > 0) & (w < 1)).sum()))
            print(f'Голова-барабан: радиус {R:.3f} м, срез на высоте {cut:.3f} м; {int((w >= 1).sum())} вершин жёстко '
                  f'на {names[head]}, {int(((w > 0) & (w < 1)).sum())} в переходе к шее')

        # 2. отдельные куски
        if not a.keep_parts:
            for k, v in enumerate(comps[1:], start=1):
                tot = orig[v].sum(0); dom = int(np.argmax(tot))
                # плечо (ключица) — это спина, а не рука: всё, что Meshy повесил на плечо
                # (ранец, ящик, наплечник), едет с грудью, даже со стороны механической руки
                if dom in (bone['Right']['Shoulder'], bone['Left']['Shoulder']) and chest is not None:
                    dom = chest
                side = next((s for s in ['Right', 'Left']
                             if dom in (bone[s]['Arm'], bone[s]['ForeArm'], bone[s]['Hand'])), None)
                if side in a.mechanical_arm:
                    arm = bone[side]['Arm']
                    dom = arm if tot[arm] / tot.sum() > 0.8 else bone[side]['ForeArm']
                dense[v] = 0; dense[v, dom] = 1
                report['куски'].append((k, len(v), names[dom]))
            # мелкая деталь (до 30 вершин) едет с ближайшей крупной деталью, если та в 5 см
            big = [v for v in comps[1:] if len(v) >= 30]
            for v in comps[1:]:
                if len(v) >= 30 or not big: continue
                c = P[v].mean(0)
                dist = [np.linalg.norm(P[b].mean(0) - c) for b in big]
                b = big[int(np.argmin(dist))]
                if min(dist) < 0.05:
                    dense[v] = dense[b[0]]

        order = np.argsort(-dense, axis=1)[:, :4]
        J2 = order.astype(np.dtype(CT[r.j['accessors'][prim['attributes']['JOINTS_0']]['componentType']]))
        W2 = np.take_along_axis(dense, order, 1); W2 = (W2 / W2.sum(1, keepdims=True)).astype(np.float32)
        for name, arr in [('JOINTS_0', J2), ('WEIGHTS_0', W2)]:
            ai = r.j['accessors'][prim['attributes'][name]]; bv = r.j['bufferViews'][ai['bufferView']]
            if bv.get('byteStride', 0) not in (0, arr.shape[1] * arr.itemsize) or ai.get('normalized'):
                sys.exit(f'Неожиданный формат {name}: исправьте в Blender вручную')
            off = r.base + bv.get('byteOffset', 0) + ai.get('byteOffset', 0); raw = arr.tobytes()
            r.raw[off:off + len(raw)] = raw

        # проверка: насколько меняются расстояния внутри жёстких деталей во всех кадрах
        rng = np.random.default_rng(0)
        groups = {f'кусок {k}': v for k, v in enumerate(comps[1:], start=1) if len(v) >= 20}
        for s, v in fists.items():
            if len(v) > 20: groups[f'кулак {s}'] = v
        stray = {}
        for s in a.forearm:
            fa, h = bone[s]['ForeArm'], bone[s]['Hand']
            d = jp[h] - jp[fa]; length = np.linalg.norm(d); d /= length
            Q = P[body] - jp[fa]; t = (Q @ d) / length
            rad = np.linalg.norm(Q - np.outer(t * length, d), axis=1)
            v = body[(t > 0.25) & (t < 0.85) & (rad < report['предплечье ' + s][0]) & (orig[body][:, fa] > 0.3)]
            stray[s] = (v, [0.0, 0.0])
        pairs = {g: (rng.choice(v, 200), rng.choice(v, 200)) for g, v in groups.items()}
        rest = {g: np.linalg.norm(P[x] - P[y], axis=1) for g, (x, y) in pairs.items()}
        worst_before = {g: 0.0 for g in groups}; worst_after = {g: 0.0 for g in groups}
        Jo, Wo = J, W
        for over in r.frames():
            M = r.mats(over)
            Sb = skin(P, Jo, Wo, M); Sa = skin(P, J2.astype(int), W2.astype(float), M)
            for s, (v, worst) in stray.items():
                fa = bone[s]['ForeArm']; Ph = np.c_[P[v], np.ones(len(v))]
                rigid = (M[fa] @ Ph.T).T[:, :3]
                worst[0] = max(worst[0], float(np.max(np.linalg.norm(Sb[v] - rigid, axis=1))))
                worst[1] = max(worst[1], float(np.max(np.linalg.norm(Sa[v] - rigid, axis=1))))
            for g, (x, y) in pairs.items():
                den = np.maximum(rest[g], 0.01)
                worst_before[g] = max(worst_before[g], float(np.max(np.abs(np.linalg.norm(Sb[x] - Sb[y], axis=1) - rest[g]) / den)))
                worst_after[g] = max(worst_after[g], float(np.max(np.abs(np.linalg.norm(Sa[x] - Sa[y], axis=1) - rest[g]) / den)))
        report['деформация (было -> стало)'] = {g: f'{worst_before[g]*100:.0f}% -> {worst_after[g]*100:.0f}%' for g in groups}
        for s, (v, worst) in stray.items():
            print(f'Предплечье {s}: кожа от кости во всех кадрах до {worst[0]*100:.1f} см -> {worst[1]*100:.1f} см ({len(v)} вершин)')

    open(a.dst, 'wb').write(r.raw)
    print('Кости заменены:', ', '.join(f'{k} -> {v}' for k, v in moved.items()) or 'нет')
    print(f'Жёстких кусков: {len(report["куски"])}')
    print('Деформация жёстких деталей во всех кадрах всех анимаций (0% = не гнутся):')
    for g, v in report['деформация (было -> стало)'].items():
        print(f'  {g:12s} {v}')
    print('Готово:', a.dst)


if __name__ == '__main__':
    main()
