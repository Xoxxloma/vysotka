# Обогреватель из сервера

Проп убежища, задание 16 (`tasks/16_shelter.md`, design.md §8к). Стиль и правила — `docs/art-bible.md`.

Для чего: угол быта (§8к.3).

## Файлы

- `concept_1.png` — утверждённый концепт (автор, 4 декабря 2026, сводная картинка `.logs/lead/shelter_concepts.png`).
- `model.glb` — 3D, Smart Topology; `check.png` — проверка; `model_thumb_*.png` — виды Meshy.
- `front_glow.png` — передняя решётка со спиралями из концепта, выпрямленная (см. «Проблемы»).
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Проверка

1340 треугольников, 67 кусков, текстура есть. Габариты (доли, наибольшая ≈ 0.95): [0.813, 0.954, 0.538] — масштаб в игре задаёт сборка комнаты.

## Проблемы

Модель вышла глухим серым ящиком: решётки со светящимися спиралями нет ни с одной стороны. Вместо перегенерации — `front_glow.png`: решётка, спирали и вентилятор из концепта, выпрямленные в прямоугольник 512×1024. В Godot — квад на передней грани, спирали светятся тускло-янтарным (эмиссия по яркости картинки или отдельная маска), не красным.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a24191-0fa4-77bf-ad98-de325c779168` | 9 |
| image-to-3d | `01a24195-0a38-732b-92d2-875c779c831c` | 15 |
| итого | | 24 |

## Запрос концепта

```
A homemade space heater built from a gutted server unit, from a Soviet megablock in the year 2091: an open server chassis standing upright, its insides replaced by heating coils glowing warm dim amber behind a wire grille, a small fan, a taped power cable, grey steel with soot marks. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art. No red color anywhere.
```
