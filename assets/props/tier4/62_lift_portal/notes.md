# Двери парадного лифта яруса 4 на стене за шахтой

Задание 117, 24 декабря 2026. Концепт принят автором («да хорошие вещи», «делай в 3д и вставляй»).

- Копия для игры: `game/art/props/palace_lift_portal/model.glb` — `tools/models/props/tier4_recolor.py palace_lift_portal`: латунь приглушена (золото — у элиты и троих), дерево ровное тёмное, нормали у каждой грани свои (общие нормали Meshy давали чёрные клинья на полу и стенах кабины).
- Треугольников 1676, текстура 1024 (исходник 2048), размер в комнате 1.6 × 2.58 м, глубина сплющена до 0.12 м.
- Веер над дверями закрыт живой стрелкой (`art/lift_dial.gd`). Золочение светлее, чем у кабины: своего света у дверей нет.
- Код: `game/art/palace_lift.gd` (общее — `parade_lift.gd`).

## Meshy

- text-to-image: `01a2a99f-9e31-70ed-a5c0-6db6f8aecad9`, 9 кр.
- image-to-3d: `01a2a9a4-3667-70be-a28e-f2a1bcb6614e`, 15 кр.

Запрос концепта:

> A closed grand elevator landing portal, flat and shallow, to stand against a wall: a tall dark marble surround with an arched top and fluted pilasters, two sliding door leaves of openwork antique gilt art deco sunburst grille over dark smoked glass, above the doors a fan-shaped floor indicator with a single gilt arrow hand and no numbers, a dark marble threshold from the palace level of a Soviet megablock in the year 2091, dark wood, dark marble, grey steel, muted antique gilt trim (dull, low saturation), new and expensive, well kept. Any light is a soft even warm white glow. No people, no numbers, no letters, no emblems, no stars, no warning stripes, no red. Single object, three-quarter view from above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, simple blocky shapes, ink outlines, dark graphic noir game art.
