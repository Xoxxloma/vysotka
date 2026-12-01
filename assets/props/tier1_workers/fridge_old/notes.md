# Холодильник с экранчиком

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 2995 треугольников (бюджет 3000), 12 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.439, 0.951, 0.408] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22855-25c2-7283-9709-7380e4122109` | 9 |
| text-to-image | `01a22867-ff09-7419-9c07-f14b6a3626c2` | 9 |
| image-to-3d | `01a22893-7468-712e-90c9-055ff08dae3f` | 15 |
| итого | | 33 |

## Запрос последнего концепта

```
An old rounded refrigerator in yellowed off-white enamel with a big grey steel handle, a small cracked rectangular display built into the door glowing dim amber with no text, a dent in the door, rust at the bottom, no logo, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
