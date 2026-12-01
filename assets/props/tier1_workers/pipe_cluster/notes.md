# Трубы с оптоволокном

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

- `model.glb`: 1318 треугольников (бюджет 3000), 71 кусков сетки, текстура есть.
- Габариты в файле (x, y, z, м): [0.189, 0.953, 0.201] — Meshy нормирует размер, реальный рост задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски. Форма совпадает с концептом.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `concept_soviet.png` — советский оригинал до доработки (для сравнения).
- `concept_rejected.png` — отклонённый вариант (нарушал цвета-сигналы).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-5300-7456-995b-e2ad7186cc71` | 9 |
| text-to-image | `01a22856-cd2e-7609-9999-185fc8b01699` | 9 |
| text-to-image | `01a22867-75fb-7111-a741-a0dcf83f7a16` | 9 |
| image-to-3d | `01a228a4-b3b3-76dd-ac25-c9776b3ba2cc` | 15 |
| итого | | 42 |

## Запрос последнего концепта

```
A vertical cluster of three rusty grey steel pipes running floor to ceiling, joined with crude grey steel clamps, one round pressure gauge with a grey steel rim and two dark grey steel wheel valves, a leaking joint wrapped in dirty grey rags, bundles of black fiber optic cables tied along the pipes with cable ties, a small grey steel sensor node; small indicator lights glow dim amber, no red color anywhere, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
