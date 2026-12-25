---
paths:
  - "game/*.gd"
  - "game/{allies,art,art_test,audio,autoload,camera,combat,core,drum,enemies,env,feel,pickups,player,public,rooms,run,story,text,ui,waves,weapons}/**/*.gd"
---

# GDScript игры: доработка ложится гладко

Выжимка. Причины и подробности — `docs/engineering.md` (ссылки §), контракты и «Как добавить вещь» — `docs/ARCHITECTURE.md`. Правила держит автомат `tools/code_rules.py`: его красное чинится кодом, потолок под новое нарушение никто не поднимает.

## 1. Сначала точка расширения (§0, §14)

Мера: доработка трогает свой файл вещи, её облик, данные и одну строку реестра. Ветка «если X» в чужом модуле, второй список имён, копия функции, правка чужого теста — дефект архитектуры; таких мест в доработке ноль (§0.4).

1. Найди род своей вещи и её точку расширения:

| Род | Одна строка здесь | Свой файл |
| --- | --- | --- |
| модуль барабана | `ModuleDef` в `ModuleDb` | `drum/effects/<id>.gd` от `ModuleEffect` |
| враг (роль) | `Roles.TABLE` | скрипт от `Enemy` (свои `TUNING`, `KNOB_TRAITS`), сцена от `enemies/enemy_base.tscn` |
| босс | `BossDef` в `TierDef.BOSSES` | тело `Actor` с `Traits.BOSS_BODY`, `run/bosses/<id>_room.gd` от `BossRoom`, вступление от `BossEntrance` |
| постановление | id в `decrees` строки яруса `TierDef.TABLE` | `run/decrees/<id>.gd` от `Decree` |
| ярус | строка `TierDef.TABLE` | данные: пулы, роли, босс, музыка, табло |
| ручка | строка `TUNING*` владельца, свойство в `KNOB_TRAITS*` | чтение `Tuning.f(key, TUNING[key])` в месте использования |
| комната, вещь комнаты | `RoomForms`, `RoomThings.TABLE` | форма семейства, скрипт от `RoomThing` |
| экран выбора | `ui/screens.gd` «вид → экран» | заявка `Offer` у службы, экран от `OfferScreen` |
| карта | по пробе `tests/extension/test_extension_card.gd` | файл правила карты, спрашивает `run.has_card(id)` |

2. Точки расширения для твоего рода нет, или она требует ветки в чужом модуле — сначала сделай её отдельным коммитом (реестр, хук, контракт) вместе с пробой расширения в `game/tests/extension/`. Вещь добавляется следующим коммитом.
3. Перед новым кодом найди, что уже делает похожее, и расширь: параметр, данные, хук, наследник. Копия файла или функции с правками — ошибка. В отчёте строка «расширено: <что>».
4. Старое удаляется в том же задании. Флаг «если новое — иначе старое» и вторая ветка рядом с первой запрещены (§0.3).

## 2. Где живёт новая механика (§1, §2)

- Новая механика — свой скрипт. К общему коду он подключается хуком, сигналом или реестром. Образец — `Decree`: файл на постановление, директор зовёт хуки.
- `RunDirector` и службы `run/director/<x>.gd` — диспетчер: порядок шагов комнаты и забега. Правило с числами живёт в скрипте своей системы. Служба видит свой порт `<x>_port.gd` и `live: RunLive`, соседнюю службу она не называет, итог отдаёт своим сигналом.
- Зависимости идут только вниз: core → shared → world → actors → systems → run → present → app (`tools/layers.txt`, подслои — `tools/sublayers.txt`). Вверх — свой сигнал, `Callable` из `setup()`, реестр, заявка `Offer`.
- Базовый класс (`Enemy`, `Player`, `WeaponBase`, `CharacterVisual`, `Actor`) наследников и частные системы не знает.
- Игра интерфейсом не управляет: она шлёт сигнал, интерфейс подписывается сам и держит `RunLive` и `DrumLive`.
- Слова игрока — строки `game/text/strings.csv` с ключом по id вещи (`Strings.key_of`), числа в них — `Strings.fill`; надпись мира — `Strings.world` (русская на любом языке). Русская буква в строке кода — ошибка автомата (`russian-text`).
- Вид (меши, материалы, `Label3D`, телеграфы) — в `art/` или `*_look.gd`. Числа, урон и тайминги — в скрипте поведения.
- Случай в геймплее — только `RunState.rng(stream)`. Время — только через `WorldTime`.
- Задание, которое добавляет ярус, систему, автозагрузку или реестр, правит `docs/ARCHITECTURE.md` тем же коммитом. Новый `class_name` — в `tools/code_rules_classes.txt` тем же коммитом, `.uid` вместе с `.gd`.

