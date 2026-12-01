# Обломки с разбитым дроном

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 2631 треугольников (бюджет 3000), 117 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.957, 0.482, 0.891] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22855-69cd-7362-9489-b945a779d319` | 9 |
| text-to-image | `01a22868-86d4-754d-a439-4add35cca099` | 9 |
| image-to-3d | `01a22895-204a-728f-b966-edff6cca3cce` | 15 |
| итого | | 33 |

## Запрос последнего концепта

```
A low pile of broken concrete chunks with bent rusty grey rebar sticking out, mixed with the wreckage of a crashed small delivery drone in dented grey steel with a snapped rotor arm and torn black wires, dust and small debris, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
