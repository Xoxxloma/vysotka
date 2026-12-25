# Бухгалтерша (chip_keeper)

Жилец яруса 3, задание 118, design.md §8ш. Концепт `concept_1.png` нравится автору; 3D разрешил 25.12: «да давай две фигуры», о формах потом: «модели вроде ок, главное со светом играться».

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy, 31 500 треугольников; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,62 м; `fixed.glb` — после `fix_meshy_rig.py`, «после» 0 %.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 36 000 треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/chip_keeper/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`, скелет байт в байт прежний.

```
.venv/Scripts/python tools/models/rig/close_holes.py assets/characters/chip_keeper/fixed.glb <hand.glb>
.venv/Scripts/python tools/models/rig/rest_hand.py <hand.glb> <hand.glb> Left --normal=1,-0.1
.venv/Scripts/python tools/models/rig/rest_hand.py <hand.glb> <hand.glb> Right --knuckle-deg 40 --middle-deg 25 --thumb-over 75 --thumb-deg=-5 --thumb 0.06 --thumb-spread 0.042 --thumb-root 0.03
.tools/blender/blender.exe -b --factory-startup -P tools/models/chip_keeper.py -- <hand.glb> <stage>
.venv/Scripts/python tools/models/inject.py <hand.glb> <stage> assets/characters/chip_keeper/fixed_t118.glb
```

Веер из 29 чипов на кости головы, 24 чипа в кармашках фартука (веса ткани под ними), чип в поднятой руке. Руку держит `game/art/raised_hand.gd` (строка `POSES`), огоньки красит `game/art/implants.gd`, свет — `"implants"` в `NeighbourLook.LIGHTS`.

## Отличия от концепта

- Чипы веера крупнее и светлее, их меньше: мелкие тёмные с игровой камеры сливались.
- Карманы матовые, без прозрачного пластика. Чип зажат между большим и остальными пальцами (сетка кисти согнута заранее: у скелета Meshy нет пальцев), ладонь повёрнута к ней.
- Левая рука висит, а не лежит на животе.

## Meshy (29 кр., концепт отдельно — 9)

- концепт `01a2ac78-936b-7437-9907-6030dc7b2d22` — 9 кр.
- image-to-image `01a2ac83-c03e-71e3-a628-35f9322ff158` — 9 кр.
- image-to-3d `01a2ac84-c037-717d-8b3b-e9dd83bd52f2` — 15 кр.
- rigging `01a2ac85-ed02-703d-887c-dd14111ca4c6` — 5 кр.
