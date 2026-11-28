# Архитектура и правила команды

Проект: roguelike-экшен `cyber`, Godot 4.7.2, GDScript. План — `PLAN.md`, дизайн — `docs/GDD.md`.

## Проверка одной командой

```
powershell -ExecutionPolicy Bypass -File tools\check.ps1
```

Код выхода 0 — всё зелёное. Шаги: импорт → ссылки проекта → компиляция скриптов → тесты → прогон главной сцены 300 кадров. Логи шагов лежат в `.logs\`. Фильтр тестов: `-Filter test_player`.

Godot: `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` (или переменная `GODOT_BIN`). Проект Godot лежит в `game\`, это `res://`.

## Правила работы в общем дереве

Все сессии пишут в одну рабочую папку и одну ветку `main`, поэтому:

1. **У каждой задачи есть список файлов-владений.** Пишешь только в них. Нужна правка чужого или общего файла — сообщение архитектору, не правка.
2. **Общие файлы правит только архитектор:** `game/project.godot`, `game/main.tscn`, `game/main.gd`, `game/autoload/*`, `game/core/*`, `game/tests/test_runner.gd`, `game/tests/test_case.gd`, `tools/*`, `docs/*`, `PLAN.md`.
3. **Коммит только своих путей:** `git add -- <свои пути>` и `git commit -m "..." -- <свои пути>`. Никаких `git add -A`, `git stash`, `git reset`, `git checkout --`, смены ветки. Если `index.lock` занят — подожди и повтори.
4. **Перед коммитом `tools\check.ps1` зелёный.** Если красный из-за чужого файла — не чини, сообщи архитектору.
5. **Готово = закоммичено + отчёт архитектору:** хэш коммита, что сделано, что не сделано, какие значения вынесены в `Tuning`.

## Мир и единицы

- Геймплей на плоскости XZ, Y — вверх, пол на `y = 0`. Единица — метр. «Вперёд» на экране — `-Z`.
- Камера фиксированная наклонная, не вращается. Направления движения привязаны к осям мира, а не к камере.
- Все акторы — `CharacterBody3D`, движутся только по XZ.

## Слои физики (`Layers`)

| Бит | Имя | Кто на нём |
|---|---|---|
| 1 | `world` | пол, стены, препятствия |
| 2 | `player_body` | тело игрока |
| 3 | `enemy_body` | тела врагов |
| 4 | `player_hurtbox` | `Hurtbox` игрока |
| 5 | `enemy_hurtbox` | `Hurtbox` врагов |
| 6 | `pickup` | резерв |

Атака никогда не ищет тела — только `Hurtbox` противоположной стороны.

## Урон: один путь

```
атака (Area3D / ShapeCast / луч, маска = чужой hurtbox)
  -> Hurtbox.take_hit(HitInfo) -> Health.apply_hit(HitInfo)
       -> Health.damaged / Health.died
```

- `HitInfo.make(amount, kind, source, direction, knockback)` — `game/core/hit_info.gd`.
- `Health` (`game/core/health.gd`) — единственное место, где меняется hp. `invulnerable = true` игнорирует урон (рывок).
- `Hurtbox.take_hit()` возвращает `true`, только если урон реально прошёл. На это опираются эффекты «при попадании» (восстановление патронов).
- Актор сам слушает свой `Health.died` и сам себя убирает. Глобальные события шлёт в `Events`.
- Отбрасывание применяет жертва: актор слушает свой `Health.damaged` и вызывает у себя `apply_knockback(hit.direction * hit.knockback)`. Атакующий `apply_knockback` не вызывает, иначе толчок удвоится.

## Автозагрузки

- `Events` — шина сигналов между системами, которые не знают друг о друге (`enemy_hit`, `enemy_died`, `player_hit`, `player_died`, `ammo_changed`, ...). Новые сигналы добавляет архитектор.
- `Tuning` — настраиваемые числа. Читать в месте использования при каждом использовании: `Tuning.f(&"player/speed", 7.0)`. Не кэшировать — отладочный HUD меняет значения на лету. Ключи: `<система>/<параметр>`, snake_case.

## Ввод

Только именованные действия: `move_left`, `move_right`, `move_up`, `move_down`, `dash`, `melee` (ЛКМ), `shoot` (ПКМ), `restart` (R), `pause` (Esc), `debug_toggle` (F1). Никаких кодов клавиш в игровом коде. Карту генерирует `tools/gen_input_map.gd`.

## Контракты акторов

Игрок (`res://player/player.tscn`, корень `CharacterBody3D`, группа `player`):

- `get_aim_direction() -> Vector3` — плоское нормализованное направление на курсор (никогда не ноль).
- `get_aim_point() -> Vector3` — точка курсора на плоскости пола.
- дочерние узлы `Health` (тип `Health`), `Hurtbox` (тип `Hurtbox`), `WeaponMount` (`Node3D`, поворачивается по прицелу; сюда архитектор ставит оружие).

Враг (корень `CharacterBody3D`, группа `enemies`): дочерние `Health`, `Hurtbox`; метод `apply_knockback(impulse: Vector3)`.

Оружие — сцена, которая вешается под `WeaponMount` и не знает про класс игрока: направление берёт у владельца через `get_aim_direction()`.

## Тесты

- Файл `game/tests/test_<область>.gd`, `extends TestCase`, методы `test_*`, в конце каждого `return true`.
- Проверки через `check`, `check_eq`, `check_near`. Узлы добавлять через `add_node()`. Ожидание — `await frames(n)`, `await physics_frames(n)`, `await seconds(t)`.
- Раннер находит файлы сам, общий список править не нужно.
- Тестируем правила (урон, патроны, кулдауны, сиды), а не «ощущения».

## Стиль GDScript

Статическая типизация везде, табы, `class_name` для переиспользуемых типов, `@export` для настроек сцены, сигналы вместо прямых ссылок вверх по дереву.
