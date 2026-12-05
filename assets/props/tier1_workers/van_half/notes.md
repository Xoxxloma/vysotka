# Половина машины

Проп убежища, задание 16 (`tasks/16_shelter.md`, design.md §8к). Стиль и правила — `docs/art-bible.md`.

Для чего: место врача (§8к.2): отрезанная передняя половина фургона на кирпичах, батареи вместо мотора, янтарный экран в панели. Сиденья с капельницей — перед ней (`car_seat_bench`, `drip_stand`). Заменяет `van_clinic` в убежище.

## Файлы

- `concept_v2_1.png` — утверждённый концепт (автор, 4 декабря 2026, сводная картинка `.logs/lead/shelter_concepts.png`); вариант 2 (вариант 1 — `concept_v1_1.png`: морда напоминала УАЗ).
- `model.glb` — 3D, Smart Topology; `check.png` — проверка; `model_thumb_*.png` — виды Meshy.
- `_meshy_log.jsonl` и `*.json` — журнал задач Meshy без ключа.

## Проверка

3004 треугольников, 78 кусков, текстура есть. Габариты (доли, наибольшая ≈ 0.95): [0.946, 0.549, 0.518] — масштаб в игре задаёт сборка комнаты.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a24190-3cd3-7115-93d1-d16c78baeccc` | 9 |
| text-to-image | `01a24190-3d00-73d4-8ed8-103bd3c7b9e7` | 9 |
| image-to-3d | `01a24193-77e4-779d-a06f-e2396b879bab` | 15 |
| итого | | 33 |

## Запрос концепта

```
The front half of an old angular boxy Soviet utility van from a Soviet megablock in the year 2091, its own generic design, not any real car model, no recognizable brand grille. The van is cut clean in half crosswise right behind the cab: the rough torch-cut edge and the cross-section of the body are clearly visible. No wheels: it stands on stacks of old bricks. No doors, the door openings are empty, the front seats are removed. Faded grey-blue paint, heavy rust, dents. A short-hood van: the hood is gone and instead of the engine the bay is packed with opened battery modules, stacked cells with exposed terminals. Thick black power cables run from the battery modules down onto the floor. A small flat screen is built into the dashboard and glows dim amber. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art. No red color anywhere.
```

## Известные проблемы

- В модели нет одного крыла и выреза под колесо; кузов читается целым фургоном без задней стенки, а не отрезанной половиной (в концепте — половина). Автор, 4 декабря 2026, по кадру подвала: оставить как есть, без переделки в Meshy. В игре — только разворот (капот с батареями к камере) и цвет серо-голубой, как на концепте.
- 5 декабря 2026 автор по сборке `task-16`: «пересобери модель полностью через меши, кажется что она слишком калечной получилась» — см. ниже, `model_v4.glb`. Старая модель остаётся здесь.

## Модель v4 — бывшая «скорая» врача (5 декабря 2026, design.md §8к.10)

Рабочая модель для игры — `model_v4.glb`; с §8к.11 в игре стоит её копия без крышки капота, `model_v4_nohood.glb` (ниже). Причина переделки: пустые дверные проёмы и тонкие листы распила Meshy превратил в калечный кузов. В новом концепте кузов цельный до распила.

- `concept_v3_1.png`, `concept_v4_1.png` — два концепта (сводная `.logs/lead/ambulance_concepts.png`); автор выбрал вариант 2 — `concept_v4_1.png`: половина фургона, зад заварен листом с люком, из люка кабели на пол, батареи под открытым капотом. Выцветшая двухцветная окраска (светлый верх, серо-голубой низ), полоса и крест — белые и голубые, красного нет.
- `model_v4.glb` — 3D, Smart Topology, 3000 по запросу; `check_v4.png` — проверка; `model_v4_thumb_*.png` — виды Meshy.
- Проверка: 2517 треугольников, 80 кусков (крупный — кузов, мелкие — батареи, кабели, кирпичи, мигалка), текстура есть, дыр нет. Габариты (доли): [0.954, 0.508, 0.559]. Крылья и арки целые с обеих сторон, капот открыт, крест на обоих бортах.
- В игре: мордой с открытым отсеком батарей к центру и камере (с §8к.11 без крышки капота), батареи видны сверху; кабели из люка заваренного зада — к остальному подвалу.
- Цвет полосы и креста в игровой копии (`game/art/props/van_half/model_0.jpg`, 5 декабря 2026, ведущий). Голубая полоса и обводка креста сдвинуты к синему: оттенок с 0.57 до 0.61, примерно на 14°. Насыщенность и яркость те же, остальная окраска как есть. Причина: под тёплой лампой врача голубой читался зеленовато-бирюзовым, а это расходится с утверждённым концептом и спорит с правилом «бирюза — только герой». Сдвинуты пиксели с оттенком 0.52–0.64, насыщенностью от 0.2 и яркостью от 0.46, края плавные. Скрипт — `.logs/game-developer2/van_stripe.py`. Текстура внутри `model_v4.glb` не тронута.

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image (v3) | `01a242e3-665e-7289-af79-849e2124569b` | 9 |
| text-to-image (v4) | `01a242e3-665b-711d-bd51-6bbd682e4a3a` | 9 |
| image-to-3d (v4) | `01a2430d-75ce-71fd-acce-a91e96dd5aa4` | 15 |
| итого | | 33 |

Бюджет задания 16: 258 + 33 = 291 из 300.

### Без крышки капота — `model_v4_nohood.glb` (5 декабря 2026, design.md §8к.11)

Автор по сборке `task-16b`: «топорно (особенно капот) … если его например можно убрать … без меши». Поднятая крышка капота (62 треугольника) и упор под ней (40) в модели — отдельные куски. Их треугольники убраны из индексов копии. Вершины, UV, текстура и материал — байт в байт как в `model_v4.glb`, поэтому подходит и игровая текстура со сдвинутой полосой. Осталось 2415 треугольников, 78 кусков, габариты те же. Отсек с батареями открыт сверху.

- `check_v4_hood_parts.png` — что убрано (розовым), `check_v4_nohood.png` — проверка.
- Скрипт: `.logs/lead/van_nohood.py` (`show` — картинка кусков, `write` — копия). Куски он находит по центрам, а не по номерам.
- Кредиты: 0. `model_v4.glb` не тронут.
- В игре (5 декабря 2026): `game/art/props/van_half/model.glb` — эта копия. Текстура игры `model_0.jpg` прежняя, со сдвинутой полосой. После переимпорта материал берёт её (оттенок полосы 0.61), новых картинок импорт не вытащил. Разворот, масштаб и место те же: габариты модели не изменились.

Запрос концепта v4:

```
The front half of an old angular boxy Soviet ambulance van from a Soviet megablock in the year 2091, its own generic design, not any real car model, no brand grille. It was the crew doctor's ambulance: faded two-tone paint, off-white upper body and grey-blue lower body, a wide faded light-blue stripe along the side, a big hand-painted white cross on the side door outlined in light blue, an old roof light bar with dirty dead glass. All markings are white and light blue only, no red markings. Heavy rust streaks along the seams, dents, scratches. No wheels: it stands on stacks of old bricks, the wheel arches empty. The body is solid and complete up to the cut: closed doors, intact dark tinted windows, both front fenders and wheel arches whole and undamaged. The van is cut in half crosswise right behind the side door, the cut closed with a rough welded steel sheet with a small hatch, thick black power cables coming out of the hatch down onto the floor. The hood is propped open and instead of the engine the bay is packed with opened battery modules, stacked cells with exposed terminals and one small dim amber indicator. Three-quarter front view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text, no letters, no numbers. Clean flat readable materials, ink outlines, dark graphic noir game art. No red color anywhere.
```
