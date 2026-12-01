# Бочка

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1556 треугольников (бюджет 1500 — чуть выше бюджета), 10 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.576, 0.951, 0.609] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22853-6ccb-730c-9a9c-d7a3ee749567` | 9 |
| image-to-3d | `01a22890-c606-76ed-af88-64ce32929061` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
A dented grey steel oil drum with rusty rims, faded stencil stripes with no letters, a cable tied around it, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
