## Extension probe «a new room» (docs/tasks/112_target_plan.md §1.5; docs/engineering.md §14 П4, П8): a stand-in room
## with a thing of its own is built and fought in through the extension point alone. Green means, with no file of the
## game edited:
## 1. the room is one row of the forms' registry (its family: its forms, its layout's function, its look), added at run
##    time through the registry's own entry (RoomForms.add) and taken out after; its own thing is one row of the room
##    things' registry by kind (RoomThings.add; its script under tests/extension/), not a new field of RoomLayout;
## 2. its id goes into a tier's pool at run time (Tiers.add_place: TierDef.pools); on the game's defaults the plan draws
##    it once the pool's other places are had (the run's used places), the arena
##    builds it with its thing (the builder names no family: no PalaceRooms.build, no prefix t2_/t3_/t4_, no `if
##    is_auditorium` in a look), a wave fights in it and its doors open when it is cleared.
## Owner: step 4 (the rooms' registry, the things by kind, the tier's dress as TierDef's field).
extends TestCase

const ROOM := &"probe_room"
const THING := &"probe_thing"
const THING_SCRIPT := "res://tests/extension/probe_thing.gd"
const ProbeThing := preload("res://tests/extension/probe_thing.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
const SOURCE := &"test_extension_room"
const LOG_DIR := "user://test_extension_room"
const FORMS: Array[StringName] = [ROOM]
## Where the room lays its thing (room XZ).
const THING_AT := Vector2(2.0, -1.0)

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _log: RunLog


## The run straight into tier 1's rooms: the basement's way out is a rule of its own, not this room's.
func pinned() -> Dictionary:
	return {&"run/basement": 0.0}


func cleanup() -> void:
	RoomForms.remove(FORMS)
	RoomThings.remove(THING)
	Tiers.remove_place(1, ROOM)
	if is_instance_valid(_log):
		_log.free()
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	if DirAccess.dir_exists_absolute(LOG_DIR):
		for file in DirAccess.get_files_at(LOG_DIR):
			DirAccess.remove_absolute(LOG_DIR.path_join(file))
		DirAccess.remove_absolute(LOG_DIR)


## The probe's layout: the house's open room's walls and ways under its own id, and its thing.
static func _make(form: StringName, mirrored: bool) -> RoomLayout:
	var layout := RoomForms.make(&"open", mirrored)
	layout.id = StringName(String(form) + (AssemblyPicks.MIRRORED if mirrored else ""))
	layout.add_thing(THING, {"at": Vector2(-THING_AT.x, THING_AT.y) if mirrored else THING_AT})
	return layout


func _build() -> void:
	for key: StringName in [&"wave/spawn_telegraph", &"wave/clear_beat"]:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, 0.0)
	_arena = add_node(Arena.new()) as Arena
	var player := add_node(HeroStub.new(100000.0)) as HeroStub
	_waves = add_node(WaveDirector.new()) as WaveDirector
	_director = add_node(RunDirector.new()) as RunDirector
	var scenes: Dictionary[StringName, PackedScene] = {RunDirector.BOSS: StubEnemy.make_scene(RunDirector.BOSS, "Трёхликая")}
	for role: StringName in [Roles.CREEP, Roles.BRUTE, Roles.SUPPORT, Roles.SHOOTER, Roles.JUMPER, Roles.KAMIKAZE]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(_arena, player, _waves, scenes)
	_log = RunLog.new()
	_log.directory = LOG_DIR
	add_node(_log)
	_log.setup(_director, null, player, _waves)


## The pools' other places of tier 1 had already (both versions): the next fighting room draws the probe.
func _others_had() -> void:
	for path: StringName in Tiers.PATHS:
		for template in RoomTemplates.tier_pool(path, 1):
			if template != ROOM:
				for mirrored: bool in [false, true]:
					_director.run.tier_used[TierPlan.room_key(template, mirrored)] = true


func _clear_room() -> bool:
	for step in 900:
		if _director.state != RunDirector.State.FIGHT:
			return true
		for enemy in _waves.get_enemies():
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE))
		await physics_frames(2)
	return false


func _next_door() -> bool:
	RunSteps.answer_finds(_director)
	for step in 120:
		for door in _arena.get_doors():
			if door.is_open():
				door.entered.emit(door.kind)
				await physics_frames(3)
				return true
		await physics_frames(1)
	return false


func _probe_thing() -> ProbeThing:
	for child in _arena.get_node(^"Geometry").get_children():
		if child is ProbeThing:
			return child as ProbeThing
	return null


func test_a_new_room_is_built_with_its_thing_and_fought_in() -> bool:
	RoomThings.add(THING, THING_SCRIPT)
	RoomForms.add(FORMS, _make, "", true)
	Tiers.add_place(1, ROOM)
	check(RoomTemplates.tier_pool(Tiers.STAIRS, 1).has(ROOM), "control: the tier's pool has it")
	_build()
	await frames(1)
	_director.begin(112041)
	await physics_frames(3)
	var met := false
	for step in 12:
		if _director.state == RunDirector.State.FIGHT:
			if String(_arena.layout.id).trim_suffix(AssemblyPicks.MIRRORED) == String(ROOM):
				met = true
				break
			check(await _clear_room(), "control: room %d cleared" % _director.run.room)
		_others_had()
		if not await _next_door():
			break
	check(met, "the plan drew the room once the pool's other places were had")
	if not met:
		return true
	var mirrored := String(_arena.layout.id).ends_with(AssemblyPicks.MIRRORED)
	var thing := _probe_thing()
	check(thing != null, "the arena built its thing by its kind's row")
	if thing != null:
		var at := Vector2(-THING_AT.x, THING_AT.y) if mirrored else THING_AT
		check_eq(thing.position, Vector3(at.x, 0.0, at.y), "the thing set from its entry")
	for step in 300:
		if not _waves.get_enemies().is_empty():
			break
		await physics_frames(1)
	check(not _waves.get_enemies().is_empty(), "a wave fights in it")
	for door in _arena.get_doors():
		check(not door.is_open(), "its doors shut while it fights")
	check(await _clear_room(), "the room cleared")
	var opened := false
	for step in 120:
		RunSteps.answer_finds(_director)
		for door in _arena.get_doors():
			opened = opened or door.is_open()
		if opened:
			break
		await physics_frames(1)
	check(opened, "its doors open when it is cleared")
	return true
