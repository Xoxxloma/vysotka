# Гермодверь с замком

Проп убежища, задание 16 (`tasks/16_shelter.md`, design.md §8к). Стиль и правила — `docs/art-bible.md`.

Для чего: выход из убежища по E (§8к.5): гермодверь со штурвалом и засовами, поверх — самодельный замок с клавиатурой, сканером и янтарным индикатором. Бетонная рама — часть модели.

## Файлы

- `concept_v1_1.png` — утверждённый концепт (автор, 4 декабря 2026, сводная картинка `.logs/lead/shelter_concepts.png`); вариант 1 (вариант 2 — `concept_v2_1.png`: овальный люк).
- `model.glb` — 3D, Smart Topology; `check.png` — проверка; `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Проверка

2901 треугольников, 91 кусков, текстура есть. Габариты (доли, наибольшая ≈ 0.95): [0.803, 0.952, 0.553] — масштаб в игре задаёт сборка комнаты.

## Проблемы

Бетонная рама толстая (глубина около половины высоты): в стене утопить её, наружу — только лицевая сторона.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a24190-3cf6-70e0-87aa-534b2cb679e8` | 9 |
| text-to-image | `01a24190-3cee-730b-a2c8-afdc217c5e26` | 9 |
| image-to-3d | `01a24193-783c-7788-a81b-72b95efd850f` | 15 |
| итого | | 33 |

## Запрос концепта

```
A heavy steel blast door of a Soviet bomb shelter from a Soviet megablock in the year 2091, set in a thick concrete wall frame. A rectangular door with rounded corners, a big steering-wheel handle in the middle, massive hinges and three heavy sliding bolts on the side. Painted dark grey-green steel, chipped paint, rust streaks. Over the old door the crew's homemade electronic lock is bolted on: a small keypad panel with buttons, a hand scanner plate, a bundle of cables held with tape running into the wall, one small indicator light glowing dim amber. Single object, front view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art. No red color anywhere.
```
