# Вступление, вариант Г — концепты панелей (задание 49)

Раскадровка — `docs/features/comics/storyboards.md`, «Вариант Г — только город, без героя». Стиль — заставка меню `assets/ui/main_menu/keyart_skyline_noeye_1.png` (автор, 11 декабря 2026: «генерить в таком же стиле, как заставка; где-то светлее, пока рассказывается про успех, а в районе катастрофы точно тёмными; надписи лягут поверх»). Г.1–Г.5 светлые (первый круг — золотой час; второй круг — пасмурно или поздние сумерки, приглушённо), Г.6–Г.12 тёмные (ночь). Лист сравнения — `.logs/lead/intro_d/sheet.html`; запросы — `.logs/lead/intro_d/prompts_ks.py`, запуск — `run_ks.py` через `.logs/lead/props40/with_key.py`.

## Файлы

- `panel_NN/concept_ks_1.png`, `concept_ks_2.png` — два варианта в стиле заставки (ks = key-art style).
- `panel_NN/concept_v2_1.png`, `concept_v2_2.png` — второй круг: Г.1–Г.5 — локальная правка яркости прежнего выбора (на полступени и на ступень темнее), Г.9 — правка i2i прежнего выбора (убрана толпа).
- `panel_0N/concept_dusk_1.png`, `concept_dusk_2.png` (Г.1–Г.5) и `panel_09/concept_bleak_1.png`, `concept_bleak_2.png` — первая попытка второго круга по неточному заданию (пасмурно, сумерки, мусор и ставни), 108 кр.; в выбор не идут. В `panel_05/concept_dusk_*` на стене уже эмблема из лора (полушестерня и штекер на каменном медальоне) — пригодится, если автор согласится сменить герб.
- `panel_01/test_i2i.png`, `panel_08/test_i2i.png` — проба i2i по заставке (nano-banana-pro), в игру не идут.
- `panel_NN/_meshy_log.jsonl` и `*_<task>.json` — журналы задач Meshy (без ключа).
- Картинок в прежнем стиле раскадровки нет: смена стиля пришла до первой платной генерации.

## Способ

Способ выбран на пробе двух панелей (Г.1 и Г.8, по картинке каждым способом). i2i nano-banana-pro с заставкой как образцом стиля повторил её композицию: в Г.1 центральная и правая высотки стоят там же, где на заставке, а Г.8 ушла в мягкую коричневую живопись. t2i gpt-image-2-5-flare с описанием стиля словами (той же моделью и тем же стилевым текстом сделана сама заставка) дал новую композицию с тем же светом и тоном. Поэтому все панели — t2i; Г.7 — i2i от выбранной Г.1, чтобы точка съёмки совпала.

**Второй круг.** Автор: «как будто картинки прошлого слишком яркие; кадр с имплантом — слишком много людей на улице». Г.1–Г.5 — только яркость: та же картинка, то же время суток, тот же свет и цвет. Сделано локально (.logs/lead/intro_d/grade_r3.py, без генератора, 0 кредитов): экспозиция ниже, светлые места мягко прижаты, каждый пиксель делится целиком, поэтому оттенок и насыщенность не меняются. Вариант 1 — на полступени темнее, вариант 2 — на ступень. Генератор при такой правке перерисовывает картинку, локальная правка меняет только яркость. Г.9 — одна правка i2i nano-banana-pro: из улицы убрана толпа, остальное как было. Г.7 не переделывалась: композиция Г.1 не сдвинулась ни на пиксель. Мелкая картинка справа — прежний выбор. Первая попытка этого круга по неточному заданию (сумерки, мусор) лежит в папках как concept_dusk_* и concept_bleak_*, на лист не вынесена.

Форматы: Meshy даёт 1:1, 16:9, 9:16, 4:3, 3:4, 3:2, 2:3. Широкие панели страницы (32:9) сгенерированы в 16:9, в запросе — держать сюжет в средней половине высоты, для кадрирования в полосу; узкие 16:9 — как есть; высокая 5:7 — в 3:4 (ближайший), по ширине срезать ~5 %; 2:1 — в 16:9, по высоте срезать ~11 %.

## Рекомендации и замечания

