# Заместитель (deputy)

Жилец яруса 3, задание 118, design.md §8ш. Концепт `concept_1.png` нравится автору; 3D разрешил 25.12: «да давай две фигуры». Рука и половина лица — срывающийся сигнал, белый шум ему можно: он и есть сбой. Сила помех — «средняя ок».

## Статус

- `sheet_1.png` — картинка для 3D; `model.glb` — Meshy, 30 000 треугольников; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,8 м.
- `fixed.glb` — `fix_meshy_rig.py --keep-parts`: без ключа скрипт делал брюки, ботинки и пластины руки жёсткими и рвал ноги.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 34 000 треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/deputy/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`, скелет байт в байт прежний.

```
.venv/Scripts/python tools/models/rig/close_holes.py assets/characters/deputy/fixed.glb <hand.glb> --joints RightHand
.venv/Scripts/python tools/models/rig/rest_hand.py <hand.glb> <hand.glb> Right
.tools/blender/blender.exe -b --factory-startup -P tools/models/deputy.py -- <hand.glb> <stage>
.venv/Scripts/python tools/models/inject.py <hand.glb> <stage> assets/characters/deputy/fixed_t118.glb
```

- `HoloArm` — зеркальная копия его правой руки в рукаве: левая от Meshy была из пластин и в игре читалась деформированной. `HoloShoulder` и `HoloFace` — тонкие оболочки над плечом и левой половиной головы. Сетка нарезана полосами, номер полосы в UV2: шейдер сдвигает полосу целиком.
- Блок у виска и шлейф из шести жил — `PlugDark`, `PlugSteel`, `PlugLight`.
- Шейдер `game/art/holo_body.gdshader`: спокойно — просвечивает, зерно, светлая полоса развёртки; срыв — полосы съезжают, куски пропадают, рядом копия. Настройка «сбои экрана» выключена — стоит неподвижно.
- Свет — `"side"` в `NeighbourLook.LIGHTS`. В комнате он повёрнут чуть вправо: иначе камера видит только белую половину лица.

## Отличия от концепта

- Рука в рукаве, без мышц; вместо тонких ровных строк — крупное зерно: тонкие строки с игровой камеры рябили или читались серой плотью.
- Глаз и рот на белой половине читаются только вблизи: в игре лицо около 15 точек.
- Правая рука опущена, а не в кармане; кисть в расслабленном полукулаке.
- Заплатка сбоя чипа (`ChipFault`, §8ш.2) выключена (`NeighbourLook.NO_CHIP_PATCH`): она закрывала половину лица, а он сам и есть сбой.

## Meshy (29 кр., концепт отдельно — 9)

- концепт `01a2ac79-6893-7633-bf7b-50a8021a47e4` — 9 кр.
- image-to-image `01a2ac83-c127-7073-8662-ce73256afc76` — 9 кр.
- image-to-3d `01a2ac84-c05c-731f-a199-22b6989385cb` — 15 кр.
- rigging `01a2ac85-ee2f-72cd-b42a-7dbbbbc362b0` — 5 кр.
