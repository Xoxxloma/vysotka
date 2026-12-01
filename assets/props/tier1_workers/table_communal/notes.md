# Стол-мастерская (рука-аугментация)

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 2456 треугольников (бюджет 3000), 120 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.951, 0.58, 0.638] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-e03e-775f-ba3c-561bdf367cbc` | 9 |
| text-to-image | `01a22867-feba-746e-8009-8c66ae80a38c` | 9 |
| image-to-3d | `01a22893-7676-76d0-9081-f20642038fd5` | 15 |
| итого | | 33 |

## Запрос последнего концепта

```
A communal kitchen table with a worn checkered oilcloth top in muted grey-blue and wooden legs; on it lies a half-disassembled crude cybernetic worker's arm made of grey steel plates, servo motors and black wires, next to a soldering iron, small tools with grey and black handles and a chipped enamel mug, no red color anywhere, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
