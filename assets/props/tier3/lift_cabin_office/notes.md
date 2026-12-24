# Кабина пассажирского лифта яруса 3 (Учреждение)

Задание 117, 24 декабря 2026. Концепт принят автором («да хорошие вещи», «делай в 3д и вставляй»).

- Копия для игры: `game/art/props/office_lift_cabin/model.glb` — `tools/models/props/tier4_recolor.py office_lift_cabin`: латунь приглушена (золото — у элиты и троих), дерево ровное тёмное, нормали у каждой грани свои (общие нормали Meshy давали чёрные клинья на полу и стенах кабины).
- Треугольников 1812, текстура 1024 (исходник 2048), размер в комнате 2.6 × 3.1 × 2.6 м в шахте 3 × 3.
- Открыта на юг, к камере. Над 2 м растворяется (`lift/cut_from`).
- Код: `game/art/office_lift.gd` (общее — `parade_lift.gd`).

## Meshy

- text-to-image: `01a2a99f-9f74-76a0-ad87-ca6cdc87a1eb`, 9 кр.
- image-to-3d: `01a2a9a2-fdc2-7606-bc7b-d73447485df8`, 15 кр.

Запрос концепта:

> A square passenger elevator car without a roof, fully open from above so the inside is clearly visible, the front side fully open: three walls of dark oak panels with thin dull brass strips and a brass handrail, a floor of grey stone tiles with a brass border, slim brass corner posts joined on top by a thin open steel frame, a small blank control plate on the side wall, square footprint, as tall as it is wide from a government office in a Soviet megablock in the year 2091, dark wood, muted dull brass, grey steel, grey stone, well kept, standard issue solidity. Any light is a soft even warm white glow. No people, no numbers, no letters, no emblems, no stars, no warning stripes, no red. Single object, three-quarter view from above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, simple blocky shapes, ink outlines, dark graphic noir game art.
