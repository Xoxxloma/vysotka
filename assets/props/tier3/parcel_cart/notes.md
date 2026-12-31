# parcel_cart — тележка-автомат с посылками

Ярус 3 «Учреждение», путь «Пневмопочта», задание 77.6б (18.12.2026). Автор: «по пропам все неплохо только станки убрать с лвл 2 и вот как раз что то почтовое добавить» и на концепты из `.logs/game-developer-3/t77/postal_props.md`: «можешь сделать да».

**Статус:** 3D готов (задание 77.6в, 18.12.2026; автор на сводный лист: «можешь делать все 4»), в игре.

- Что это: Низкая самоходная платформа на гусеницах с треснувшей сенсорной планкой, на ней посылки в бечёвке и два брезентовых мешка с письмами, одна посылка съехала. Машина — будущее, мешки — советский контраст.
- Размер: 1.4 × 1.2 × 0.9 м.
- Куда: `t2_cable_tunnel` (у стены, ломается и разлетается посылками) и `t2_tech_floor`; можно в коридоры архива `t3_corridor_t`, `t3_corridor_l` вместо одной коробочной кучи.

## Концепт

- Meshy text-to-image, `gpt-image-2-5-flare`, 1:1. Задача `01a2890a-202b-7517-8e52-ea97622ab5e5`. Кредитов: 9.
- Сверка с арт-библией: предмет целиком, светлый серый фон, текста нет, красного и бирюзы нет (доля насыщенных красных и бирюзово-голубых пикселей 0.0000), металл серый, экран и индикаторы холодный белый.
- К запросу из `postal_props.md` добавлено «no red color» (GPT Image Flare красит ручки и провода в красный, если не сказать).

Запрос:

```
A small autonomous delivery cart from a Soviet megablock in the year 2091: a low grey steel tracked platform with a cracked sensor bar at its front, piled with cardboard parcels tied with string and two old faded canvas mail sacks stuffed with letters, one parcel fallen half off, scuffs and dents on the platform. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no red color. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## 3D (задание 77.6в)

- Meshy image-to-3d с `concept_1.png`: meshy-t2 smart topology, target 3000, текстура meshy-n1, 15 кредитов. Задача `01a28913-0f05-7194-b742-baf28bc2a1ee`.
- `model.glb`: 2824 треугольников, габариты 1.00 x 0.71 x 0.71 (ш × в × г, нормировано), текстура 2048.
- Проверка `check_glb.py` → `check.png`: Гусеничная платформа, коробки, два мешка, как на концепте. Дыр и наплывов нет. Сверху читаются коробки и мешки.
- В игре: `game/art/props/parcel_cart/`, набор `bureau_cart` (1.4 × 1.0 × 1.0, блок 1.45 × 1.0), без свечения, `spill` t3_forms. Комнаты: `t2_cable_tunnel` (у южной стены) и `t2_tech_floor` (у ближней стены) на ярусе 3. Ломается как мебель яруса (break_class cover). Красной обводки нет.
