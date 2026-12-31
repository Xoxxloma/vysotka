# Пятая слева (fifth_left)

Жилец яруса 4, задание 118, design.md §8ш. Концепт — `concept_1.png`, портрет — `portrait/portrait_1.png`. Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,72 м; `fixed.glb` — `fix_meshy_rig.py`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 45.6 тыс. треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/fifth_left/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`.

```
.venv/Scripts/python tools/models/rig/smooth_face.py assets/characters/fifth_left/fixed.glb <face.glb> --half 0.066 --chin 1.458 --eyes 1.541 --brows 1.582 --mouth 1.496
.venv/Scripts/python tools/models/fifth_skirt.py <face.glb> <body.glb>
.venv/Scripts/python tools/models/rig/fist.py <body.glb> <hand.glb> Left <plot.png> --mcp 0.09 --pip 0.13 --mcp-deg 60 --pip-deg 70 --together 0.4 --thumb 0.018 --thumb-over 20
.venv/Scripts/python tools/models/rig/rest_hand.py <hand.glb> <hand.glb> Right --middle-deg 25
.venv/Scripts/python tools/models/rig/close_holes.py <hand.glb> <hand.glb> --size 0.05
.tools/blender/blender.exe -b --factory-startup -P tools/models/fifth_left.py -- <hand.glb> <stage>
.venv/Scripts/python tools/models/inject.py <hand.glb> <stage> assets/characters/fifth_left/fixed_t118.glb
```

- Сидит на стуле комнаты (`Resident.SEAT_META`, клип `sitting_breathing`): подбородок на левой кисти, правая ладонь на пачке. От удара рядом со стула не сходит.
- Ноги-протезы белые, на пальцах; ступни танцуют сами (`game/art/pointe_feet.gd`): 5,2 с шагают, 1 с стоят.
- Пачка сделана заново под сидящую фигуру (`fifth_skirt.py`): юбка Meshy на сгибе висела лоскутами. Лицо выровнено: и сетка, и разводы в текстуре.
- Цепочка огней идёт от уха через плечо по позвоночнику.
- Свет — `"side"` в `NeighbourLook.LIGHTS`. Заплатка сбоя чипа выключена (`NO_CHIP_PATCH`): она ложилась на лицо.

## Отличия от концепта

- Пачка жёстче и шире, на концепте мягкая ткань.
- Кофта закрывает оба плеча, на концепте одно открыто.
- Стул деревянный из комнаты, светлее.

## Meshy

- text-to-image `01a2ac79-68cc-71af-be5c-3171b63b29b1` — 9 кр.
- image-to-image `01a2ac95-2f20-75b2-b461-29dbd3f6887d` — 9 кр.
- image-to-3d `01a2ac96-e701-7203-85c6-f914f60e75b3` — 15 кр.
- rigging `01a2ac98-13e9-7605-b77c-850f960d2a78` — 5 кр.
