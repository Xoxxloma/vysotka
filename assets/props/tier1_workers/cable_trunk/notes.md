# Кабельный ствол из стены

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборки `hall_landing`, `tech_cabinets` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 1282 треугольников, 62 кусков сетки, текстура есть. Сделана из `concept_1.png`.
- Проверка `check.png`: кусок стены с проломом и жгут кабелей на месте; кусок стены — часть модели, ставится к стене.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c2a-dacc-7641-96b5-3a96788d33fe` | 9 |
| image-to-3d | `01a23c2f-326d-71e0-968c-198c8565728c` | 15 |
| итого | | 24 |

### Запросы

```
A thick trunk of bundled cables bursting out of a broken section of concrete wall from a Soviet megablock in the year 2146: dozens of black cables and thin fiber optic strands, two grey junction boxes with small indicator lights, cable ties and black electrical tape, the wall piece is part of the object. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
