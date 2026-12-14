# Передовик

Сосед (ярус 2), комната-событие «Жилец» (design.md §8ш; задание `tasks/35-neighbours.md`, выбор автора — `docs/tasks/35_playtest_10dec.md`).

## Статус

- Концепт — `concept_2_1.png (медаль — шестерня)`, выбор автора 10 декабря.
- Картинка для 3D — `sheet_step1_1.png` → `sheet_step2_1.png`.
- `model.glb` — Meshy Image to 3D, ~10 000 треугольников, поза A; `check.png`.
- `char_rigged.glb`, `char_walk.glb` — автоскелет Meshy (рост 1.9 м); `fixed.glb` — после `fix_meshy_rig.py`, все строки «после» 0 %; `anim_check.png`.
- `fixed_t40.glb` — правая кисть сжата в кулак (`tools/models/rig/fist.py`, задание 40.10: «ключ не лежит в руке»): пальцы загнуты к ладони на 65° в костяшках и на 80° в средних суставах, большой палец прежний; добавлена кость `mixamorig:RightGrip` в отверстии кулака. Игра берёт его копией `game/art/characters/foreman/fixed.glb`; `fixed.glb` здесь — исходник после `fix_meshy_rig.py`, не тронут.
- В игре с задания 35.7 (сосед-передовик, `game/art/neighbour_look.gd`).

### v2 в игре, автор 15.12: «новая модель вроде ок» (задание 59.3)

- В игре `game/art/characters/foreman/fixed.glb` — копия `fixed_v2.glb`, без кулака. Автор: «для передовика проще убрать ключ из руки». Ключ снят из `NeighbourLook.HOLDS`, вид `spanner` убран из `held_things.gd`, сквозной хват через кулак убран из `fist_grip.gd`. Висячий хват очереди остался. Кулак без ключа смотрелся сжатым без причины, открытая кисть естественнее. `fixed_v2_fist.glb` остаётся в ассетах.
- Клип стояния прежний, `idle_weight_shift`. Жест теперь `wiping_sweat` правой рукой: правая свободна, а вытирать пот стальной левой странно.
- «Кукольность» в игре шла не от сетки. Тёплый подъём соседей `LIFT` (1.30 / 1.18 / 1.02) и тёплая заливка `AllyLook.WARM_TOON` красили имплант в цвет кожи, а комбинезон в рыжий. Свой вид передовика: `NeighbourLook.OWN_LIFTS` 1.24 / 1.20 / 1.14, `OWN_TOONS` (`grey_tint` белый, `key_color` 0.96, `flatten` 0.35). Выбор по кадрам, автор просил решать самому. Варианты и кадры «было / стало» — `.logs/game-developer-3/t59-foreman/sheet/index.html`. Свет комнаты и общий шейдер не тронуты.
- Тёмная вставка на локте импланта в игре читается чёрной, не бирюзой.

### v2 — как делали (15 декабря)

Автор о модели в игре: «кривая и игрушечная, имплант рука выглядит как непойми что а сам он больше напоминает куклу»; на переделку 3D по тому же концепту — «ок делай». Концепт и картинка для 3D прежние. Старые файлы не тронуты, `game/art/characters/foreman/fixed.glb` не заменён.

- `model_v2.glb` — Image to 3D по `sheet_step2_1.png`: meshy-7.1, текстура meshy-7 2K, поза A, без улучшения картинки (`image_enhancement` false); remesh внутри той же задачи до 10 000 треугольников (как у соседей), отдельный remesh не понадобился. Одна сетка, 1 кусок, 1.90 м. `check_v2.png`.
- `model_v2_pre_remesh.glb` — та же модель до remesh (Meshy отдаёт бесплатно), 17 МБ.
- `char_v2_rigged.glb`, `char_v2_walk.glb` — автоскелет mixamo, рост 1.9 м, без пальцев; 28 костей, имена как у `fixed.glb`.
- `char_v2_meshyskel_*.glb`, `fixed_v2_meshyskel.glb` — первый скелет через MCP Meshy: он не передаёт `skeleton_template`, и Meshy дал свой скелет на 24 кости (`Hips`, `Spine01`, `neck`…), не Mixamo. Игра такой не берёт, не использовать.
- `fixed_v2.glb` — `fix_meshy_rig.py char_v2_walk.glb fixed_v2.glb --mechanical-arm Left`: кулак Right 4 % → 0 %, Left 16 % → 0 %; `anim_check_v2.png`.
- `fixed_v2_fist.glb` — правая кисть в кулак под ключ (`tools/models/rig/fist.py fixed_v2.glb fixed_v2_fist.glb Right <plot> --thumb-spread 0.065`, углы по умолчанию 80°/95°; кость `mixamorig:RightGrip`). Новая кисть раскрыта веером, у неё 317 вершин, у старой 680. Большой палец отсекается по размаху (`--thumb-spread 0.065`), иначе он тоже загибается. Отверстие на высоте 0.11 м от запястья, просвет 1.3 см, как у старой. Это кандидат на замену `game/art/characters/foreman/fixed.glb`.
- Лист для автора: `.logs/game-developer-3/t59-foreman/sheet/index.html`. Там старая и новая модели с четырёх сторон, ходьба, стояние (idle_weight_shift), вид с камеры игры, лицо и рука. Рендер в Blender, скрипт `.logs/game-developer-3/t59-foreman/render_v2.py`.
- Замечено: на тыльной стороне локтя импланта тёмная сине-серая панель (HSV 0.62 / 0.23 / 0.16). Это не бирюза, но после мультяшной заливки игры её надо проверить.
- Лицо серьёзнее концепта, широкой улыбки Meshy не повторила.

## Задачи

- гаечный ключ — пропом в руку (с задания 40.10 — насквозь через кулак, `game/art/fist_grip.gd`); хромированная рука — fix_meshy_rig --mechanical-arm Left.
- Анимация стояния — клип из библиотеки Mixamo автора (MixamoClip), как у врагов.
- Цвета: без красного, бирюзы и фиолетового; обводки нет.

## Meshy

- text-to-image 01a25d0f-9bb8-70eb-a283-c1a32e975086 — 9 кр.
- text-to-image 01a25d0f-9e72-743c-ab2c-3cfec1c8fb61 — 9 кр.
- image-to-image 01a25d18-e0eb-72e0-9a0e-d5eeed811228 — 9 кр.
- image-to-image 01a25d19-8444-75af-a804-fd42f6f2ba39 — 9 кр.
- image-to-3d 01a25d1a-5263-7448-a12e-a1f232029a58 — 15 кр.
- rigging 01a25d1d-8968-77b2-a34d-5496b4c9546c — 5 кр.
- v2, 15 декабря (баланс 612 → 572, всего 40 кр.):
  - image-to-3d 01a276ad-b79b-7600-b782-17bb7eee3e92 — 30 кр. (meshy-7.1 + meshy-7, 2K, remesh 10 000 в той же задаче);
  - rigging 01a276af-b46d-75cc-aed1-9243bc95e0c5 — 5 кр. (через MCP, скелет не Mixamo — не годится);
  - rigging 01a276b0-b563-756b-bcbb-28e416ab758d — 5 кр. (`meshy.py rig`, шаблон mixamo — рабочий).
