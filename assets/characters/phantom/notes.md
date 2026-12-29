# Фантом

Статус: **в игре** с 29 декабря 2026 (автор: «глуши и вводи»). Концепт принят 26 декабря («картинка более менее норм»).

План, автор «ок делай»: 1) бесплатная проба сдвига полос на нынешней модели (`.logs/game-developer-3/t121_phantom/`), показать автору; 2) понравится — Meshy, 29 кредитов: вид спереди 9, модель 15, скелет 5, тело ровное, без разрезов; 3) анимации — готовые от нынешнего фантома, новая (3 кредита) только с отдельным «да»; 4) показать в бою до сборки.

- Автор, 26 декабря 2026: «еще нужно доработать фантом - он сейчас крип с первого уровня - ему наверное нужно сделать свою модельку»; из трёх описаний выбрал «давай А» («Плохой сигнал»).
- А: худой, слишком длинный человек, тело сдвинуто полосами, как картинка на сбитом экране, вместо лица белый шум. Красные глаза — знак врага.
- `concept_1.png`: text-to-image, gpt-image-2-5-flare, 3:4, задача 01a2b34d-2a46-7557-bc5c-a8ca058a2889, 9 кредитов (баланс 661 → 652). Ответ при заказе оборвался по сети, картинка скачана по номеру задачи.

Запрос:

A phantom, a hallucination that exists only as a bad signal, not a resident and not a robot: a very thin, unnaturally tall and long human figure, arms and legs too long, small head. The whole body is cut into wide horizontal bands, and the bands are shifted sideways against each other to the left and to the right, like a picture on a broken, badly tuned screen; the shifted bands still touch, so it stays one solid standing figure and reads as a person. Instead of a face there is black and white television static, with two small glowing red eyes in it. The body is plain cold dark grey without any clothing details, the cut edges of the shifted bands are white. Full body, seen from above at a high three-quarter angle, single character, plain dark background.
Style: dark graphic noir game art. Cold near-monochrome grey-blue palette, heavy black shadows. Red is used only as a signal color for the eyes and the outline. Bold flat shapes, clean readable materials, exaggerated proportions, thin glowing red rim light outlining the character silhouette. Ink outlines, minimal fine detail, strong silhouette readable from far away. No purple, no teal, no text, no logos.

## 26 декабря 2026, вечер

- Проба сдвига показана (`.logs/game-developer-3/t121_phantom/clip.mp4`). Автор: «думаю да / сейчас немного мешанина из за помех и они сливаются». Эффект для новой модели: шум только на лице, полос меньше и крупнее, руки сдвигаются меньше.
- `sheet_1.png`: image-to-image, nano-banana-pro, задача 01a2b3b4-4401-74f5-bd7b-1457eb39508f, 9 кредитов (652 -> 643). Тело верное: гладкое, целое, без лица. Ракурс не сменился (сверху, в шаге, голова набок), для модели не годится. Нужен второй шаг «вид спереди», ещё 9 кредитов сверх 29, ждёт «да».
- Автор: «генерируй 3д прям по этой / если что будешь править модель руками». Второй шаг картинки не делали.
- `model.glb`: image-to-3d, meshy-t2.5, 10 456 треугольников, A-поза, задача 01a2b3b7-e1c4-7783-867e-cc135ca4b4d4, 15 кредитов. Уши — два отдельных куска (866 и 850 треугольников, y 0,40-0,43 из ±0,475): срезать.
- `char_rigged.glb`, `char_walk.glb`: rigging, mixamo, без пальцев, рост 2,1 м, задача 01a2b3ba-6bd9-74e7-92cf-639d6fc1b5b0, 5 кредитов. `fixed.glb` после `fix_meshy_rig.py`: все 0 %.
- Итого по модели 29 кредитов (652 -> 623), как согласовано; концепт 9.
- Кисти: большой и три пальца, широкий просвет на месте четвёртого; дыр нет (`.logs/lead/t121/phantom/hands.jpg`). Автор, 26 декабря: «с пальцами там какая то беда вроде бы … а так пофиг - пусть будет так». Не переделывать.

## 28 декабря 2026