| Панель | Беру | Почему | Замечания |
| --- | --- | --- | --- |
| Г.1 | `concept_v2_2.png` | На ступень темнее: золото больше не слепит, светлых пятен нет, а кадр всё ещё самый светлый в комиксе. | Кадр 32:9 режется из 16:9: чтобы краны вошли, брать полосу 0,2–0,7 по высоте. |
| Г.2 | `concept_v2_2.png` | На ступень темнее: окна и раздача без пересвета, тепло осталось. | Г.2 и Г.3 — эпоха коммун, советского в них больше, чем техники; техника — янтарные огни, пневмопочта, считыватели, кабели под потолком. |
| Г.3 | `concept_v2_1.png` | На полступени: коридор и так был темнее других светлых кадров; на ступень он выходит таким же тёмным, как Г.6. | Вариант 2 (на ступень) по средней яркости равен Г.6 — светлая часть потеряла бы отличие от тёмной. |
| Г.4 | `concept_v2_2.png` | На ступень темнее: окна и станки без пересвета, ряды читаются лучше. | Кабель от затылка к станку на таком размере читается как косичка; при наезде может понадобиться правка. Кадр 32:9 режется из 16:9: ряды и модули в полосе 0,25–0,75 по высоте. |
| Г.5 | `concept_v2_2.png` | На ступень темнее: свод больше не выжжен в белое, шкафы и фигуры читаются. | Герб — по-прежнему настоящий герб СССР (серый камень, без красного, без надписей): в этом круге его не трогали, автор ещё не ответил. Эмблема из лора уже получилась в `concept_dusk_*` (не по заданию); её можно перенести на выбранный кадр локально или одной правкой i2i (9 кр.). Выжженные места свода стали ровными светлыми пятнами: деталей там не было и в оригинале. |
| Г.6 | `concept_ks_1.png` | Белый свет экранов прожигает туман, кадр читается как событие; тёмное небо слева вверху под подпись. У варианта 2 лучше видны длинные тени на улицах: если они важнее, берите его. | На шпилях тёмные звёзды-навершия (без красного), хотя запрос просил голые иглы. |
| Г.7 | `concept_ks_2.png` | Точка съёмки и расстановка башен совпадают с Г.1 (вариант 1), высотка достроена, кранов нет, всё погасло; палитра — холодная серо-синяя ночь заставки. У варианта 1 по углам светлые треугольники-артефакты и серая муть. | Сделана i2i (nano-banana-pro) от Г.1 вариант 1 и заставки. Правка яркости Г.1 не сдвинула ни пикселя, так что точка съёмки совпадает; переделка не нужна. Размер 1376×768, у остальных 1536×864. Кадр 32:9: брать полосу 0,2–0,7 по высоте, как в Г.1. |
| Г.8 | `concept_ks_1.png` | Книга списка крупно в будке под лампой — точка наезда; турникет с янтарным считывателем, тихая очередь с карточками. Вариант 2 почти такой же, книга в нём мельче. | Проходная вышла снаружи, у входа в высотку; для «проходной высотки» годится. Страницы книги — размытые штрихи без букв; при наезде держать зум не больше 1,5, иначе штрихи начнут походить на почерк. |
| Г.9 | `concept_v2_2.png` | Толпы нет, вдали две маленькие фигуры: улица пустая, но «прохожие не оборачиваются» из раскадровки остаётся. Если нужна совсем пустая улица — вариант 1. | Правка i2i: размер 1376×768 (прежний 1536×864). Мужчина, свет, здания, вывески не менялись. Искры холодные белые с лёгкой синевой; бирюзы нет. |
| Г.10 | `concept_ks_1.png` | Высотка во всю высоту кадра, от иглы шпиля до низа, светится всего несколько окон. У варианта 2 горящих окон больше и шпиль ниже. | Низ башни уходит в туман: проезд «от шпиля к подножию» кончится на тумане, подножие показывает Г.11. |
| Г.11 | `concept_ks_1.png` | Тяжёлая дверь по центру под слабой лампой, считыватель, справа у земли подвальное окно; без эмблем. На дверях варианта 2 звёзды в кругах. | — |
| Г.12 | `concept_ks_2.png` | Почти чёрный кадр, полоска света под дверью. В варианте 1 справа вверху яркий янтарный экран — лишний предмет. | Обе версии добавили стену с янтарными приборами, а полоска света стоит у основания двери, выше нижнего края кадра. Строгую версию (чёрный кадр и полоска) проще и бесплатно сделать в движке. |

## Кредиты

Первый круг: баланс в начале — 1197, в конце — 963; потрачено 234. В прежнем стиле — 0.

