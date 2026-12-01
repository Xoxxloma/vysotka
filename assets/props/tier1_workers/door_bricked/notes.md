# Замурованная дверь, ровная кладка

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1459 треугольников (бюджет 1500), 20 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.732, 0.952, 0.11] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_broken_1.png` — вариант повреждения: пробитая.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a2288b-ae1a-7414-a990-ee6485de3a74` | 9 |
| image-to-image | `01a2288c-acc8-75ab-a33d-f48ee6c9f756` | 9 |
| image-to-3d | `01a228a5-b0eb-7529-b7ab-a6a0cba62bff` | 15 |
| итого | | 33 |

## Запрос последнего концепта

```
Keep this exact object, design, colors, framing and camera unchanged. Only change: several bricks are knocked out leaving a jagged hole in the upper middle with darkness behind it, broken brick pieces on the floor below, cracks running through the mortar.
```
