# Окошко № 7 (window_seven)

Жилец яруса 3, задание 118, design.md §8ш. Концепт — `concept_old_1.png` (состарена из `concept_1.png`). Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,65 м; `fixed.glb` — после `fix_meshy_rig.py`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 36 400 треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/window_seven/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`, скелет байт в байт прежний.

```
.venv/Scripts/python tools/models/rig/recolor_region.py assets/characters/window_seven/fixed.glb <body.glb> <plot.png> --box -0.3 0.3 0.2 0.84 -0.2 0.2 --joints Hips,LeftUpLeg,RightUpLeg,LeftLeg,RightLeg --stain 0.02
.venv/Scripts/python tools/models/rig/recolor_region.py <body.glb> <body.glb> <plot.png> --box -0.5 0.5 0.8 1.42 -0.2 0.2 --joints Hips,Spine,Spine1,Spine2,Neck,LeftShoulder,LeftArm,LeftForeArm,LeftHand,RightShoulder,RightArm,RightForeArm,RightHand --hue 0.09 --sat 0.05 --gain 0.76 --min-value 0.72 --max-sat 0.13
.venv/Scripts/python tools/models/rig/close_holes.py <body.glb> <body.glb>
.venv/Scripts/python tools/models/rig/rest_hand.py <body.glb> <body.glb> both
.tools/blender/blender.exe -b --factory-startup -P tools/models/window_seven.py -- <body.glb> <stage>
.venv/Scripts/python tools/models/inject.py <body.glb> <stage> assets/characters/window_seven/fixed_t118.glb
```

- Короб на спине, две стойки, экран над головой (`WindowScreen`, картинка `screen.png` вырезана из концепта, обесцвечена), пучок проводов от затылка, лямки через плечи до пояса, четыре датчика на лице.
- Пятна Meshy на юбке закрашены, блузка притушена: светлее лица она спорила с ним.
- Свет `"overhead"`: холодный белый сверху, от экрана. Наклон спины и головы — `game/art/bone_lean.gd`. Заплатка сбоя чипа выключена (`NO_CHIP_PATCH`): она ложилась на лицо. Подпись поднята над экраном (`HINT_HEIGHTS`).

## Отличия от концепта

- Экран крупнее и стоит ровнее, провода толще: тонкие с игровой камеры пропадали.
- Датчиков четыре, а не сетка точек: с сеткой лицо рябило и не читалось старым.
- Морщины в игре видны только вблизи; старость держат седина, наклон и поза.
- Руки висят, а не держат шаль.

## Meshy

- text-to-image `01a2ac79-68c9-7587-ac58-f228f0f63647` — 9 кр.
- image-to-image `01a2ac95-2f99-70a9-9163-ca13ad849d0f` — 9 кр.
- image-to-image `01a2ac96-1720-703d-89a8-31e9705b66fe` — 9 кр.
- image-to-3d `01a2ac96-eade-700c-b4f5-5d9c2d8ef0cc` — 15 кр.
- rigging `01a2ac98-13a5-70c0-937d-3ecc6798dca6` — 5 кр.
