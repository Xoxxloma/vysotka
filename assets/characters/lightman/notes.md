# Осветитель (lightman)

Жилец яруса 4, задание 118, design.md §8ш. Концепт — `concept_1.png`, ориентир второй версии — принятый `portrait/portrait_1.png`. Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,78 м; `fixed.glb` — `fix_meshy_rig.py`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 28 тыс. треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/lightman/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`.

```
.venv/Scripts/python tools/models/rig/fist.py assets/characters/lightman/fixed.glb <hand.glb> Right <plot.png> --mcp 0.105 --pip 0.145 --mcp-deg 62 --pip-deg 88 --together 0.4 --thumb-over 32
.venv/Scripts/python tools/models/rig/rest_hand.py <hand.glb> <hand.glb> Left
.venv/Scripts/python tools/models/rig/close_holes.py <hand.glb> <hand.glb> --size 0.05
.tools/blender/blender.exe -b --factory-startup -P tools/models/lightman.py -- <hand.glb> <stage>
.venv/Scripts/python tools/models/inject.py <hand.glb> <stage> assets/characters/lightman/fixed_t118.glb
```

- Первую версию с прожектором вместо руки автор забраковал 25.12 («фонарь рука это просто пиздец кринж»). Эта — вторая: обе руки живые, монокуляр на правом глазу, наушники на шее.
- Стоит у прожектора комнаты (`nb_spotlight`), правый кулак держит его ручку (`Grip`), левая рука вдоль бедра; голова повёрнута к световому кругу. Луч неподвижный, тёплый белый.
- Позы рук — `RaisedHand.POSES`, наклон и поворот — `BoneLean`.
- Свет — `"beam"` в `NeighbourLook.LIGHTS`. Заплатка сбоя чипа выключена (`NO_CHIP_PATCH`): она ложилась на имплант и лицо.

## Отличия от концепта

- Прожектор стоит рядом, а не растёт из руки (решение автора).
- Одежда серая, на концепте чёрная: чёрная сливалась с тёмной сценой.
- Борода и морщины с игровой камеры не читаются.

## Meshy

- text-to-image `01a2ac79-6a05-773a-8967-f891ea0c17c3` — 9 кр.
- image-to-image `01a2ac95-2eeb-775a-a402-bfdddfd681e2` — 9 кр.
- image-to-3d `01a2ac96-e7fb-7264-87a6-67184972d666` — 15 кр.
- rigging `01a2ac98-17ef-710a-acf0-62c94d3b29a7` — 5 кр.
