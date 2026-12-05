# Архитектура и правила команды

Проект: прототип «Высотка: бой и барабан», Godot 4.7.2, GDScript. План — `PLAN.md`, правила игры — [features/drum-brawl/design.md](features/drum-brawl/design.md) (дальше — «правила»). Прежняя игра (ствол, розыск, лифты, импланты) лежит под тегом `pre-vysotka`.

Этот документ описывает целевое устройство. Что из него уже есть в коде, сказано в `PLAN.md`.

## Проверка одной командой

```
powershell -ExecutionPolicy Bypass -File tools\check.ps1
```

Код выхода 0 — всё зелёное. Шаги: импорт → ссылки проекта → компиляция скриптов → тесты → прогон главной сцены 300 кадров → бот проходит забег. Логи шагов — `.logs\check-<pid>\`. Только свои тесты: `-Filter test_drum` (бот при этом не запускается).

Гейт краснеет на строках `ERROR:`, `SCRIPT ERROR`, `FAIL`, `BROKEN` в логе, на ненулевом коде выхода, на таймауте шага и если прогон кончился раньше времени. `push_warning()` гейт не валит; ошибку пиши через `push_error()`.

Godot: `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` (или `GODOT_BIN`). Проект Godot лежит в `game\`, это `res://`.

## Правила работы в общем дереве

Все сессии пишут в одну рабочую папку и одну ветку — сейчас `experimental` (`.claude/roles/_common.md` называет текущую).

1. **У каждой задачи есть список файлов-владений.** Пишешь только в них. Нужна правка чужого файла — напиши архитектору в отчёте, не правь.
2. **Общие файлы** правит архитектор или тот, кому он отдал их в задаче: `game/project.godot`, `game/main.*`, `game/autoload/*`, `game/core/*`, `game/tests/test_runner.gd`, `game/tests/test_case.gd`, `tools/*`, `docs/*` (кроме `docs/qa/*`), `PLAN.md`.
3. **Коммит только своих путей:** `git add -- <пути>` и `git commit -m "..." -- <пути>`. Никаких `git add -A`, `git stash`, `git reset`, `git checkout --`, смены ветки, `git push`. Если `index.lock` занят — подожди и повтори.
4. **Перед коммитом `tools\check.ps1` зелёный.** Красный из-за чужого незакоммиченного файла — не чини; проверь свои тесты через `-Filter`, закоммить свои пути и напиши об этом в отчёте.
5. **Готово = закоммичено + отчёт:** хэши, что сделано, что не сделано, какие ручки добавлены, что надо знать соседу.
6. Новый `class_name` — сразу `--headless --path game --import`, иначе у соседа упадёт гейт.

## Мир и единицы

- Геймплей на плоскости XZ, Y — вверх, пол на `y = 0`. Единица — метр. «Вперёд» на экране — `-Z`.
- Камера фиксированная наклонная, не вращается. Направления движения привязаны к осям мира.
- Все акторы — `CharacterBody3D`, движутся только по XZ.
- Случай в геймплее идёт только от сида забега (`RandomNumberGenerator`, который система получила при создании). Глобальные `randf()` / `randi()` запрещены.

## Слои физики (`Layers`)

| Бит | Имя | Кто на нём |
|---|---|---|
| 1 | `world` | пол, стены, препятствия |
| 2 | `player_body` | тело игрока |
| 3 | `enemy_body` | тела врагов |
| 4 | `player_hurtbox` | `Hurtbox` игрока |
| 5 | `enemy_hurtbox` | `Hurtbox` врагов |
| 6 | `pickup` | модуль на полу, двери |
| 7 | `rail` | кромка шахты: держит игрока всегда, врага — пока он идёт сам |

Атака никогда не ищет тела — только `Hurtbox` противоположной стороны.

## Урон: один путь

```
атака (маска = чужой hurtbox) -> Hurtbox.take_hit(HitInfo) -> Health.apply_hit(HitInfo)
     -> Health.damaged / Health.died
```

