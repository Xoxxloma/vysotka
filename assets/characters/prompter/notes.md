# Суфлёр (prompter)

Жилец яруса 4, задание 118, design.md §8ш. Концепт — `concept_1.png`, портрет — `portrait/portrait_1.png`. Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,62 м; `fixed.glb` — `fix_meshy_rig.py`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 32.7 тыс. треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/prompter/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`.

```
.venv/Scripts/python tools/models/rig/fist.py assets/characters/lightman/fixed.glb <right.glb> Right <plot.png> --mcp 0.105 --pip 0.145 --mcp-deg 85 --pip-deg 95 --together 0.4 --thumb-over 34 --point 14
.venv/Scripts/python tools/models/rig/fist.py assets/characters/lightman/fixed.glb <left.glb> Left <plot.png> --mcp 0.105 --pip 0.145 --mcp-deg 8 --pip-deg 78 --together 0.5
.venv/Scripts/python tools/models/rig/lend_hands.py assets/characters/prompter/fixed.glb <hand.glb> --right <right.glb> --left <left.glb> --size 0.96 --palms " -0.955,-0.298" 0.986,-0.166 " -0.989,-0.146" 0.999,0.039
.venv/Scripts/python tools/models/rig/close_holes.py <hand.glb> <hand.glb> --size 0.05
.tools/blender/blender.exe -b --factory-startup -P tools/models/prompter.py -- <hand.glb> <stage>
.venv/Scripts/python tools/models/inject.py <hand.glb> <stage> assets/characters/prompter/fixed_t118.glb
```

- Кисти Meshy были рваные и в чёрных пятнах: их заменили кистями Осветителя в цвет его кожи, предплечье переходит в кисть плавно (`lend_hands.py`), пятна закрашены.
- Перед лицом прозрачное стекло, по верхней части бегут строки (`game/art/prompt_glass.gdshader`, меш `PromptGlass`), глаза видны. Три микрофона у подбородка, папка зажата под левым локтем.
- Правая рука: ровный кулак, вверх поднят указательный палец.
- Свет — `"booth"` в `NeighbourLook.LIGHTS`. Заплатка сбоя чипа выключена (`NO_CHIP_PATCH`): она ложилась на имплант и лицо.

## Отличия от концепта

- Строки на стекле без букв: с игровой камеры буквы рябили.
- Маска на рту из текстуры Meshy, на концепте её закрывают микрофоны.
- Стекло чуть меньше и ровнее.

## Meshy

- text-to-image `01a2ac79-6886-71fd-a1b8-45d128f549e0` — 9 кр.
- image-to-image `01a2ac95-2f6c-7378-962d-1075ead6dca7` — 9 кр.
- image-to-3d `01a2ac96-e30d-7298-a0e4-c1f27984c5d4` — 15 кр.
- rigging `01a2ac98-17e8-7460-91b6-3e2de02c187c` — 5 кр.
