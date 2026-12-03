# Робот-развалина из машин

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

3D сделано в задании 13 — раздел ниже.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22880-f967-74be-bf91-7016a84f9212` | 9 |
| итого | | 9 |

## Запрос последнего концепта

```
A broken-down hulking service robot built from scrap of old Soviet cars, slumped sitting against a wall: its head and chest are the front of an old boxy Soviet 1970s compact sedan with twin round headlights, a flat grille and faded pale grey-blue paint, the two round headlights are its dark dead eyes and the grille is its mouth, its shoulders are dented olive-green panels of an old rounded Soviet van, crude hydraulic arms and legs of grey steel, cables hanging loose, from a Soviet megablock in the year 2146. No logos, no badges, no license plates, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## Задание 13 (3 декабря 2026)

Для чего: сборка `junk_wrecks` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 2651 треугольников, 133 кусков сетки, текстура есть. Сделана из `concept_1.png`.
- Проверка `check.png`: сидящий робот с головой-кабиной, руки и ноги на месте.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22880-f967-74be-bf91-7016a84f9212` | 9 |
| image-to-3d | `01a23c2f-3369-7237-9bc5-95175e604f62` | 15 |
| итого | | 24 |

### Запросы

```
A broken-down hulking service robot built from scrap of old Soviet cars, slumped sitting against a wall: its head and chest are the front of an old boxy Soviet 1970s compact sedan with twin round headlights, a flat grille and faded pale grey-blue paint, the two round headlights are its dark dead eyes and the grille is its mouth, its shoulders are dented olive-green panels of an old rounded Soviet van, crude hydraulic arms and legs of grey steel, cables hanging loose, from a Soviet megablock in the year 2146. No logos, no badges, no license plates, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
