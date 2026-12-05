# Ремонтник аугментаций

Проп рабочего яруса, задание 1 (`docs/tasks/01_test_room.md`). Стиль и правила — `docs/art-bible.md`.

## Модель

3D сделано в задании 13 — раздел ниже.

## Файлы

- `concept_1.png` — утверждённый концепт (по нему делается 3D).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22868-8789-777a-8e93-21d16c51261d` | 9 |
| итого | | 9 |

## Запрос последнего концепта

```
A semi-legal augmentation repair machine standing against a wall: a tall battered grey steel cabinet with a small blank screen glowing dim amber, a heavy hinged service hatch, an opening with grey steel clamps inside where a mechanical arm is inserted, welded patches, black cables taped along the side, no logo, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## Задание 13 (3 декабря 2026)

Для чего: сборка `hall_bench` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 2926 треугольников, 92 кусков сетки, текстура есть. Сделана из `concept_1.png`.
- Проверка `check.png`: шкаф, экран, люк и захват для руки на месте.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22868-8789-777a-8e93-21d16c51261d` | 9 |
| image-to-3d | `01a23c2f-332b-7101-89d5-3be6bf1b3533` | 15 |
| итого | | 24 |

### Запросы

```
A semi-legal augmentation repair machine standing against a wall: a tall battered grey steel cabinet with a small blank screen glowing dim amber, a heavy hinged service hatch, an opening with grey steel clamps inside where a mechanical arm is inserted, welded patches, black cables taped along the side, no logo, from a Soviet megablock in the year 2146. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
