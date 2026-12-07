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
| `stretch.py` | растяжение кожи на заданных позах (кость повёрнута вокруг оси модели): доля рёбер больше +50 % и +100 %, худшие места. Проверка рига без Godot |

Запуск из корня репозитория, `.venv` с numpy и matplotlib:

```
.venv/Scripts/python.exe tools/models/rig/loader_forks.py assets/characters/loader/fixed.glb assets/characters/loader/fixed_t28.glb <plot.png>
.venv/Scripts/python.exe tools/models/rig/fixer_pack.py assets/characters/fixer/fixed_t28.glb <out.glb> <plot.png>
```

`fixer_pack.py` берёт `fixed_t28.glb` от game-developer-3, где уже есть эмиссия, и меняет в нём только веса.

Позы для проверки рига: `.venv/Scripts/python.exe tools/models/rig/stretch.py <glb> mixamorig:LeftArm:up:60 mixamorig:RightArm:up:-60`.
