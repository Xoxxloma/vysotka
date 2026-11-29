# Газовая плита

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 2796 треугольников (бюджет 3000), 80 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.646, 0.953, 0.871] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-e0d4-750b-b9a2-c1c7deebd5bb` | 9 |
| image-to-3d | `01a22893-727c-77ad-b8cc-eb2ae1f1f947` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
An old four-burner gas stove in chipped off-white enamel, dark grey steel grates, one oven door hanging crooked, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
