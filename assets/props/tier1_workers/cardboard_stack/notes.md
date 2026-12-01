# Коробки

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1165 треугольников (бюджет 1500), 81 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.944, 0.68, 0.957] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22885-a492-77f3-ba15-fc23a0bc13bc` | 9 |
| image-to-3d | `01a22894-f43f-7383-8f0e-bdabf5d5f333` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
A sagging stack of soggy cardboard boxes tied with string, one box collapsed and spilling old newspapers and broken glass bottles, from a Soviet megablock in the year 2146. No logos, no text, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
