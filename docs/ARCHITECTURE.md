# Архитектура и правила команды

Проект: «Высотка», Godot 4.7.2, GDScript. Игра в целом — [GDD](GDD.md), план и где мы — `PLAN.md`, правила игры с числами — [features/drum-brawl/design.md](features/drum-brawl/design.md) (дальше — «правила»). Прежняя игра (ствол, розыск, лифты, импланты) лежит под тегом `pre-vysotka`.

Документ описывает код **как он есть** (сверка с кодом — 7 декабря 2026, план автора 26, шаг 4). Где код отходит от правила этого документа, это сказано прямо («отступление»).

## Проверка

```
powershell -ExecutionPolicy Bypass -File tools\check.ps1 [-Filter a,b,c] [-SmokeFrames 300]
```

Код выхода 0 — всё зелёное. Шаги:

| Шаг | Что |
| --- | --- |
| 1-import | импорт проекта |
| 2-references | ссылки проекта (`.claude\skills\godot-nodes-scenes\scripts\check_godot_project.py --strict`) |
| 3-compile | компиляция всех скриптов |
| 4-tests | тесты (таймаут 1500 с; число найденных и отчитавшихся тестов сверяется) |
| 5-smoke | `tools\smoke.gd` грузит `main.tscn` на N кадров, ждёт `SMOKE DONE` |
| 6 | бот (`tools\soak.gd`, ждёт `SOAK DONE`) |

