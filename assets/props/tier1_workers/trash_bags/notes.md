# Мешки с мусором

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1307 треугольников (бюджет 1500), 73 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.961, 0.459, 0.94] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22885-35b1-72ed-9f0f-11ed82731eca` | 9 |
| image-to-3d | `01a22897-dc89-74bf-a707-7eb9c83e5111` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
A heap of torn black and dark grey garbage bags with cardboard boxes, crushed tin cans and old rags spilling out, from a Soviet megablock in the year 2146. No logos, no text, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
