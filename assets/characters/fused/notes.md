# Приросший (fused)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: на рельсе, §8як.9.

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 1.9 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --mechanical-arm Left --backpack`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- Торс на тележке-станке, клешня слева. Риг лёг (Meshy); ног нет — ходьба не нужна, клешня — для удара.
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25166-d39e-707f-a4bd-e5fb6a447486
- image-to-image 01a2515d-00a4-7127-9b7d-4421dfba9a8c
- image-to-image 01a2515e-2d2b-73e6-8db8-f246417f3afc
- image-to-image 01a2515f-0c3f-7644-a31c-2ab92759332b
- rigging 01a2516a-3af2-71a8-9688-963e8cbedad5