Второй круг: баланс в начале — 963, в конце — 837; потрачено 126. Из них 108 — первая попытка по неточному заданию (пасмурно и сумерки для Г.1–Г.5, мусор и ставни для Г.9; файлы `concept_dusk_*`, `concept_bleak_*`, на лист не вынесены), 18 — Г.9 по заданию; Г.1–Г.5 по заданию — 0, правка яркости локальная.

Всего по журналам задач — 360.

## Запросы и задачи по панелям

### Г.1 — Ночь, стройка массива с большой высоты: ряды готовых сталинских высото…

Кредиты: 45. Формат: кадр страницы 32:9, генерация 16:9.

- `concept_v2_1.png`, `concept_v2_2.png` — локальная правка яркости `concept_ks_1.png` (grade_r3.py: −0,5 и −1 ступень), 0 кр.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a2663e-3832-757b-84c7-84de6c41aca2`, 9 кр., SUCCEEDED
- `test_i2i.png` — i2i nano-banana-pro, задача `01a2663e-39ad-7335-9c8c-898e26423255`, 9 кр., SUCCEEDED · образцы: заставка
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a2663f-3770-7506-922c-72881ff1b0dc`, 9 кр., SUCCEEDED
- `concept_dusk_1.png` — i2i nano-banana-pro, задача `01a26648-7c37-7699-9676-66e6608556d6`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.1 (`concept_ks_1.png`)
- `concept_dusk_2.png` — i2i nano-banana-pro, задача `01a26648-7be0-7531-b20a-c2f835c26cb3`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.1 (`concept_ks_1.png`)

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
A panorama from very high above over a Soviet megacity being built, at golden hour: rows of finished monumental Stalinist skyscrapers with stepped tiers and spires stretch to the horizon in warm haze, their facades carrying heavy amber screens, antenna masts and cable bundles strung between the towers. In the foreground, in the left third, a half-built skyscraper of the same design stands in scaffolding, with two tower cranes over it and white floodlights just switched on over the site. The horizon sits a little above the middle of the frame. The spires end in plain metal needles: no stars, no beacons, no lights on the cranes. No people visible. The picture will be cropped to a very wide strip through its middle: keep the whole subject inside the middle half of the height. Keep the upper-left area of the frame calm and low in detail (plain sky, haze, ceiling or dark wall): a caption will be laid over it later. Style: cinematic painted illustration, high detail, the same graphic noir rendering with poster cyberpunk forms, but lighter and hopeful: soft golden-hour light in pale gold and warm ivory, warm haze and light fog, cool grey-blue shadows, clean polished stone; the Soviet-designed AGI-era technology glows warm amber. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `test_i2i.png`:

```
The attached image is a style reference only. Match its painting technique, level of detail, rendering, light, fog, atmosphere and colour handling. Do not copy its composition, viewpoint, skyline, roof, towers, holograms or searchlights: paint a completely new picture of this scene. A panorama from very high above over a Soviet megacity being built, at golden hour: rows of finished monumental Stalinist skyscrapers with stepped tiers and spires stretch to the horizon in warm haze, their facades carrying heavy amber screens, antenna masts and cable bundles strung between the towers. In the foreground, in the left third, a half-built skyscraper of the same design stands in scaffolding, with two tower cranes over it and white floodlights just switched on over the site. The horizon sits a little above the middle of the frame. The spires end in plain metal needles: no stars, no beacons, no lights on the cranes. No people visible. Unlike the reference, this scene is lighter and hopeful: soft golden-hour light in pale gold and warm ivory, warm haze, cool grey-blue shadows. The picture will be cropped to a very wide strip through its middle: keep the whole subject inside the middle half of the height. Keep the upper-left area of the frame calm and low in detail (plain sky, haze, ceiling or dark wall): a caption will be laid over it later. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `concept_dusk_1.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. A flat overcast sky with soft diffuse light, no direct sun, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_dusk_2.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. Late dusk after the sun has set: soft fading light, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

### Г.2 — Столовая коммуны на нижнем этаже высотки, вечерняя смена: длинные стол…

Кредиты: 36. Формат: кадр страницы 16:9, генерация 16:9.

- `concept_v2_1.png`, `concept_v2_2.png` — локальная правка яркости `concept_ks_1.png` (grade_r3.py: −0,5 и −1 ступень), 0 кр.

- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a2663f-3772-700f-8122-32db5a88abc5`, 9 кр., SUCCEEDED
- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a2663f-377c-72f3-b71e-754cba9b39e1`, 9 кр., SUCCEEDED
- `concept_dusk_2.png` — i2i nano-banana-pro, задача `01a26648-7baf-7154-b4b0-d0d4e3a3694a`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.2 (`concept_ks_1.png`)
- `concept_dusk_1.png` — i2i nano-banana-pro, задача `01a26648-7c67-77e8-bc8e-50f623c97a31`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.2 (`concept_ks_1.png`)

Запрос для `concept_ks_2.png`, `concept_ks_1.png`:

```
A vast communal dining hall on a lower floor of a Stalinist skyscraper, early evening, warm and busy: long tables in rows, hundreds of residents in work clothes eating at the same time, seen from behind and from a distance, no one singled out, nobody looks at the viewer. On the far wall a monumental mosaic of builders and workers in muted grey, brown and cream tiles. Tall windows full of golden evening light, a big round clock with plain tick marks and no numerals above the grey steel serving counter, small amber indicator lamps on the counter, grey steel cable trays and ventilation ducts under the stucco ceiling. Keep the upper-left area of the frame calm and low in detail (plain sky, haze, ceiling or dark wall): a caption will be laid over it later. Style: cinematic painted illustration, high detail, the same graphic noir rendering with poster cyberpunk forms, but lighter and hopeful: soft golden-hour light in pale gold and warm ivory, warm haze and light fog, cool grey-blue shadows, clean polished stone; the Soviet-designed AGI-era technology glows warm amber. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `concept_dusk_2.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. Late dusk after the sun has set: soft fading light, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_dusk_1.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. A flat overcast sky with soft diffuse light, no direct sun, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

### Г.3 — Коридор жилого этажа: одинаковые двери ячеек с пустыми табличками уход…

Кредиты: 36. Формат: кадр страницы 16:9, генерация 16:9.

