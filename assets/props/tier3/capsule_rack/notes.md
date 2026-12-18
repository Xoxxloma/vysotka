# capsule_rack — стеллаж капсул пневмопочты

Ярус 3 «Учреждение», путь «Пневмопочта», задание 77.6б (18.12.2026). Автор: «по пропам все неплохо только станки убрать с лвл 2 и вот как раз что то почтовое добавить» и на концепты из `.logs/game-developer-3/t77/postal_props.md`: «можешь сделать да».

**Статус:** концепт `concept_1.png`, ждёт «да» автора на 3D. 3D не заказан.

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

## 3D (после «да»)

Рецепт задания 74: Meshy image-to-3d, meshy-t2, target 3000, текстура meshy-n1, около 15 кредитов; затем `check_glb.py`.
