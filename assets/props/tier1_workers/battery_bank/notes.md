# Аккумуляторы

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборки `vent_lair`, `vent_guides_camp` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 1241 треугольников, 73 кусков сетки, текстура есть. Сделана из `concept_fix_1.png`.
- Проверка `check.png`: ящик с батареями и коробка рубильника; красного нет.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c2a-dbd2-7789-8c3f-0a45250cf48f` | 9 |
| image-to-image | `01a23c2c-06e9-712e-aab6-a38857c688cc` | 9 |
| image-to-3d | `01a23c2f-3285-752f-86b0-59a1b0a833c3` | 15 |
| итого | | 33 |

### Запросы

```
A homemade battery bank from a Soviet megablock in the year 2146: old car batteries and salvaged power cells wired together in an open grey steel crate, thick cables with clamps, black electrical tape, small charge indicator lights, a hand-made switch box on the side. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

```
Keep the same object, design, camera angle and plain light grey background. No text, no letters, no numbers. Absolutely no red color anywhere; lights stay dim amber. Make every red cable, red terminal cap and red clamp black or dark grey.
```
