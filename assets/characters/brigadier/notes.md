# Бригадир (brigadier)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: Бригада, ярус 2.

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 2.4 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --backpack`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- Табло и флаг на спине. Автор: табло и флаг отделить в Blender и повесить на кость — табло светится и показывает текст.
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25166-f9df-71b0-a2c8-cec34114bee1
- image-to-image 01a2515d-00e4-71a6-89e2-82205a51b40c
- image-to-image 01a2515e-2ee9-7149-ad8f-80be2d00b622
- image-to-image 01a2515f-0c30-75b1-be05-7eb142321297
- rigging 01a2516a-237a-73d3-8ab8-cf16187c2f3f
