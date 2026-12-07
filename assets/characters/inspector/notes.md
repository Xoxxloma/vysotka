# Контролёр ОТК (inspector)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: штамп «БРАК».

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 2.1 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --mechanical-arm Right`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- Ходули. Meshy потерял штамп и планшет: справа клешня, слева обычная кисть. Штамп и планшет — крепежом в Godot (план dev2, п. 8).
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25166-b21a-7094-bf7e-06a253f092c0
- image-to-image 01a2515c-b2bd-714e-9c59-ad5761568db6
- image-to-image 01a2515d-df4a-7690-8aa7-3627c3cbb12c
- image-to-image 01a2515f-0c5e-7545-847d-78d2a0190826
- rigging 01a25169-feaf-722b-9767-2d09f66a8dd4
