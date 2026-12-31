# Доставщик (delivery_man)

Жилец яруса 3, задание 118, design.md §8ш. Концепт — `concept_1.png`, ориентир второй версии — принятый `portrait/portrait_1.png`. Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,85 м; `fixed.glb` — `fix_meshy_rig.py --keep-parts`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 33 900 треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/delivery_man/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`, скелет байт в байт прежний.

```
.venv/Scripts/python tools/models/rig/box_to_bone.py <in> <out> --box <0 0.4 | -0.4 0> 0.21 0.60 -0.5 0.5 --bone <LeftLeg | RightLeg>   и   --box … -0.1 0.21 … --bone <LeftFoot | RightFoot>
.venv/Scripts/python tools/models/rig/recolor_region.py <body.glb> <body.glb> <plot.png> --box -0.4 0.4 -0.1 0.75 -0.4 0.4 --joints LeftUpLeg,RightUpLeg,LeftLeg,LeftFoot,LeftToeBase,RightLeg,RightFoot,RightToeBase --hue 0.6 --sat 0.04 --gain 2.4 --min-value 0 --flat 0.8 --whole
.venv/Scripts/python tools/models/rig/close_holes.py <body.glb> <body.glb>
.venv/Scripts/python tools/models/rig/rest_hand.py <body.glb> <body.glb> both
.tools/blender/blender.exe -b --factory-startup -P tools/models/delivery_man.py -- <body.glb> <stage>
.venv/Scripts/python tools/models/inject.py <body.glb> <stage> assets/characters/delivery_man/fixed_t118.glb
```

- Первую версию автор забраковал 25.12: «всратый», «лямки обрываются». Эта — вторая.
- Низкий короб вплотную к спине и одна посылка; сплошные лямки через плечо и под мышкой обратно к коробу, лежат по поверхности куртки; тонкий экран со стрелкой на нагрудной стяжке; изогнутый визор на лбу; по одной накладке и одному огню на колено.
- Протезы ниже колена целиком на своих костях (без этого гнулись как шланги) и осветлены до тёмно-серого: чёрные пропадали на тёмном полу.
- Бежит на месте по дорожке (`nb_walk_belt`): клип Mixamo `jog_forward` растянут под скорость ленты (`NeighbourLook.PACES`, `game/art/running_belt.gd`), протезы держит на ленте и не даёт им ломаться у щиколотки `game/art/belt_feet.gd`, голову к герою поворачивает `game/art/head_to_hero.gd`; спина чуть согнута — `game/art/bone_lean.gd`.
- Свет `"side"`. Заплатка сбоя чипа выключена: она ложилась на лицо.

## Отличия от концепта

- Короб ниже и светлее, посылка одна и меньше, болтающегося ремня нет (убран по правке).
- Шарниров и поршней на коленях нет: гладкая накладка.
- Куртка светлее, сутулость слабее, чем на концепте: при большем наклоне камера не видит лица.

## Meshy

- text-to-image `01a2ac78-8fce-72a1-b3f8-ce1b47fee922` — 9 кр.
- image-to-image `01a2ac95-3cd9-757f-ba50-efa52f0f169e` — 9 кр.
- image-to-3d `01a2ac96-fecd-74ee-b730-c0adaae12f3e` — 15 кр.
- rigging `01a2ac98-13b9-72f4-bb79-c6f1c30ba1a9` — 5 кр.