## 3. Паттерны П1–П11 (§14)

- **П1. Часть с узким портом.** Часть держит своё состояние, получает контракт ядра или маленький порт, отвечает возвратом или своим сигналом. Имени класса хозяина в части нет.
- **П2. У факта один хозяин.** Забег — `RunState`, герой — его узел и `Health`, комната — `Arena` и `RoomLayout`, между забегами — `MetaStore`, числа — `Tuning` (модификатор снимает поставивший).
- **П3. Контракт на границе.** Тело в бою — `Actor`, герой — `Hero`, живой забег — `RunLive`, барабан для экрана — `DrumLive`; ответы — классы (`RoomInfo`, `RunSummary`, `ShotResult`).
- **П4. Данные вместо веток.** Отличия вещи — поля её строки (`RoleDef`, `ModuleDef`, `TierDef`, `BossDef`); система читает поля и имени вещи не знает.
- **П5. Эффект модуля и карты.** Контроллер строит порт `Shot` и зовёт `effect.cast(shot)`; итог — `ShotResult`. Центральный `match id` запрещён.
- **П6. Сигнал против вызова.** Вниз и своей части — типизированный вызов; вверх — свой сигнал или заявка. Сигнал шлёт только владелец. Шина `Events` — для фактов, которые слушают незнакомые системы.
- **П7. Инвариант через метод.** Здоровье меняют методы `Health` (`apply_hit`, `heal`, `set_max_hp`, `restore_to`, `drain`); перехват удара — список у `Health`.
- **П8. Тест на умолчаниях игры** — `.claude/rules/tests.md`.
- **П9. Ручка.** Умолчание — в `TUNING` владельца, свойство ручки — рядом с ней, баланс автора — в умолчаниях кода. Имя ручки в комментарии пишем, её число — нет.
- **П10. Свойство у вещи.** `Traits` в строке роли или в константе скрипта; за всех отвечает `Actor.has_trait(trait)`.
- **П11. Заявка и ответ.** Выбор игрока — `Offer` и один общий сигнал `offer_due`; показ — `StageCue`; комната босса — хуки `BossRoom`.

## 4. Запрещено: так — так нельзя

