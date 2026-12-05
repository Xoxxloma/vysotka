# Игрушки с игрушечным роботом

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборка `flat_kids` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 2972 треугольников, 69 кусков сетки, текстура есть. Сделана из `concept_cyber_1.png`.
- Проверка `check.png`: лошадка, мишка, коробка с кубиками и робот — отдельными формами.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c23-7e47-7098-8e71-169764ba10a8` | 9 |
| image-to-image | `01a23c2a-dd38-74f1-8418-4040b791915d` | 9 |
| image-to-3d | `01a23c2d-c8e5-7426-a27e-c44a9b44f66e` | 15 |
| итого | | 33 |

### Запросы

```
A small pile of old Soviet children toys from a Soviet megablock in the year 2146, one compact group on the floor: a worn wooden rocking horse with chipped faded paint, a torn cardboard box of wooden blocks, a plush bear missing one eye, a small dented tin truck, muted faded colors, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

```
Keep the same object, design, materials, camera angle and plain light grey background. Replace the tin truck with a small broken toy robot of the year 2146 with dim amber eyes and a cracked plastic body; keep the rocking horse, the bear and the box of blocks. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. No text, no letters, no numbers.
```
