# Передовик

Сосед (ярус 2), комната-событие «Жилец» (design.md §8ш; задание `tasks/35-neighbours.md`, выбор автора — `docs/tasks/35_playtest_10dec.md`).

## Статус

- Концепт — `concept_2_1.png (медаль — шестерня)`, выбор автора 10 декабря.
- Картинка для 3D — `sheet_step1_1.png` → `sheet_step2_1.png`.
- `model.glb` — Meshy Image to 3D, ~10 000 треугольников, поза A; `check.png`.
- `char_rigged.glb`, `char_walk.glb` — автоскелет Meshy (рост 1.9 м); `fixed.glb` — после `fix_meshy_rig.py`, все строки «после» 0 %; `anim_check.png`.
- `fixed_t40.glb` — правая кисть сжата в кулак (`tools/models/rig/fist.py`, задание 40.10: «ключ не лежит в руке»): пальцы загнуты к ладони на 65° в костяшках и на 80° в средних суставах, большой палец прежний; добавлена кость `mixamorig:RightGrip` в отверстии кулака. Игра берёт его копией `game/art/characters/foreman/fixed.glb`; `fixed.glb` здесь — исходник после `fix_meshy_rig.py`, не тронут.
- В игре с задания 35.7 (сосед-передовик, `game/art/neighbour_look.gd`).

## Задачи

- гаечный ключ — пропом в руку (с задания 40.10 — насквозь через кулак, `game/art/fist_grip.gd`); хромированная рука — fix_meshy_rig --mechanical-arm Left.
- Анимация стояния — клип из библиотеки Mixamo автора (MixamoClip), как у врагов.
- Цвета: без красного, бирюзы и фиолетового; обводки нет.

## Meshy

- text-to-image 01a25d0f-9bb8-70eb-a283-c1a32e975086 — 9 кр.
- text-to-image 01a25d0f-9e72-743c-ab2c-3cfec1c8fb61 — 9 кр.
- image-to-image 01a25d18-e0eb-72e0-9a0e-d5eeed811228 — 9 кр.
- image-to-image 01a25d19-8444-75af-a804-fd42f6f2ba39 — 9 кр.
- image-to-3d 01a25d1a-5263-7448-a12e-a1f232029a58 — 15 кр.
- rigging 01a25d1d-8968-77b2-a34d-5496b4c9546c — 5 кр.