- Двойник Рыжего для фантома отклонён автором: «у нас главный босс двойник рыжего так что нет». Не предлагать.
- Предложено довести эту же модель: тёмное тело и яркие белые разрезы, как на концепте, шум на всю голову, шаг рывками при честном замахе. Ответа на саму пробу пока нет.
- Автор 28.12: «запусти да бесплатную пробу». Идёт проба, в игру не вносить до «да» по ролику.
- 28 декабря, вторая проба (`.logs/game-developer-3/t130_phantom/clip.mp4`). Автор: «если сделать все стыки тоже помехами будет лучше - плюс нужно сделать такого же но желтоватого (или бирюзового цвета) для фантомов на стороне ГГ».
- 28–29 декабря, вторая проба (`clip2.mp4`). Автор: «в них слишком много темного цвета я боюсь что союзные будут сливаться с врагами». Союзнику делаем другое тело: А охристое гранёное, Б охристый шум (`clip3.mp4`).
- 29 декабря, `clip3.mp4`: автор «глуши и вводи»: союзник А (охристое гранёное тело, тёмные помехи в стыках и на голове), приглушить; вносить вместе с вражеским фантомом.

## 29 декабря 2026: в игре

- Враг: `game/art/characters/phantom/fixed.glb` и `phantom_shooter/fixed.glb` (своё тело стрелка из `game/art/characters/shooter/fixed.glb`), облик — `game/art/band_shift.gd`, клипы крипа — `phantom_look.gd`. Свой (жилец «Кода вахты») — та же модель, `game/drum/watch_resident.gd`.
- Своего приглушили: тело `Palette.ALLY` × 0,85 насыщенности и × 0,75 яркости (`OWN_MUTED`), обводка и глаза — `Palette.ALLY` (в `clip3.mp4` были ярче). Средняя яркость тела 119–120 из 255 (в ролике 138), вражеский фантом 91, крип 54. Лист — `.logs/game-developer-3/t130_ready/sheet4.jpg`.
- Как собраны модели (из корня проекта, `P=.venv/Scripts/python.exe`):
  - `$P tools/models/phantom.py assets/characters/phantom/fixed.glb assets/characters/phantom/fixed_v2.glb`
  - `$P tools/models/phantom_bands.py assets/characters/phantom/fixed_v2.glb game/art/characters/phantom/fixed.glb 1500 --head=1.25`
  - `$P tools/models/phantom_bands.py game/art/characters/shooter/fixed.glb game/art/characters/phantom_shooter/fixed.glb 2600 --head=1.1`
- В `.import` обеих моделей `meshes/force_disable_compression=true`: без него ось полосы портится.
- Карточка фантома в картотеке — `card_drawn.png`, рисунок по кадру игровой модели (задание 131, вариант Д); в игру её кладёт `tools/art/enemy_cards.py`.

- Рывки картинки на ходу убраны в тот же день (задание 132). Автор после игры: «новые фантомы двигаются как то странно будто у них фпс проседает». Походка и бег ровные, как у крипа; то же у стрелка и у своего. В движении остались помехи на голове и в стыках, полосы стоят на своих местах. Рывки не возвращать.

## 29 декабря 2026: карточка картотеки (задание 131)

- Кадры с игровой модели и концепт автор не взял, выбрал вариант Д: рисунок по кадру модели в стиле соседних карточек.
- `card_drawn_1.png`: image-to-image, nano-banana-pro, 3:4, задача 01a2c1ba-3be9-752f-a8a5-b5d979f0894b, 9 кредитов (623 -> 614). Образцы: `card_shot.png` (кадр модели: поза и тело), `creep_blades/concept.png` и `jumper/concept_b_1.png` (только рисовка).
- `card_drawn.png` — она же с правкой руками, без генерации: сросшиеся пальцы разделены линиями, на каждой руке большой и четыре; сиреневый оттенок помех в стыках убран. Её берёт `tools/art/enemy_cards.py`.

Запрос:

Redraw the figure of the first image as a hand-drawn game card in the drawing style of the second and third images: black ink lines, hard black shadows, plain dark background with the figure's shadow on the floor. The second and third images are only the drawing style: take none of their bodies, clothes, weapons, straps, machines or faces.
Keep the figure of the first image exactly: the same pose, standing still and looking at the viewer, head tilted to the side, long arms hanging down, the same camera angle, the same size and place in the frame, the same thin long proportions. The body is bare, faceted, cold grey, without any clothes and without any weapon. The whole head is black-and-white television static, no face, no mouth, no hair, only two glowing red eyes in it. The same black-and-white static fills the joints where the limbs and the waist are cut: at the elbows, the forearms, the waist, the knees and the shins. Each hand has five fingers: a thumb and four long fingers.
Style: dark graphic noir game art. Cold near-monochrome grey palette, heavy black shadows. Red is used only as a signal color for the eyes and the outline. Thin glowing red rim light outlining the character silhouette. Ink outlines. No purple, no teal, no text, no logos.
