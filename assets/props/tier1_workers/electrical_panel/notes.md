# Щиток с сетевым узлом

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 892 треугольников (бюджет 1500), 50 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.535, 0.954, 0.5] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `concept_rejected.png` — отклонённый вариант (нарушал цвета-сигналы).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22855-45a1-703b-8390-98b38f85937f` | 9 |
| text-to-image | `01a22856-cd4e-7794-bbe8-9a4c1f8c90cb` | 9 |
| text-to-image | `01a22868-1f6e-722c-84dd-997f6bcf1ddc` | 9 |
| image-to-3d | `01a22897-1c7d-77de-aa05-6256fd76e212` | 15 |
| итого | | 42 |

## Запрос последнего концепта

```
An open wall-mounted electrical panel in grey steel with tangled black and dark grey wires spilling out, crude bypass cables wrapped in black tape, a crude grey steel network node box spliced into the cables with jumper clips and small indicator lights glow dim amber status lights, one small red warning lamp is the only red thing, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
