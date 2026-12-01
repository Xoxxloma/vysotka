# Задание 1: пропы тестовой комнаты «Рабочего» яруса

Цель — собрать в Godot одну комнату-арену и пустить туда героя и громилу. Проверяем, как всё выглядит вместе с игровой камеры, и выбираем бюджет полигонов для пропов.

Порядок: концепты всех пропов (дёшево) → одна сводная картинка → «да» пользователя → 3D всех пропов → проверка каждого → отчёт. Папка: `assets/props/tier1_workers/<имя>/`.

Бюджет полигонов пробный: крупные — 3000 треугольников, мелкие — 1500. После тестовой комнаты пользователь выберет окончательный.

Стены, пол и колонны Meshy не делает: это модульный набор, который команда собирает в Godot из простой геометрии. Плакаты — плоские картинки-декали, их тоже не надо в 3D.

| Имя | Что | Полигоны | Описание для шаблона «Проп для 3D» |
| --- | --- | --- | --- |
| door_communal | дверь коммуналки в раме | 3000 | A worn communal apartment door in its frame, padded with cracked dark grey leatherette and rows of grey steel upholstery nails, a blank tin number plate, a crude steel padlock hasp added later |
| trash_chute_hatch | люк мусоропровода в стене | 1500 | A rusty grey steel garbage chute hatch set into a cracked concrete wall panel, heavy hinged lid with a handle, grime streaks below it |
| radiator | чугунная батарея | 1500 | An old cast iron sectional radiator painted dull grey-green, paint peeling, a rusty grey steel valve and pipe stubs |
| pipe_cluster | связка труб | 3000 | A vertical cluster of three rusty grey steel pipes running floor to ceiling, joined with crude clamps, one round pressure gauge and two wheel valves, a leaking joint wrapped in rags |
| barrel | бочка | 1500 | A dented grey steel oil drum with rusty rims, faded stencil stripes with no letters, a cable tied around it |
| crate_scrap | ящик с ломом | 1500 | A battered wooden crate with grey steel corner brackets, filled with scrap metal: rebar pieces, gears, a broken pipe |
| bench | лавка | 1500 | A long wooden bench with dark worn planks on grey cast iron legs, one plank cracked and repaired with wire |
| table_communal | кухонный стол | 3000 | A communal kitchen table with a worn checkered oilcloth top in muted grey-blue, wooden legs, a dented aluminium kettle and two chipped enamel mugs on it |
| stove_gas | газовая плита | 3000 | An old four-burner gas stove in chipped off-white enamel, dark grey steel grates, one oven door hanging crooked |
| fridge_old | старый холодильник | 3000 | An old rounded refrigerator in yellowed off-white enamel with a big grey steel handle, a dent in the door, rust at the bottom, no logo |
| electrical_panel | электрощиток | 1500 | An open wall-mounted electrical panel in grey steel with tangled wires spilling out, crude bypass cables taped together, one small red warning lamp |
| ceiling_lamp | лампа под потолком | 1500 | A hanging industrial ceiling lamp: a bare bulb inside a grey steel wire cage under a dented enamel shade, on a short chain |
| rubble_pile | куча обломков | 3000 | A low pile of broken concrete chunks with bent rusty grey rebar sticking out, dust and small debris |

После 3D: в отчёте для каждого пропа — треугольники, число кусков, путь к check.png, кредиты. В конце — общая сумма кредитов и остаток.

Дополнительно (картинка, без 3D) — концепт комнаты-арены по шаблону «Окружение»: «A communal kitchen and corridor junction of the workers' tier», для команды как образец планировки и света. Сохранить в `assets/props/tier1_workers/_room_concept.png`.

## Итог (29 ноября 2026)

- Бюджет полигонов пропа — **1500** для всех, включая двери: с игровой камеры 3000 и 1500 не различаются (арт-библия, раздел 5).
- Пропы стали «советская вещь + доработка 2146 года», добавлены новые (терминал Управдома, монитор, машины, мусор), двери — три вида со степенями повреждения. Концепты всех 33 пропов — в `assets/props/tier1_workers/`, сводные `_concepts_sheet.png`, `_cars_sheet.png`, `_batch4_sheet.png`, `_doors_sheet.png`.
- 3D сделано для одной комнаты — разгромленной коммуналки, эталона баланса: 26 моделей, у каждой `check.png` и `notes.md`. Сводная проверок — `_models_sheet.png`.
- Комната собрана в сцене арта (`tools\art_test.ps1`), вариант с провалом в центре — `-Room gutted_flat_hole`.
- Кредиты: картинки 594 из 600, 3D 390 из 600.
- Главный вывод — не про пропы: толпа реалистичных людей выглядит странно. Враги будут стилизованными монстрами (D-034), первый — крип с лезвиями (`assets/characters/creep_blades/`).
