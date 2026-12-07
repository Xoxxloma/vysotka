# Стахановец (shock)

**Статус: модель Meshy со скелетом, исправлен fix_meshy_rig; ждёт встраивания (game-developer2, план `docs/tasks/27_t2_models_plan.md`).** Роль: основа волн яруса 2.

- Концепт — лист автора (`concept.png`), вырезка; картинка для 3D — два шага Nano Banana Pro по арт-библии (`sheet_step1_1.png` → `sheet*_1.png`).
- 3D: Image to 3D, 10000 треугольников, A-поза; скелет Meshy, рост 1.8 м (`char_rigged.glb`, `char_walk.glb` — бесплатный клип ходьбы).
- `fixed.glb` — `fix_meshy_rig.py char_walk.glb fixed.glb --mechanical-arm Right --backpack`; жёсткие детали 0 %. Проверка — `anim_check.png`.
- Справа поршень, слева клешня, ранец со шлангами.
- Сделано 7 декабря 2026 по «да» автора (задание 27, бюджет пачки 600 кредитов).

Задачи Meshy:
- image-to-3d 01a25164-f06e-714d-bcdd-04e0e05b22b6
- image-to-image 01a2515c-b2cb-717c-aad1-8110940e5587
- image-to-image 01a2515d-df72-773a-93a7-f133c296f853
- rigging 01a25169-c36f-770b-b9bc-d4e29ad837df

## Задание 28 (game-developer-3, 7 декабря 2026)

- Эмиссия красного отдельной картой (`emission.png`, она же в glb как emissiveTexture, emissiveFactor 1): насыщенный яркий красный текстуры (глаза, визоры, лампы), не ржавчина; яркость — ручкой в игре.
- Красное — глаза. Треугольников 10365, сетка не менялась.
- `fixed_t28.glb` — рядом с `fixed.glb`, скрипты `tools/models/` (README там). Скелет, его покой, inverse bind и ходьба — байт в байт как в `fixed.glb`: Blender только для геометрии, она вписана в оригинал (импорт-экспорт Blender переориентировал бы кости, а перенос клипов Mixamo в игре на них смотрит). Godot читает: Skeleton3D 28 костей, меши со скином, точки — BoneAttachment3D.
