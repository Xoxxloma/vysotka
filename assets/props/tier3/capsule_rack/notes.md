# capsule_rack — стеллаж капсул пневмопочты

Ярус 3 «Учреждение», путь «Пневмопочта», задание 77.6б (18.12.2026). Автор: «по пропам все неплохо только станки убрать с лвл 2 и вот как раз что то почтовое добавить» и на концепты из `.logs/game-developer-3/t77/postal_props.md`: «можешь сделать да».

**Статус:** 3D готов (задание 77.6в, 18.12.2026; автор на сводный лист: «можешь делать все 4»), в игре.

- Что это: Стена ячеек из прозрачных трубок, в части ячеек капсулы, одна застряла наполовину, над ячейками индикаторы холодного белого, несколько ячеек треснули.
- Размер: 2.0 × 2.2 × 0.6 м (ш × в × г), у стены.
- Куда: `t2_tech_floor` (техэтаж) и `t2_cable_tunnel` пути «Пневмопочта» яруса 3, по одному у длинной стены. Ломается как мебель яруса.

## Концепт

- Meshy text-to-image, `gpt-image-2-5-flare`, 1:1. Задача `01a2890a-1e25-741a-a885-da4d047fe2ef`. Кредитов: 9.
- Сверка с арт-библией: предмет целиком, светлый серый фон, текста нет, красного и бирюзы нет (доля насыщенных красных и бирюзово-голубых пикселей 0.0000), металл серый, экран и индикаторы холодный белый.
- К запросу из `postal_props.md` добавлено «no red color» (GPT Image Flare красит ручки и провода в красный, если не сказать).

Запрос:

```
A wall rack of pneumatic-post capsules from a Soviet megablock in the year 2091: a grid of short transparent glass tubes in a grey steel frame, worn steel capsules lying in about half of them, one capsule jammed half out of its tube, a small indicator light over each cell glowing cold neutral white (no blue tint, not cyan, not teal), a few cells cracked and empty, thick cables along the top. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no red color. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## 3D (задание 77.6в)

- Meshy image-to-3d с `concept_1.png`: meshy-t2 smart topology, target 3000, текстура meshy-n1, 15 кредитов. Задача `01a28911-d91a-7771-8d1b-cc7355eb0adb`.
- `model.glb`: 1930 треугольников, габариты 0.81 x 1.00 x 0.48 (ш × в × г, нормировано), текстура 2048.
- Проверка `check_glb.py` → `check.png`: Ячейки стали плоской панелью с нарисованной сеткой: стеклянных трубок и капсул в геометрии нет, торчат только концы капсул и застрявшая капсула. Сверху читается как стена ячеек с огоньками. Дыр и наплывов нет (большие треугольники на check.png — плоская грань без текстуры, на превью Meshy с текстурой чисто). Перегенерация не нужна.
- В игре: `game/art/props/capsule_rack/`, набор `bureau_capsules` (1.79 × 2.2 × 1.05, блок 1.8 × 1.05), `glow_map` 2.0 (огоньки ячеек; карта `model_0_glow.jpg`, порог 0.9). Комнаты: `t2_cable_tunnel` (у северной стены) и `t2_tech_floor` (у магистрали) на ярусе 3. Ломается как мебель яруса (break_class cover). Красной обводки нет.
