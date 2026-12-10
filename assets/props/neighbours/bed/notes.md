# Кровать

Проп комнат соседей, задание 40.3 (`docs/tasks/40_playtest_tour2.md`). Стиль и правила — `docs/art-bible.md`.

Для чего: бабушка и радиолюбитель (вместо раскладушки nb_cot). Автор 10 декабря на втором обходе соседей назвал прежнюю вещь плохой; ответ «Meshy для всех шести», на лист концептов `.logs/lead/props40/concepts40.jpg` — «Да, все шесть».

## Файлы

- `concept_1.png` — утверждённый концепт.
- `model.glb` — 3D, Smart Topology (meshy-t2.5), с текстурой; `check.png` — проверка (спереди, сбоку, сзади, сверху как в игре, куски); `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image (gpt-image-2-5-flare) | `01a260f7-26c7-77d7-a465-9d5dc0b71d5d` | 9 |
| image-to-3d | `01a26100-dac7-755c-ac80-0693844a70a2` | 15 |
| итого | | 24 |

## Проверка (lead, 10 декабря)

Форма совпадает с концептом, дыр и наплывов нет, текстура на месте, сверху узнаётся. В игру ставит game-developer (комнаты соседей, `game/rooms/neighbour_rooms.gd`).

## Запрос концепта

```
A narrow old iron bed from a Soviet megablock in the year 2091: a dark grey painted steel tube frame with a rounded headboard and footboard, chipped paint, a thin faded striped mattress, a rumpled grey wool blanket and one flat pillow, a small grey steel box with a dull amber indicator strapped to the headboard with a thin cable hanging down. Lived in, worn, muted colours. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no emblems. No red, no teal or cyan, no purple. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
