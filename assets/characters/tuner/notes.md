# Настройщик (tuner)

Жилец яруса 4, задание 118, design.md §8ш. Концепт — `concept_1.png`, портрет — `portrait/portrait_1.png`. Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,84 м; `fixed.glb` — `fix_meshy_rig.py`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 35.7 тыс. треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/tuner/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`.

```
.venv/Scripts/python tools/models/rig/fist.py assets/characters/tuner/fixed.glb <hand.glb> Right <plot.png> --mcp 0.105 --pip 0.15 --mcp-deg 62 --pip-deg 90 --together 0.6 --thumb 0.03 --thumb-over 38
.venv/Scripts/python tools/models/rig/rest_hand.py <hand.glb> <hand.glb> Left --knuckle-deg 20 --middle-deg 36 --together 0.5
.venv/Scripts/python tools/models/rig/close_holes.py <hand.glb> <hand.glb> --size 0.05
.tools/blender/blender.exe -b --factory-startup -P tools/models/tuner.py -- <hand.glb> <stage>
.venv/Scripts/python tools/models/inject.py <hand.glb> <stage> assets/characters/tuner/fixed_t118.glb
```

- Уши — по 15 стальных пластин на ступице; каждое ухо поворачивается само (`game/art/turning_parts.gd`), голова медленно качается.
- Камертон в правом кулаке стоит вертикально у уха, под левой рукой рулон войлока, на шее круглый индикатор.
- Свет — `"implants"` в `NeighbourLook.LIGHTS`. Заплатка сбоя чипа выключена (`NO_CHIP_PATCH`): она ложилась на имплант и лицо.

## Отличия от концепта

- Камертон поднят к уху, на концепте опущен: он к нему прислушивается (решение lead).
- Рулон светлее и глаже.
- Рукавов нет, как у модели Meshy.

## Meshy

- text-to-image `01a2ac79-7596-7604-bfe5-b5d2020d6e87` — 9 кр.
- image-to-image `01a2ac95-2f92-7238-aabb-7c1dd5aa4ef8` — 9 кр.
- image-to-3d `01a2ac96-e6fa-74c2-af63-6cfe68b957b3` — 15 кр.
- rigging `01a2ac98-13ab-70f1-b33f-fdfee5dedfa9` — 5 кр.
