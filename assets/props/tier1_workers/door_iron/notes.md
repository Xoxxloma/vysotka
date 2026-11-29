# Железная дверь

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 3056 треугольников (бюджет 3000 — чуть выше бюджета), 31 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.515, 0.952, 0.121] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_worn_1.png` — вариант повреждения: слегка.
- `concept_wrecked_1.png` — вариант повреждения: сильно.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a2288b-ae11-7662-9ddd-f169d3572027` | 9 |
| image-to-image | `01a2288c-ac75-755d-b1fe-909d677a758e` | 9 |
| image-to-image | `01a2288c-ace7-734e-b1f0-e1f502a0bc4c` | 9 |
| image-to-3d | `01a22896-fd45-720a-b7a5-fd0f2f69c422` | 15 |
| итого | | 42 |

## Запрос последнего концепта

```
Keep this exact object, design, colors, framing and camera unchanged. Only change: the door is badly dented and bent, partly torn from its upper hinge, and boarded over with crooked old wooden planks and a sheet of scrap metal nailed and wired across it.
```