- `concept_v2_1.png`, `concept_v2_2.png` — локальная правка яркости `concept_ks_2.png` (grade_r3.py: −0,5 и −1 ступень), 0 кр.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a2663f-3763-7427-850b-edc1420d5c6b`, 9 кр., SUCCEEDED
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a2663f-376a-7686-8710-6f4303e7fb39`, 9 кр., SUCCEEDED
- `concept_dusk_1.png` — i2i nano-banana-pro, задача `01a26648-7bac-7704-a8db-3e830b94d1d5`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.3 (`concept_ks_2.png`)
- `concept_dusk_2.png` — i2i nano-banana-pro, задача `01a26648-7c02-77d2-a34e-070db4931eea`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.3 (`concept_ks_2.png`)

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
A long residential corridor inside a Stalinist skyscraper in its good years: identical apartment doors with small blank number plates recede to a vanishing point, each with a small grey steel card reader and a tiny amber light beside it; pneumatic mail tubes of grey steel run along the wall, a bundle of cables runs along the ceiling, every other ceiling lamp is out. Worn polished parquet, clean painted walls, warm late-afternoon light from a window at the far end. No people. Keep the upper-left area of the frame calm and low in detail (plain sky, haze, ceiling or dark wall): a caption will be laid over it later. Style: cinematic painted illustration, high detail, the same graphic noir rendering with poster cyberpunk forms, but lighter and hopeful: soft golden-hour light in pale gold and warm ivory, warm haze and light fog, cool grey-blue shadows, clean polished stone; the Soviet-designed AGI-era technology glows warm amber. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `concept_dusk_1.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. A flat overcast sky with soft diffuse light, no direct sun, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_dusk_2.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. Late dusk after the sun has set: soft fading light, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

### Г.4 — Рабочий этаж внутри высотки: лепной карниз над низким потолком, длинны…

Кредиты: 36. Формат: кадр страницы 32:9, генерация 16:9.

- `concept_v2_1.png`, `concept_v2_2.png` — локальная правка яркости `concept_ks_1.png` (grade_r3.py: −0,5 и −1 ступень), 0 кр.

- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a2663f-a40f-72ac-82c1-7e73cd17f756`, 9 кр., SUCCEEDED
- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a2663f-a417-7347-93fe-9dc1eddae436`, 9 кр., SUCCEEDED
- `concept_dusk_1.png` — i2i nano-banana-pro, задача `01a26648-cb24-763a-bc76-d4bec75771b6`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.4 (`concept_ks_1.png`)
- `concept_dusk_2.png` — i2i nano-banana-pro, задача `01a26648-cb89-70f1-a053-526d0b871c41`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.4 (`concept_ks_1.png`)

Запрос для `concept_ks_2.png`, `concept_ks_1.png`:

```
A factory floor inside a Stalinist skyscraper, seen from a high angle: a stucco cornice under a low ceiling, long rows of heavy machine tools, and at every machine a worker standing still with a cable running from the back of the head into the machine. Standardized Soviet computing modules with blank stencilled plates and amber indicator lamps hang above the rows. The workers are small and identical, in grey work coats, seen from behind. Bright even daylight from tall windows along one side: clean, orderly and efficient, with a quiet unease. The picture will be cropped to a very wide strip through its middle: keep the whole subject inside the middle half of the height. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. Style: cinematic painted illustration, high detail, the same graphic noir rendering with poster cyberpunk forms, but lighter and hopeful: soft golden-hour light in pale gold and warm ivory, warm haze and light fog, cool grey-blue shadows, clean polished stone; the Soviet-designed AGI-era technology glows warm amber. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `concept_dusk_1.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. A flat overcast sky with soft diffuse light, no direct sun, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_dusk_2.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. Late dusk after the sun has set: soft fading light, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

### Г.5 — Машинный зал эпохи AGI: ряды вычислительных шкафов под сводами с гербо…

Кредиты: 36. Формат: кадр страницы 16:9, генерация 16:9.

- `concept_v2_1.png`, `concept_v2_2.png` — локальная правка яркости `concept_ks_1.png` (grade_r3.py: −0,5 и −1 ступень), 0 кр.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a2663f-a401-71d0-b23a-66cf72801113`, 9 кр., SUCCEEDED
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a2663f-a432-759d-8a2a-e9c6c852c4d4`, 9 кр., SUCCEEDED
- `concept_dusk_1.png` — i2i nano-banana-pro, задача `01a26648-cdd7-7093-a851-afd3f7014ef3`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.5 (`concept_ks_1.png`)
- `concept_dusk_2.png` — i2i nano-banana-pro, задача `01a26648-cfcd-74ba-adc1-16e66f97cedc`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.5 (`concept_ks_1.png`)

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
A vast Soviet machine hall of the AGI era: endless rows of tall standardized computing cabinets with blank stencilled plates and rows of amber indicator lamps, under a monumental vaulted ceiling bearing a state emblem carved in grey stone relief. A few tiny figures in work coats stand dwarfed at the far end. Bright light pours down from the vault, mostly cold neutral white with no blue tint, warmed by the amber lamps; the hall is clean and triumphant, the polished stone floor reflects it. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. Style: cinematic painted illustration, high detail, the same graphic noir rendering with poster cyberpunk forms, but lighter and hopeful: soft golden-hour light in pale gold and warm ivory, warm haze and light fog, cool grey-blue shadows, clean polished stone; the Soviet-designed AGI-era technology glows warm amber. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `concept_dusk_1.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. A flat overcast sky with soft diffuse light, no direct sun, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. Also replace the coat of arms on the far wall with a plain round stone medallion of the same size and in the same place, carved in grey stone low relief with one emblem only: a three-quarter arc of a gear with small teeth along its outer edge and a short handle at the bottom, crossed with an electric power plug (a straight cable ending in a wide crosswise block with two short pins). No globe, no wheat wreath, no ribbons, no star, no hammer and sickle, no text. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_dusk_2.png`:

```
Keep this image's composition, camera, framing and every building, object and figure exactly as they are; add no new people or objects. Change only the light and the colour grading: make it much less bright. Late dusk after the sun has set: soft fading light, no sun disc, no sunbeams, no lens glare. Muted, hazy, desaturated warm grey and faded gold tones, no glowing gold, no blown-out highlights; the amber lamps and screens stay small and dim. It should feel like a worn, faded memory of a good era, still lighter and warmer than a night scene, with a slightly soft painted look. Also replace the coat of arms on the far wall with a plain round stone medallion of the same size and in the same place, carved in grey stone low relief with one emblem only: a three-quarter arc of a gear with small teeth along its outer edge and a short handle at the bottom, crossed with an electric power plug (a straight cable ending in a wide crosswise block with two short pins). No globe, no wheat wreath, no ribbons, no star, no hammer and sickle, no text. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

### Г.6 — Город сверху под резким холодным белым светом всех экранов на фасадах …

