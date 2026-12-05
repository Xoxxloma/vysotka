# Двигатель-генератор

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

3D сделано в задании 13 — раздел ниже.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22880-f965-7718-bb76-dc6844fcf172` | 9 |
| итого | | 9 |

## Запрос последнего концепта

```
A car engine taken out of an old boxy Soviet 1970s compact sedan with twin round headlights, a flat grille and faded pale grey-blue paint, mounted on a crude welded grey steel frame and turned into an electric generator, a fan belt and a small grey steel alternator, black cables running out of it, a grey steel control box with dim amber indicator lights, oil stains, from a Soviet megablock in the year 2146. No logos, no badges, no license plates, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## Задание 13 (3 декабря 2026)

Для чего: сборки `tech_generator`, `tech_pump_room` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 2856 треугольников, 108 кусков сетки, текстура есть. Сделана из `concept_1.png`.
- Проверка `check.png`: двигатель от машины, генератор, щиток на раме.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22880-f965-7718-bb76-dc6844fcf172` | 9 |
| image-to-3d | `01a23c2f-335f-7259-89ed-9288f513d232` | 15 |
| итого | | 24 |

### Запросы

```
A car engine taken out of an old boxy Soviet 1970s compact sedan with twin round headlights, a flat grille and faded pale grey-blue paint, mounted on a crude welded grey steel frame and turned into an electric generator, a fan belt and a small grey steel alternator, black cables running out of it, a grey steel control box with dim amber indicator lights, oil stains, from a Soviet megablock in the year 2146. No logos, no badges, no license plates, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
