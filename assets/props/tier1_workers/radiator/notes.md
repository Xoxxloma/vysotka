# Батарея с терморегулятором

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1473 треугольников (бюджет 1500), 25 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.958, 0.833, 0.201] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-52dd-7038-88e4-097e60bba756` | 9 |
| text-to-image | `01a22867-75fc-71a0-80d3-867222d9ebe6` | 9 |
| image-to-3d | `01a22894-deca-73a7-b13d-27f8a48b36aa` | 15 |
| итого | | 33 |

## Запрос последнего концепта

```
An old cast iron sectional radiator painted dull grey-green, paint peeling, a rusty grey steel valve and pipe stubs, and a crude grey steel thermostat control box wired to the valve with black cables and electrical tape, a tiny blank amber readout with no digits, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