- `-Filter` — подстроки имён тестов через запятую; шаги бота при нём не идут.
- Гейт краснеет на строках `ERROR:`, `SCRIPT ERROR`, `FAIL`, `BROKEN` в логе, на ненулевом коде выхода, на таймауте шага и если прогон кончился раньше времени. `push_warning()` гейт не валит; ошибку пиши через `push_error()`.
- Каждый прогон ставит свою `APPDATA` в `.logs\check-<pid>\appdata` (user:// не общий с игрой автора) и чистит папки `check-*` старше часа. Логи шагов — там же.
- **Полная проверка** накапливает память одного процесса тестов; её тесты гоняются **частями** (`.claude/roles/_common.md`).
- Godot: `.tools\godot\Godot_v4.7.2-stable_win64_console.exe` (или `GODOT_BIN`). Проект Godot — `game\`, это `res://`.

## Правила работы в общем дереве

Ведущий и его агенты пишут в одну рабочую папку и одну ветку — сейчас `experimental`. Роли агентов — `.claude/agents/`, общие правила — `.claude/roles/_common.md` (прогоны Godot, отчёты, порядок проверок).

1. **Свои файлы.** У задачи — список файлов-владений. Нужна правка чужого файла — пиши ведущему.
2. **Общие файлы** правит ведущий или тот, кому он их отдал: `game/project.godot`, `game/main.*`, `game/autoload/*`, `game/core/*`, `game/tests/test_runner.gd`, `game/tests/test_case.gd`, `tools/*`, `docs/*` (кроме `docs/qa/*`), `PLAN.md`.
3. **Коммит только своих путей,** по протоколу `.claude/rules/process.md`: временный индекс от свежего HEAD, `tools\precommit.ps1 -Commit <коммит>`, `update-ref`. Перед правкой и перед коммитом — `git diff HEAD` каждого пути: соседи правят те же файлы. Никаких `git add -A`, `git stash`, `git reset`, `git checkout --`, смены ветки, `git push`.
4. **Перед коммитом `check.ps1 -Filter …` зелёный** по своим тестам; полная проверка — одна на пачку, её гонит QA.
5. **Готово = закоммичено + отчёт:** хэш (после того, как коммит вернулся), что сделано и что нет, новые ручки, что надо знать соседу.
6. **Новый `class_name` или новый тест** — сначала в приватной копии (`.logs\<роль>\`), в общее дерево — одним коммитом: незакоммиченный новый класс ломает компиляцию соседям.
7. **Прогоны Godot:** на машине меньше 14 запусков Godot и свободно не меньше 4 ГБ перед стартом (`docs/engineering.md` §12; подробно — `.claude/roles/_common.md`); своя `APPDATA` под `.logs`; замеры времени — на пустой машине; пока играет автор — ни одного. Правила кода — `docs/engineering.md`.

## Слои кода

Восемь слоёв снизу вверх: core → shared → world → actors → systems → run → present → app. Таблица и правило «зависимости только вниз» — `docs/engineering.md` §1; слой файла задаёт `tools/layers.txt`; рёбра вверх считает `tools/code_rules.py` (правило `layer-up`, потолки — `tools/code_rules_ceilings.txt`). Целевое устройство модулей, их точки расширения и паттерны — план задания 112 (`docs/tasks/112_target_plan.md` §2, §5) и каталог `docs/engineering.md` §14; этот документ переписывается по ходу шагов задания 112.

## Мир и единицы

- Геймплей на плоскости XZ, Y — вверх, пол на `y = 0`. Единица — метр. «Вперёд» на экране — `-Z`.
- Камера фиксированная наклонная (`CameraRig`, `game/camera/`), не вращается. Направления движения привязаны к осям мира.
- Все акторы — `CharacterBody3D`, движутся только по XZ.
- Случай в геймплее — только от сида забега (`RandomNumberGenerator`, который система получила при создании). Глобальные `randf()` / `randi()` в геймплее запрещены. Отступления вне геймплея: `story/boss_intro.gd`, `range.gd`, `art/dash_vanish.gd`.

## Сцены входа

- **Главная сцена — `res://boot.tscn`** (`Boot`): предупреждение о вспышках, `MainMenu`, `SettingsScreen`, затем `main.tscn`. Один раз за запуск зовёт `RunDirector.recover_crashed_run()` (§8ы). Без окна сразу переходит в `main.tscn`.
- **`main.gd`** (без `class_name`) только собирает узлы, правил в нём нет: DebugHud, RunOverlay, PauseOverlay, Arena, Player, CameraRig, FeelDirector, WaveDirector, RunDirector, `Stage.add_drum`, AudioDirector, RunLog. `static var pending_seed` задаёт сид — тесты ставят его через `load("res://main.gd").set(&"pending_seed", …)`. Перезапуск — перезагрузка сцены. F6 (`range_toggle`) — в тир.
- **`Stage`** (`game/stage.gd`): `add_drum` (барабан со всем, что вокруг: эффекты, сбои, аугментации, трофеи, петля, психоз — `DrumRig`), `add_lighting`. Одна сборка для `main`, `playground` и `range`. Куда может ехать камера (`bounds`) и умолчания её объектива — `core/camera_view.gd`: их читают и сцены, и крепления комнаты (`RoomMounts`).
- **`playground.tscn`** — тестовая комната без забега: шаблон `open` с шахтой, барабан всегда в бою, крип, громила и поддержка возвращаются через 2 с; ручка `playground/enemies_hunt` (0 — стоят).
- **`range.tscn`** (`ShootingRange`) — тир: манекены, вызов врагов клавишами 1–5, 0, H, J.
- Экспорт (`export_presets.cfg`) исключает `tests/*` и `art_test/*`, пишет в `build/windows/vysotka.exe`.

## Слои физики (`Layers`, `game/core/layers.gd`)

| Бит | Имя | Кто на нём |
|---|---|---|
| 1 | `world` | пол, стены, препятствия |
| 2 | `player_body` | тело героя |
| 3 | `enemy_body` | тела врагов |
| 4 | `player_hurtbox` | `Hurtbox` героя |
| 5 | `enemy_hurtbox` | `Hurtbox` врагов |
| 6 | `pickup` | зона двери (предметы на полу ловят героя по расстоянию, не слоем) |
| 7 | `rail` | кромка шахты и рампы: держит героя всегда, врага — пока он идёт сам |
| 8 | `EDGE` | стена только для героя: щели парапета крыши, `RoomLayout.hero_walls`; в маске героя; в `[layer_names]` project.godot не названа |

Атака никогда не ищет тела — только `Hurtbox` противоположной стороны.

## Урон: один путь

```
атака (маска = чужой hurtbox) -> Hurtbox.take_hit(HitInfo) -> Health.apply_hit(HitInfo)
     -> Health.damaged / Health.died   (+ Hurtbox.hit_received)
```

- `HitInfo` (`game/core/hit_info.gd`): `amount`, `kind`, `source`, `direction`, `knockback`, `tag` (id каморы, `&"shaft"`, теги атак врагов), `true_damage`, `non_lethal`, `armor_taken`, `muffled` (часть урона снял перехват извне: удар звучит глухо, без вспышки; ставит сам перехват).
- Виды: `KIND_MELEE` — кулаки, `KIND_THROW` — брошенное тело (карточка «Чапаев»; бросок героя удалён, задание 111), `KIND_DRUM` — выстрел каморы, `KIND_GLITCH` — сбой, `KIND_CONTACT` и `KIND_AREA` — атаки врагов.
- **Любой урон героя по врагам — через `PlayerDamage.hit(...)`** (`game/combat/player_damage.gd`): умножает на `player/damage_scale` и отброс на `player/knockback_scale`. Психоз и прочее меняют урон только модификаторами `Tuning`.
- `Health` — единственное место, где меняется здоровье, и **броня** (`armor`, `max_armor`, `refill_armor`, сигнал `armor_changed`; удар, целиком принятый бронёй, всё равно «прошёл»). `Health.dodged` / `note_dodged` — уклонения.
- `Health.pre_hit: Callable(hit) -> bool` — перехват владельца до урона: меняет `hit.amount` или возвращает `false`. Пользуются: герой (`player/damage_taken_scale`, «Кожух»), Boss, HouseCore, RoofAntenna, враги со стражами (`BruteArmor`, `EliteShield` через `_guard_hit`). При `true_damage` перехват не зовётся.
- **Одно тело — одна смерть.** Слушатель `damaged` или `Events.enemy_hit` может ударить то же тело внутри чужого удара («Запал», `Fused`). `died` уходит один раз, и смерть того удара, который снял последнее здоровье; удар, вложенный после этого, не проходит (`apply_hit` вернёт `false`). Своей защиты от двойной смерти слушателю не нужно.
- Перехватчики чужих систем — списки у `Health`: `add/remove_hit_interceptor`, `add/remove_death_interceptor` (метка «БРАК», «Ночная смена», пасхалка); каждый снимает только своё, порядок не важен, слот `pre_hit`/`before_death` остаётся за владельцем тела (24.12, f050d87d).
- Бригада сводит удары по рабочим в одно здоровье корня, один раз за действие.
- Прямые `Health.apply_hit` вне атак: `RunDirector` (зачистка крыши, цена сделки жильца).
- Отброс применяет жертва: слушает свой `Health.damaged` и зовёт `apply_knockback(hit.direction * hit.knockback)`.
- Кто убил — последний `HitInfo` в `Events.enemy_died`: `kind` — источник для лога, `tag == &"shaft"` — смерть в шахте; падения в люки, провалы и щели крыши — через `Arena.drop_at`.

## Автозагрузки

- **`Events`** — шина сигналов между системами, которые не знают друг о друге: бой (`enemy_hit`, `enemy_died`, `player_hit`, `player_died`, `wall_slammed`, `throw_hit`, `enemy_fell`, `env_took`, `guard_broken`, `strike_*`), комнаты и волны (`wave_started`, `room_cleared`, `tier_room_started`, `path_chosen`, `door_taken`, `elite_spawned`), боссы (`boss_fell`, `roof_core_fell`), барабан (`drum_fired(ShotResult)`, `drum_spun`, `drum_changed`, `psychosis_changed`, `psychosis_drained`, `module_*`), мета (`meta_changed`, `meta_bought`, `meta_reset`, `teacher_task_done`), сочность (`hit_stop_requested`, `camera_shake_requested`, `caption_requested`, `armor_changed`). Новые сигналы добавляет ведущий.
- **`Tuning`** — настраиваемые числа: `Tuning.f(&"fists/damage", 10.0)`, читать в месте использования, не кэшировать.
  - Дефолт ключа живёт в одном месте — словарь `const TUNING` / `TUNING_OWN` скрипта-владельца; каждый скрипт в `_ready()` один раз читает свои ключи. F1 (`DebugHud`) показывает и меняет все.
  - `add_modifier(source, key, op, value)`, `remove_modifiers(source)`, `remove_modifiers_with_prefix` — временные изменения. `set_value` для ключа, который ещё никто не читал, не регистрирует его: значение ждёт первого `f()`; `default_of()` до первого чтения — 0.
  - `load_config`, `save_config(path, exclude)`, `reset_config`, `reset_all(keep)`, `changed_values()`; сигналы `registered`, `value_changed`, `base_changed`. Файл `tuning.cfg` — рядом с exe или в `.logs\` из исходников (`storage_dir()`), без окна не читается.
- **`Settings`** — `user://settings.cfg`: громкость, окно, тряска, мерцание, сбои, полоски здоровья, язык, переназначение клавиш (`rebind`, `REBINDABLE`), вибрация, подсказки по устройству (`hint`). Устройство в руках знает только он: `last_device`, `is_gamepad`, сигнал `device_changed` (читает `window_input` окна раньше всех экранов); экран перерисовывает подсказки по сигналу и своего признака не держит. Числа игры меняет только модификаторами `Tuning` с источником `&"settings"`.

## Ввод

Именованные действия; карту генерирует `tools/gen_input_map.gd`.

`move_left`, `move_right`, `move_up`, `move_down`, `aim_left`, `aim_right`, `aim_up`, `aim_down`, `punch`, `grab`, `dash`, `drum_fire`, `drum_click`, `drum_spin`, `ampoule` (C / геймпад B), `interact`, `pause`, `confirm`, `debug_toggle` (F1), `range_toggle` (F6), `ui_tab_left`, `ui_tab_right`, `ui_scrap`, `quit_game`, `toggle_fullscreen`. Привязки — §9 правил.

Отступления: `range_toggle`, `ampoule`, `ui_tab_*`, `ui_scrap` в списке `gen_input_map.gd` нет (заведены в project.godot руками); экраны выбора (`install_screen.gd`, `card_choice_screen.gd` и др.) и `range.gd` читают коды клавиш `KEY_*` напрямую. `interact` читается опросом (`Input.is_action_just_pressed`), а не событием.

## Герой

`res://player/player.tscn`, `class_name Player`, группа `player`. Дочерние: `Health`, `Hurtbox`, `WeaponMount` (по прицелу; под ним `Fists`, `Strike`), `AimPivot`, `Look` (`HeroLook`).

- Движение и управление: `get_move_input()`, `has_control()`, `control_enabled`, `speed_scale`, `teleport(to)`, `safe_point`, `body_blocked_at`, `dash_toward`, `get_dash_charges` / `give_dash_charges`, `lunge`, `launch(direction, distance, duration, flight)` — `Hero.Flight.AS_DASH`: полёт, который считается рывком (`is_dashing()` истинно, `flying_as_dash` отличает его от своего рывка, `Events.player_dashed` / `player_dash_ended` — пара на каждый). Стены сильнее тел: `core/walls_first.gd` — одно правило для героя и врага, спрашивается после своего хода. Страховка — `Hero.room_watch` (`core/room_watch.gd`): сигнал `put_back`, строка журнала `hero_out_of_walls`.
- Прицел: `get_aim_direction()`, `get_aim_point()`, `set_aim_override(direction)`.
- Состояния: `stun(seconds)` / `is_stunned()`, `apply_knockback(impulse)`, `seize` / `is_seized` / `carry_to` / `release_seized` (захват громилой), `open_for`, `sit` / `stand` (убежище), `set_screen`.
- Защита: `set_casing` / `get_casing` («Кожух»), `armor` / `max_armor` / `refill_armor`.
- `Fists` (`game/combat/fists.gd`) — серия из трёх ударов, третий с `tag = &"finisher"`. `Strike` — сильный удар на ПКМ, стреляет каморой при полном заряде (§8в, §8яд). Захвата и броска героя нет (`Grab` удалён, задание 111); действие ПКМ называется `grab`, его держит `Strike`. `WeaponBase` — база двух. Скорость атаки у них одна (§8ящ.7): источник (карта, покупка, аугментация, психоз) зовёт `AttackSpeed.lay(add, tempo)`, тот делит каждую ручку оружия со свойством `Knob.ATTACK_SPEED`.
- `DashCheck` (`player/dash_check.gd`) — автопроверка рывка из F1.

## Враги и боссы (`game/enemies/`)

Общее устройство сцены врага: тело на слое `enemy_body` (радиус капсулы = `body_radius`), `Health`, `Hurtbox` на `enemy_hurtbox` со ссылкой на своё `Health`, `Visual`. Новые враги наследуют `enemies/enemy_base.tscn`; устройство всех сцен сторожит `test_qa_enemy_scenes`. Роль врага — запись в `Roles` (`run/roles.gd`).

`Enemy` (`enemy.gd`) — база, группа `enemies`.

- Контракт спавнера — у `Actor` (`core/actor.gd`, от него наследуются `Enemy` и `Hero`): `setup(target, nav)` и `make_elite()` до `add_child`; `spawn_in(duration)` или `enter_from(entry, seconds)` сразу после (по умолчанию `enter_from` = `spawn_in`); `is_active()`; `in_swing()` — враг в замахе (§8ям.6). Там же тело для опасностей: `body_radius`, `health`, `hurtbox`, отброс и оглушение. Страж дома — поле `house_guard` на `Actor` и `Actor.guarded_against(node, module)`: герой и враги не называют `HouseGuard`. `Brigade` (корень `Node3D`, цепь тел) спавнер держит отдельной веткой.
- `role` (или `const ROLE`), `display_name`. Роль объявлена один раз — в реестре `Roles` (`run/roles.gd`, слой shared): `Roles.TABLE` роль → сцена и скрипт строкой, ярус, вид (обычная, может быть элитой, босс комнаты — Начальник); `Roles.of(id) -> RoleDef`, `of_tier(tier, bosses)`, `elites(tier)`, `may_be_elite(role, tier)`, `scene_of`. Сцены грузит `RunDirector.setup` (прогрев), `preload` нет: сцена врага ведёт назад к забегу.
- `make_elite()` до `add_child`: размер ×1.2, здоровье ×2, урон ×1.3, ярче красный, объявление «ЭЛИТА» (золота нет с D-043). `give_shield`, `add_guard` / `guard_of` — стражи (`BruteArmor`, `EliteShield`, `Guards`).
- `apply_knockback(impulse, by)` (`by` — чья стена, в которую враг влетит; без него — того, кто толкал последним), `stun` / `is_stunned`, `enrage`, `slow`, `pace`, `pull`, `walk_to`, `has_clear_line`, `make_telegraph`. Захвата врага героем и огня по своим нет (задание 111).
- `walking` — его шаг сейчас ходьба по маршруту (`walk_to`); свой ход удара (выпад, пробег, таран) ставит `move_velocity` сам, и `walking` тогда нет. Облик от `Tier3Look` по нему решает, чьи ноги: идёт — бежит, остаток удара и сорванный замах отпущены.
- Шахта и провалы: враг сам проверяет `Arena.shaft_at` / `Arena.drop_at`; отброшенный падает на скорости от `shaft/min_speed`.
- Навигация: `Arena.nav` (`RoomNav`) — `find_path`, `is_walkable_line`, `with_radius`, `nearest_open`.

| Ярус | Роли и сцены |
| --- | --- |
| 1 | `Creep`, `Brute`, `Support` (хилер), `Shooter`, `Jumper`, `Kamikaze`; фантомы психоза (`phantom_creep`, `phantom_shooter`, узел `Phantom`) |
| 2 | `Shock` (стахановец, от `Creep`), `Loader` (погрузчик, от `Brute`), `Welder` (сварщик, от `Shooter`), `Inspector` (контролёр ОТК, от `Support`), `Fixer` (наладчик), `Fused` (приросший) |
| боссы | `Boss` — Трёхликая (кухарка, уборщица, вахтёрша; 3 фазы; арена `boss_lobby`); `Brigade` (корень `Node3D`, группа `brigades`) + пять `BrigadeWorker` + `BrigadeChain`, общая шкала `t2boss/hp`, строи LINE / RING / STAR, арена `brigade_hall`; `HouseCore` + три `RoofAntenna` + `RoofBeam` — ядро на крыше, неуязвимо, пока стоит антенна; `Conductor` (`enemies/conductor*.gd`, арена `t4_boss_stage`) — ярус 4, «Оркестр»: удары идут по долям вальса (`conductor_clock.gd`), фразы и ходы стадий — таблица `conductor_phrases.gd`, что играть сейчас — `conductor_parts.gd`, атаки — `conductor_attacks.gd`, залп каждой группы (строка по группе и функция раскладки) — `conductor_volleys.gd`, ответы герою, который стоит на месте, — `conductor_answers.gd`, удары на полу — `conductor_blows.gd`; атака ложится, только если у героя есть из неё выход (`conductor_dodge.gd`); здоровье одно на всех (`conductor_health.gd`); три `OrchestraSection` (группа музыкантов: одно тело, своя доля здоровья, `broken`, `silence` / `revive` / `collapse`); облик `Visual/Look` (`art/conductor_look.gd`) зовёт только командами: поза, горящие пары, взмах |
| прочее | `Dummy` (тир); атаки и снаряды — `FallingChunk`, `BossKnife`, `BossKeysThrow`, `Rivet`, `FireBottle`, `BottleBurst`; на полу — `FirePuddle`, `WaterPuddle`, `FixerZone`, `DustCloud`, `Telegraph`; где ляжет удар по площади (круг, кольцо, сектор, полоса, край круга за линией: кто задет и что нарисовано красным) — `BlowArea`; правила — `AttackTokens`, `HouseGuard` |

- **Полоска босса.** Удар героя по нескольким телам одной полоски считает `enemies/shared_bar.gd` (Бригада, Дирижёр): одно действие — один укус, доля остальных тел — ручка босса. Удар, у которого своя метка, но который идёт частью другого («Молот»), называет его в `HitInfo.part_of`. Удар не перескакивает фазу: `enemies/phase_marks.gd` (Трёхликая, Бригада), следующий удар идёт дальше. У Кадровика и Дирижёра граница своя, в `_pre_hit`: она держит, пока не сменится раздел или стадия.

## Забег (`game/run/`)

- **`RunDirector`** (`run_director.gd`) — весь цикл забега.
  - `begin(seed)`, `is_tier`, `tier_number`, `last_tier`, `on_roof`, `on_stairs`, `room_type`, `is_last_boss`, `summary()`, `quit_run`, `recover_crashed_run`.
  - Состояния: `IDLE`, `FIGHT`, `CLEARED`, `INSTALL`, `DEAD`, `VICTORY`, `CHOOSE`, `BASEMENT`, `HALL`, `LESSON`. Что состояние разрешает — действует ли герой, спокоен ли он, идёт ли барабан — строка `StateDef` (`run/state_def.gd`, через `preload`) в `RunLive.states_table`; состояние без строки не разрешает ничего. Около 40 сигналов (`room_started`, `doors_opened`, `run_ended`, `state_changed`, `core_fell`, …).
  - Службы (задание 112, шаг 3): `run/director/<x>.gd` без `class_name` видит только свой порт `<x>_port.gd` (поле `live: RunLive`, вещи сцены и ответы директора — Callable, заданные директором в `_init`); соседей не называет: запрос — Callable порта, итог — свой сигнал службы, директор подписан и решает порядок. `run_ended`/`run_quit` шлёт только директор (образец — служба «концовки», bc36e698). Все 14 служб на портах (S1–S3). Сборщик `run/director/services.gd` делает и держит службы (`RunDirector.services.<служба>`, скрипты — `RunDirector.Services.<X>Part`) и связывает их ответы друг другу; общие ответы (`set_state`, `tuned`, `room_type`, `rewards_on`, `tier_number`, `last_tier`, `has_drum`, `in_basement`) порты читают у `live: RunLive`, вещи сцены — у `ScenePort`. `RunContext` — только сцена забега (арена, герой, волны, барабан, сцены врагов, план, память дома). По П2: сцену держит `RunContext`, службы — сборщик, состояние — директор. Директор — диспетчер: свои ответы сверх `RunLive`, передача слов служб своими сигналами, порядок шагов (конец комнаты, конец забега) (W1, 019436b6).
  - Выбор игрока — заявка `Offer` (`core/offer.gd`, П11): служба шлёт свой `offer_due`, директор передаёт его одной строкой, сигнал объявлен на `RunLive`. `RunOverlay.bind(live: RunLive)` открывает экран её вида по реестру `ui/screens.gd` (`kinds()`, `path_of(kind)`; новый вид — `give(kind, path)` / `take`, проба `tests/extension/test_extension_screen.gd`); `bind_director(director)` добавляет слова самого директора (разговор, плашки, разведку дверей, конец забега). Экран — `OfferScreen` (`show_offer`, `back()` — его Esc, им закрывают окно бот и хаос; `ModalHold`; `covers`, `mutes_world`, `over_hint`), ответ — методы заявки. `Offer.opens` — выбор правила, открытый заново (улучшение, аугментация, установка модуля): по нему журнал (`RunLog`) пишет выбор, `options()` — что предложено. Ответы мимо экрана (тесты, хаос): `services.purchases.install` / `scrap` / `skip_shop`, `services.rewards.*`.
- **Ярусы (22.12).** Четыре яруса и крыша: «Дно» (Трёхликая), «Цеха» (Бригада), «Учреждение» (Кадровик), «Дворец» (Дирижёр); крыша — `Tiers.roof_level()` = 5. Чьи враги в комнате, решает `TierForce` — точка входа без веток по уровню: композитор пути даёт `TierDef.force_of(path)`. Ярус 2 — `Workforce`. Ярусы 3 и 4 — данные (`OfficeForce`, `PalaceForce`) для одного алгоритма раздачи `TierComposer` (`run/tier_composer.gd`, создаётся на комнату), у яруса только хуки. Внутри композитора слот волны — `WaveSlot`, словари только на входе и выходе. Тяжёлый враг, масса, дублёр босса — поля `TierDef`. Различия ярусов — данные: `Tiers.def(level) → TierDef` (`run/tier_def.gd`; среди полей `music`, `workshop_rooms`, `drum_level`, `card_cap` — ручка предела уровня карт яруса, `boss`), роли — реестр `Roles` (`RoleDef`: сцена, скрипт, ярус, элита). Босс — данные (задание 112, 3b): строки `TierDef.BOSSES` → `BossDef` (`core/boss_def.gd`: роль и сцена тела, комната, арена, вступление, трек, табло, знак над дверью, трофеи), строка яруса называет своего по id, `TierDef.give_boss(level, def)` подменяет его на время (проба расширения). Правила комнаты босса — скрипт от `BossRoom` (`run/bosses/<босс>_room.gd`; хуки `arena`, `on_entered`, `waves`, `wave_rules`, `begin`, `on_begun`, `on_spawned`, `after_fall`, `trophy_waits_for`, `trophy_spot`, `on_run_closed`), до забега он дотягивается портом `BossRoom.BossPort`; директор (`run/director/bosses.gd` `open_room`) зовёт хуки и босса не называет. Бой ядра крыши пока в той же части директора (порт: `roof_waves`, `roof_fight`, `roof_intro`). Сравнения `level == N` вне `run/tiers*.gd` запрещены (engineering.md §2.3). Ниже — прежнее описание, обновится в конце этапа 3.
- **Ярусы.** `TierPlan.build(seed, tier)` — план яруса: типы комнат `SKIRMISH`, `FIGHT`, `HORDE`, `ELITE`, `REST`, `REST_BOSS`, `BOSS`, `EVENT`; пути `STAIRS` / `VENT` / `FLATS` (на ярусе 2 в записи — workshop / cable / store); `type_of`, `forks`, `pick_room`, `wave_rules`, `waves_of`. `Tiers` — `count`, `roof_on`, `roof_level`, `start_tier`, `apply_numbers` (множители `t2/*`); ручки `run/tiers` 2, `run/roof` 1, `run/start_tier` 1. `Workforce` — роли яруса 2 и их обязательная встреча (§8яв.2в). Типы комнат и пути — константы `Tiers` (`Tiers.FIGHT`, `Tiers.VENT`…). Ярус как данные — `Tiers.def(level) -> TierDef` (`run/tier_def.gd`, строки `TierDef.TABLE` по ярусам и `TierDef.ROOF`): имя, источник множителей, ключи путей, роли, `knob`, `scale_of`, первый ли это ярус (`base`), босс, табло, знак над дверью босса, свои постановления, ключи путей в памяти Дома, почта, станки; ветки забега по номеру яруса читают эти поля (срез 3.2б). Там же музыка и малые комнаты (3.2в), сила яруса (`force`, `heavy`, `mass`, 3.3) и места комнат (`pools`, `first`, `prefix`: `RoomTemplates.tier_pool`, `tier_first`, `tier_prefix` читают их). Множитель яруса — по явным спискам `Tiers.SCALED_HP`, `SCALED_DAMAGE`. Роли — реестр `Roles`; `LevelTable`, `run/structure` и «два уровня» удалены (задание 111).
- **Как идёт забег** (`run.level` = ярус):
  1. подвал (`run/basement` 1); класс (`ClassRooms`, §8яяв) и холл (`Lobby`) — только в первом забеге новой игры;
  2. ярус 1 «Дно»: отдых в середине, отдых перед боссом, Трёхликая; развилки открывают 2–3 двери путей;
  3. падение Трёхликой: забег идёт дальше — двери открыты, дверь ведёт в лестницу (`Stairway`, комната 0 яруса 2);
  4. ярус 2 «Цеха» (комнаты `t2_*`, станки, роли `Workforce`), босс — Бригада;
  5. крыша (`Tiers.roof_level()` = число ярусов + 1): одна комната `RoofRoom` с ядром;
  6. падение ядра → `finish_roof` → победа, прохождение (`MetaStore.add_pass`), прорыв (§8яг).
- **Случайность.** Всё в геймплее — от сида забега: `RunState.rng(stream)`; крит — `STREAM_CRIT`, пересев на каждый `room_started` (`director/fight.gd`); враги с жеребьёвкой (Кадровик, Начальник, Ведущий и копии) — `seed_with(run.rng(STREAM_FOE))`. `RandomNumberGenerator.new()` без сида забега в логике запрещён (engineering.md §6.2).
- **`RunState`** — сид, ярус, комната, путь, лом, перенесённые каморы, улучшения, аугментации, встреченные роли, бывшие постановления, вентиляция, ответы дома, тревоги ярусов (`alarms`) и `writes_progress` — считаются ли победы и смерти забега между забегами (нет — на пресете, с `alarm/force`, на арене Ведущего). Номера потоков случая (`STREAM_*`) — в `RunState`. План яруса (`TierPlan`) в `RunState` не живёт: он в `ctx.plan` у директора, читается через `RunDirector.plan()`.
- **`RunLive`** (`run/run_live.gd`, shared, через `preload`) — живой забег глазами его частей: `state`, `run` (`RunState`), сигналы `state_changed`, `room_started`, `augment_taken`, `offer_due` и то, что читает лог; ответы — классы (задание 112, 3d): `room_started(RoomInfo)`, `room_info() -> RoomInfo` (копия), `summary() -> RunSummary`, `decree_id()` и `decree_counters()`, `house_core()`/`host() -> Actor`, а также `elites_ahead`, `house_answers`, `roof_end`, `in_host_arena`, `taken_upgrades`, `offered_overclocked` (у заглушки — умолчания; заглушки тестов собирают комнату и сводку через `tests/stubs/contracts.gd`). `RunDirector` от него наследуется; постановления, `HouseVoice`, узел тетради (`run/teacher_run.gd`), `RunLog`, `FindLook`, `TypistGate` держат `RunLive`, а не директора; заглушки директора в тестах наследуют `run_live.gd`. Что нужно части сверх этого (сцены, барабан, таблица волн, план) — приходит в её `setup`, наверх она говорит сигналами.
- **Память боссов** (§8ц.9–10): `run/bosses/boss_memory.gd` (без `class_name`) — единственный хозяин итога последнего боя с каждым боссом (раздел `[bosses]`, пишет забег с `writes_progress`) и выбор реплики входа: `greeting(run, boss)` — сначала о прочитанной записке (раз за сохранение, `[talks] <босс>/note_said`), потом о прошлом бое; `mark` ответа — чья это реплика. Пишет служба `services.bosses` (победа, гибель героя); вступление получает ключ в `StageCue.line`, босс без вступления — через `BossPort.greeting()`; реплику над героем говорит `BossRoom.speak()` — его тело остаётся в комнате (`WaveDirector.stop`); после победы так же остаётся `BossRoom.fallen_body()`, пока не упадёт само, а «ЯРУС ПРОЙДЕН» ждёт `BossRoom.says_last_word()` и, отстояв, шлёт `services.bosses.tier_done_told`, белый шум ждёт её `RunSummary.last_word_sec`. Одна реплика из набора без повтора подряд — `text/spoken.gd`, случай показа отдельный от `RunState.rng`.
- **Дом о приёме босса** (§8ц.1–2): поля `house_key`, `house_field`, `house_line` строки `BossDef` + `BossRoom.attack_of(hit)` комнаты — имя приёма, которым нанесён удар. Остальное общее: `BossRoom` копит урон по приёмам (`on_hero_hit`), в конце боя или забега хранит худший (`keep_worst`), в новом забеге отдаёт его телу (`remembered()`), и когда тело с него начало — `tell_experience()`. Служба `services.bosses` отмечает, что забег дошёл до босса (`HouseMemory.reach`). Условия разговоров `death_<босс>` и `reach_<ярус>` — `ShelterTalks.levels()` из тех же строк.
- **Тревога яруса** (§8яю.2): `run/alarm.gd` (без `class_name`, через `preload`) — правило и числа (`alarm/*`), раздел `[alarm]` сохранения, рост комнаты. Служба директора `services.alarm`: победа приходит сигналом `bosses.tier_won(run)`, смерть — из `RunDirector._on_player_died`. Комната зовёт `ALARM.enter(run, ordinal, added)` до врагов и `ALARM.count_scale(run, ordinal, added)` для состава; постановления полной тревоги кладёт `RoomsPart.add_alarm_decrees` (`TierPlan.add_decrees`, их число `ALARM.decrees(run)`), `added` — сколько их на пути (`TierPlan.added_decrees`). Данные: база и чья тревога — `TierDef.alarm_base`, `alarm_tier`; ключ здоровья босса и свои первые доли — `BossDef.hp_key`, `hp_shares`; босс в комнатах яруса — свойство ручки `Knob.BOSS_HP`. Для показа: `RunLive.tier_alarm(tier) -> TierAlarm` (уровень, потолок, побед до следующего — какими их держит забег), `ALARM.saved(tier) -> TierAlarm` (сохранение, то есть следующий забег), сигнал `RunLive.alarm_changed(AlarmChange)` (ярус, было, стало, причина `RISE` / `FALL` / `FIRST_WIN`). Что игроку ещё не сказано, ждёт в сохранении: `ALARM.saved(tier).news` (`AlarmChange`; `null` — нечего), показал — `ALARM.shown(tier)`. Показ: `ALARM.known()` — можно ли о ней говорить (босс первого яруса побеждён), все слова — `run/alarm_words.gd`; берут их `HouseVoice` (табло), `services.talks` (плашка у двери: `MetaPresets.fix_alarms(run)` даёт уровни забега, который начнётся; после победы — строка изменения по `bosses.tier_done_told`), `ui/alarm_note.gd` (сводка). Карточка яруса — `ui/tier_card.gd`, сама слушает `room_started`, ставит её `main.gd`. Реплика — условие `ShelterTalks.RISEN`; какой уровень троим известен — `[talks] shelter/in_alarm_<ярус>`.
- **Награды и мета:** `TierRewards`, `Upgrades`, `MetaPerks` (покупки в подвале), дела, которые открывают строки магазина (`run/deeds.gd`, строка — `DeedDef`; в рантайме `give`/`take`), `MetaTrail`, `TeacherTasks` (правила тетради; её узел в забеге — `run/teacher_run.gd`), `CardMarks` (метки стилей, ступень и сила карт `upgrade/power`), `Archive` (картотека), `HouseMemory` / `HouseVoice` («Дом помнит», табло), `ResidentEvents` (жильцы).
- **Сохранения:** `MetaStore` (статический; `user://meta.cfg`, без окна — `user://meta_headless.cfg`): лом, ступени, `tier_reached`, `passes`, `breakthroughs`, `ending`, картотека, разговоры, `run_in_progress`, `new_game`; раздел своей системы — `section_value`, `set_section_value`, `wipe_section` (память дома, тревога, дела, итоги боёв с боссами). `SaveFile` — запись через `.tmp` и `.bak`, перенос версий (§8ы).
- **Лог:** `RunLog` (формат 2: `setup(director, drum, player, waves, effects)`, `end_for_session` (уход на полигон), `flush`, `snapshot`, `tier_snapshot`; метка игрока в `host.cfg`; без окна файл не пишется), `FightMetrics`, `PlaytestExport` (`user://playtests/`). Сводки — `tools/summarize_runs.py`, `tools/playtests_to_csv.py`.
- **Убежище** (`game/run/shelter/`, слой run): подвал троих — `BasementAlly` (место, подсказка, фигура `AllyFigure`), `BasementTalk` (кто в досягаемости, разговор, меню), `BasementExit` (гермодверь, E); жилец комнаты события — `Resident`. Трое — `game/allies/` (`AllyFigure`, `AllyLamp`, сцены врача, инженера, учителя).
- **Переходы и загрузка:** `RoomFade` (затемнение 0.35 с; `through(then, total, loaded, settled)`: тьма с живой полоской ждёт `loaded` до постройки — загрузки и прогрева, по телу за кадр, — не дольше 10 с, и `settled` после неё, не дольше 0,8 с). `PropPreload` держит в памяти картинки и модели одного яруса: `enter(level)` зовёт начало лестницы (`RoomsPart.enter_tier`), остальное отпускается. Что чьё — `run/tier_art.gd` (папки, которые видны только на своих ярусах; папка не из списка грузится на каждом: новая вещь яруса работает и без строки, строка бережёт видеопамять). `EnemyWarmup` на лестнице строит каждого врага яруса и меряет клипы, на которых он двигается: облик с несколькими моделями говорит `models_of_kind()`, с несколькими бегами — `_gaits()`. Работа «в первый раз» (ретаргет, нарезка букв, чтение с диска) делается здесь, а не в бою. Есть ли прогреву смысл (без видеорендера — нет), отвечает `core/warming.gd`: новый прогрев спрашивает его, а не имя экрана.
- Волны — `WaveDirector`, `WaveDef`, `WaveEntry` (`game/waves/`).

## Комнаты (`game/rooms/`)

- **`RoomLayout`** — данные комнаты: размер, препятствия, `player_spawn`, `enemy_spawns`, `entry_points`, шахта, двери; опасности (`hatches`, `panels`, `pipes`, `barrels`, `drops`, `belts`, `presses`, `fused_spots`), `hero_walls`, острова, темы, места, сборки, крепления. Шахта не всегда у дальней стены.
- **`RoomTemplates.make(id, mirrored, picks, seed, spread)`** — реестр комнат (П4). Свои комнаты без места дома — по id (`Basement`, `Lobby`, `Stairway`, `RoofRoom`, `AssemblyHall`, `StudioRoom`, `EventRoom`). Место — форма из реестра форм `RoomForms` (строка на семейство: id, функция раскладки, свой облик; бойцовые формы — `FIGHT_IDS` дома и `OWN_FIGHT_IDS` ярусов) под id места; ярус места находится один раз здесь по `TierDef.prefix` (`PlaceKit.prefix_of`, `form_of`), на раскладку ставятся `dress` (`TierDef.dress`) и `look` (облик своей комнаты, зрительный зал), одевает семейство яруса по ключу `TierDef.dress`: `rooms/house_dress.gd` (ярус 1), `Workshops.dress`, `Offices.dress`, `Palace.dress` (`layout, form, picks, seed, spread, fight`). Семейства форм (`rooms/house_forms.gd`, `CorridorTemplate`, `PlaceRooms`, `SmallRooms`, `WideCorridors`, `CapitalRooms`, `WorkshopRooms`, `OfficeRooms`, `PalaceRooms`) не называют ни реестров, ни друг друга; вещи комнаты — записи `RoomLayout.add_thing` по виду (`RoomThings`). Пулы — `TierDef.pools`.
- **`Arena`** — `build(layout)`, `nav`, `shaft_at`, `over_pit`, `drop_at`, `get_doors`, `entry_points`, `break_obstacle`, `get_view_bounds`.
- **Убранство:** `kits/` (`Kit`, `KitItem`, `Assemblies`), `RoomMounts`, `AssemblyPicks`, `PropScale`; фон за стенами — `FlatsLook`.
- **Опасности:** `EnvTarget` / `EnvTargets` (щиток, труба, люк, бочка, край, пресс), `MachinePress` и `Conveyor` (ярус 2, `t2/press_*`, `t2/belt_speed`), `Breakable` / `Breakables` (`game/env/`), шахта, провалы.
- `Door` — проём с подписью и зона входа; срабатывает толчком к стене (0.15 с), бегом или рывком у самой стены, `Input` сама не читает. Берёт героя по его месту (`Hero.get_move_input()`), шлёт `entered(kind)` один раз и остаётся открытой до следующей комнаты. Кто слушает, решает: `see_out()` — герой уходит сквозь проём (`Hero.way_out`, `core/way_out.gd`), пока темнеет; `refuse()` — остаётся в комнате, дверь ждёт нового толчка. Тело стены в проёме целое для всех; героя мимо него ведёт `way_out` до `teleport()`.
- Подвал как комната — `Basement` (геометрия, места троих); убежище — в `game/run/shelter/`.

## Как добавить вещь (задание 112: одна строка на место, пробы расширения `game/tests/extension/`)

- **Слова вещи:** строки `game/text/strings.csv` с ключом по её id, второго списка нет — см. «Тексты и языки».
- **Модуль барабана:** строка `ModuleDef` в `ModuleDb` (стиль, звук, прицел, уровни, оглушение 3-го уровня, свой каст, числа строк карты) + файл эффекта `drum/effects/<id>.gd` от `ModuleEffect`; в рантайме — `ModuleDb.give/take`.
- **Босс:** строка `BossDef` в `TierDef.BOSSES` (роль и сцена тела, комната, арена, вступление, трек, табло, знак, трофеи, ответ Дома; по желанию `hp_key` — ручка его здоровья, её растит тревога яруса, и `hp_shares`; `lines` — наборы реплик о прошлом бое: момент → шаблон ключей, `{mark}` — метка боя; `note`, `note_line`, `note_mark` — записка о нём: сама встаёт в `TierDef.notes` его яруса, его реплика о ней и чья она) + тело (`Actor` с `Traits.BOSS_BODY`) + комната `run/bosses/<id>_room.gd` от `BossRoom` (хуки; для реплик — `mark()` и `speak()`) + вступление от `BossEntrance` по `BossDef.intro`; в рантайме — `TierDef.give_boss/take_boss`.
- **Враг (роль):** скрипт от `Enemy` со своими `TUNING`/`KNOB_TRAITS` (ярус масштабирует по свойству), сцена от `enemies/enemy_base.tscn`; одна строка в `Roles.TABLE` — сцена, скрипт, ярус, вид и `{slot, traits, card, death, mix, most, from}`; строки `CARD_<card>_*`, звуки смерти. Свои звуки — данные: `_state_sounds()`, `hit_sound`, `step_sound` у наследника `Creep`, `Brute`, `Shooter`, у наследника `Brute` ещё `_own_sound(id)` (захват, удар, стена — свой id вместо общего), у наследника `FallingChunk` — `_land_sound()`, и строки `EnemySfx.SOUNDS` (проба — `test_extension_enemy_sounds`). В рантайме — `Roles.give/take`. Ярус 2 (цеха, `Workforce`) — данные яруса по §8яв.
- **Постановление:** `run/decrees/<id>.gd` от `Decree` (хуки, `const ORDER`, при запрете `const NOT_ON` — типы комнат, `Tiers.ELITE` среди них: полная тревога не ставит его к элите, `const KNOBS`) + id в общем наборе двух ярусов (`TierDef.HOUSE_DECREES` — 1–2, `OFFICE_DECREES` — 3–4; строка яруса ссылается на набор); строки `DECREE_<ID>_*`, две иконки. В рантайме — `TierDef.give_decree/take_decree`.
- **Трофей босса:** строка `ModuleDb.TROPHY_ROWS` (босс, `effect` — путь; слова — `MOD_<ID>_*`) + файл `drum/trophies/<id>.gd` от `TrophyEffect` (свои `TUNING`, `listen()`, `advance()`, `leave_room()`, `start_run()`, `stop()`, `warm()`; удар своей вещи — `strike()`) + id в `trophies` строки босса `TierDef.BOSSES`; иконка — `tools/art/trophy_icons.py`. Работает через порт `TrophyPort` и только пока `held()`: где трофей получен, он не знает. В рантайме — `ModuleDb.give/take`; проба — `tests/extension/test_extension_trophy.gd`.
- **Своя пассивная каморы** (§8яяг): файл `drum/passives/<камора>/<id>.gd` от `PassiveEffect`; строка `{"id": …}` в `rows.gd` той же папки, слова `MOD_<ID>_TITLE / _TEXT / _LETTERS`. Пока файла нет, пассивная ни в один выбор не попадает: появился файл — она в игре. Списков, экранов, хозяина трогать не надо. Рисунок — свой `art/ui/chambers/<id>.png`, до него рисунок каморы с буквами. Работает, пока барабан держит и её, и камору (`held()`). Уровни 1–3 — тут же, пункт «Уровни». Пример целиком:

  ```gdscript
  ## A kill of the flight gives a part of the recharge back, once a shot.
  extends PassiveEffect

  const TUNING: Dictionary[StringName, float] = {&"lunge_refund/share": 0.4}

  var _paid: Shot

  func _init() -> void:
  	tuning = TUNING

  func shot_hit(shot: Shot, _enemy: Actor, _amount: float, killed: bool) -> void:
  	if killed and shot != _paid:
  		_paid = shot
  		port.refund(tune(&"lunge_refund/share"))
  ```

  - **Уровни 1–3.** Числа уровней стоят в `TUNING` её же файла рядом с числом ур. 1: то же имя с `_l2` и `_l3`. Код о них не знает: `tune(key)` сам отдаёт число уровня, на котором её держит барабан (у уровня нет своего числа — остаётся число ниже). Второго списка нет: ни в `module_levels.gd`, ни `levels` в строке `rows.gd` (`levels` там — ошибка строки). Число нужно брать через `tune` там, где оно тратится, а не один раз в `listen`: уровень растёт посреди забега. Числа на карточке — `numbers` строки `rows.gd` (имя → `[ручка ур. 1, вид]`, виды — в `ModuleDef`: `WHOLE`, `DECIMAL`, `PERCENT`, а любой урон — `DAMAGE`: он растёт с каморой, и карточка показывает выросшее число) и слова `MOD_<ID>_NUM` с этими именами в скобках; `TEXT` тогда без чисел, карточка сама покажет «было → станет». Образец — «Бритва»:

    ```gdscript
    # drum/passives/lunge/lunge_bleed.gd
    const TUNING: Dictionary[StringName, float] = {
    	&"lunge_bleed/per_sec": 7.0,
    	&"lunge_bleed/per_sec_l2": 9.0,
    	&"lunge_bleed/per_sec_l3": 11.0,
    	&"lunge_bleed/sec": 4.0,
    }
    # drum/passives/lunge/rows.gd
    {"id": &"lunge_bleed",
    	"numbers": {"damage": [&"lunge_bleed/per_sec", ModuleDef.DAMAGE], "sec": [&"lunge_bleed/sec", ModuleDef.DECIMAL]}},
    # text/strings.csv
    MOD_LUNGE_BLEED_TEXT,Полёт ранит: задетый враг теряет здоровье.,
    MOD_LUNGE_BLEED_NUM,"По {damage} в секунду, {sec} с.",
    ```

    Проверка в бою — тест уровней в `tests/test_<камора>_passives.gd` (`test_the_wound_bleeds_by_its_level`): уровень поднимает `drum.raise_level(id, 3)`, ждём число из правил.
  - **Прибавка к размеру** (§8яяг.21): поле `grows` строки `rows.gd` — ручка каморы в метрах → доля, ручка самой пассивной: `"grows": {&"mod/canister_radius": &"arson_wide/more"}`. Больше ничего: ни слова формы, ни кода в эффекте каморы. Доли уровня, пассивных, «Дальнобоя» и перепрошивки складывает и ограничивает `module/size_most` один класс, `drum/shot_size.gd` (`Shot.tune`, `Shot.lengthened`). На карточке — вид `METRES` с той же ручкой каморы: `"numbers": {"radius": [&"mod/canister_radius", ModuleDef.METRES]}`, в `NUM` — `Радиус {radius} м.`; число считает тот же класс, «2 → 2,7». Образец — «Разлив» (`arson_wide`). Ручка каморы в метрах помечена у хозяина `Knob.REACH`; `Knob.FLIGHT` — путь, который летит сам герой, его «Дальнобой» не растит.
  - **Не вместе с другой:** рядом с одной из своих пассивных она ничего не делает — назови ту в строке: `"not_with": [&"wave_pull"]`. Пока барабан держит одну из двух, вторая в выбор не приходит (`AugmentDraw.fresh`); назвать хватает в одной строке из двух.
  - **Заряд в кулак:** после выстрела следующий сильный удар пускает малый выстрел каморы — наследуй `drum/passives/strike_charge.gd` и опиши только `_strike_out()` (`wave_strike.gd`, `rail_strike.gd`).
  - **Форма выстрела:** `shape(shot)` ставит слово — `shot.shape(&"pull", 1.2)`, эффект каморы его читает — `shot.shaped(&"pull")`, 0 — не задано. Слова каморы перечислены в шапке её эффекта. `shape` зовётся и для прицела на полу, много раз в секунду: в нём только ставить слова. `shape` затирает прежнее число слова; слово, которое ставят две пассивные, складывает статический метод эффекта (образец — `stoke` в `effects/arson.gd`).
  - **События выстрела:** `shot_started(shot)` → `shot_meets(shot, enemy)` перед первым ударом по каждому → `shot_hit(shot, enemy, amount, killed)` на каждый прошедший удар → `shot_told(shot, word, at, enemy)` — слова каморы посреди выстрела («Керогаз» `laid` — лужа легла; «Гарпун» `bites` — крюк сейчас укусит, `hooked`, `pulled`, `met`, `slung` — брошен вторым F; «Стриж» `went_back` — полетел обратно) → `shot_ended(shot, at)` один раз: приземление «Стрижа», погасшая лужа, конец луча. У `Shot`: `origin` — откуда выстрелили, `struck_ids` и `killed_ids` — кого задел и убил, `lengthened(m)` — метры с «Дальнобоем» и перепрошивкой.
  - **Повторное нажатие F** продолжает последний выстрел — `ModuleEffect.again()` эффекта каморы: вернул `true` — нажатие потрачено, выстрел, перезарядка и `drum/shot_gap` не тронуты (возврат «Стрижа», «Праща» «Гарпуна»). Можно ли — пассивная говорит словом формы, барабан спрашивает через `DrumController.again` (`Stage.add_drum`).
  - **Слова сборки** (§8яяг.17). Что вещь даёт и что берёт, стоит в её строке: `"gives": [BuildWords.WALL], "takes": [BuildWords.DASH]`; список слов один, `core/build_words.gd`. На слово подписываются в `listen` через `hear(слово, callable)`. Строка и подписки обязаны совпасть: расхождение — ошибка при постановке в барабан и красный тест `test_the_words_of_every_row_are_true`. Даёт ли вещь своё слово на деле, играет `test_words_given`: короткий бой с ней и без неё для каждой строки с `gives`, новая строка попадает туда сама. Слова есть и у каморы (`ROWS`, `PRESET_ROWS`), и у трофея: карточка и пауза говорят их сами. Есть ли в сборке вторая половина слова, знает одно место, `run/run_build.gd`; рисует `ui/card_words.gd`. Что приходит в `callable`:

    | Слово | Аргументы | Когда |
    | --- | --- | --- |
    | `DASH` | `flight: bool` | начался рывок; `flight` — это полёт каморы или подтягивание, а не рывок с кнопки. Конец рывка — `follow(port.facts.dash_over, …)`, аргумент тот же |
    | `STRIKE` | `enemy, hit` | сильный удар прошёл по врагу |
    | `CRIT` | `enemy, hit` | крит кулака (`hit.crit`) или выстрела (`hit.shot_crit` больше 1, раз за выстрел) |
    | `WALL` | `enemy, hit` | враг, отброшенный героем, ударился о стену или о другого; по тому, кого не отбросить (босс, элита: `Traits.DAZE_PROOF`), вместо стены — сильный удар |
    | `KILL` | `enemy, hit` | враг погиб от героя, чем угодно; смерть от удара самой пассивной ей не приходит |
    | `HURT` | `hit, blocked: bool` | удар по герою: пропущен или погашен |
    | `WEAK` | `shot, enemy` | выстрел сейчас впервые заденет того, кто был ослаблен до выстрела |

    Третий аргумент `hear(слово, callable, true)` — только по ослабленному; тогда в `takes` стоит и `WEAK`. «Ослаблен ли он сейчас» — `enemy.is_weakened()`: оглушён, замедлен, горит или ранен.
  - **Две руки.** Удар пассивной, рана и отскок помечены `HitInfo.second_hand` у того, кто удар делает. Они ранят, толкают и убивают, но слов `STRIKE` и `CRIT` и событий выстрела не дают. Проверять это в пассивной не нужно.
  - **Доля удара** считается от `hit.dealt()`, а не от `hit.amount`: в `amount` уже метка на теле и его открытость (`HitInfo.land_open`) и срез общей полоски (`HitInfo.land_shared`), и тело, на которое доля ляжет, прибавит или срежет своё само.
  - **Заряд ждёт:** `charge()` ставит один заряд, `spend()` тратит его и говорит, был ли он. Второй выстрел его не удваивает, новая комната снимает. Рывок тратит заряд, только когда `flight` — ложь. Если летает её же камора, слова `DASH` такая вещь не берёт (пара с полётом была бы ложной) и слушает сам факт:

    ```gdscript
    func listen() -> void:
    	follow(port.facts.dashed, _on_dash)

    func shot_ended(shot: Shot, _at: Vector3) -> void:
    	_shot = shot
    	charge()

    func _on_dash(flight: bool) -> void:
    	if not flight and spend():
    		_cut_a_lane(_shot)
    ```

  - **Сила выстрела** — `shot.might.raise(доля)` в `shot_started`, на одного врага — `shot.might.raise(доля, enemy)` в `shot_meets` или по слову `WEAK`. Доли складываются, вместе не больше `module/might_most` (+200 %), и умножаются на масштаб выстрела; его предел `module/damage_max` их не считает. Был ли враг ослаблен до выстрела — `shot.might.was_weakened(enemy)`. Удар о стену от толчка этого выстрела сильнее — `shot.might.slam_harder(доля)`.
  - **Погасить удар по герою** — `cover(func(hit: HitInfo) -> bool)` в `listen`: `false` — удар не прошёл, остальные услышат `HURT` с `blocked`. В `takes` стоит `HURT`.
  - **Своя волна или свой луч** — `let_off(доля, {ручка: значение})`: урон каморы с её уровнем и перепрошивкой, её размер и `firm`, числа из словаря вместо её собственных. Событий выстрела нет, зарядов, возврата перезарядки и психоза тоже.
  - **Общие пределы** (§8яяг.18) держит порт: `refund` и `cut_cooldown` всех пассивных вместе — не больше `passive/refund_most` одной перезарядки; `stun` — одно тело не чаще `passive/stun_every`, ответ `false` значит, что оглушения не было.
  - **Прочие хуки:** `listen` (подписка на любой другой сигнал — `follow(signal, callable)`; снимаются сами), `advance(delta)`, `room_started`, `stop` (вернуть чужое).
  - **Свой удар** — `strike(enemy, amount, direction, push, shot)`: урон растёт с уровнем каморы и её перепрошивкой, как и у раны. С `shot` — масштаб и крит этого выстрела; без него — сила, с какой камора выстрелила бы сейчас, крита нет. Число прибавки, которая ложится не ударом (кулакам, как у «Запала»), умножь на `scale` и `damage` выстрела `port.shot_of(chamber)`. Пассивная бьёт позже выстрела и хранит его — повтор «Дублёра» (`shot.repeated`) она пропускает, он вдвое слабее. Удар второй руки, см. выше.
  - **Порт** (`PassivePort` поверх `TrophyPort`): `hero`, `strike` (сильный удар), `fists`, `stage`, `room()`, `targets()`, `by_hero(hit)`, `refund(share)`, `cut_cooldown`, `cooldown_left`, `add_psychosis`, `stun` (общий счёт пассивных: тело не чаще раза в 4 с), `break_windup` (сбить начатый удар: в этот счёт не входит, как часто — решает сама пассивная), `shot_of(chamber)`, `facts` (слова сборки).
  - **Общие части** (без `class_name`, через `preload`): `drum/wounds.gd` — тело теряет здоровье по времени: `WOUNDS.lay(enemy, id, shot, per_sec, seconds, WOUNDS.LOOK.Kind.TORN | FIRE)`, повтор обновляет время, разные источники идут рядом; `drum/exposed.gd` — тело получает больше от всего: `EXPOSED.mark(enemy, id, share, seconds, EXPOSED.LOOK.Kind.HOOK | SEAM)`, доли складываются, вместе с «Рассинхроном» не больше `exposed/most`. Удар, который собран из уже усиленного, несёт дальше его `HitInfo.raised`, и метка не усиливает его второй раз. `drum/lane.gd` — полоса, которая бьёт за героем: `LANE.new(shot, start, way, width)`, каждый шаг `pass_to(here)` отдаёт тех, кого она прошла (каждого один раз), удар наносит хозяин, в конце `fade()` или `drop()`; ею бьют полёт «Стрижа» и рывок после посадки. `drum/sweep.gd` — кого задело по пути, без следа на полу: `meet(кого, откуда, куда, reach)` отдаёт тех, чьё тело ближе `reach` к пути (каждого один раз), `pass_by` ещё и сбивает их в сторону; ею бьют «Трал», «Праща» и «Дорожка». `drum/near.gd` — кому перейти от тела к телу: `NEAR.nearest(кто, откуда, метры)`, `NEAR.several(кто, откуда, метры, сколько)` — ближайшие, каждый один раз, и `NEAR.open(откуда, enemy)`, нет ли между ними стены или вещи. Вспышка возврата заряда — `drum/passives/charge_look.gd`. Знаки пассивных одни на все каморы, белые с тёмным краем (одно белое теряется на светлом полу): искры у ног — заряжен следующий рывок (`drum/passives/feet_look.gd`, `charged(on)`), искры на обоих кулаках — следующие удары, искры на барабане — следующий выстрел (`fists_look.gd`: `sparks(hero, parent)`, `drum(hero, parent)`), линия вокруг героя — следующий удар по нему погаснет (`guard_look.gd`), крест на враге — этот удар бьёт его сильнее (`cross_look.gd`, размером растёт с добавкой). Новая пассивная берёт знак по смыслу и своего не заводит. Огонь на полу рисуется под красными метками врагов (`drum/fire_pool_look.gd`, порядок ниже `Telegraph`). В `listen` раны и метки греются: `warm(port.stage)`.
  - В рантайме — `ModuleDb.give(row)` с `chamber` и `effect` в строке, снять — `take(id)`; пробы — `tests/extension/test_extension_passive.gd` (жизнь и события выстрела) и `test_extension_build_words.gd` (слова, заряд, пределы).
- **Источник крита:** карта — модификатор на `shot_crit/chance` (выстрел, `ShotCrit`) или `crit/chance` (кулаки, `Crit`); вещь, которая знает врага, — `Crit.give(источник, func(target: Actor) -> float)` и `Crit.take`: шанс против него и кулакам, и выстрелу. Проба — `tests/extension/test_extension_crit_source.gd`.
- **Ручка:** строка в `TUNING*` владельца, чтение `Tuning.f(key, TUNING[key])`; если ярус масштабирует её как здоровье/удар врага — свойство в `KNOB_TRAITS*` скрипта роли; время удара героя, которое сокращает скорость атаки, — `Knob.ATTACK_SPEED` там же у оружия (проба — `test_extension_attack_speed`). F1 и `Knob.default_of` найдут её сами; владелец вне игры — `Knob.give/take`.
- **Сценка комнаты ярусов 3–4:** набор `game/rooms/kits/<имя>.tscn` (`Kit`), строка `PropScale.KITS` и строка места в `HallSets.SETS` (`rooms/hall_sets.gd`; зеркало и вещи формы под сценкой — его дело); вещь, которой нет в бою Начальника, — в `RoomLayout.fight_kits` формы. Просветы и число сценок держит `test_halls_props117`.
- **Комната/место:** описание формы в реестре форм комнат (`RoomForms.add/remove` в рантайме) — по пробе «новая комната».
- **Вещь из реальности (§8н.11):** набор `game/rooms/kits/real_<имя>.tscn` (`Kit`: `after_breakthrough` 3 или 4, `wall_in_frame` — только северная стена, `off_boards` — в стороне от табло, `block` ноль — висит или стоит, не мешая телам; спиной к стене, лицом к +Z), строка `PropScale.KITS` и имя в `reality` нужных ярусов и путей в `TierDef.TABLE`. Место ищет `rooms/reality_things.gd` (`due`, `lay`), зовёт служба `rooms`; что уже было — `RunState.reality`.
- **Лифт яруса:** наследник `LiftLook` (`art/lift_look.gd`: `rim` — край проёма и ограда, `landing`/`tell`/`calm` — чем этаж предупреждает о проезде, `cabin`, `cabin_floor`, `light`, `on_wall` — где на стене за шахтой рельефа не ставить) и `lift_look()` в одежде яруса (`TierDress`); без него — грузовой лифт дома. Тем же краем одеты чистые провалы комнаты (`PitEdge`). Там же `takes_hatches()`: `false` — ни одного напольного люка в комнатах яруса, на его месте предмет у стены (`EnvSpots.hatches_to_walls`); `takes_chutes()`: `false` — враги не выходят из настенного люка мусоропровода, на его месте дверь (`EntryPoints.chutes_to_doors`); `way_door()` — своя дверь ходов врагов (`TierDress.WayDoor`: модель, размер, на сколько утоплена в пол). Проба — `tests/extension/test_extension_lift.gd`.
- **Вид места:** методы одежды яруса (`rooms/tier_dress.gd`): `wall()` и `floor_of(layout)` — краска стен и пола; `build_obstacle(holder, layout, index)` — свой вид колонны, короба, труб (тело прежнее); `way_look(kind, size)` — свой ход врага, `dress_exit_grate(door)` — своя дверь вместо решётки (`DoorLook.hang`); `furnish(look, layout)` — вещи стен и пола без тела; `ambience()` — петля, которая там слышна (id из `MoreSfx`, `&""` — петля дома по пути комнаты). Провал комнаты без ограждений получает край из `lift_look()`: `rim` с `railings = false`, табло этажа там нет. Проба — `tests/extension/test_extension_place_dress.gd`. Одежда одного пути яруса — `path_dress` строки `TierDef.TABLE` (путь → одежда мест его пула); так одеты «Пневмопочта» и «Изнанка»: формы яруса 2 раскладывает `rooms/service_ways.gd`, он же ставит вместо цеховых наборов свои по таблице `SETS`.
- **Экран выбора:** служба делает заявку `Offer` (или наследника) и шлёт `offer_due`; строка «вид → экран» в `ui/screens.gd`; экран — наследник `OfferScreen` (`show_offer`, `back`, `ModalHold`, свойства `covers/mutes_world/over_hint`). В рантайме — `screens.give/take`.
- **Состояние забега:** имя в `RunLive.State` + строка `StateDef` в `RunLive.states_table` (герой действует, спокоен, барабан `OFF` / `ON` / `WITH_FOES`); проба — `tests/extension/test_extension_state.gd`.
- **Комната класса (§8яяв):** урок `run/lessons/<x>.gd` от `lesson.gd` (с манекенами — от `mannequin_lesson.gd`): комната, название, табло, `begin()`, `tell(ключ)`, `pass_on()`; порт `lesson_port.gd`; строка в `Lessons.ROOMS` (`run/director/lessons.gd`), раскладка в `ClassRooms`. Служба `services.lessons` стоит между `doors.hall_reached` и `talks.start_hall`; строка на экране и пропуск — `ui/lesson_line.gd`.
- **Музыка яруса:** строка `MusicVariants.SETS` — набор `MusicSet`: `plain` — треки обычных комнат (один на весь ярус по сиду), `crowd` — трек комнат с толпой (`&""` — играет обычный), `memory` — что выбор помнит между забегами (`NONE`, `OWN`, `SHARED`). Ярус называет набор его первым треком (`TierDef.music`), трек босса — `BossDef.track`. Файл — `game/audio/music/<id>.mp3` (или `.ogg`, если бой перематывает трек; путь даёт `MusicVariants.path_of`) с импортом петлёй (возврат не в начало — `loop_offset` импорта, как у `conductor_boss`), громкость — `tools/audio/levels.py --write`. В рантайме — `MusicVariants.give/take`. Бой босса ведёт свой трек через `BossRoom.music` (`core/music_lead.gd`): `gain_db` и `pace` — громкость и темп, `stumble()` — оступка, `seek(сек)` — перемотка, `stop()` — обрыв; обратно музыка говорит, где трек сейчас (`place`, `pace_heard`), по нему идут доли боя. `MusicDirector` берёт его из `RoomInfo.lead` и слушает, только пока идёт бой этой комнаты: любая развязка отпускает музыку сама.
- **Жилец комнаты-события (§8ш):** строка в `ResidentEvents.TABLE` (`run/resident_events.gd`, поля — `ResidentDef`: ярус, `ready`, модель, вещь рядом, спутники, кто говорит какую строку, портрет) + файл сделки `run/residents/<id>.gd` от `ResidentDeal` (числа `event/<id>/*` в своём `TUNING`; хуки `entered()`, `rows()` — какие строки показать (§8ш.11: закрытую `on = false` экран прячет, пока открыта другая, — `offered()`; не хватает только лома на твёрдую цену — сделка ставит строке `short`, и она остаётся серой; где обычная ничего бы не дала — строка-замена `row(…, instead)`, её текст `EVENT_<ID>_OPT_n_<INSTEAD>`, её реплики — `LINE_2_<INSTEAD>`, `AFTER_n_<INSTEAD>`, нет их — обычные; цена ломом, которую берут с любого, — `scrap_row()` и `pay_scrap()`; цена, без которой дают в долг за лишние волны, — `_trust_row()` и `_pay_or_owe()`), `take()` — что сделать, `fight_won()`, `left()`); сделка, которая действует дальше его комнаты, отвечает `acting()`, и служба держит её до конца срока: `decree_on(type)` — постановление на начатую боевую, `fight_cleared()` — боевая зачищена, `boss_beaten()` — босс яруса побеждён, `term_over(goes_on)` — конец яруса (на лестнице, после её отдыха) или забега, где сделка возвращает взятое; ручку до конца яруса крутит `knob()`, ступени тревоги — `shift_alarm()` (`RunState.alarm_shift`, сохранённая тревога не меняется), карты на выбор — `port.choose()`; тексты — `EVENT_<ID>_*` в `strings.csv`; своя комната — строка `<TierDef.prefix>event_<id>` в `NeighbourRooms.ROOMS` (`rooms/neighbour_rooms.gd`: наборы вещей, место жильца, лампа; пол и панели яруса — `GROUNDS` там же), без неё — общая комната событий яруса (`EventRoom.COMMON`, строка на префикс). Забег сделка видит через порт `ResidentPort` (`run/residents/resident_port.gd`), служба `services.events` имени жильца не знает. `ready: false` — в забег он не попадает, его комната и боевая за ней — на стенде `event/tour` 2 (`NeighbourTour`). Без единой открытой строки (`has_open()`) его событие в этот раз не выпадает (§8яяг.10). В рантайме — `ResidentEvents.give/take`; проба — `tests/extension/test_extension_resident.gd`.
- **Второй голос у жильца:** поле `asides` его строки (`ResidentDef`): часть его разговора, после которой голос вступает (`TALK_n`, `LINE_2`, `OPT_n` — сделка взята, до `AFTER_n`; `GREET` — любое приветствие; `AGAIN`) → [говорящий, его строки]; несколько строк на одном месте идут по кругу, счёт — в сейве. Имя и тексты — `EVENT_<ID>_*` в `strings.csv`; портрет — жильца, свой — поле `voices`. В рантайме — `NeighbourTalks.give/take`; проба — `tests/extension/test_extension_second_voice.gd`.
- **Карта:** по пробе «новая карта» (`tests/extension/test_extension_card.gd`): строка таблицы стиля в `run/cards/`, числа её строки — `_numbers(id, at)` таблицы, слова — `UPGRADE_<ID>_TITLE`, `_LINE`, `_SLOGAN`. Поведение — в файле того дела героя, на которое карта отвечает: рывок — `run/dash_upgrades.gd`, отброшенный враг — `run/shove_cards.gd`, выстрел — `drum/shooter_effects.gd`, крит — `run/style_effects.gd`, психоз — `run/psych_effects.gd`; каждый спрашивает `run.has_card(id)`, числа по уровням кладёт таблица (`CardTable.lay_leveled`). Что карта делает один раз, когда её взяли, отвечает её таблица: с забегом — `on_take(run, id)`, с барабаном — `on_drum(id, drum)`. Карта, которой нечего делать с каморой, что возит героя (`ModuleDef.flight`), — `"no_flight": true` в строке. Удар карты вида `KIND_DRUM` — не выстрел: `HitInfo.second_hand`. Число для каморы этого забега (§8яяг.27) карта получает сама, если кладёт `module/damage_scale`, `module/reach_scale` или `drum/cards_share`: `run/shot_card.gd` спрашивает функции выстрела через `Tuning.value_if`. Карта со своим ударом или выстрелом называет ручку доли в строке: `"blow_share"` — от удара каморы («Рикошет»), `"repeats_at"` — от выстрела, внутри предела («Дублёр»); текст — `UPGRADE_<ID>_SHOT`. У новой каморы — `blow`, `size` (ручка метров) и `MOD_<ID>_SIZE`, слово о том, чего это метры.

## Барабан и психоз (`game/drum/`)

В коде «модуль», в тексте для игрока — «камора». Модели без узлов и без времени, тестируются напрямую:

- `ModuleDb` / `ModuleDef` — 26 камор (обычные, пассивные) и шесть трофеев боссов (§8яф: все пассивные, стоят в отсеках вне камор): `get_def`, `ids`, `is_passive`, `is_trophy`, `trophy_slot`, `slot_boss`, `module_ids`; у `ModuleDef` — `passive`, `short`, `effect` (скрипт эффекта путём), `guard`/`guard_stun` (ответ охраны дома, §8ц.3).
- `Drum` — шесть камор (каморы — модуль или `Drum.EMPTY`): `setup_chambers`, `setup_augments`, `fire_chamber`, `fire_at`, `step` (поворот без выстрела, помехи наладчика), `install`, `swap_chambers`, `settle_hammer`, `forecast_shown`; четыре отсека трофеев вне камор и вне `module_ids()` — `trophy_slots`, `has_trophy`, `take_trophy` (отсек своего босса, замены нет). Исходы: `module`, `misfire`.
- `Psychosis` — `setup`, `fit`, `total`, `add`, `add_glitch`, `relieve`, `to_floor`, `raise_floor_to` (дно, §8яа), `damage_scale`, `tier`.

Узлы:
- `DrumLive` (`drum/drum_live.gd`, shared) — барабан в бою глазами экрана (задание 112, 5h): модель `drum`, `combat_active`, `last_spin`, сигналы `ampoule_refused`, `wheel_clicked`, ответы для HUD (заряд, колесо, психоз, ампулы, отсеки трофеев `trophy_slot`), умолчания «барабана нет». `DrumController` от него наследуется; HUD, курсор, подсказки, метка героя и `next_shot` называют контракт, не контроллер.

- `DrumController` — барабан и психоз в бою, единственная модель — **петля** (§8в): кулаки заряжают, F стреляет каморой под курком, Q — случайной заряженной; `fire`, `dry_click`, `install`, `use_ampoule`, `raise_floor_to`, `shot_caption`, `is_jammed` (помехи наладчика); отсеки трофеев для интерфейса — `trophy_slots()`, `trophy_slot(index)` {`id`, `boss`, `locked`, `ready`, `plan`}, `take_trophy`; `ready` с задания 56 всегда 1 (пауз у трофеев нет), `plan` — от 0 без верхней границы; сигналы `module_cast`, `charged`, в `Events` — `trophy_slots_changed`.
- `ModuleEffects` — действия камор (§8яб): строит порт `Shot` и зовёт эффект модуля; броски, прицел, свои клипы героя; `ChamberFx` — частицы (монохром, §8яд.5в).
- `ModuleEffect` (`drum/module_effect.gd`) — эффект модуля, файл на модуль в `drum/effects/`, строка `ModuleDb` называет его путём: `cast(shot)`, `aim_form(shot)` (форма прицела), `advance`, `stop`; `Shot` (`drum/shot.gd`) — порт выстрела: герой, прицел, масштабы, цели, удар и оглушение, ручки, следы на полу (`drum/floor_traces_look.gd`). Строка `ModuleDb` — класс `ModuleDef` с проверкой ключей (лишний или пропущенный — ошибка); модуль можно дать в рантайме `ModuleDb.give` (П4).
- `Passives` (`drum/passives.gd`) — хозяин своих пассивных каморы: строит `PassiveEffect` каждой, что стоит в барабане вместе со своей каморой, ведёт её время и комнаты, разносит ей выстрелы её каморы (`ModuleEffects.shot_built`, `shot_begun`, сигналы `Shot`). `AugmentDraw` (`drum/augment_draw.gd`) — что приходит в выбор аугментаций (§8яяг.3): `offer` (новые и уровни взятых), `offer_new` (обмен, радио — без уровней), `fresh`, `chamber_of`, `chambers_held`. **Уровни барабана** (§8яяг.5) хранит `Drum`, по одному на место: `level_at(chamber)`, `level_of(id)`, `raise_level`; `install` и `exchange` оставляют уровень месту, `swap_chambers` несёт его с вещью. Потолок — `level_cap`: `RoomsPart.enter_tier` открывает его ярусом (`TierDef.drum_level`) через `open_levels`, стреляющая камора встаёт на него сама.
- `DrumLoop`, `PsychosisLoop` (фантомы, сбои экрана, срыв), `Augments`, `Trophies` (хозяин трофеев: строит `TrophyEffect` каждого трофея с `effect` в строке и ведёт его время, двери и забеги; старые — в нём самом: шесть пассивных трофеев из отсеков, §8яф и §8яф.12–17: мах сильного удара через `Strike.sweep_of`, лужа от крита по `Events.player_crit`, сцепка врагов рывком, жильцы, план, возврат «Перекура»; для вида сцепки — `coupled()`, `coupled_left(enemy)`, сигналы `coupled_one(enemy, seconds)` и `shared(from, to, each)`, для полоски здоровья — `owed()`; четвёртые трофеи §8яф.18: «Рассинхрон» — книга `TrophyDesync`, для вида `desynced()`, `desynced_left(enemy)`, сигнал `desynced_one(enemy, seconds)`; «Горячий цех» — заготовка героя `HotBillet` (группа `hot_billets`, без красного круга), сигнал `billet_thrown(billet)`; лужа «Термоконтура» делит урон тика на всех в ней — `WaterPuddle.divided()`; запись — `Events.trophy_worked`: `proc`, `healed`, `lost`), `DrumArm` / `DrumTurn` (рука и барабан на модели), `WatchResident`, `WetFloor`.

## Сюжет (`game/story/`)

- Контракты для слоёв ниже сюжета и экранов (`game/core/`, через `preload`): `story_live.gd` — что идёт сцена (от него наследуется `StoryDirector`), `input_device.gd` — от какого устройства событие, имя клавиши и нажатие, которое пришлось уже на мир, а не на закрытый экран (`pressed_in_world`), `modal_hold.gd` — компонент окна, держащего ввод (лавка, разговор жильца).
- **`StageCue`** (`core/stage_cue.gd`, через `preload`) — заявка забега на показ: вступление босса (`StageCue.entrance(def)`, сцена — скрипт `BossDef.intro` от `BossEntrance`), разговор жильца. Директор шлёт `RunDirector.stage_due(cue)` и идёт дальше по её сигналам (`finished`, у разговора `lines_done`, `heard`); играет её `story/stage_shows.gd` (сцена показа), которую вместе со `StoryDirector` создаёт корень сцены (`main.gd`). Заявку никто не взял — она проходит сразу: бой начинается, сделки предлагаются (так в `playground`, `range` и тестах с голым директором — намеренно). Вступительный комикс `StoryDirector` решает сам по `RunDirector.basement_begun`. `ModalHold.shut_now_in(tree)` — окно закрылось в этом же кадре.
- `StoryDirector` (создаёт `main.gd`) — `setup(director)`, `count_pass`, `play_breakthrough(n)`, `play_wake`, `play_credits`; сигналы `scene_started`, `pass_counted`, `choice_due`.
- Сцены прорывов на движке (`Cutscene`; `BreakthroughScenes.BY_BREAKTHROUGH`): 1 `BeforeTheJob`, 2 `JobScene`, 3 `VanScene`, 4 `TimeScene`; пробуждение `WakeScene`, титры `CreditsRoll`. Пропуск удержанием везде один — `HoldSkip` (`game/ui/hold_skip.gd`: строка по ключу, клавиши или кнопки геймпада, кольцо, `HOLD_SEC`, `held_out`): сцены, комиксы, титры, класс. По плану автора 26 их заменяют комиксы (`docs/features/comics/storyboards.md`).
- Конец забега: `DeathNoise` и `SummaryPlate` (старый `EndScreen` удалён, задание 111); арена Ведущего — помехи и арена заново.
- Вступления боссов (дети `StageShows`): скрипты от `BossEntrance` (`story/boss_entrance.gd`) по `BossDef.intro` — `BossIntro`, `BrigadeIntro`, `RoofIntro`; играющее — `StageShows.entrance()`; выбор на крыше — `RoofChoice`, `Headlights`; `ResidentTalk` (ребёнок `StageShows`, свой `ModalHold` с кадрами отрисовки), `HallBoard`, `EndCard`.
- Диалоги — `dialogues.json` + `Dialogues`; их тексты — ключи таблицы.

## Тексты и языки (`game/text/`)

- **Таблица** — `strings.csv`: столбец на язык (`ru`, `en`, `zh_CN`, `es_ES`, `es_419`), `_note` — пояснение переводчику, игра его не читает. Русских слов для игрока в коде нет (правило `russian-text`). После правки шапки таблицы — `--import`; файлы `strings.<язык>.translation` перечислены в `project.godot` (`es_419` Godot зовёт `es`).
- **Язык** — строка `TABLE` в `languages.gd`: формы числа, десятичный знак, темп чтения, промежуток между предложениями, чей текст показать в пустой ячейке (`es_419` → `es_ES` → `ru`). Новый язык — столбец, строка, файл в `project.godot`. Язык предлагается в настройках, когда заполнена доля `OFFERED_SHARE` (`offered()`); имя языка — `LANG_NAME` в его столбце. Включает язык `turn_on(code)` (зовёт `Settings`): шрифт с его знаками (`face` строки, `text/fonts/`, лицензия рядом) стоит за шрифтом игры, только пока язык включён, иначе вырастет высота каждой строки. `pace` — темп чтения: сколько висит реплика (`spoken.gd`, `reading`).
- **Ключ вещи** — род, id, часть: `Strings.key_of(&"MOD", id, "TITLE")`. Роды: `MOD_<ID>_TITLE / _SHORT / _TEXT / _LINE / _NUM / _LEVEL<n> / _LETTERS` (модули и трофеи), `UPGRADE_<ID>_TITLE / _LINE / _SLOGAN` (карты и перки учителя), `META_<ID>_TITLE / _LINE` (покупки), `TASK_<ID>_TEXT` и `TASK_KIND_<ВИД>`, `STYLE_<ID>`, `MODULE_CATEGORY_<ID>`, `ENEMY_<РОЛЬ>`, `SHOP_TALK_<КТО>`.
- **Как читать:** `Strings.of(key)` и `tr()` — текст на языке игрока; `Strings.word(key)` — он же, `""` без строки; `Strings.world(key)` — надпись самого мира (табло, трафарет, неон, голограмма, плакат, печать): по-русски на любом языке. Строка, которая есть и в мире, и на экране, читается двумя способами. Клавиши в подсказку ставит тот, кто её показывает: `Settings.hint(Strings.of(key), gamepad)`; сам `Strings` автозагрузок не называет и работает до их старта.
- **Числа в тексте** — `Strings.fill(key, {имя: число})`: место `{hp}`; форма по числу `{n:# заряд|# заряда|# зарядов}`, где `#` — само число, `=2 вдвое` — форма только для двух. Порядок и число форм у каждого языка свои, имена мест — те же (`test_languages.gd`). Склонений в коде карт и покупок нет. Два числа в одной строке — только с именами (`test_languages`): `%d` по порядку перевод не переставит. Тексты сделок жильца — так же: `row(&"opt_1", {"price": 40})` и `{price}` в строке.
- **Склейка** — разделители (« · », пробелы между подсказками клавиш) ставит код, в ячейке целая фраза без краевых пробелов; имя в кавычках — `Strings.quoted(name)` (`LIST_QUOTED`), модуль среди других — `ModuleDef.listed()`.
- **Длина** — ручка `ui/strings_stretch` = 1 растягивает все строки на 40 %: так видно, что перевод влезет. Подгонка букв под место — `UiStyle.fit_line` и `fit_words` (китайский рвётся по знаку). Предел тесной строки — в её `_note`.

## Интерфейс (`game/ui/`)

- `RunOverlay` (`bind`, `bind_drum`, `start_new_run`, `session_text`) создаёт: `GameHud` (здоровье, броня, полоска босса внизу по центру), `TaskBanner`, `CursedFlash`, `TalkPanel` и экраны выбора — `InstallScreen`, `ModuleChoiceScreen`, `CardChoiceScreen`, `ChamberChoiceScreen`, `ChamberReorderScreen`, `RestChoiceScreen`, `UpgradeSwapScreen`, `PerkShopScreen`, `EventChoiceScreen`.
- `main.gd` создаёт `DebugHud` (F1) и `PauseOverlay`; `Boot` — `MainMenu`, `SettingsScreen`, `FlashWarning`.
- В бою: `DrumWidget`, `PsychosisBar`, `ShotCaption`, `HeroCaption`, `ChamberMark` (значок следующей каморы над героем), `EnemyBars` / `EnemyHealthBar`, `BlindOverlay`, `ScreenWord`. Общее: `UiFocus`, `UiStyle`, `Palette` (цвета-сигналы), `CardFrame`.
- Интерфейс только слушает `Events` и директоров и зовёт их методы.

## Вид, звук, камера

- `game/art/`: `CharacterVisual` и виды ролей (`HeroLook`, `BruteLook`, …, `AllyLook`), виды мест (`RoomLook`, `ShaftLook`, `DoorLook`, `RoofLook`, `FlatsLook`, `PosterLook`, …), тун-шейдер (`ArtToon`, `toon.gdshader` — его `key_energy` и есть свет фигуры), неон, табло (`LedBoard`), голограммы (`Hologram`, `HoloFace`), `MixamoClip` (клипы Mixamo на наших скелетах). Ассеты — `art/characters`, `props`, `portraits`, `textures`.
- `game/audio/` — `AudioDirector` (и наложение психоза на шины), `SfxPlayer`, `SfxSynth`; имена шин и `ensure()` — `AudioBuses` в `core/audio_buses.gd`; `game/feel/` — `FeelDirector` (хит-стоп, тряска, вибрация геймпада; полёт, который считается рывком, — одна остановка на посадке, `flight_feel.gd`); `game/camera/` — `CameraRig` (`top` — по метке `camera_top` в сведениях комнаты, `Events.tier_room_started`). Число в логе с двумя знаками — `core/hundredths.gd` (`preload`, `HUNDREDTHS.of`).

## Инструменты (`tools/`)

| Команда | Что делает |
|---|---|
| `check.ps1 [-Filter] [-SmokeFrames]` | гейт (выше) |
| `build.ps1 [-Commit <sha>] [-Out windows] [-SkipCheck] [-SmokeFrames] [-Slice] [-AllowTodo] [-Public] [-Mac]` | сборка под Windows; `-Commit` собирает в отдельном рабочем дереве, `-Out` — папка в `build\`; `-Public`/`-Mac` — сборка для людей (признак `public`: без F1 и клавиш хоста, баланс из `game/public/tuning.cfg` внутри pck, папка пользователя `Vysotka`) в `build\<Out>-public\`: zip для Windows и универсальный ad-hoc .app для Mac, в каждом «Как запустить.txt» |
| `play.ps1 [-Seed N] [-Playground]` | запуск в окне; начать с яруса 2 или крыши — ручка `run/start_tier` |
| `art_test.ps1` | сцена проверки арта |
| `soak_many.ps1` / `.gd` | бот на многих сидах |
| `soak_chambers.py` / `.gd` | бот с одной каморой на многих забегах (`run`, `table`); отдельные бои целых сборок, лист JSON на бой (`fights`, `fights-table`; `tests/soak/soak_bot_fights.gd`) |
| `bench.ps1` / `.gd` | замер кадра |
| `smoke.gd`, `soak.gd` | шаги гейта |
| `screenshot.gd` | кадр сцены в PNG (нужен GPU) |
| `gen_input_map.gd` | карта ввода в `project.godot` |
| `summarize_runs.py`, `playtests_to_csv.py` | сводки логов забегов и плейтестов |
| `sfx/fsound.py` | синтез звуков по рецептам |

## Тесты

- `game/tests/test_<область>.gd`, `extends TestCase`, методы `test_*`, в конце каждого `return true`. Раннер находит файлы сам; `-Filter` — подстроки через запятую.
- Приёмочные — `game/tests/qa/test_qa_*.gd` (`extends` `qa_base.gd` по пути), пишет тестировщик **по правилам, а не по коду**: метры, секунды и счётчики — из документа правил. Некоторые читают `docs/catalog.md` и `docs/characters.md` во время прогона.
- Проверки: `check`, `check_eq`, `check_near`. Узлы — через `add_node()`. Ожидание — `await frames(n)`, `await physics_frames(n)`, `await seconds(t)`. Состояние: `pin` / `unpin` ручек, `meta_test_path`, `cleanup`. Заглушки — `tests/stubs/`, бот — `tests/soak/soak_bot.gd`.
- Тестируем правила (урон, кулдауны, вероятности по сиду), а не «ощущения».

## Стиль GDScript

Статическая типизация везде, табы, `class_name` для переиспользуемых типов, сигналы вместо прямых ссылок вверх по дереву. Комментарии и имена в коде — по-английски, тексты для игрока — по-русски, в таблице строк.
