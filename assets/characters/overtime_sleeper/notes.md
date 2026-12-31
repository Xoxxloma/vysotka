# Сверхурочный (overtime_sleeper)

Жилец яруса 3, задание 118, design.md §8ш. Концепт — `concept_1.png`. Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,78 м; `fixed.glb` — `fix_meshy_rig.py --keep-parts`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 36 200 треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/overtime_sleeper/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`, скелет байт в байт прежний.

```
.venv/Scripts/python tools/models/rig/recolor_region.py assets/characters/overtime_sleeper/fixed.glb <body.glb> <plot.png> --box -0.5 0.5 0.9 1.52 -0.3 0.3 --joints Hips,Spine,Spine1,Spine2,Neck,LeftShoulder,LeftArm,LeftForeArm,LeftHand,RightShoulder,RightArm,RightForeArm,RightHand --hue 0.6 --sat 0.03 --gain 0.74 --min-value 0.6 --max-sat 0.13
.venv/Scripts/python tools/models/rig/close_holes.py <body.glb> <body.glb>
.venv/Scripts/python tools/models/rig/rest_hand.py <body.glb> <body.glb> both --knuckle-deg 8 --middle-deg 22 --together 0.3 --thumb-deg 10
.tools/blender/blender.exe -b --factory-startup -P tools/models/overtime_sleeper.py -- <body.glb> <stage>
.venv/Scripts/python tools/models/inject.py <body.glb> <stage> assets/characters/overtime_sleeper/fixed_t118.glb
```

- Экзоскелет: позвонки вдоль спины, балки и шарниры снаружи обеих рук (каждая балка на своей кости и сгибается с локтем), ремни петлёй под мышками, браслеты.
- У левого виска тонкая накладка по форме черепа: плоский динамик и ряд из четырёх огоньков вызова (`SleeperCall<n>Light`), игра перемигивает их; шланги от неё к столбу на спине. Первый модуль был толстой коробкой, автор 25.12: «потоньше сделать, она слишком большая, в остальном ок».
- Предплечья держит `game/art/raised_hand.gd`, кисти печатают и огни мигают в `game/art/air_typing.gd`, голова свешена в `game/art/bone_lean.gd`.
- Свет `"side"`. Заплатка сбоя чипа выключена: она садилась на модуль у виска.

## Отличия от концепта

- Огоньки вызова мелкие: с игровой камеры каждый около точки.
- Детали экзоскелета крупнее и светлее, поршней и тонких тяг нет.
- Пальцы не гнутся по отдельности: у скелета Meshy их нет, печатает вся кисть.
- Глаза закрыты, но с игровой камеры это не читается; сон держат голова и поза.

## Meshy

- text-to-image `01a2ac79-689a-716c-93a8-bdfe6aac59a4` — 9 кр.
- image-to-image `01a2ac95-2ec1-73af-883d-801c385d7b42` — 9 кр.
- image-to-3d `01a2ac96-e77d-7586-b327-8ff21ac1cb75` — 15 кр.
- rigging `01a2ac98-13ec-7115-a0a7-34c453fcc674` — 5 кр.
