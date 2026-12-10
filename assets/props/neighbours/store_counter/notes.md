# Стойка кладовщика

Проп комнат соседей, задание 40.6 (`docs/tasks/40_playtest_tour2.md`). Стиль и правила — `docs/art-bible.md`.

Для чего: кладовщик, ярус 2 (вместо коробок nb_store_counter). Автор 10 декабря на втором обходе соседей назвал прежнюю вещь плохой; ответ «Meshy для всех шести», на лист концептов `.logs/lead/props40/concepts40.jpg` — «Да, все шесть».

## Файлы

- `concept_1.png` — утверждённый концепт.
- `model.glb` — 3D, Smart Topology (meshy-t2.5), с текстурой; `check.png` — проверка (спереди, сбоку, сзади, сверху как в игре, куски); `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image (gpt-image-2-5-flare) | `01a260f7-26df-7526-869c-7a2c5cada920` | 9 |
| image-to-3d | `01a26100-da55-74b9-b0fd-68f489624f55` | 15 |
| итого | | 24 |

## Проверка (lead, 10 декабря)

Форма совпадает с концептом, дыр и наплывов нет, текстура на месте, сверху узнаётся. В игру ставит game-developer (комнаты соседей, `game/rooms/neighbour_rooms.gd`).

## Запрос концепта

```
A storeroom issue counter from a Soviet megablock in the year 2091: a long counter with a top of dark worn wooden planks on a grey steel frame, its front panel of scratched and dented grey steel sheet, a hinged wooden flap at one end, a cheap grey steel terminal with a small dull amber screen bolted at the other end, an old ledger book and a rubber stamp beside it. The rest of the top is clear. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no emblems. No red, no teal or cyan, no purple. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
