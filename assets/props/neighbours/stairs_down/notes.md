# Лестница вниз

Проп комнат соседей, задание 40.7 (`docs/tasks/40_playtest_tour2.md`). Стиль и правила — `docs/art-bible.md`.

Для чего: стукач, лестничная площадка (вместо nb_stair_rail); пролёт уходит ниже пола — нужен вырез. Автор 10 декабря на втором обходе соседей назвал прежнюю вещь плохой; ответ «Meshy для всех шести», на лист концептов `.logs/lead/props40/concepts40.jpg` — «Да, все шесть».

## Файлы

- `concept_1.png` — утверждённый концепт.
- `model.glb` — 3D, Smart Topology (meshy-t2.5), с текстурой; `check.png` — проверка (спереди, сбоку, сзади, сверху как в игре, куски); `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image (gpt-image-2-5-flare) | `01a260f7-26e3-738f-a084-31b5973277dd` | 9 |
| image-to-3d | `01a26100-da31-7758-95e5-7009d7ebda45` | 15 |
| итого | | 24 |

## Проверка (lead, 10 декабря)

Форма совпадает с концептом, дыр и наплывов нет, текстура на месте, сверху узнаётся. В игру ставит game-developer (комнаты соседей, `game/rooms/neighbour_rooms.gd`).

## Запрос концепта

```
The top of an indoor concrete staircase going down from a Soviet megablock in the year 2091: the first worn concrete steps descending away into shadow, chipped step edges with grey steel nosing, grey steel tube railings on both sides with a worn dark wooden handrail on top, a small dull amber guide light set low in the side. A separate piece, seen alone. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no emblems. No red, no teal or cyan, no purple. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
