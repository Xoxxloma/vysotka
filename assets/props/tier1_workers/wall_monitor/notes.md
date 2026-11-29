# Настенный монитор

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1497 треугольников (бюджет 1500), 29 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.577, 0.952, 0.491] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22868-8826-77b4-ad47-1fff5c53fc19` | 9 |
| image-to-3d | `01a22897-6021-7752-b36f-977a781568f7` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
A wall-mounted display screen in a crude welded grey steel frame with mounting brackets bolted to a cracked concrete wall panel, black cables hanging below, the screen is dark and blank, slightly convex old display glass with scratches, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
