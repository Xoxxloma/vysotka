# Ящик с вырванными аугментациями

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1333 треугольников (бюджет 1500), 59 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.92, 0.622, 0.953] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-bd95-7072-97a4-0c654e1f598f` | 9 |
| text-to-image | `01a22867-fe7f-7345-80b7-99c5b56d785e` | 9 |
| image-to-3d | `01a22893-783e-7673-b857-f37816cc2636` | 15 |
| итого | | 33 |

## Запрос последнего концепта

```
A battered wooden crate with grey steel corner brackets, filled with scrap of ripped-out crude cybernetic augmentations: a grey steel mechanical hand, servo motors, cracked circuit boards, tangled black wires and a few rebar pieces, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
