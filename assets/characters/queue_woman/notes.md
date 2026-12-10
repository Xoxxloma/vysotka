# Очередь — женщина с авоськой

Сосед (ярус 1), комната-событие «Жилец» (design.md §8ш; задание `tasks/35-neighbours.md`, выбор автора — `docs/tasks/35_playtest_10dec.md`).

## Статус

- Концепт — `concept_4_1.png (переделка «больше киберпанка»)`, выбор автора 10 декабря.
- Картинка для 3D — `sheet_step1_1.png` → `sheet_step2_1.png`.
- `model.glb` — Meshy Image to 3D, ~10 000 треугольников, поза A; `check.png`.
- `char_rigged.glb`, `char_walk.glb` — автоскелет Meshy (рост 1.62 м); `fixed.glb` — после `fix_meshy_rig.py`, все строки «после» 0 %; `anim_check.png`.
- `fixed_t40.glb` — левая кисть сжата в кулак (`tools/models/rig/fist.py `--mcp 0.105 --pip 0.145 --thumb 0.024``, 65° и 80°; задание 40.10 после кадра очереди: авоська висела под открытыми пальцами), добавлена кость `mixamorig:LeftGrip` в отверстии кулака — авоська висит из кулака за ручку. Игра берёт его копией `game/art/characters/queue_woman/fixed.glb`; `fixed.glb` здесь — исходник после `fix_meshy_rig.py`, не тронут.
- В игре с задания 35.7 (очередь у окна выдачи, `game/art/neighbour_look.gd`).

## Задачи

- авоська — пропом в руку.
- Анимация стояния — клип из библиотеки Mixamo автора (MixamoClip), как у врагов.
- Цвета: без красного, бирюзы и фиолетового; обводки нет.

## Meshy

- text-to-image 01a25d0c-e7ab-7139-8377-a7467d962d13 — 9 кр.
- text-to-image 01a25d0d-507f-7198-b277-9881af13bc86 — 9 кр.
- image-to-image 01a25d14-1942-74f4-9c6f-9dcc6c78a864 — 9 кр.
- image-to-image 01a25d14-1969-76bc-b8ef-79205bc6614e — 9 кр.
- image-to-image 01a25d18-e0ab-7552-b433-e968ad24a63a — 9 кр.
- image-to-image 01a25d19-8469-7579-a989-bf18af823769 — 9 кр.
- image-to-3d 01a25d1a-51f3-767b-9cf3-e7d26e2911f4 — 15 кр.
- rigging 01a25d1d-896f-7421-a8ea-4ef83a0119f6 — 5 кр.
