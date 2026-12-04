# Половина машины

Проп убежища, задание 16 (`tasks/16_shelter.md`, design.md §8к). Стиль и правила — `docs/art-bible.md`.

Для чего: место врача (§8к.2): отрезанная передняя половина фургона на кирпичах, батареи вместо мотора, янтарный экран в панели. Сиденья с капельницей — перед ней (`car_seat_bench`, `drip_stand`). Заменяет `van_clinic` в убежище.

## Файлы

- `concept_v2_1.png` — утверждённый концепт (автор, 4 декабря 2026, сводная картинка `.logs/lead/shelter_concepts.png`); вариант 2 (вариант 1 — `concept_v1_1.png`: морда напоминала УАЗ).
- `model.glb` — 3D, Smart Topology; `check.png` — проверка; `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Проверка

3004 треугольников, 78 кусков, текстура есть. Габариты (доли, наибольшая ≈ 0.95): [0.946, 0.549, 0.518] — масштаб в игре задаёт сборка комнаты.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a24190-3cd3-7115-93d1-d16c78baeccc` | 9 |
| text-to-image | `01a24190-3d00-73d4-8ed8-103bd3c7b9e7` | 9 |
| image-to-3d | `01a24193-77e4-779d-a06f-e2396b879bab` | 15 |
| итого | | 33 |

## Запрос концепта

```
The front half of an old angular boxy Soviet utility van from a Soviet megablock in the year 2091, its own generic design, not any real car model, no recognizable brand grille. The van is cut clean in half crosswise right behind the cab: the rough torch-cut edge and the cross-section of the body are clearly visible. No wheels: it stands on stacks of old bricks. No doors, the door openings are empty, the front seats are removed. Faded grey-blue paint, heavy rust, dents. A short-hood van: the hood is gone and instead of the engine the bay is packed with opened battery modules, stacked cells with exposed terminals. Thick black power cables run from the battery modules down onto the floor. A small flat screen is built into the dashboard and glows dim amber. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art. No red color anywhere.
```

## Известные проблемы

- В модели нет одного крыла и выреза под колесо; кузов читается целым фургоном без задней стенки, а не отрезанной половиной (в концепте — половина). Автор, 4 декабря 2026, по кадру подвала: оставить как есть, без переделки в Meshy. В игре — только разворот (капот с батареями к камере) и цвет серо-голубой, как на концепте.
