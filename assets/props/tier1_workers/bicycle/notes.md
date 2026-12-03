# Электровелосипед

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборка `hall_mail` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 2711 треугольников, 111 кусков сетки, текстура есть. Сделана из `concept_cyber_1.png`.
- Проверка `check.png`: колёса сплошными дисками (спицы Meshy не строит) — сверху читается; батарея на раме на месте.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c23-7e60-7618-a7b7-e5bc39e31e3b` | 9 |
| image-to-image | `01a23c2a-dd23-73f5-be31-8224cae283a3` | 9 |
| image-to-3d | `01a23c2d-c865-77af-bc14-b96d83cb5b9d` | 15 |
| итого | | 33 |

### Запросы

```
An old Soviet city bicycle from a Soviet megablock in the year 2146, faded dark green steel frame, worn black saddle, rusty chain, one bent wheel rim, a rear rack with a bundle tied by rope, standing on its kickstand, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

```
Keep the same object, design, materials, camera angle and plain light grey background. Convert it into a homemade electric bicycle of the year 2146: a salvaged battery pack strapped to the frame with tape, a hub motor in the rear wheel, cables taped along the frame, a small old display on the handlebar. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. No text, no letters, no numbers.
```
