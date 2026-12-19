## The teacher's notebook (rules §8л.12-13, task 17): the tasks of the pages
## bought («Тетрадь»: 40 the first, 60 the second), up to `notebook/active` of
## them active at a time, in order; one done is kept in the meta file at once
## (a death after it takes nothing back), its perk joins the pool of upgrades
## from the next run on (the pool of a run is fixed at the shelter's door) and a
## page of lore opens at the teacher.
## The static part is the notebook for the screens (game-developer2's: pages,
## tasks, lore); a node of it in a run (RunDirector's) counts the active tasks
## and does what the perks taken in the run do:
##   - «Отличник» (task 65): a shot of the drum that killed two and more charges
##     the drum (F) at once, not oftener than once in `perk/teacher/otlichnik_every`;
##   - «Конспект» (§8яу.23): after an overclocked chamber's shot the enemies
##     within `perk/teacher/notes_radius` walk `perk/teacher/konspekt_slow` as
##     fast for `perk/teacher/konspekt_sec`;
##   - «Техника безопасности» (`shpargalka`; task 53: «Шпаргалка» renamed, the
##     author's word): an enemy the hero sent into the room's danger or a pit
##     (as «Утилизатор» counts it) gives a charge of the dash back;
##   - «Разминка» (`dezhurny`; task 53: «Дежурный» renamed): the first
##     `perk/teacher/dezhurny_sec` of every fighting room the damage taken times
##     1 − `perk/teacher/dezhurny_cut`;
##   - «Перемена» is no perk since task 67.2: the test of page 2 that opened it gives
##     +1 swap in a rest room a run (swap_bonus, run/rest_swaps.gd) - a save with it
##     done has its +1 so.
## §8л-tasks. Rules §8яу.23 (task 50): no cursed chamber - the lesson «Выстрели
## перепрошитой каморой», «Поставь перепрошитый модуль» for «Дойди до порога
## психоза 40», the test «Зачисти три комнаты подряд на психозе 60+»; their ids
## as they were, so what a save holds done stays done.
## Task 65 (the lead 16.12, the author: «тоже можно переделать»): the strong strike
## breaks an armour as a shot, so the lesson of the armour was the strike's too - its
## words now «Убей двоих врагов одним выстрелом барабана», its id `lesson_armor` kept
## (done in a save - done, «Отличник» open).
class_name TeacherTasks
extends Node

## Task 65: «Убей двоих врагов одним выстрелом барабана» (its old id, of the armour).
const LESSON_ARMOR := &"lesson_armor"
## §8яу.23: «Выстрели перепрошитой каморой», «Поставь перепрошитый модуль» (their old ids).
const LESSON_CURSED := &"lesson_cursed"
const LESSON_PSY40 := &"lesson_psy40"
const DRILL_HAZARDS := &"drill_hazards"
const DRILL_VENT := &"drill_vent"
## §8яу.23: «Зачисти три комнаты подряд на психозе 60+» (its old id, of 70+).
const TEST_BOSS70 := &"test_boss70"

const OTLICHNIK := &"otlichnik"
const KONSPEKT := &"konspekt"
const SHPARGALKA := &"shpargalka"
const DEZHURNY := &"dezhurny"

const LESSON := "урок"
const DRILL := "упражнение"
const TEST := "контрольная"