- `HitInfo` (`game/core/hit_info.gd`): `amount`, `kind`, `source`, `direction`, `knockback`, `tag` (id модуля или `&"shaft"`), `true_damage` (мимо защиты и «Кожуха»), `non_lethal` (оставляет 1 hp).
- Виды: `KIND_MELEE` — кулаки, `KIND_THROW` — бросок и попадание брошенным, `KIND_DRUM` — эффект модуля, `KIND_GLITCH` — сбой, `KIND_CONTACT` и `KIND_AREA` — атаки врагов.
- **Любой урон героя создаётся через `PlayerDamage.hit(...)`** (`game/combat/player_damage.gd`): он умножает на `player/damage_scale`. Психоз и ярость меняют урон только модификаторами `Tuning` (`player/damage_scale`, `fists/damage_scale`), а не своими умножениями.
- `Health` — единственное место, где меняется hp. `Health.pre_hit: Callable(hit) -> bool` — перехват владельца до урона: может изменить `hit.amount` или вернуть `false` (удар поглощён). Игрок через него применяет `player/damage_taken_scale` и «Кожух». При `hit.true_damage` перехват не зовётся.
- `Hurtbox.take_hit()` возвращает `true`, только если урон реально прошёл.
- Отбрасывание применяет жертва: слушает свой `Health.damaged` и зовёт у себя `apply_knockback(hit.direction * hit.knockback)`.
- Кто убил, читается из последнего `HitInfo` в `Events.enemy_died`: `kind` — источник для лога, `tag == &"shaft"` — смерть в шахте.

## Автозагрузки

- `Events` — шина сигналов между системами, которые не знают друг о друге. Новые сигналы добавляет архитектор.
- `Tuning` — настраиваемые числа: `Tuning.f(&"fists/damage", 10.0)`, читать в месте использования, не кэшировать. Имена и стартовые значения — из раздела Numbers правил; дефолт ключа живёт в одном месте (словарь констант скрипта-владельца), каждый скрипт в `_ready()` один раз читает все свои ключи. `Tuning.add_modifier(source, key, op, value)` — временные изменения (психоз, ярость). `set_value` для ключа, который ещё никто не читал, не регистрирует его и не делает значение дефолтом: значение ждёт первого `f()`. Настройки ведущего: `load_config(path)`, `save_config()`, `reset_config()`, `changed_values()`; файл `tuning.cfg` рядом с exe или в `.logs\` из исходников, в headless не читается. Сигнал `base_changed` — только правки базы, без модификаторов.

## Ввод

Только именованные действия, никаких кодов клавиш в игровом коде. Карту генерирует `tools/gen_input_map.gd`.

`move_left`, `move_right`, `move_up`, `move_down`, `aim_left`, `aim_right`, `aim_up`, `aim_down` (правый стик), `punch`, `grab`, `dash`, `drum_fire`, `drum_click`, `drum_spin`, `interact`, `pause`, `confirm` (Enter), `debug_toggle` (F1), `session_drum` (F2), `session_mode` (F3), `session_peek` (F4), `quit_game`, `toggle_fullscreen`. Привязки — §9 правил.

## Игрок

`res://player/player.tscn`, `class_name Player`, группа `player`. Дочерние `Health`, `Hurtbox`, `WeaponMount` (поворачивается по прицелу; под ним `Fists` и `Grab`).

- `get_aim_direction()`, `get_aim_point()`, `set_aim_override(direction)`, `teleport(to)`, `apply_knockback(impulse)`, `is_dashing()`, `control_enabled`.
- `stun(seconds)`, `is_stunned()` — без управления; шлёт `Events.player_stunned`.
- `speed_scale: float` — множитель скорости ходьбы (ставит `Grab`).
- `set_casing(charges)`, `get_casing()` — заряды «Кожуха»; шлёт `Events.casing_changed`.
- `launch(direction, distance, duration)` — управляемый пролёт с неуязвимостью («Таран»); упирается в `world` и `rail`.

- `get_move_input()` (ноль без управления), `has_control()`, `is_gamepad_mode()`.

`Fists` (`game/combat/fists.gd`) — серия из трёх ударов; третий помечает `HitInfo.tag = &"finisher"`. `Grab` (`game/combat/grab.gd`) — захват и бросок (с задания 10 выключен ручкой `grab/enabled` 0; сильный удар — `Strike`, §8в): `is_holding()`, `held_enemy()`, `drop(reason)`, `target_in_reach()` (кого возьмёт нажатие сейчас).

## Враг

`res://enemies/enemy.gd`, `class_name Enemy`, группа `enemies`. Сцены: `creep.tscn`, `brute.tscn`, `support.tscn`. Дочерние `Health`, `Hurtbox`.

