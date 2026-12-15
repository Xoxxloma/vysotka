# Окно выдачи

Проп комнат соседей, задание 40.2 (`docs/tasks/40_playtest_tour2.md`). Стиль и правила — `docs/art-bible.md`.

Для чего: очередь (event_queue), северная стена. Автор 10 декабря на втором обходе соседей назвал прежнюю вещь плохой; ответ «Meshy для всех шести», на лист концептов `.logs/lead/props40/concepts40.jpg` — «Да, все шесть».

## Файлы

- `concept_1.png` — утверждённый концепт.
- `model.glb` — 3D, Smart Topology (meshy-t2.5), с текстурой; `check.png` — проверка (спереди, сбоку, сзади, сверху как в игре, куски); `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image (gpt-image-2-5-flare) | `01a260f7-26d3-73c1-81b5-809857e20be3` | 9 |
| image-to-3d | `01a26100-dacd-7249-a43e-059073e12a96` | 15 |
| итого | | 24 |

## Проверка (lead, 10 декабря)

Форма совпадает с концептом, дыр и наплывов нет, текстура на месте, сверху узнаётся. В игру ставит game-developer (комнаты соседей, `game/rooms/neighbour_rooms.gd`).

## Запрос концепта

```
A ration issue hatch built into a section of a concrete wall from a Soviet megablock in the year 2091: a small square serving window in a heavy dark grey steel frame, a half-raised roller shutter of dull grey steel slats, darkness inside the window, a narrow worn dark wooden counter ledge under it, a cheap grey steel card reader with a small dull amber indicator beside it, a small caged lamp above it with a weak dull amber glow, a blank yellowed paper notice taped to the wall. The wall section is dirty muted grey-green paint over concrete, chipped and stained. Dim, worn, muted colours. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no emblems. No red, no teal or cyan, no purple. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