## The tasks of pages 1-2 in order (§8л.12): {id, page, kind, text, perk}.
const TASKS: Array[Dictionary] = [
	{"id": LESSON_ARMOR, "page": 1, "kind": LESSON, "text": "Убей двоих врагов одним выстрелом барабана", "perk": OTLICHNIK},
	{"id": LESSON_CURSED, "page": 1, "kind": LESSON, "text": "Выстрели перепрошитой каморой", "perk": KONSPEKT},
	{"id": LESSON_PSY40, "page": 1, "kind": LESSON, "text": "Поставь перепрошитый модуль", "perk": &""},
	{"id": DRILL_HAZARDS, "page": 2, "kind": DRILL, "text": "Отбрось трёх врагов в опасность за одну комнату", "perk": SHPARGALKA},
	{"id": DRILL_VENT, "page": 2, "kind": DRILL, "text": "Пройди вентиляцию без урона", "perk": DEZHURNY},
	{"id": TEST_BOSS70, "page": 2, "kind": TEST, "text": "Зачисти три комнаты подряд на психозе 60+", "perk": &""},
]
## Task 67.2 (the critic's): the tests whose «done» gives +1 swap in a rest room a run
## (page 3's test «Пройди ярус, не взяв ни одного улучшения здоровья», §8л.14, joins
## when its page is sold).
const SWAP_TESTS: Array[StringName] = [TEST_BOSS70]
## What such a test gives, where a task shows its perk (tasks()).
const SWAP_LINE := "+1 обмен улучшения на отдыхе"
## The perks (working names, §8л.13): title and the line of its card.
const PERKS: Dictionary[StringName, Array] = {
	OTLICHNIK: ["Отличник", "Выстрел, убивший двоих, сразу перезаряжает барабан. Не чаще раза в 4 с."],
	KONSPEKT: ["Конспект", "Перепрошитый выстрел замедляет врагов в 5 м вдвое на 3 с."],
	SHPARGALKA: ["Техника безопасности", "Враг, отброшенный в опасность, возвращает заряд рывка."],
	DEZHURNY: ["Разминка", "Входящий урон −50% первые 10 с каждой боевой комнаты."],
}
## The pages there are (§8л: 3-5 later) and those sold now.
const PAGES_ALL := 5
const PAGES_SOLD := 2
## The tasks of a page.
const PER_PAGE := 3
## Rules §8яу.23: the test's psychosis (whatever «Порог» moves) and its rooms in a row.
const PSY_TEST := 60.0
const TEST_ROOMS := 3
## The hazards' task: different enemies in one fighting room.
const HAZARDS_NEEDED := 3
## Task 65: the kills of one shot for the lesson and «Отличник».
const SHOT_KILLS := 2
const TUNING: Dictionary[StringName, float] = {
	&"notebook/active": 3.0,
	&"perk/teacher/konspekt_sec": 3.0,
	&"perk/teacher/konspekt_slow": 0.5,
	## §8яу.23: «Конспект»'s reach round the hero (the cursed one's blast was mod/cursed_radius).
	&"perk/teacher/notes_radius": 5.0,
	&"perk/teacher/shpargalka_charges": 1.0,
	&"perk/teacher/dezhurny_sec": 10.0,
	&"perk/teacher/dezhurny_cut": 0.5,
	## Task 65: «Отличник» charges the drum no oftener than once in this many seconds.
	&"perk/teacher/otlichnik_every": 4.0,
}
## «Разминка»'s modifier.
const DEZHURNY_SOURCE := &"perk_dezhurny"
## The lore page of each task (a stub, as the lines are, §8и.4).
## A page of lore whose words are not in the strings table yet (the fallback).
const LORE_TITLE := "Страница: %s"
const LORE_STUB := "…текст страницы о мире до катастрофы — скоро…"
## Plan 26, step 2 (scriptwriter's, c5fd196): the strings of a task `<ID>` (its id
## in capitals) - the teacher's note on it (§8н.3: his observation of the house,
## shown over the task) and its page of lore.
const NOTE_KEY := "TASK_NOTE_%s"
const LORE_TITLE_KEY := "LORE_%s_TITLE"
const LORE_TEXT_KEY := "LORE_%s_TEXT"

var _director: RunDirector
var _player: Node3D
var _controller: DrumController
var _health: Health
## The tasks counted this run (fixed at the shelter's door, RunDirector.lay_meta).
var _active: Array[StringName] = []
## The perks the run has taken (their effects): RunDirector.taken_upgrades().
var _hazard_ids: Dictionary = {}
var _hp_seen: float = -1.0
## The vents' task: the segment counted (its first room's index, -1 none), its
## fighting rooms not cleared yet, and whether the hero's health dropped in it.
var _vent_segment: int = -1
var _vent_left: Array[int] = []
var _vent_clean: bool = false
var _dezhurny_left: float = 0.0
## Seconds of the game in the room so far, and whether it is a fighting one.
var _room_sec: float = 0.0
var _in_fight_room: bool = false
## §8яу.23: the fighting rooms cleared in a row at psychosis 60+ (§8яу.41, task 58: was 70+).
var _hot_rooms: int = 0
## Task 65: the kills of the drum's last shot so far, and «Отличник»'s wait (s).
var _shot_kills: int = 0
var _otlichnik_left: float = 0.0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


# --- the notebook (static) ----------------------------------------------------------

## The pages: {bought, sellable, total} (§8л: 2 sold now of 5).
static func pages() -> Dictionary:
	return {"bought": mini(MetaStore.steps(&"notebook"), PAGES_ALL), "sellable": PAGES_SOLD, "total": PAGES_ALL}


static func task(id: StringName) -> Dictionary:
	for row in TASKS:
		if row["id"] == id:
			return row
	return {}