- `setup(target, nav)` до `add_child`; `spawn_in(duration)` сразу после; `is_active()`.
- `role: StringName` — `&"creep"`, `&"brute"`, `&"support"`; `display_name`.
- `make_elite()` — до `add_child`: здоровье ×`elite/hp_scale`, золотой цвет, размер; `is_elite`.
- `apply_knockback(impulse)`, `stun(seconds)`, `is_stunned()`, `enrage(seconds)`.
- `can_be_grabbed()`, `grab(holder: Node3D)`, `release()`, `throw_along(direction: Vector3)`, `is_held()`, `is_thrown()`.
- Шахта: враг сам проверяет `Arena.shaft_at(point)`; брошенный падает при любом пересечении, отброшенный — на скорости от `shaft/min_speed`. Падение — смертельный `HitInfo` того же `kind`, что отправил его в полёт, с `tag = &"shaft"`.

Навигация: `Arena.nav` (`RoomNav`) — `find_path(from, to)`, `is_walkable_line(from, to)`. Шахта для неё — препятствие.

## Комната

- `RoomLayout` — данные комнаты: размер, препятствия, `player_spawn`, `enemy_spawns`, `shaft: Rect2` (пустой — шахты нет), `doors: PackedVector2Array` (места дверей в дальней стене; одна дверь занимает первое или среднее место).
- `RoomTemplates.make(id)` — пул комнат как данные. `Arena.build(layout)` строит геометрию, шахту (`rail`) и `Arena.nav`; `Arena.shaft_at(world_point) -> bool`.
- `Door` (`game/rooms/door.tscn`) — рамка с подписью у дальней стены и зона входа; `open(kind, label)`, `close()`, сигнал `entered(kind)`. Срабатывает толчком: игрок в зоне, `Player.get_move_input()` в пределах 30° от направления в стену, 0.15 с. Сама `Input` не читает.

## Барабан и психоз

Модели без узлов и без времени (`game/drum/`), тестируются напрямую:

- `ModuleDb` — таблица модулей: `get_def(id) -> ModuleDef` (`id`, `title`, `category`, `strong`, `handmade`, `text`), `ids()`, `starter_order()`, `category_title(category)`, `loot_for(role, installed_ids, rng) -> StringName` (шанс выпадения бросает директор забега).
- `Drum` — каморы (в коде 0..6, чёрная — 6), курок, сбой в чёрной каморе: `setup(start_modules)`, `fire(mode, rng, misfire_per_strong) -> Dictionary`, `dry_click() -> Dictionary`, `spin(rng) -> Dictionary`, `can_install(chamber, id)`, `install(chamber, id) -> StringName`, `load_glitch()`, `module_at(chamber)`, `module_ids()`, `strong_count()`, `chamber_info(chamber)`, `under_hammer()`, `hammer_visible(mode, peek)`, `forecast(mode, peek, misfire_per_strong) -> Dictionary` (цифра виджета: `exact`, `glitch`, `chance`, `chamber`). Результат выстрела: `{outcome, module, chamber}`, `outcome` — `&"module"`, `&"misfire"`, `&"glitch"`, `&"skip"`. Один модуль дважды поставить нельзя.
- `Psychosis` — ссылок на барабан не держит, принимает `Drum.module_ids()`: `setup(ids)`, `fit(ids)` (после каждой установки), `total(ids)`, `add(amount, ids)`, `add_glitch(ids)`, `relieve_rest()`, `bonus(ids)`, `damage_scale(ids)`, `damage_taken_scale(ids)`, `tier(ids)` (сначала `tier`, потом `add_glitch`), `recharge_time(ids)`.

Узлы:

- `DrumController` (`game/drum/drum_controller.gd`) — держит `Drum` и `Psychosis`, кулдаун, перезарядку чёрной каморы, ввод `drum_fire` / `drum_click` / `drum_spin`. `combat_active: bool` ставит `RunDirector` (есть живые враги). Вешает модификаторы психоза на `player/damage_scale` и `player/damage_taken_scale`. Шлёт `Events.drum_*`, `Events.psychosis_changed`. `input_enabled = false` — клавиши ничего не делают. `last_spin` — что было под курком при прокрутке; `DrumController.shot_caption(result)` — надпись выстрела по правилам §10.5.
- `ModuleEffects` (`game/drum/module_effects.gd`) — исполняет эффект модуля: `cast(id)`; `reset_history()` при входе в комнату.
- `Glitches` (`game/drum/glitches.gd`) — исполняет сбой по уровню психоза.

## Забег

