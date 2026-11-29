# Матрас

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1442 треугольников (бюджет 1500), 12 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.961, 0.207, 0.579] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22885-35d6-7022-bb35-0682f572edc4` | 9 |
| image-to-3d | `01a228a4-b0db-76df-b937-60a69e36540b` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
An old stained striped mattress lying on the floor, torn with springs poking out, a dirty grey blanket on it, from a Soviet megablock in the year 2146. No logos, no text, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