## The tasks of the pages bought, in order: {id, page, kind, text, note, perk,
## perk_id, state}; `note` the teacher's observation over it (note_of), `perk`
## its title ("" for none), `state` &"active", &"done" or &"queued" (§8л.12: up to
## `notebook/active` undone ones active, in order).
static func tasks() -> Array[Dictionary]:
	var bought := int(pages()["bought"])
	var done := MetaStore.tasks_done()
	var active := active_ids()
	var out: Array[Dictionary] = []
	for row in TASKS:
		if int(row["page"]) > bought:
			continue
		var id: StringName = row["id"]
		var perk: StringName = row["perk"]
		out.append({
			"id": id, "page": row["page"], "kind": row["kind"], "text": row["text"], "note": note_of(id),
			"perk": SWAP_LINE if SWAP_TESTS.has(id) else perk_title(perk), "perk_id": perk,
			"state": &"done" if done.has(id) else (&"active" if active.has(id) else &"queued"),
		})
	return out


## The ids of the tasks active now (the pause, the teacher's screen); none in a run on
## a preset (§8яс.24, §8яс.24а: its notebook is the preset's, the save's tasks untouched).
static func active_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if not MetaPerks.is_on() or MetaStore.preset_on():
		return out
	var bought := int(pages()["bought"])
	var done := MetaStore.tasks_done()
	var most := maxi(roundi(tuned(&"notebook/active")), 0)
	for row in TASKS:
		if out.size() >= most:
			break
		if int(row["page"]) <= bought and not done.has(row["id"]):
			out.append(row["id"])
	return out


## The active tasks as tasks() gives them.
static func active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in tasks():
		if row["state"] == &"active":
			out.append(row)
	return out


## The lore pages, one a task of pages 1-2: {id, open, title, text}; open once
## the task is done. Their words the strings table's (LORE_<ID>_TITLE, _TEXT);
## without them LORE_TITLE and LORE_STUB.
static func lore() -> Array[Dictionary]:
	var done := MetaStore.tasks_done()
	var out: Array[Dictionary] = []
	for row in TASKS:
		var id: StringName = row["id"]
		var upper := String(id).to_upper()
		out.append({
			"id": id, "open": done.has(id),
			"title": _string_or(LORE_TITLE_KEY % upper, LORE_TITLE % row["text"]),
			"text": _string_or(LORE_TEXT_KEY % upper, LORE_STUB),
		})
	return out


## Plan 26, step 2: the teacher's note on task `id` (TASK_NOTE_<ID>); "" for none.
static func note_of(id: StringName) -> String:
	return _string_or(NOTE_KEY % String(id).to_upper(), "")


## The words of `key` in the strings table, `fallback` when it has none.
static func _string_or(key: String, fallback: String) -> String:
	var words := Strings.of(StringName(key))
	return fallback if words.is_empty() or words == key else words


## The teacher's perks open now (their tasks done), in the order of the
## tasks; none while what is bought does not act (`meta/enabled` 0, §8л.8).
static func perks_open() -> Array[StringName]:
	var out: Array[StringName] = []
	if not MetaPerks.acts():
		return out
	var done := MetaStore.tasks_done()
	for row in TASKS:
		var perk: StringName = row["perk"]
		if perk != &"" and done.has(row["id"]):
			out.append(perk)
	return out


## Task 67.2: the swaps in a rest room a run the notebook gives - +1 a test of
## SWAP_TESTS done (all of them with «средняя прокачка», §8яс.24); none while what is
## bought does not act.
static func swap_bonus() -> int:
	if not MetaPerks.acts():
		return 0
	if MetaStore.preset_on():
		return SWAP_TESTS.size()
	var done := MetaStore.tasks_done()
	return SWAP_TESTS.filter(func(id: StringName) -> bool: return done.has(id)).size()


static func is_perk(id: StringName) -> bool:
	return PERKS.has(id)


static func perk_title(id: StringName) -> String:
	return PERKS[id][0] if PERKS.has(id) else ""


static func perk_line(id: StringName) -> String:
	return PERKS[id][1] if PERKS.has(id) else ""


# --- a run --------------------------------------------------------------------------

func _ready() -> void:
	name = "TeacherTasks"
	register()
	Events.drum_fired.connect(_on_drum_fired)
	Events.enemy_died.connect(_on_enemy_died)
	Events.tier_room_started.connect(_on_room_started)
	Events.room_cleared.connect(_on_room_cleared)


func _exit_tree() -> void:
	Tuning.remove_modifiers(DEZHURNY_SOURCE)


func _physics_process(delta: float) -> void:
	advance(delta)


