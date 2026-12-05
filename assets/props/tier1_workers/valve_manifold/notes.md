# Вентили с цифровым дисплеем

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборки `tech_valves`, `tech_pump_room` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 1326 треугольников, 67 кусков сетки, текстура есть. Сделана из `concept_cyber_1.png`.
- Проверка `check.png`: три стояка, маховики и дисплей на месте; маховики грубые, сверху не важно.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c23-7e4a-75e4-94bc-ff785a99838d` | 9 |
| image-to-image | `01a23c2a-dd13-74c0-9d2e-402214a4c89d` | 9 |
| image-to-3d | `01a23c2d-c89e-72a4-a3d1-866ad12e1c2b` | 15 |
| итого | | 33 |

### Запросы

```
A wall-mounted pipe manifold from the technical floor of a Soviet megablock in the year 2146: three short vertical steel pipes joined by a horizontal header, gate valves with dark grey handwheels, steel pipe clamps, two round pressure gauges with white dials, grey painted steel, worn, rust at the joints, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

```
Keep the same object, design, materials, camera angle and plain light grey background. Upgrade it with technology of the year 2146: one round gauge replaced by a small digital display, a grey sensor box clamped to the pipe with thin fiber optic cables, black electrical tape on the joints. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. No text, no letters, no numbers.
```
