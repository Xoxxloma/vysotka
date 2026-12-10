# Очередь — мужчина с кейсом

Сосед (ярус 1), комната-событие «Жилец» (design.md §8ш; задание `tasks/35-neighbours.md`, выбор автора — `docs/tasks/35_playtest_10dec.md`).

## Статус

- Концепт — `concept_3_1.png (переделан заново)`, выбор автора 10 декабря.
- Картинка для 3D — `sheet_step1_1.png` → `sheet_step2_1.png`.
- `model.glb` — Meshy Image to 3D, ~10 000 треугольников, поза A; `check.png`.
- `char_rigged.glb`, `char_walk.glb` — автоскелет Meshy (рост 1.78 м); `fixed.glb` — после `fix_meshy_rig.py`, все строки «после» 0 %; `anim_check.png`.
- `fixed_t40.glb` — правая кисть сжата в кулак (`tools/models/rig/fist.py `--normal=-0.26,-0.96 --mcp 0.125 --pip 0.165 --thumb-spread 0.033``, 65° и 80°; задание 40.10 после кадра очереди: чемодан висела под открытыми пальцами), добавлена кость `mixamorig:RightGrip` в отверстии кулака — чемодан висит из кулака за ручку. Игра берёт его копией `game/art/characters/queue_man/fixed.glb`; `fixed.glb` здесь — исходник после `fix_meshy_rig.py`, не тронут.
- В игре с задания 35.7 (очередь у окна выдачи, `game/art/neighbour_look.gd`).

## Задачи

- кейс с данными — пропом в руку.
- Анимация стояния — клип из библиотеки Mixamo автора (MixamoClip), как у врагов.
- Цвета: без красного, бирюзы и фиолетового; обводки нет.

## Meshy

- text-to-image 01a25d0d-b868-71c0-8a0d-de42a2095c12 — 9 кр.
- text-to-image 01a25d14-1826-73d6-93ca-2aefdc993703 — 9 кр.
- text-to-image 01a25d14-1826-757c-9b39-fe4da642b413 — 9 кр.
- image-to-image 01a25d18-e0d8-701b-8510-cfef433db30a — 9 кр.
- image-to-image 01a25d19-8415-7197-b958-fda887472682 — 9 кр.
- image-to-3d 01a25d1a-5213-7734-a428-08aead55299b — 15 кр.
- rigging 01a25d1d-897d-7693-92c8-95fcacdc5714 — 5 кр.