## Whose run: the director (the tier, the upgrades taken) and the hero.
func setup(director: RunDirector, player: Node3D) -> void:
	_director = director
	_player = player
	if director != null and not director.augment_taken.is_connected(_on_augment_taken):
		director.augment_taken.connect(_on_augment_taken)
	_health = player.get_node_or_null(^"Health") as Health if player != null else null
	if _health != null and not _health.changed.is_connected(_on_health_changed):
		_health.changed.connect(_on_health_changed)
	if _health != null and not _health.damaged.is_connected(_on_damaged):
		_health.damaged.connect(_on_damaged)


## The run's drum (its charge for «Отличник», its psychosis at the boss's door).
func bind_drum(controller: DrumController) -> void:
	_controller = controller


## A run begins: nothing counted, no task active till the shelter's door.
func reset() -> void:
	_active.clear()
	_hazard_ids.clear()
	_vent_segment = -1
	_vent_left.clear()
	_vent_clean = false
	_dezhurny_left = 0.0
	_hot_rooms = 0
	_shot_kills = 0
	_otlichnik_left = 0.0
	Tuning.remove_modifiers(DEZHURNY_SOURCE)
	_hp_seen = _health.hp if _health != null else -1.0


## The shelter's door (RunDirector.lay_meta): the tasks this run counts.
func begin_run() -> void:
	_active = active_ids()


## The tasks this run counts.
func counted() -> Array[StringName]:
	return _active.duplicate()


## Moves the room's time and «Разминка» on by `delta` seconds of the game.
func advance(delta: float) -> void:
	if delta <= 0.0:
		return
	_room_sec += delta
	_otlichnik_left = maxf(_otlichnik_left - delta, 0.0)
	if _dezhurny_left <= 0.0:
		return
	_dezhurny_left = maxf(_dezhurny_left - delta, 0.0)
	if _dezhurny_left <= 0.0:
		Tuning.remove_modifiers(DEZHURNY_SOURCE)


## True while the run has taken perk `id` as an upgrade.
func _has(perk: StringName) -> bool:
	return _director != null and int(_director.taken_upgrades().get(perk, 0)) > 0


## `id` is done, if it is counted this run: kept, the caption, the record.
func _done(id: StringName) -> void:
	if not _active.has(id):
		return
	_active.erase(id)
	if not MetaStore.add_task_done(id):
		return
	Events.teacher_task_done.emit(id, String(task(id).get("text", "")))
	Events.meta_changed.emit()


## Task 65: an enemy killed by a hit of the drum's shot (Guards.is_drum_shot: not a
## blow taken as a shot, not a passive's) - one more of the last shot's kills; the
## second - the lesson, and «Отличник» charges the drum (F) at once, once in
## `perk/teacher/otlichnik_every` at most.
func _count_shot_kill(hit: HitInfo) -> void:
	if hit == null or hit.source != _player or not Guards.is_drum_shot(hit):
		return
	_shot_kills += 1
	if _shot_kills != SHOT_KILLS:
		return
	_done(LESSON_ARMOR)
	if _has(OTLICHNIK) and _otlichnik_left <= 0.0 and is_instance_valid(_controller):
		if _controller.cut_cooldown(INF, 0.0) > 0.0:
			_otlichnik_left = tuned(&"perk/teacher/otlichnik_every")


## §8яу.23: an overclocked chamber's shot (a module's; Q or F) - the lesson;
## «Конспект» slows those within perk/teacher/notes_radius. Task 65: any module's
## shot begins a count of its kills anew.
func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") != Drum.OUT_MODULE:
		return
	_shot_kills = 0
	if not bool(result.get("overclocked", false)):
		return
	_done(LESSON_CURSED)
	if not _has(KONSPEKT) or not is_instance_valid(_player) or not is_inside_tree():
		return
	var radius := tuned(&"perk/teacher/notes_radius")
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy := node as Enemy
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health == null or enemy.health.is_dead():
			continue
		var gap := Vector2(enemy.global_position.x - _player.global_position.x, enemy.global_position.z - _player.global_position.z).length()
		if gap <= radius:
			enemy.slow(tuned(&"perk/teacher/konspekt_sec"), tuned(&"perk/teacher/konspekt_slow"))


## §8яу.23: «Поставь перепрошитый модуль» - an augment taken into the drum overclocked
## («Синтез», overclocked always, too).
func _on_augment_taken(id: StringName, _offered: Array[StringName], _chamber: int, _replaced: StringName) -> void:
	if id != &"" and is_instance_valid(_controller) and _controller.drum.is_overclocked(id):
		_done(LESSON_PSY40)


