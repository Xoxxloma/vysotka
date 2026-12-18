# parcel_cart — тележка-автомат с посылками

Ярус 3 «Учреждение», путь «Пневмопочта», задание 77.6б (18.12.2026). Автор: «по пропам все неплохо только станки убрать с лвл 2 и вот как раз что то почтовое добавить» и на концепты из `.logs/game-developer-3/t77/postal_props.md`: «можешь сделать да».

**Статус:** концепт `concept_1.png`, ждёт «да» автора на 3D. 3D не заказан.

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

## 3D (после «да»)

Рецепт задания 74: Meshy image-to-3d, meshy-t2, target 3000, текстура meshy-n1, около 15 кредитов; затем `check_glb.py`.