Кредиты: 18. Формат: кадр страницы 16:9, генерация 16:9.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a2663f-a76d-77db-841e-3abf5866b8e5`, 9 кр., SUCCEEDED
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a2663f-c53d-7720-b735-82b648430c78`, 9 кр., SUCCEEDED

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
The skyline of Stalinist skyscrapers from above at night, in the moment of catastrophe: the heavy screens on every facade blaze at once with the same blank harsh cold neutral white light, no image on them, no blue tint, a glare that bleaches the fog; long hard black shadows fall across the empty streets; everything else is deep darkness. No people. Keep the upper-left area of the frame calm and low in detail (plain sky, haze, ceiling or dark wall): a caption will be laid over it later. Style: cinematic painted illustration, high detail, dark graphic noir with poster cyberpunk forms: cold near-monochrome grey-blue palette, wet dark stone, deep black shadows, fog and night rain. The only colour is the dim amber glow of old Soviet-designed AGI-era technology: screens, neon strips, indicator lamps. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

### Г.7 — Та же точка, что Г.1: высотка из лесов достроена, кранов нет, во всём …

Кредиты: 18. Формат: кадр страницы 32:9, генерация 16:9.

- `concept_ks_2.png` — i2i nano-banana-pro, задача `01a26641-b374-71f5-b59c-b28a16d76ec7`, 9 кр., SUCCEEDED · образцы: Г.1 вариант 1, заставка
- `concept_ks_1.png` — i2i nano-banana-pro, задача `01a26641-b35a-728d-94a4-30668add969c`, 9 кр., SUCCEEDED · образцы: Г.1 вариант 1

Запрос для `concept_ks_2.png`:

```
Keep exactly the viewpoint, framing, horizon line and the layout of every tower of the first image: the same city seen from the same place, years later. Change it like this: the half-built skyscraper in the left foreground is now finished in the same Stalinist design, with a stepped top and a spire, and the scaffolding, the cranes and the floodlights are gone. It is night and the whole city is dead and completely dark: not a single lit window, every facade screen black and dead, dead cable bundles hanging between the towers, the river black, only the silhouettes of the towers and spires against a slightly lighter fog-grey night sky. No warm light anywhere, no sun. The second image is a style reference only, for the dark night palette and rendering: cold near-monochrome grey-blue, wet dark stone, deep black shadows, fog. Do not copy its composition or its towers. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `concept_ks_1.png`:

```
Keep exactly the viewpoint, framing, horizon line and the layout of every tower of the first image: the same city seen from the same place, years later. Change it like this: the half-built skyscraper in the left foreground is now finished in the same Stalinist design, with a stepped top and a spire, and the scaffolding, the cranes and the floodlights are gone. It is night and the whole city is dead and completely dark: not a single lit window, every facade screen black and dead, dead cable bundles hanging between the towers, the river black, only the silhouettes of the towers and spires against a slightly lighter fog-grey night sky. No warm light anywhere, no sun. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

### Г.8 — Проходная высотки ночью: тяжёлая дверь с пустой табличкой номера, турн…

Кредиты: 27. Формат: кадр страницы 16:9, генерация 16:9.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a2663e-385e-7456-ac0b-6892dff3e27e`, 9 кр., SUCCEEDED
- `test_i2i.png` — i2i nano-banana-pro, задача `01a2663e-39d7-7618-86bd-74c6a49ab3ec`, 9 кр., SUCCEEDED · образцы: заставка
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a2663f-3756-73da-8c68-97ccb11fd809`, 9 кр., SUCCEEDED

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
The entrance checkpoint of a Stalinist skyscraper at night: heavy old doors with a small blank number plate, a grey steel turnstile with a dim amber card reader, a commandant's glass booth with a single desk lamp and a thick open ledger whose pages show only faint ruled lines. Behind the turnstile a quiet queue of residents in worn coats holds ration cards, seen from the side and from behind, faces in shadow, lit only by the lamp. Wet floor, cold darkness. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. Style: cinematic painted illustration, high detail, dark graphic noir with poster cyberpunk forms: cold near-monochrome grey-blue palette, wet dark stone, deep black shadows, fog and night rain. The only colour is the dim amber glow of old Soviet-designed AGI-era technology: screens, neon strips, indicator lamps. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `test_i2i.png`:

