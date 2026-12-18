# parcel_locker — терминал выдачи посылок (постамат)

Ярус 3 «Учреждение», путь «Пневмопочта», задание 77.6б (18.12.2026). Автор: «по пропам все неплохо только станки убрать с лвл 2 и вот как раз что то почтовое добавить» и на концепты из `.logs/game-developer-3/t77/postal_props.md`: «можешь сделать да».

**Статус:** концепт `concept_1.png`, ждёт «да» автора на 3D. 3D не заказан.

- Что это: Стена маленьких ячеек с дверцами, несколько открыты и пусты, в центре экран холодного белого и считыватель импланта, кабель-канал сбоку.
- Размер: 1.6 × 2.0 × 0.6 м, у стены.
- Куда: `t3_reception` (приёмная, рядом с автоматом номерков и терминалом аттестации, tier3.md §1.2) и `t2_tech_floor` у входа.

## Концепт

- Meshy text-to-image, `gpt-image-2-5-flare`, 1:1. Задача `01a2890a-2019-70b8-89ba-294919aaa680`. Кредитов: 9.
- Сверка с арт-библией: предмет целиком, светлый серый фон, текста нет, красного и бирюзы нет (доля насыщенных красных и бирюзово-голубых пикселей 0.0000), металл серый, экран и индикаторы холодный белый.
- К запросу из `postal_props.md` добавлено «no red color» (GPT Image Flare красит ручки и провода в красный, если не сказать).

Запрос:

```
A parcel pickup terminal from a Soviet megablock in the year 2091: a tall grey steel wall unit of small square locker doors, several doors hanging open on empty cells, a screen in its middle glowing cold neutral white (no blue tint, not cyan, not teal) above an implant reader slot, worn paint, a few doors dented, a cable conduit along its side. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no red color. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## 3D (после «да»)

Рецепт задания 74: Meshy image-to-3d, meshy-t2, target 3000, текстура meshy-n1, около 15 кредитов; затем `check_glb.py`.
