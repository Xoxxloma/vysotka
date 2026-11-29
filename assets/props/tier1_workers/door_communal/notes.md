# Дверь коммуналки, обитая, целая

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 2994 треугольников (бюджет 3000), 67 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.569, 0.953, 0.075] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `concept_worn_1.png` — вариант повреждения: слегка.
- `concept_wrecked_1.png` — вариант повреждения: сильно.
- `concept_wrecked_rejected.png` — отклонённый: жёлтый поролон (жёлтый — цвет элиты).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-52e4-723e-9ad3-3a6e02c411b7` | 9 |
| text-to-image | `01a22867-75fb-7473-ae41-69772600685f` | 9 |
| image-to-image | `01a2288b-af04-748e-a011-9c688dc15b51` | 9 |
| image-to-image | `01a2288b-af36-7662-a6d2-9c4437ab7a43` | 9 |
| image-to-image | `01a2288d-b02f-71fd-b5be-d901cadfc349` | 9 |
| image-to-3d | `01a22896-3ec0-745e-9d90-344780d3b23a` | 15 |
| итого | | 60 |

## Запрос последнего концепта

```
Keep this exact door, damage, framing, colors and camera unchanged. Only change: the exposed stuffing under the torn leatherette is dirty dark grey padding, not yellow and not orange.
```
