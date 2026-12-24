# tools/models/rig — риги моделей правкой glb (задание 28, §2)

Скрипты, которыми перевешены и доригованы модели яруса 2. Blender не нужен. Импорт и экспорт glTF через Blender переориентирует покой костей, а перенос клипов Mixamo в игре (`MixamoClip`) на него смотрит (`tools/models/README.md`). Поэтому glb правится напрямую:

- новые кости дописываются в узлы и в skin, их inverse bind — в конец;
- вершины перевешиваются на месте, в `JOINTS_0` и `WEIGHTS_0`.

Старые узлы, их покой, прежние inverse bind, меши, материалы, текстуры и клипы остаются байт в байт.

| Скрипт | Что делает |
| --- | --- |
| `gltf_edit.py` | чтение и запись glb, `add_joint` (кость под родителем с заданным покоем и её inverse bind), запись строк аксессора |
| `mesh_islands.py` | острова меша (связность по треугольникам и совпавшим точкам): размер, рамка, кости; запуск — список островов |
| `skin_eval.py` | скиннинг меша на кадре своего клипа glb (линейная выборка), чтобы проверить веса без Godot |
| `loader_forks.py` | Погрузчик: кости `LeftFork`/`RightFork` (дети кистей, голова у запястья, оси модели); каретка, мачта и зуб каждой вилы держатся ими целиком |
| `fixer_pack.py` | Наладчик: ранец, антенны и их основания над головой — целиком на `Spine2`; петля шланга у паха — на `Hips` |
| `fused_cart.py` | Приросший: корень `Cart` рядом с `Hips` держит тележку и бак, `Claw` — ребёнок левого предплечья — клешню. Срезаны 154 клеящих треугольника между тележкой и руками или клешнёй |
| `loader_glue.py` | Погрузчик (задание 30.4): срезаны 269 клеящих треугольников между вилами и кистями или предплечьями — вилы выезжают по полосе и переворачиваются над головой, эти треугольники тянули руки к вилам |
| `fist.py` | Кулак (задание 40.10, замечание автора «ключ не лежит в руке»): у ригов Meshy нет костей пальцев, поэтому четыре пальца кисти загибаются в самом glb — вершины поворачиваются к ладони вокруг линии костяшек и средних суставов, большой палец не трогается, нормали поворачиваются вместе с вершинами. Под кистью добавляется кость `<Side>Grip` в отверстии кулака, без своих вершин: её +Y идёт вдоль отверстия к мизинцу, +X — из ладони. На неё игра вешает вещь (`game/art/fist_grip.gd`). Пишет график кисти до и после с отверстием |
| `stretch.py` | растяжение кожи на заданных позах (кость повёрнута вокруг оси модели): доля рёбер больше +50 % и +100 %, худшие места. Проверка рига без Godot |
| `conductor_coat.py` | Дирижёр (задание 115): фрак ниже пояса — на 18 своих костях `Coat<столбец>_<звено>` под `Hips`, полы отделены от брюк по сечениям, ни кисть, ни голень их не держит. Качает их игра (`SpringBoneSimulator3D`) |

Запуск из корня репозитория, `.venv` с numpy и matplotlib:

```
.venv/Scripts/python.exe tools/models/rig/loader_forks.py assets/characters/loader/fixed.glb assets/characters/loader/fixed_t28.glb <plot.png>
.venv/Scripts/python.exe tools/models/rig/fixer_pack.py assets/characters/fixer/fixed_t28.glb <out.glb> <plot.png>
```

`fixer_pack.py` берёт `fixed_t28.glb` от game-developer-3, где уже есть эмиссия, и меняет в нём только веса.

Кулаки (задание 40.10; оригинал `fixed.glb` не трогается, игра берёт `fixed_t40.glb` как свой `fixed.glb`):

```
.venv/Scripts/python.exe tools/models/rig/fist.py assets/characters/foreman/fixed.glb assets/characters/foreman/fixed_t40.glb Right <plot.png> --mcp-deg 65 --pip-deg 80
.venv/Scripts/python.exe tools/models/rig/fist.py assets/characters/queue_man/fixed.glb assets/characters/queue_man/fixed_t40.glb Right <plot.png> --mcp-deg 65 --pip-deg 80 --normal=-0.26,-0.96 --mcp 0.125 --pip 0.165 --thumb-spread 0.033
.venv/Scripts/python.exe tools/models/rig/fist.py assets/characters/queue_woman/fixed.glb assets/characters/queue_woman/fixed_t40.glb Left <plot.png> --mcp-deg 65 --pip-deg 80 --mcp 0.105 --pip 0.145 --thumb 0.024
```

Кисти у моделей разные. Где костяшки (`--mcp`) и средние суставы (`--pip`), видно по срезам, которые скрипт печатает, и по графику «до». Ось ладони скрипт берёт поперёк самой широкой стороны пальцев. Если пальцы на графике «до» видны с ребра, а не веером, ось задаётся вручную: `--normal x,z`, в сторону ладони. Так у мужчины из очереди: его пальцы согнуты веером. Большой палец отсекается по расстоянию вдоль нормали (`--thumb`) или вдоль размаха к указательному (`--thumb-spread`).

Позы для проверки рига: `.venv/Scripts/python.exe tools/models/rig/stretch.py <glb> mixamorig:LeftArm:up:60 mixamorig:RightArm:up:-60`.
