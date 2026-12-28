## The teacher's notebook in a run (TeacherTasks' rules, §8л.12-13): counts the tasks active this run (fixed at the
## shelter's door) and does the perks the run has taken. RunDirector's node. No class_name:
## preload("res://run/teacher_run.gd").
extends Node

const RunLive := preload("res://run/run_live.gd")
## «Разминка»'s modifier.
const DEZHURNY_SOURCE := &"perk_dezhurny"

var _director: RunLive
## () -> TierPlan: the plan of the tier under way (setup; RunDirector.plan), null with none.
var _plan_of: Callable = Callable()
var _player: Hero
var _controller: DrumController
var _health: Health
## The tasks counted this run (fixed at the shelter's door, RunDirector.lay_meta).
var _active: Array[StringName] = []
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
## §8яу.23: the fighting rooms cleared in a row at psychosis TeacherTasks.PSY_TEST+ (§8яу.41).
var _hot_rooms: int = 0
## The kills of the drum's last shot so far, and «Отличник»'s wait (s).
var _shot_kills: int = 0
var _otlichnik_left: float = 0.0


## Its knobs (the notebook's, TeacherTasks.TUNING) in F1 from the first frame.
static func register() -> void:
	TeacherTasks.register()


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


## Whose run: the live run (the upgrades taken), the plan of its tier asked of `plan_of` (() -> TierPlan) and the
## hero.
func setup(director: RunLive, player: Hero, plan_of: Callable) -> void:
	_director = director
	_plan_of = plan_of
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
	_active = TeacherTasks.active_ids()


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
	return _director != null and _director.run != null and (_director.run.upgrades.get(perk, 0) as int) > 0


## `id` is done, if it is counted this run: kept, the caption, the record.
func _done(id: StringName) -> void:
	if not _active.has(id):
		return
	_active.erase(id)
	if not MetaStore.add_task_done(id):
		return
	Events.teacher_task_done.emit(id, TeacherTasks.text_of(id))
	Events.meta_changed.emit()


## An enemy killed by a hit of the drum's shot (Guards.is_drum_shot: not a
## blow taken as a shot, not a passive's) - one more of the last shot's kills; the
## second - the lesson, and «Отличник» charges the drum (F) at once, once in
## `perk/teacher/otlichnik_every` at most.
func _count_shot_kill(hit: HitInfo) -> void:
	if hit == null or hit.source != _player or not Guards.is_drum_shot(hit):
		return
	_shot_kills += 1
	if _shot_kills != TeacherTasks.SHOT_KILLS:
		return
	_done(TeacherTasks.LESSON_ARMOR)
	if _has(TeacherTasks.OTLICHNIK) and _otlichnik_left <= 0.0 and is_instance_valid(_controller):
		if _controller.cut_cooldown(INF) > 0.0:
			_otlichnik_left = TeacherTasks.tuned(&"perk/teacher/otlichnik_every")


## §8яу.23: an overclocked chamber's shot (a module's; Q or F) - the lesson;
## «Конспект» slows those within perk/teacher/notes_radius. Any module's shot
## begins a count of its kills anew.
func _on_drum_fired(result: ShotResult) -> void:
	if result.outcome != Drum.OUT_MODULE:
		return
	_shot_kills = 0
	if not result.overclocked:
		return
	_done(TeacherTasks.LESSON_CURSED)
	if not _has(TeacherTasks.KONSPEKT) or not is_instance_valid(_player) or not is_inside_tree():
		return
	var radius := TeacherTasks.tuned(&"perk/teacher/notes_radius")
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		var enemy := node as Enemy
		if enemy == null or enemy.is_queued_for_deletion() or enemy.health == null or enemy.health.is_dead():
			continue
		var gap := Vector2(enemy.global_position.x - _player.global_position.x, enemy.global_position.z - _player.global_position.z).length()
		if gap <= radius:
			enemy.slow(TeacherTasks.tuned(&"perk/teacher/konspekt_sec"), TeacherTasks.tuned(&"perk/teacher/konspekt_slow"))


## §8яу.23: «Поставь перепрошитый модуль» - an augment taken into the drum overclocked
## («Синтез», overclocked always, too).
func _on_augment_taken(id: StringName, _offered: Array[StringName], _chamber: int, _replaced: StringName) -> void:
	if id != &"" and is_instance_valid(_controller) and _controller.drum.is_overclocked(id):
		_done(TeacherTasks.LESSON_PSY40)


## §8яяг.14: a run has one chamber and it comes in plain - a card overclocks it («Перепрошивка», the psych's first): the
## lesson counts it at the next room's door.
func _note_overclocked() -> void:
	if is_instance_valid(_controller) and _controller.drum.module_ids().any(_controller.drum.is_overclocked):
		_done(TeacherTasks.LESSON_PSY40)