```gdscript
# Свойство у вещи. Список имён и проверка класса в чужом модуле запрещены (П10).
return not target.has_trait(Traits.BOSS_BODY)            # так: art/enemy_health_bar.gd
const BOSS_ROLES := [&"boss", &"brigade"]                 # нельзя: второй список «у кого это свойство»
if enemy is Brute: (enemy as Brute).armored_roll = ...    # нельзя: waves/wave_director.gd:922, общий спавнер знает роль
return FixerZone.holds_hero()                             # нельзя: drum/drum_controller.gd:332, барабан опрашивает статику врага

# Тип известен — зови метод. Рефлексия запрещена (§3.1).
port.scene.hero().teleport(arena.get_player_spawn())      # так: hero() возвращает Hero
if hero.has_method(&"teleport"): hero.call(&"teleport", at)   # нельзя: run/director/easter.gd:321
var elite: Variant = enemy.get(&"is_elite")               # нельзя: run/archive.gd:198, поле is_elite объявлено на Actor
waves.connect(&"enemy_spawned", _on_enemy_spawned)        # нельзя: run/run_log.gd:213; так — waves.enemy_spawned.connect(...)

# Чужое приватное: x._y только для self и super (§4.3).
b._state_left = b._state_total                            # нельзя: enemies/brute_leap.gd:57, часть пишет в хозяина
# так: enemies/enemy_flight.gd — часть держит своё состояние, видит хозяина как Actor, отвечает возвратом

# Состояние: у хозяина с тем же временем жизни (П2, §6.1).
static var _held: Dictionary = {}                         # нельзя: enemies/attack_tokens.gd:25, состояние боя в статике
layout.set_meta(RESIDENT_META, RESIDENT)                  # нельзя: rooms/event_room.gd:153, метаданные как канал состояния
# так: поле RoomLayout / RunState или объект комнаты, который умирает вместе с ней; static var — кэш, реестр, слот службы

# Поиск по дереву в тике запрещён (§11.2): get_nodes_in_group, find_child, get_node, $Узел в _process и в том, что он зовёт.
_heroes = GroupList.new(get_tree(), Groups.PLAYER)        # так: в _ready, art/enemy_health_bar.gd:168
var hero := _heroes.first() as Node3D                     # так: в тике читаем готовый список

# Граница файла: класс. Dictionary, Node, Node3D в сигнале и публичном API запрещены (§3.5, П3).
signal drum_fired(result: ShotResult)                     # так: autoload/events.gd:82
signal drum_fired(result: Dictionary)                     # нельзя
func setup(..., player: Node3D, waves: Node = null, ...)  # нельзя: run/run_log.gd:203, контракт Hero уже есть

# Ярус — данные. Сравнение level/tier с числом вне run/tiers*.gd запрещено (§2.3).
return rows if Tiers.def(level).base else Workforce.swap(rows)   # так: run/bosses/boss_room.gd:125
if run.level >= 2: ...                                    # нельзя

# Здоровье меняет только Health (П7).
health.apply_hit(hit)                                     # так
health.hp -= 10; health.changed.emit()                    # нельзя

# Путь к скрипту строкой — только строка реестра своего рода (правило path-edge).
CHANDELIER: "res://rooms/palace/chandelier.gd",           # так: rooms/room_things.gd, строка RoomThings.TABLE
const HUD_SCRIPT := "res://ui/game_hud.gd"                # нельзя: зависимость, которую не видят слои и циклы
```

Ещё запрещено:

- `load("res://….gd")` в обход графа; цепочка `extends "res://…"` ради деления файла; `RefCounted` или `Object` как тип поля (скрипт без `class_name` типизируется константой `preload`).
- Ветка или функция игры «для тестов»: проверка `headless`, ручка-выключатель под `TestCase`, `has_signal` «на случай заглушки». Заглушка наследует контракт.
- Поведение по имени ручки (`key.contains("damage")`); ручка-вариант (`*/on`, `*/mode`…) без записи в `tools/knob_variants.txt`; наличие карты через ручку-флаг — спрашивай `run.has_card(id)`.
- Глобальные `randf()` и `randi()` в геймплее; `x.signal.emit()` чужого объекта; новый сигнал одного врага на шине `Events`.
- Материал, созданный в бою: материалы редких эффектов постоянные и прогреваются при сборке комнаты (§11.1).
- В комментариях — история заданий, цитаты, пути в `.logs/`. Комментарий по-английски объясняет «почему» и ссылается на правило (§7.1).

## 5. Размер (§4)

Размер — сигнал. Файл больше 700 строк кода или функция больше 60 — в отчёте среза список обязанностей файла. Функция больше 80 — ошибка автомата без исключений. Файл больше 1000 — ошибка, пока lead не внёс его в `tools/code_rules_exceptions.txt` с `why: <одна обязанность>`. Делить можно только по ответственности: выделенная часть забирает своё состояние и тему (П1). Темы и состояния нет — код остаётся в классе.

## 6. Перед коммитом

`python tools/code_rules.py --fast` по своим файлам — 0 ошибок; вся таблица `--scorecard --base <файл таблицы «до»>` — ни одна строка не выросла (§0.5); протокол коммита — `.claude/rules/process.md`.
