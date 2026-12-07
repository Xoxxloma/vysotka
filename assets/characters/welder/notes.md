# Сварщик (welder)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: луч горелки.

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 1.8 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --backpack`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- Маска с красной щелью, два баллона, горелка в правой руке.
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25164-f0e8-7192-b17e-08f09e5398d3
- image-to-image 01a2515c-b2d2-7008-8df1-cc7231a372eb
- image-to-image 01a2515d-df39-75a0-a96f-c50daf706eba
- rigging 01a25169-c372-70fb-b979-6481cb451104
