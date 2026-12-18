# capsule_sorter — сортировочный автомат капсул

Ярус 3 «Учреждение», путь «Пневмопочта», задание 77.6б (18.12.2026). Автор: «по пропам все неплохо только станки убрать с лвл 2 и вот как раз что то почтовое добавить» и на концепты из `.logs/game-developer-3/t77/postal_props.md`: «можешь сделать да».

**Статус:** концепт `concept_1.png`, ждёт «да» автора на 3D. 3D не заказан.

- Что это: Барабан-карусель с лотками по кругу, над ним манипулятор на поворотной колонне держит капсулу, сбоку экран холодного белого.
- Размер: 1.8 × 2.0 × 1.8 м, отдельно стоящий.
- Куда: `t2_vent_box` (камера), только у стены, проход 2.5 м сохранить (R-55). Позже — «Сортировочная станция» (tier3.md §1.6), если её построят.

## Концепт

- Meshy text-to-image, `gpt-image-2-5-flare`, 1:1. Задача `01a2890b-7781-7324-94b7-6fa30d420e7f`. Кредитов: 18 (две попытки).
- Сверка с арт-библией: предмет целиком, светлый серый фон, текста нет, красного и бирюзы нет (доля насыщенных красных и бирюзово-голубых пикселей 0.0000), металл серый, экран и индикаторы холодный белый.
- К запросу из `postal_props.md` добавлено «no red color» (GPT Image Flare красит ручки и провода в красный, если не сказать).
- Перегенерирован один раз: первая картинка (`01a2890a-225c-7084-84da-6d156a26670c`, 9 кредитов) нарисовала на лотках номера «01–08» — это текст, арт-библия его запрещает (номера пишет движок). Во втором запросе «numbered empty trays» заменено на «plain unmarked empty trays» и добавлено «no numbers, no letters». Первая картинка лежит в `.logs/game-developer-3/t77/postal/capsule_sorter_try1.jpg`.

Запрос:

```
An automatic pneumatic-post capsule sorter from a Soviet megablock in the year 2091: a round grey steel carousel drum with plain unmarked empty trays around its rim, a slim robotic arm on a rotating column above it holding a steel capsule, a small square screen on its side glowing cold neutral white (no blue tint, not cyan, not teal), scuffed paint, a dented panel held by bolts, cables running to the floor. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no numbers, no letters, no red color. Clean flat readable materials, ink outlines, dark graphic noir game art.
```

## 3D (после «да»)

Рецепт задания 74: Meshy image-to-3d, meshy-t2, target 3000, текстура meshy-n1, около 15 кредитов; затем `check_glb.py`.
