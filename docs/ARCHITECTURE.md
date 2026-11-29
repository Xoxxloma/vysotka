# Архитектура и правила команды

Проект: roguelike-экшен `cyber`, Godot 4.7.2, GDScript. План — `PLAN.md`, дизайн — `docs/GDD.md`.

## Проверка одной командой

```
powershell -ExecutionPolicy Bypass -File tools\check.ps1
```

Код выхода 0 — всё зелёное. Шаги: импорт → ссылки проекта → компиляция скриптов → тесты → прогон главной сцены 300 кадров. Логи шагов лежат в `.logs\`. Фильтр тестов: `-Filter test_player`.

Гейт краснеет на строках `ERROR:`, `SCRIPT ERROR`, `FAIL`, `BROKEN` в логе, на ненулевом коде выхода, на таймауте шага (180 с) и если прогон закончился раньше времени (число выполненных тестов не равно запланированному, нет маркера конца смоук-прогона). `push_warning()` и `printerr()` гейт не валят — это сознательно: предупреждение не блокирует работу, ошибку пиши через `push_error()`.

Godot: `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` (или переменная `GODOT_BIN`). Проект Godot лежит в `game\`, это `res://`.

## Правила работы в общем дереве

Все сессии пишут в одну рабочую папку и одну ветку `main`, поэтому:

1. **У каждой задачи есть список файлов-владений.** Пишешь только в них. Нужна правка чужого или общего файла — сообщение архитектору, не правка.
2. **Общие файлы правит только архитектор:** `game/project.godot`, `game/export_presets.cfg`, `game/main.*`, `game/playground.*`, `game/stage.gd`, `game/autoload/*`, `game/core/*`, `game/rooms/*`, `game/levels/*`, `game/run/*`, `game/hunt/*`, `game/implants/*`, `game/tests/soak/*`, `game/tests/stubs/*`, `game/ui/debug_hud.gd`, `game/tests/test_runner.gd`, `game/tests/test_case.gd`, `tools/*`, `docs/*` (кроме `docs/qa/*`), `PLAN.md`.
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
- `Tuning` — настраиваемые числа. Читать в месте использования при каждом использовании: `Tuning.f(&"player/speed", 7.0)`. Не кэшировать — отладочный HUD меняет значения на лету. Ключи: `<система>/<параметр>`, snake_case. Ключ попадает в HUD при первом чтении, поэтому каждый скрипт в `_ready()` один раз читает все свои ключи — иначе до первого удара или выстрела их в HUD нет. Дефолт ключа задаётся в одном месте (константа или одна функция-геттер), а не повторяется в нескольких вызовах.

## Ввод

Только именованные действия: `move_left`, `move_right`, `move_up`, `move_down`, `dash`, `melee` (ЛКМ), `shoot` (ПКМ), `restart` (R), `new_run` (N), `choose_1`…`choose_3` (1, 2, 3), `pause` (Esc), `debug_toggle` (F1). Никаких кодов клавиш в игровом коде. Карту генерирует `tools/gen_input_map.gd`.

## Контракты акторов

Игрок (`res://player/player.tscn`, корень `CharacterBody3D`, группа `player`):

- `get_aim_direction() -> Vector3` — плоское нормализованное направление на курсор (никогда не ноль).
- `get_aim_point() -> Vector3` — точка курсора на плоскости пола.
- дочерние узлы `Health` (тип `Health`), `Hurtbox` (тип `Hurtbox`), `WeaponMount` (`Node3D`, поворачивается по прицелу; сюда архитектор ставит оружие).

Враг (`res://enemies/enemy.gd`, `class_name Enemy`, корень `CharacterBody3D`, группа `enemies`): дочерние `Health`, `Hurtbox`; метод `apply_knockback(impulse: Vector3)`. Контракт для спавнера волн:

- `setup(target: Node3D, nav: RoomNav)` — цель и навигация комнаты; вызывается до `add_child`. Без `nav` враг идёт по прямой.
- `spawn_in(duration: float)` — вызывается сразу после `add_child`: враг показывает метку на полу, не действует и неуязвим `duration` секунд, затем включается.
- `is_active() -> bool` — метка появления закончилась и враг жив.

Навигация: `Arena.nav` (`RoomNav`) — `find_path(from, to) -> PackedVector3Array` (точки маршрута без стартовой), `is_walkable_line(from, to) -> bool`. Детерминированная, без физики.

Атаки врагов ищут только `Hurtbox` на слое `player_hurtbox`.

Оружие — сцена, которая вешается под `WeaponMount` и не знает про класс игрока: направление берёт у владельца через `get_aim_direction()`.

## Забег и сцены

