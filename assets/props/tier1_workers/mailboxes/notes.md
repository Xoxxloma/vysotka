# Почтовые ящики со считывателями

Проп рабочего яруса, задание 13 (`docs/tasks/13_props_neon_holo.md`). Стиль и правила — `docs/art-bible.md`.

Файлы: `concept_*.png` — концепты (по какому делалось 3D — ниже), `model.glb` и `model_thumb_*.png` — модель, `check.png` — проверка, `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Задание 13 (3 декабря 2026)

Для чего: сборка `hall_mail` (`docs/features/drum-brawl/design.md` §8д). 3D — по «ок можно так» автора на сводной картинке `../_task13_cyber.png`.

- `model.glb`: 1148 треугольников, 70 кусков сетки, текстура есть. Сделана из `concept_cyber_1.png`.
- Проверка `check.png`: сетка ящиков, открытые дверцы и газеты на месте; считыватели — мелкие, видны текстурой.

### Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a23c23-7e48-7219-a6cc-cbda37847f27` | 9 |
| image-to-image | `01a23c2a-dd0c-7005-aa5d-82f44d3692c4` | 9 |
| image-to-3d | `01a23c2d-c853-701c-a4b5-d1b36b86ef1c` | 15 |
| итого | | 33 |

### Запросы

```
A block of Soviet apartment mailboxes from a Soviet megablock in the year 2146, a wall-mounted grid of twelve small steel boxes with slots, painted faded grey-green, several little doors bent open or missing, rust streaks, old newspapers sticking out of two boxes, no red color. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

```
Keep the same object, design, materials, camera angle and plain light grey background. Upgrade it with homemade technology of the year 2146: each small door got a tiny card reader with a dim amber indicator light, a bundle of cables taped along one side, a small hatch on top for parcel drones. Any glowing lights and screens are dim amber only; no red color, no blue or teal color. No text, no letters, no numbers.
```
