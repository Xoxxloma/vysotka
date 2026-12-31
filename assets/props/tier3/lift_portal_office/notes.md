# Двери пассажирского лифта яруса 3 на стене за шахтой

Задание 117, 24 декабря 2026. Концепт принят автором («да хорошие вещи», «делай в 3д и вставляй»).

- Копия для игры: `game/art/props/office_lift_portal/model.glb` — `tools/models/props/tier4_recolor.py office_lift_portal`: латунь приглушена (золото — у элиты и троих), дерево ровное тёмное, нормали у каждой грани свои (общие нормали Meshy давали чёрные клинья на полу и стенах кабины).
- Треугольников 1422, текстура 1024 (исходник 2048), размер в комнате 2.2 × 2.5 м, глубина сплющена до 0.12 м.
- Полукруг со стрелкой в модели закрыт живым (`art/lift_dial.gd`): стрелка ползёт. Створки не открываются.
- Код: `game/art/office_lift.gd` (общее — `parade_lift.gd`).

## Meshy

- text-to-image: `01a2a99f-9e2a-75dd-88f1-a11fc95e5400`, 9 кр.
- image-to-3d: `01a2a9a4-3888-76ac-9371-b41d2d5d3abe`, 15 кр.

Запрос концепта:

> A closed elevator landing portal, flat and shallow, to stand against a wall: a wide stepped surround of grey stone, two sliding door leaves of dark oak with narrow frosted glass panes behind a dull brass lattice, above the doors a plain semicircular floor indicator dial with a single brass arrow hand and no numbers, a brass threshold plate at the foot from a government office in a Soviet megablock in the year 2091, dark wood, muted dull brass, grey steel, grey stone, well kept, standard issue solidity. Any light is a soft even warm white glow. No people, no numbers, no letters, no emblems, no stars, no warning stripes, no red. Single object, three-quarter view from above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, simple blocky shapes, ink outlines, dark graphic noir game art.
