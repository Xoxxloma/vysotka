# Наладчик (fixer)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: поле наладки.

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 1.8 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --backpack`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- Ранец с антеннами и тарелкой, пульт на груди. По правке автора: руки от тела, красный сигнал (глаза, пульт).
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25166-6caf-775c-9971-8a5ac0eec96e
- image-to-image 01a2515c-b2c5-7044-ab65-34e81d69fa26
- image-to-image 01a2515d-df76-72b4-97ad-609baf413990
- image-to-image 01a25164-f082-7058-babe-15196bbb114b
- image-to-image 01a25165-bfe1-77f0-9b65-aa7503c3f20e
- rigging 01a25169-c377-760b-b936-648f7468dd7f

## Задание 28 (game-developer-3, 7 декабря 2026)

- Эмиссия красного отдельной картой (`emission.png`, она же в glb как emissiveTexture, emissiveFactor 1): насыщенный яркий красный текстуры (глаза, визоры, лампы), не ржавчина; яркость — ручкой в игре.
- Красное — визор и лампы. Треугольников 10404, сетка не менялась.
- `fixed_t28.glb` — рядом с `fixed.glb`, скрипты `tools/models/` (README там). Скелет, его покой, inverse bind и ходьба — байт в байт как в `fixed.glb`: Blender только для геометрии, она вписана в оригинал (импорт-экспорт Blender переориентировал бы кости, а перенос клипов Mixamo в игре на них смотрит). Godot читает: Skeleton3D 28 костей, меши со скином, точки — BoneAttachment3D.