- `LevelTable` (`game/run/level_table.gd`) — данные двух уровней, нумерация с 1: `room(level, index, fight, elites) -> Dictionary` (`kind`, `choice`, `template`, `mirrored`, `waves` — волны из `{role, elite}`), `elite_slots(level, count)`, `level_count()`, `room_count()`, `is_choice_room(index)`.
- `RunState` — сид, уровень, комната, лом, потрачена ли установка на уровне, счётчики.
- `RunDirector` — цикл: комната → волны (`WaveDirector`) → зачистка, лечение, двери → следующая комната; выбор двери; отдых; лут элиты, пауза на установку; смерть и победа. Состояния: `FIGHT`, `CLEARED`, `INSTALL`, `DEAD`, `VICTORY`. Сигналы: `room_started(info)`, `doors_opened(kinds)`, `install_offered(module_id)`, `run_ended(summary)`, `state_changed`. Вызовы интерфейса: `install(chamber)`, `scrap()`, `leave()`.
- `ModulePickup` (`game/pickups/module_pickup.tscn`) — модуль на полу; `interact` рядом → `picked`.
- `RunLog` (`game/run/run_log.gd`) — слушает `Events`, `RunDirector` и `DrumController`, пишет JSON по §12 правил: `setup(director, drum, player, waves, effects)`, `end_for_session()`, `flush()`, `snapshot()`, `file_path()`; метка игрока — `RunLog.set_player_label(text)`, хранится в `host.cfg` рядом с `tuning.cfg` и фиксируется в шапке на старте забега; `directory` пуст в headless, и тогда файл не пишется. Формат 2: `header`, `rooms[]` (со списками `shots[]` и `waves[]`), `events[]`, `result`; игровое время и настенное (`wall_time`). Причину волны лог берёт из `WaveDirector.last_start_reason`. Сводка логов — `tools/summarize_runs.py`.
- `main.gd` только собирает узлы; правил в нём нет. Перезапуск — перезагрузка сцены; `Main.pending_seed` задаёт сид.
- `res://playground.tscn` — тестовая комната без забега: боевой шаблон `open` с шахтой, барабан (всегда в бою), крип, громила и поддержка, которые возвращаются через 2 с; ручка `playground/enemies_hunt` (0 — стоят). Барабан, эффекты и сбои собирает `Stage.add_drum(parent, player)` — одна сборка для обеих сцен.

## Интерфейс

`GameHud` — здоровье, рывок, строка комнаты; `DrumWidget`, `PsychosisBar`, `ShotCaption`, `BlindOverlay`; `InstallScreen` (создаёт `RunOverlay`, работает на паузе, отвечает директору `install` / `scrap` / `leave`), `EndScreen`, `PauseOverlay`, `DebugHud` (F1: ручки, кнопки сессии, метка игрока, «Сохранить» / «Сбросить»). Сессии (F2–F4 и кнопки) применяет `RunOverlay.apply_session(preset)`: шлёт `session_switching` (лог закрывает забег итогом `session`), меняет ручки и начинает новый забег; `RunOverlay.session_text()` — строка «метка · режим · время сессии» для панели F1 и паузы. `Tuning.save_config(path, exclude)` в панели исключает ручки сессии, `reset_all(keep)` их сохраняет. Интерфейс только слушает `Events` и директоров и зовёт их методы.

## Инструменты

| Команда | Что делает |
|---|---|
| `tools\check.ps1` | гейт |
| `tools\play.ps1 [-Seed N] [-Level 2] [-Playground]` | запуск в окне |
| `tools\build.ps1` | сборка под Windows: `build\windows\vysotka.exe`, смоук собранной игры, `build\vysotka-windows.zip` |
| `tools\screenshot.gd` | кадр сцены в PNG (нужен GPU, без `--headless`) |
| `tools\gen_input_map.gd` | карта ввода в `project.godot` |
| `tools\team.ps1 [-New] [-WithLead] [-Roles ...] [-PermissionMode m] [-DryRun]` | команда из сессий Claude Code во вкладках Windows Terminal: `-New` — новые сессии с ролями из `.claude\roles\`, без ключа — продолжить те же сессии по имени |

## Тесты

- Файл `game/tests/test_<область>.gd`, `extends TestCase`, методы `test_*`, в конце каждого `return true`. Приёмочные — `game/tests/qa/`, пишет тестировщик по правилам, а не по коду: метры, секунды и счётчики берутся из документа правил.
- Проверки через `check`, `check_eq`, `check_near`. Узлы добавлять через `add_node()`. Ожидание — `await frames(n)`, `await physics_frames(n)`, `await seconds(t)`.
- Раннер находит файлы сам.
- Тестируем правила (урон, кулдауны, вероятности по сиду), а не «ощущения».

## Стиль GDScript

Статическая типизация везде, табы, `class_name` для переиспользуемых типов, сигналы вместо прямых ссылок вверх по дереву. Комментарии и имена в коде — по-английски, тексты для игрока — по-русски.