```
The attached image is a style reference only. Match its painting technique, level of detail, rendering, light, fog, atmosphere and colour handling. Do not copy its composition, viewpoint, skyline, roof, towers, holograms or searchlights: paint a completely new picture of this scene. The entrance checkpoint of a Stalinist skyscraper at night: heavy old doors with a small blank number plate, a grey steel turnstile with a dim amber card reader, a commandant's glass booth with a single desk lamp and a thick open ledger whose pages show only faint ruled lines. Behind the turnstile a quiet queue of residents in worn coats holds ration cards, seen from the side and from behind, faces in shadow, lit only by the lamp. Wet floor, cold darkness. Keep it as dark as the reference: night, deep black shadows, fog, little light. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

### Г.9 — Подворотня под фонарём: немолодой небритый человек держится за голову,…

Кредиты: 54. Формат: кадр страницы 16:9, генерация 16:9.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a26640-0edd-74f4-9202-d3a490719daf`, 9 кр., SUCCEEDED
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a26640-0f71-7038-a4eb-de3143427580`, 9 кр., SUCCEEDED
- `concept_bleak_1.png` — i2i nano-banana-pro, задача `01a26648-cff3-7455-8435-64094bc0b011`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.9 (`concept_ks_1.png`)
- `concept_bleak_2.png` — i2i nano-banana-pro, задача `01a26649-060e-71e0-9bf3-e901c6200f57`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.9 (`concept_ks_1.png`)
- `concept_v2_2.png` — i2i nano-banana-pro, задача `01a26649-d3dc-72ba-b86a-4b7915d07887`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.9 (`concept_ks_1.png`)
- `concept_v2_1.png` — i2i nano-banana-pro, задача `01a26649-d3ed-74f0-96bc-5912ae5a400c`, 9 кр., SUCCEEDED · образцы: прежний выбор Г.9 (`concept_ks_1.png`)

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
A narrow alley between Stalinist high-rises at night in the rain, under a single cold streetlight. A grey-stubbled heavy-set man in his fifties with a bare head (no hood, no bandana, no goggles), in a worn jacket, leans against the wall clutching his head with ordinary bare human hands; a cheap implant patched with electrical tape at his temple throws a few cold white sparks. Small figures passing the mouth of the alley do not turn their heads. Wet stone, deep shadows. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. Style: cinematic painted illustration, high detail, dark graphic noir with poster cyberpunk forms: cold near-monochrome grey-blue palette, wet dark stone, deep black shadows, fog and night rain. The only colour is the dim amber glow of old Soviet-designed AGI-era technology: screens, neon strips, indicator lamps. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

Запрос для `concept_bleak_1.png`:

```
Keep the man in the foreground exactly as he is: his pose, face, hands, worn wet jacket, the taped implant at his temple and its cold white sparks; keep the alley wall, the single cold streetlight above him, the camera and the framing. Change only the street behind him: this is after a catastrophe, the street is empty and bleak. Remove the crowd and all the strolling people. The street lamps along the street are dead or broken, the windows of the distant towers are almost all dark, the bright amber lights of the bridge and the arcade are out, the lit sign on the right wall is dead and dark. Shopfronts are shut behind rusty grey steel shutters; puddles, litter and scattered rubbish on the wet pavement. A cold, abandoned feeling; night, deep black shadows, fog and rain, very little light. Nobody else in the street at all. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_bleak_2.png`:

```
Keep the man in the foreground exactly as he is: his pose, face, hands, worn wet jacket, the taped implant at his temple and its cold white sparks; keep the alley wall, the single cold streetlight above him, the camera and the framing. Change only the street behind him: this is after a catastrophe, the street is empty and bleak. Remove the crowd and all the strolling people. The street lamps along the street are dead or broken, the windows of the distant towers are almost all dark, the bright amber lights of the bridge and the arcade are out, the lit sign on the right wall is dead and dark. Shopfronts are shut behind rusty grey steel shutters; puddles, litter and scattered rubbish on the wet pavement. A cold, abandoned feeling; night, deep black shadows, fog and rain, very little light. At most one or two small hunched figures far away in the street, walking away, barely visible. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_v2_2.png`:

```
Keep this image exactly as it is: the man in the foreground with his pose, face, hands, jacket, the taped implant at his temple and its sparks; the alley walls, the streetlight, the buildings, the towers, the bridge, the lights, the signs, the rain, the colours, the camera and the framing. Change only one thing: remove the crowd of people walking in the street behind him, so the street no longer looks busy. Leave at most one or two small distant figures far down the street. Add nothing else. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

Запрос для `concept_v2_1.png`:

