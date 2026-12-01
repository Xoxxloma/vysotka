# Лавка

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1453 треугольников (бюджет 1500), 42 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.952, 0.41, 0.244] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-dd04-71f0-b364-6daa10759ff3` | 9 |
| image-to-3d | `01a228a4-b598-7099-aff7-cb1fd279cdcb` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
A long wooden bench with dark worn planks on grey cast iron legs, one plank cracked and repaired with wire, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
