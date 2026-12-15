# Рабочий Бригады (brigade_worker)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: Бригада, ярус 2.

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 2.4 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --backpack`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- По правке автора: красная щель визора (была глухая). Визор гаснет, пока рабочего нельзя оглушить.
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25166-6c81-7017-ba37-64df518831fd
- image-to-image 01a2515d-0341-7727-9001-c18f821d1e05
- image-to-image 01a2515e-3070-77f8-9103-8bc8501f7f93
- image-to-image 01a2515f-0c24-71b5-8765-86fb5584205c
- image-to-image 01a25164-f0e1-71c6-b7ca-d74af1dc22d6
- rigging 01a2516a-2549-76ab-896f-09035d6ca6bd

## Задание 28 (game-developer-3, 7 декабря 2026)

- Эмиссия красного отдельной картой (`emission.png`, она же в glb как emissiveTexture, emissiveFactor 1): насыщенный яркий красный текстуры (глаза, визоры, лампы), не ржавчина; яркость — ручкой в игре.
- Красное — глазная щель. Треугольников 10549, сетка не менялась.
- `fixed_t28.glb` — рядом с `fixed.glb`, скрипты `tools/models/` (README там). Скелет, его покой, inverse bind и ходьба — байт в байт как в `fixed.glb`: Blender только для геометрии, она вписана в оригинал (импорт-экспорт Blender переориентировал бы кости, а перенос клипов Mixamo в игре на них смотрит). Godot читает: Skeleton3D 28 костей, меши со скином, точки — BoneAttachment3D.
