# Стол радиолюбителя

Проп комнат соседей, задание 40.5 (`docs/tasks/40_playtest_tour2.md`). Стиль и правила — `docs/art-bible.md`.

Для чего: радиолюбитель (вместо коробок nb_radio_desk; верх стола 0.70 м под его руки). Автор 10 декабря на втором обходе соседей назвал прежнюю вещь плохой; ответ «Meshy для всех шести», на лист концептов `.logs/lead/props40/concepts40.jpg` — «Да, все шесть».

## Файлы

- `concept_1.png` — утверждённый концепт.
- `model.glb` — 3D, Smart Topology (meshy-t2.5), с текстурой; `check.png` — проверка (спереди, сбоку, сзади, сверху как в игре, куски); `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image (gpt-image-2-5-flare) | `01a260f7-26d4-7005-8f15-cc2aa071eb85` | 9 |
| image-to-3d | `01a26100-da43-7009-b309-e5060560ab28` | 15 |
| итого | | 24 |

## Проверка (lead, 10 декабря)

Форма совпадает с концептом, дыр и наплывов нет, текстура на месте, сверху узнаётся. В игру ставит game-developer (комнаты соседей, `game/rooms/neighbour_rooms.gd`).

## Запрос концепта

```
An old wooden work desk from a Soviet megablock in the year 2091: a thick dark brown wooden top, scratched, with soldering burn marks and old cup rings, four square wooden legs, a single drawer at one side, open space underneath for the knees. The top is clear except a soldering iron in a small stand and a coil of copper wire at one back corner. A grey cable taped along one leg. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no emblems. No red, no teal or cyan, no purple. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
