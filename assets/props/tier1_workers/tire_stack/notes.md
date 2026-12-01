# Покрышки

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1587 треугольников (бюджет 1500 — чуть выше бюджета), 11 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.961, 0.918, 0.647] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22885-35c5-7513-9b1e-91acd6e4b4c5` | 9 |
| image-to-3d | `01a228a4-b1e6-705e-b1ff-2a34c2bccc66` | 15 |
| итого | | 24 |

## Запрос последнего концепта

```
A stack of four worn-out old car tyres, one leaning against the stack, a coil of black cable thrown on top, from a Soviet megablock in the year 2146. No logos, no text, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
