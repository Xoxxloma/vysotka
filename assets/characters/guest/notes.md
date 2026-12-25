# Гость (guest)

Жилец яруса 4, задание 118, design.md §8ш. Концепт — `concept_1.png`, портрет — `portrait/portrait_1.png`. Фигуру принял lead 25.12.

## Статус

- `sheet_1.png` — картинка для 3D без имплантов; `model.glb` — Meshy; `char_rigged.glb`, `char_walk.glb` — автоскелет, рост 1,80 м; `fixed.glb` — `fix_meshy_rig.py`.
- В игре: `model` в `ResidentEvents.TABLE`, `ready` пока `false`. Весь жилец — 38.9 тыс. треугольников.

## Рабочий файл — `fixed_t118.glb`

Он же `game/art/characters/guest/fixed.glb`. `fixed.glb` — оригинал Meshy после правки скелета, его не трогаем: импланты вставляет `tools/models/inject.py`.

```
.venv/Scripts/python tools/models/rig/rest_hand.py assets/characters/lightman/fixed.glb <hands.glb> both --knuckle-deg 14 --middle-deg 24 --together 0.3
.venv/Scripts/python tools/models/rig/lend_hands.py assets/characters/guest/fixed.glb <hand.glb> --right <hands.glb> --left <hands.glb> --size 1.02 --cut 0.026 --bridge 0.012 --palms " -0.304,0.953" 0.242,0.97 " -0.989,-0.146" 0.999,0.039
.venv/Scripts/python tools/models/rig/close_holes.py <hand.glb> <hand.glb> --size 0.05
.tools/blender/blender.exe -b --factory-startup -P tools/models/guest.py -- <hand.glb> <stage>
.venv/Scripts/python tools/models/inject.py <hand.glb> <stage> assets/characters/guest/fixed_t118.glb
```

- Сидит в кресле нырка комнаты (`nb_dive_pair`, `Resident.SEAT_META`), предплечья на подлокотниках. Раз в 9 с медленно хлопает четыре раза (`game/art/slow_applause.gd`): так на концепте и в его реплике; lead оставил 25.12.
- Глухой шлем с мелкими огнями, сходящими в каплю, кольцо света за головой, кабели к спинке.
- Кисти в перчатках — кисти Осветителя в чёрном: у родной правой отрывался кончик пальца.
- Свет — `"implants"` в `NeighbourLook.LIGHTS`. Заплатка сбоя чипа выключена (`NO_CHIP_PATCH`): она ложилась на имплант и лицо.

## Отличия от концепта

- Костюм тёмно-серый, на концепте чёрный: чёрный пропадал в кресле.
- Кресло — готовое кресло нырка, оно грубее и светлее нарисованного.
- Большую часть времени руки лежат, на концепте сложены перед грудью.

## Meshy

- text-to-image `01a2ac79-68f5-711d-bdf1-568ec6a12e9b` — 9 кр.
- image-to-image `01a2ac95-2f64-75cf-8318-c673ef993dce` — 9 кр.
- image-to-3d `01a2ac96-e558-703b-b8b8-238bd1e9cc58` — 15 кр.
- rigging `01a2ac98-1438-7368-a66d-a084ce691036` — 5 кр.
