# Серверный шкаф

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

3D сделано в задании 13 — раздел ниже.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22868-a843-718d-a5ad-4cd842434b1e` | 9 |
| итого | | 9 |

## Запрос последнего концепта

```
A tall forced-open grey steel server cabinet, its dented door hanging off one hinge, racks of old grey electronic units inside, tangled black cables spilling out onto the floor, small indicator lights glow dim amber status lights, no logos, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## Задание 13 (3 декабря 2026)

Для чего: сборки `tech_cabinets`, `tech_pump_room` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 973 треугольников, 55 кусков сетки, текстура есть. Сделана из `concept_1.png`.
- Проверка `check.png`: стойка, открытая дверь, кабели на полу; не щиток-опасность.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22868-a843-718d-a5ad-4cd842434b1e` | 9 |
| image-to-3d | `01a23c2f-332f-70d0-866a-432f623d40b1` | 15 |
| итого | | 24 |

### Запросы

```
A tall forced-open grey steel server cabinet, its dented door hanging off one hinge, racks of old grey electronic units inside, tangled black cables spilling out onto the floor, small indicator lights glow dim amber status lights, no logos, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