## «Утилизатор»'s count (§8б.11): the room's danger or a pit took an enemy the
## hero sent there - the hazards' task, «Техника безопасности». Not a kamikaze's blast,
## not a push of someone else's.
func _on_enemy_died(enemy: Actor, hit: HitInfo) -> void:
	if hit == null or not is_instance_valid(_player) or enemy == null:
		return
	_count_shot_kill(hit)
	if hit.tag != HitInfo.TAG_SHAFT and not EnvTarget.is_env_tag(hit.tag):
		return
	if hit.source != _player or not [HitInfo.KIND_MELEE, HitInfo.KIND_THROW, HitInfo.KIND_DRUM].has(hit.kind):
		return
	_hazard_ids[enemy.get_instance_id()] = true
	if _hazard_ids.size() >= TeacherTasks.HAZARDS_NEEDED:
		_done(TeacherTasks.DRILL_HAZARDS)
	if _has(TeacherTasks.SHPARGALKA):
		_player.give_dash_charges(roundi(TeacherTasks.tuned(&"perk/teacher/shpargalka_charges")))


func _on_room_started(info: RoomInfo) -> void:
	_hazard_ids.clear()
	_room_sec = 0.0
	_in_fight_room = info.fight
	Tuning.remove_modifiers(DEZHURNY_SOURCE)
	_dezhurny_left = 0.0
	_start_dezhurny()
	_track_vent(info)
	_note_overclocked()


## «Разминка» in a fighting room: the cut for what is left of its first seconds.
func _start_dezhurny() -> void:
	if not _in_fight_room or not _has(TeacherTasks.DEZHURNY):
		return
	var left := TeacherTasks.tuned(&"perk/teacher/dezhurny_sec") - _room_sec
	if left <= 0.0:
		return
	Tuning.remove_modifiers(DEZHURNY_SOURCE)
	Tuning.add_modifier(DEZHURNY_SOURCE, MetaPerks.TAKEN, Tuning.Op.MUL, maxf(1.0 - TeacherTasks.tuned(&"perk/teacher/dezhurny_cut"), 0.0))
	_dezhurny_left = left


## An upgrade taken in the middle of a room (RunDirector: a choice, «Фора», a
## grant): a perk that acts by the room acts in what is left of it.
func on_upgrade_taken(id: StringName) -> void:
	if id == TeacherTasks.DEZHURNY and _dezhurny_left <= 0.0:
		_start_dezhurny()


## The vents' task (§8л.12): every fighting room of one segment of the
## vents (the first one too), the hero's health never down in it.
func _track_vent(info: RoomInfo) -> void:
	var plan := _plan()
	if _director == null or _director.run == null or plan == null:
		return
	if not info.fight or info.path != Tiers.VENT:
		return
	var room := info.tier_room
	var start := _segment_start(plan, room)
	if start == _vent_segment:
		return
	_vent_segment = start
	_vent_clean = true
	_vent_left.clear()
	for index in plan.segment(start):
		if Tiers.FIGHTING.has(plan.rooms[index]["type"]):
			_vent_left.append(index + 1)


## The plan of the tier under way (setup's plan_of); null with none.
func _plan() -> TierPlan:
	return _plan_of.call() as TierPlan if _plan_of.is_valid() else null


## The index of the first room of the segment room `room` (from 1) is in, on `plan`.
func _segment_start(plan: TierPlan, room: int) -> int:
	var rooms: Array = plan.rooms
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
			_done(TeacherTasks.DRILL_VENT)
		_vent_segment = -1


## §8яу.23: a fighting room cleared at psychosis TeacherTasks.PSY_TEST+ counts, one under
## it starts the count anew; TeacherTasks.TEST_ROOMS in a row - the test.
func _count_hot_room() -> void:
	if not _in_fight_room or not is_instance_valid(_controller):
		return
	_hot_rooms = _hot_rooms + 1 if _controller.psychosis_total() >= TeacherTasks.PSY_TEST - 0.001 else 0
	if _hot_rooms >= TeacherTasks.TEST_ROOMS:
		_done(TeacherTasks.TEST_BOSS70)


func _on_health_changed(hp: float, _max_hp: float) -> void:
	if _hp_seen >= 0.0 and hp < _hp_seen - 0.0001:
		_vent_clean = false
	_hp_seen = hp


## Rules §8м.2 (§8м-vent): a hit into «Броня» is damage for the vents' task too -
## else 45 armour full in every room would make the drill all but free.
func _on_damaged(hit: HitInfo) -> void:
	if hit != null and hit.armor_taken > 0.0:
		_vent_clean = false