```
Keep this image exactly as it is: the man in the foreground with his pose, face, hands, jacket, the taped implant at his temple and its sparks; the alley walls, the streetlight, the buildings, the towers, the bridge, the lights, the signs, the rain, the colours, the camera and the framing. Change only one thing: remove the crowd of people walking in the street behind him, so the street no longer looks busy. The street behind him is empty, nobody there. Add nothing else. No red anywhere, no teal or cyan, no violet or purple. No hero, no hooded figure, no mechanical arms. No readable text, no letters, no numbers, no logos.
```

### Г.10 — Одна высотка из всех, со шпилем, во весь рост; окна почти все тёмные (…

Кредиты: 18. Формат: кадр страницы 5:7, генерация 3:4.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a26640-10d2-76b9-994c-2d33c03fdf2e`, 9 кр., SUCCEEDED
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a26640-1228-73b3-bad5-04f85afba499`, 9 кр., SUCCEEDED

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
One Stalinist skyscraper singled out from the rest at night: a stepped tower with a spire filling the full height of the frame, almost every window dark, a few faint amber-lit windows; dead screens, antenna masts and cable bundles cling to its tiers. The spire ends in a plain dark metal needle: no star, no beacon, no eye. The neighbouring towers are only black shapes in the fog around it. No people. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. Style: cinematic painted illustration, high detail, dark graphic noir with poster cyberpunk forms: cold near-monochrome grey-blue palette, wet dark stone, deep black shadows, fog and night rain. The only colour is the dim amber glow of old Soviet-designed AGI-era technology: screens, neon strips, indicator lamps. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

### Г.11 — Подножие той же высотки: тяжёлая дверь, у земли подвальное окно, внутр…

Кредиты: 18. Формат: кадр страницы 2:1, генерация 16:9.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a26640-12ca-7779-a090-9bc1594debfc`, 9 кр., SUCCEEDED
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a26640-30cb-732f-ba03-03f56c1c1d24`, 9 кр., SUCCEEDED

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
The foot of a Stalinist skyscraper at night, close: heavy old entrance doors and a low basement window at ground level, all black inside. Wet stone steps, rain, one weak lamp above the door, a small grey steel card reader with a dim amber light beside the door. No people. Keep the upper-left area and the lower-right corner of the frame calm and low in detail (plain sky, haze, ceiling, floor or dark wall): captions will be laid over them later. Style: cinematic painted illustration, high detail, dark graphic noir with poster cyberpunk forms: cold near-monochrome grey-blue palette, wet dark stone, deep black shadows, fog and night rain. The only colour is the dim amber glow of old Soviet-designed AGI-era technology: screens, neon strips, indicator lamps. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

### Г.12 — Почти чёрная панель, у нижнего края тонкая полоска света, как из-под д…

Кредиты: 18. Формат: кадр страницы 2:1, генерация 16:9.

- `concept_ks_1.png` — t2i gpt-image-2-5-flare, задача `01a26640-7c4f-746f-a335-075c7e38c6b7`, 9 кр., SUCCEEDED
- `concept_ks_2.png` — t2i gpt-image-2-5-flare, задача `01a26640-8113-71f1-8d2e-45d502c02c13`, 9 кр., SUCCEEDED

Запрос для `concept_ks_1.png`, `concept_ks_2.png`:

```
Almost total darkness, the black of a basement, with only a faint thin line of light along the bottom edge, like the gap under a door. Nothing else in the frame. Keep the upper-left area of the frame calm and low in detail (plain sky, haze, ceiling or dark wall): a caption will be laid over it later. Style: cinematic painted illustration, high detail, dark graphic noir with poster cyberpunk forms: cold near-monochrome grey-blue palette, wet dark stone, deep black shadows, fog and night rain. The only colour is the dim amber glow of old Soviet-designed AGI-era technology: screens, neon strips, indicator lamps. No red anywhere: no red sky, no red stars, no red flags, no red warning lights. No teal or cyan, no blue reflections, no violet or purple. No hero: no lone hooded figure, no figure on a roof or roof edge, no mechanical arms or iron fists, no faces in close-up. No readable text, no letters, no numbers, no logos, no speech balloons.
```

## Выбор автора (11 декабря)

Автор: «бери рекомендованные». Файл выбора в каждой папке — `pick.png`, список — `picks.txt`. Г.5 — пока с настоящим гербом СССР (автор не ответил про знак из лора).
