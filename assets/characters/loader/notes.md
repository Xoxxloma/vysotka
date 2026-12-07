# Погрузчик (loader)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: таран вилами.

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 2.4 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --mechanical-arm Right --backpack`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- Вилы срослись с руками, батарея на спине. Картинка для 3D снята чуть сверху (автор: проверить вилы — целы). Левая рука-вила без флага механической руки: при встраивании проверить изгиб.
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25164-f0b6-778d-91c4-45a1b1af9ce7
- image-to-image 01a2515c-b2f1-72cb-bb61-ac7882d87067
- image-to-image 01a2515d-df53-74e0-a53e-71b39c4f0496
- image-to-image 01a2515f-0c38-70a0-81a6-0ed290ddd6e0
- rigging 01a2516a-217f-72a6-bb86-8bf5d602b26c
