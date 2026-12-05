# Верстак аугментаций

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборка `kitchen_commons` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 2709 треугольников, 104 кусков сетки, текстура есть. Сделана из `concept_1.png`.
- Проверка `check.png`: стол, лампа-лупа, монитор, протез на столе; мелочь на столе — кашей, сверху читается как мастерская.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c2a-daa3-7702-a3df-f02c7e4976ab` | 9 |
| image-to-3d | `01a23c2d-c910-77e2-a1d7-a3f4768685cd` | 15 |
| итого | | 24 |

### Запросы

```
An underground augmentation repair workbench from a Soviet megablock in the year 2146: an old Soviet kitchen table turned into a workbench, a disassembled grey steel prosthetic arm with exposed servos lying on it, a soldering station, a magnifier lamp on an arm, salvaged circuit boards, cable bundles, a small old monitor. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
