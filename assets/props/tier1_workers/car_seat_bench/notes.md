# Лавка из автокресел

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1480 треугольников (бюджет 1500), 28 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.965, 0.8, 0.484] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22880-f96c-7256-95cd-4559d8b3cdeb` | 9 |
| image-to-3d | `01a22894-dcf0-7158-b160-bb88530c99d7` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
Two worn car seats in cracked dark grey vinyl taken out of an old boxy Soviet 1970s compact sedan with twin round headlights, a flat grille and faded pale grey-blue paint, bolted side by side onto a welded grey steel frame to make a bench, stuffing poking out of one seat, from a Soviet megablock in the year 2146. No logos, no badges, no license plates, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
