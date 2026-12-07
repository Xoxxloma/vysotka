# Люк мусоропровода в полу

Проп рабочего яруса, опасность «люк» (§2.19). Стиль и правила — `docs/art-bible.md`.

## Статус

**С 7 декабря 2026 в игре не ставится** (задание 27, §6; скрин автора `bugs/2_hatch.png`: крышка перекошена и меньше дыры, вокруг чёрный квадрат). Люк собирается геометрией Godot — `EnvTargets._hatch`: рамка вровень с полом, колодец со скобами, откинутая крышка на петлях рядом. Модель лежит здесь на случай возврата.

Старый концепт был люком в стене; новый — в полу: `concept_floor_1.png`, 3D по нему. Под рамкой у модели глухой блок шахты, а дыра внутри не чёрная: в игре утопить модель в пол по рамку и положить в проём чёрный квад.

## Модель

- `model.glb`: 1513 треугольников, габариты в файле (x, y, z, м): [0.632, 0.952, 0.688] — Meshy нормирует размер, реальный задаёт сцена.
- Проверка: `check.png` — спереди, сбоку, сзади, сверху как в игре, отдельные куски.

## Задачи Meshy

| Что | ID задачи | Кредиты |
| --- | --- | --- |
| text-to-image | `01a22854-5311-7574-b5ba-f0ffa671a0d6` | 9 |
| text-to-image | `01a22867-75fd-7034-b118-14cebca212c5` | 9 |
| text-to-image | `01a22e81-9ff3-7301-953d-09486187e706` | 9 |
| image-to-3d | `01a22e84-9569-75f8-b396-7ed471a5d04d` | 15 |
| итого | | 42 |

## Запрос последней картинки

```
An open square floor hatch of a Soviet garbage chute in the year 2146, set into a piece of grey concrete floor: a heavy grey steel lid flipped open on rusty hinges, a black empty shaft inside with a faint glimpse of depth, a worn grey steel frame with bolts, scratches and dirt around the opening. Single object, three-quarter view from slightly above, whole object visible. Plain flat light grey background, even soft lighting, no dramatic shadows, no text. Clean flat readable materials, ink outlines, dark graphic noir game art.
```
