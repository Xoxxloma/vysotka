# Голопроектор

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: голограмма §8д.16 (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 1450 треугольников, 38 кусков сетки, текстура есть. Сделана из `concept_fix_1.png`.
- Проверка `check.png`: цилиндр, рёбра, три ножки, кабели; линза сверху плоская — свечение даёт игра.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c2a-db0f-77b9-93ec-b7d8e78020ed` | 9 |
| image-to-image | `01a23c2c-0679-75bf-9a7e-fbca6303cc63` | 9 |
| image-to-3d | `01a23c2f-32cd-73bf-ac6f-7661fcdb35ad` | 15 |
| итого | | 33 |

### Запросы

```
A floor hologram projector from a Soviet megablock in the year 2146: a squat worn steel cylinder on three short legs, a round glass lens on top, cooling fins on the sides, a faded Soviet-style metal plate without letters, cables running out of the back, small status lights. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

```
Keep the same object, design, camera angle and plain light grey background. No text, no letters, no numbers. Absolutely no red color anywhere; lights stay dim amber. Replace the red plate with the star by a plain worn grey steel plate with a few rivets and no symbol at all.
```