## «Утилизатор»'s count (§8б.11): the room's danger or a pit took an enemy the
## hero sent there - the hazards' task, «Техника безопасности». Not a kamikaze's blast,
## not a push of someone else's.
func _on_enemy_died(enemy: Node3D, hit: HitInfo) -> void:
	if hit == null or not is_instance_valid(_player) or enemy == null:
		return
	_count_shot_kill(hit)
	if hit.tag != Enemy.SHAFT_TAG and not EnvTarget.is_env_tag(hit.tag):
		return
	if hit.source != _player or not [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM].has(hit.kind):
		return
	_hazard_ids[enemy.get_instance_id()] = true
	if _hazard_ids.size() >= HAZARDS_NEEDED:
		_done(DRILL_HAZARDS)
	if _has(SHPARGALKA) and _player.has_method(&"give_dash_charges"):
		_player.call(&"give_dash_charges", roundi(tuned(&"perk/teacher/shpargalka_charges")))


func _on_room_started(info: Dictionary) -> void:
	_hazard_ids.clear()
	_room_sec = 0.0
	_in_fight_room = bool(info.get("fight", false))
	Tuning.remove_modifiers(DEZHURNY_SOURCE)
	_dezhurny_left = 0.0
	_start_dezhurny()
	_track_vent(info)


## «Разминка» in a fighting room: the cut for what is left of its first seconds.
func _start_dezhurny() -> void:
	if not _in_fight_room or not _has(DEZHURNY):
		return
	var left := tuned(&"perk/teacher/dezhurny_sec") - _room_sec
	if left <= 0.0:
		return
	Tuning.remove_modifiers(DEZHURNY_SOURCE)
	Tuning.add_modifier(DEZHURNY_SOURCE, MetaPerks.TAKEN, Tuning.Op.MUL, maxf(1.0 - tuned(&"perk/teacher/dezhurny_cut"), 0.0))
	_dezhurny_left = left


## An upgrade taken in the middle of a room (RunDirector: a choice, «Фора», a
## grant): a perk that acts by the room acts in what is left of it.
func on_upgrade_taken(id: StringName) -> void:
	if id == DEZHURNY and _dezhurny_left <= 0.0:
		_start_dezhurny()


## The vents' task (§8л.12, 9730ca5): every fighting room of one segment of the
## vents (the first one too), the hero's health never down in it.
func _track_vent(info: Dictionary) -> void:
	if _director == null or _director.run == null or _director.run.tier == null:
		return
	if not bool(info.get("fight", false)) or info.get("path", &"") != TierPlan.VENT:
		return
	var room := int(info.get("tier_room", 0))
	var start := _segment_start(room)
	if start == _vent_segment:
		return
	_vent_segment = start
	_vent_clean = true
	_vent_left.clear()
	for index in _director.run.tier.segment(start):
		if TierPlan.FIGHTING.has(_director.run.tier.rooms[index]["type"]):
			_vent_left.append(index + 1)


## The index of the first room of the segment room `room` (from 1) is in.
func _segment_start(room: int) -> int:
	var rooms: Array = _director.run.tier.rooms
	var start := 0
	for index in range(0, mini(room - 1, rooms.size())):
		if rooms[index]["fork_after"]:
			start = index + 1
	return start


func _on_room_cleared() -> void:
	_count_hot_room()
	if _director == null or _director.run == null or _vent_segment < 0:
		return
	_vent_left.erase(_director.run.room)
	if _vent_left.is_empty():
		if _vent_clean:
			_done(DRILL_VENT)
		_vent_segment = -1


## §8яу.23 (the lead: «Дойди до босса с психозом 70+» cannot be done under the
## floor's cap of 50): a fighting room cleared at psychosis PSY_TEST+ counts, one under
## it starts the count anew; TEST_ROOMS in a row - the test.
func _count_hot_room() -> void:
	if not _in_fight_room or not is_instance_valid(_controller):
		return
	_hot_rooms = _hot_rooms + 1 if _controller.psychosis_total() >= PSY_TEST - 0.001 else 0
	if _hot_rooms >= TEST_ROOMS:
		_done(TEST_BOSS70)


func _on_health_changed(hp: float, _max_hp: float) -> void:
	if _hp_seen >= 0.0 and hp < _hp_seen - 0.0001:
		_vent_clean = false
	_hp_seen = hp


## Rules §8м.2 (§8м-vent): a hit into «Броня» is damage for the vents' task too -
## else 45 armour full in every room would make the drill all but free.
func _on_damaged(hit: HitInfo) -> void:
	if hit != null and hit.armor_taken > 0.0:
		_vent_clean = false
