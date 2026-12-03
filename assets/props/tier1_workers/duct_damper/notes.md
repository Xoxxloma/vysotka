# Заслонка короба с дисплеем привода

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборка `vent_damper` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 1555 треугольников, 38 кусков сетки, текстура есть. Сделана из `concept_cyber_1.png`.
- Проверка `check.png`: секция короба, рычаг и коробка привода на месте; 1555 треугольников — чуть выше 1500.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c23-7e94-74e0-bde8-4a221b46c12d` | 9 |
| image-to-image | `01a23c2a-dd2c-7765-ba06-842ab8946700` | 9 |
| image-to-3d | `01a23c2d-c8f8-713b-aca8-3e2cb70ba58f` | 15 |
| итого | | 33 |

### Запросы

```
A ventilation duct damper section from the ventilation shafts of a Soviet megablock in the year 2146, a short square galvanized sheet steel duct segment with rivets and a damper lever handle, an electric actuator box bolted on its side with a bundle of black cables tied with wire, dusty, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

```
Keep the same object, design, materials, camera angle and plain light grey background. Upgrade it with technology of the year 2146: the actuator box got a small status display and indicator lights, the cable bundle has thin fiber optic strands among the black cables. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. No text, no letters, no numbers.
```