- `res://main.tscn` (`main.gd`) — игра: забег 50→41. `res://playground.tscn` — серая комната этапа 1 с манекенами для настройки боя. Общий свет и границы камеры — `Stage` (`stage.gd`). `main.gd` и `playground.gd` только собирают узлы; правил в них нет.
- `RunPlanner.plan(seed) -> Array[FloorPlan]` — чистая функция: комнаты, волны и под-сиды всех этажей. `FloorPlan.rng(STREAM_*)` — независимые потоки случайности этажа. Глобальные `randf()`/`randi()` в геймплее запрещены: любой случай идёт от сида.
- `RoomTemplates` — пул комнат как данные (`RoomLayout`); `Arena.build(layout)` строит геометрию и `Arena.nav`.
- `RunState` — сид, текущий этаж, взятые импланты, предложение `offer()`.
- `RunDirector` — цикл этаж → волны (`WaveDirector`) → выбор импланта → следующий этаж; смерть и победа. Сигналы: `floor_started`, `offer_ready`, `implant_taken`, `run_ended(summary)`, `state_changed`. Интерфейс только слушает и вызывает `choose_index()`.
- `FloorComposer` (`game/rooms/`) — большой этаж: четыре комнаты пула как залы 2×2 в одном `RoomLayout`, перегородки — обычные препятствия; `RoomLayout.halls` хранит прямоугольник и посты каждого зала. `RunDirector` ставит на зал гарнизон (`WaveDef.zone`, `posts`, `awake_at_start`), `WaveDirector` будит его целиком. Ручка `run/big_floors` (читается при старте забега) возвращает одну арену с волнами.
- `HuntDirector` (`game/hunt/`) — розыск: динамик зовёт подкрепление (`WaveDirector.reinforce(wave)`), пуля в динамик срывает вызов. На большом этаже вызов начинается только по `Events.hunt_call_requested(caller, speaker)` от стукача (`res://enemies/snitch.tscn`) и держится, пока тот жив и стоит не дальше `CALLER_REACH` от динамика; на арене первого дизайна вызов запускает шкала от времени. Хёртбокс динамика тоньше радиуса тела игрока (`Loudspeaker.HURT_DEPTH` < 0.4), иначе игрок, прижатый к стене, стреляет изнутри него. Привязывается к забегу через `bind(run_director)`; наружу шлёт только `Events.hunt_*`. Динамик — любая сцена `Node3D` с `start_call(duration_sec)`, `cancel_call()` и сигналами `call_interrupted`, `call_finished` (`res://enemies/loudspeaker.tscn`); его ставит на стену `HuntDirector` по точкам `RoomLayout.speakers`: корень на грани стены у пола, локальная `-Z` смотрит в комнату. Правила — `docs/features/hunt/design.md`.
- Уровни (`game/levels/`) — собранные этажи, основной режим (`run/levels` = 1; 0 — прежний забег 50→41 по сиду). `LevelDb` — карты из символов, клетка 2×2 м, и таблица мест; `LevelBuilder.build(def)` превращает карту в обычный `RoomLayout` (стены — препятствия, `halls` — места, `exits`, `speaker_normals`, `hot_spawn`), `LevelBuilder.check(def)` называет ошибки карты. `RoomLayout.build_index()` раскладывает препятствия по корзинам: у уровня их сотни. Правила — [заметка](features/levels/design.md).
- `ExitDirector` (`game/run/`) — выходы уровня: лифт (вызов, ожидание, время открытых дверей, двери закрываются за героем, порог держит враг) и пролом. Положение героя и врагов считает по геометрии, сцены `exits/lift.tscn` и `exits/weak_slab.tscn` только показывают состояние. `bring_lift(ids)` — дом присылает людей лифтом; его зовёт `HuntDirector`, когда вызов стукача прошёл.
- На уровне `RunDirector` кончает этаж по `ExitDirector.exit_taken`, а не по зачистке (`WaveDirector.keep_open`), роняет контейнер с убитого носителя и на время выбора импланта посреди этажа ставит дерево на паузу. Выход через пролом запоминается: следующий этаж начинается в `hot_spawn` с бодрой комнатой и преследователями.
- Перезапуск — перезагрузка сцены: `Main.pending_seed` задаёт сид следующей загрузки (0 = случайный).

## Импланты

Имплант — строка в таблице `ImplantDb.ROWS`: id, название, текст и список модификаторов `[ключ Tuning, операция, значение]`. `RunState.take()` вешает их через `Tuning.add_modifier("implant:<id>", ...)`, новый забег снимает все источники `implant:*`. Поведение живёт в системе, которая читает ключ (`gun/pierce`, `dash/damage`, ...); ключ поведения по умолчанию «выключен». Новый имплант на существующих ключах — только новая строка таблицы.

`Tuning.f()` возвращает значение с модификаторами, `Tuning.base()` — базу без них (её показывает и правит отладочный HUD).

## Инструменты

| Команда | Что делает |
|---|---|
| `tools\check.ps1` | гейт: импорт, ссылки, компиляция, тесты, смоук |
| `tools\play.ps1 [-Seed N] [-Floor N] [-Planned] [-Playground]` | запуск в окне: три собранных этажа; `-Planned` — прежний забег 50→41 |
| `tools\build.ps1` | сборка под Windows в `build\windows\cyber.exe` + смоук собранной игры + zip |
| `tools\screenshot.gd` | кадр сцены в PNG (нужен GPU, без `--headless`) |
| `tools\gen_input_map.gd` | карта ввода в `project.godot` |

## Тесты

- Файл `game/tests/test_<область>.gd`, `extends TestCase`, методы `test_*`, в конце каждого `return true`.
- Проверки через `check`, `check_eq`, `check_near`. Узлы добавлять через `add_node()`. Ожидание — `await frames(n)`, `await physics_frames(n)`, `await seconds(t)`.
- Раннер находит файлы сам, общий список править не нужно.
- Тестируем правила (урон, патроны, кулдауны, сиды), а не «ощущения».

## Стиль GDScript

Статическая типизация везде, табы, `class_name` для переиспользуемых типов, `@export` для настроек сцены, сигналы вместо прямых ссылок вверх по дереву.
