## §8ф.3-4 with §8ф.7 the roof's fight in the run: the core and its three antennas are the room's; the core calls one
## horde wave at a time, never past 12 alive; its fall drops every enemy of the roof, counts the pass and wins the
## run - unless the choice of §8х holds it (hold_roof, finish_roof).
extends TestCase

const SOURCE := &"test_roof_fight"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const MAIN_SCENE := preload("res://main.tscn")
const C := &"creep"
const B := &"brute"
const S := &"support"
const T := &"shooter"
const HeroStub := preload("res://tests/stubs/hero_stub.gd")
## The roof's boss's room (§8ф): its core's calls and the roof's count.
const ROOF_ROOM := preload("res://run/bosses/roof_room.gd")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: CharacterBody3D
var _ended: Array[RunSummary] = []
var _fell: Array[Dictionary] = []
var _event: Array[RoofFall] = []
var _scene: Node


## No psychosis ladder (psychosis/ladder 0): this file's own numbers at a psychosis level; the ladder's steps are test_psychosis_ladder58's.
## The roof's fight from its first frame, no entrance (roof/intro 0): the entrance is test_roof_show's.
func pinned() -> Dictionary:
	return {&"psychosis/ladder": 0.0, &"roof/intro": 0.0}


func cleanup() -> void:
	# The real scene first, at once (as test_tiers').
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	for connection: Dictionary in Events.roof_core_fell.get_connections():
		if connection["callable"].get_object() == self:
			Events.roof_core_fell.disconnect(connection["callable"])
	if tree != null:
		tree.paused = false
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A run on the roof: its stairs' E taken, the roof's fight begun.
func _on_the_roof(seed: int) -> void:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"wave/clear_beat", 0.0)
	MetaPerks.open_tier(3)
	_arena = Arena.new()
	add_node(_arena)
	var stub := HeroStub.new()
	_player = stub
	add_node(stub)
	stub.position = Vector3(0.0, 0.0, 6.0)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		C: StubEnemy.make_scene(C, "Крип"),
		B: StubEnemy.make_scene(B, "Громила"),
		S: StubEnemy.make_scene(S, "Поддержка"),
		T: StubEnemy.make_scene(T, "Стрелок"),
		Roles.JUMPER: StubEnemy.make_scene(Roles.JUMPER, "Прыгун"),
		Roles.KAMIKAZE: StubEnemy.make_scene(Roles.KAMIKAZE, "Камикадзе"),
		Roles.SHOCK: StubEnemy.make_scene(Roles.SHOCK, "Стахановец"),
		# §8яв.2: tier 2's workers in its waves - stubs too.
		Roles.LOADER: StubEnemy.make_scene(Roles.LOADER, "Погрузчик"),
		Roles.WELDER: StubEnemy.make_scene(Roles.WELDER, "Сварщик"),
		Roles.INSPECTOR: StubEnemy.make_scene(Roles.INSPECTOR, "Контролёр ОТК"),
		Roles.FIXER: StubEnemy.make_scene(Roles.FIXER, "Наладчик"),
	}
	_director.setup(_arena, stub, _waves, scenes)
	_ended = []
	_fell = []
	_event = []
	_director.run_ended.connect(func(summary: RunSummary) -> void: _ended.append(summary))
	_director.core_fell.connect(func(passes: int, _breakthroughs: int, light: Vector3, hatch: Vector3) -> void:
		_fell.append({"passes": passes, "light": light, "hatch": hatch}))
	Events.roof_core_fell.connect(_on_event)
	_director.begin(seed)
	await physics_frames(3)
	check(_director.on_stairs() and _director.on_roof(), "control: the roof's stairs")
	RunSteps.answer_finds(_director)
	_director.basement_talk().exit_asked.emit()
	await RunSteps.room_built(_director)
	check_eq(_director.state, RunDirector.State.FIGHT, "control: the roof's fight")


func _on_event(fall: RoofFall) -> void:
	_event.append(fall)


## §8ф.7: the roof's enemies alive - its waves', those on their way in too; the core and its antennas not counted.
func _alive() -> int:
	return _waves.pending_count() + _waves.get_enemies().filter(func(enemy: Node3D) -> bool:
		return is_instance_valid(enemy) and not (enemy is HouseCore or enemy is RoofAntenna)).size()


## The roof's boss's room in progress (its rules: the core's calls, the roof's count).
func _roof() -> ROOF_ROOM:
	return _director.services.bosses.room() as ROOF_ROOM


func _roof_parts() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for enemy in _waves.get_enemies():
		if enemy is HouseCore or enemy is RoofAntenna:
			out.append(enemy)
	return out


func test_the_core_and_its_antennas_are_the_room_s() -> bool:
	await _on_the_roof(2301)
	var core := _director.house_core()
	check(core != null, "§8ф.2 the core")
	check_eq(core.standing().size(), 3, "§8ф.2 three antennas")
	check_eq(_roof_parts().size(), 4, "§8ф.7 all in the room's count (enemies for the drum)")
	for index in RoofRoom.ANTENNAS.size():
		var spot := _arena.to_global(Vector3(RoofRoom.ANTENNAS[index].x, 0.0, RoofRoom.ANTENNAS[index].y))
		check(core.standing()[index].global_position.distance_to(spot) < 0.05, "antenna %d at its spot" % index)
	# Its first wave down: the fight goes on (the core and the antennas stand).
	for enemy in _waves.get_enemies():
		if not (enemy is HouseCore or enemy is RoofAntenna):
			(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
	await physics_frames(6)
	check_eq(_director.state, RunDirector.State.FIGHT, "§8ф.7 between the waves: still the fight")
	check(_waves.alive_count() > 0, "the drum's enemies there")
	return true


func test_the_core_calls_one_wave_at_a_time_twelve_at_most() -> bool:
	_knob(&"roof/wave_sec", 0.5)
	_knob(&"roof/beam_sec", 999.0)
	await _on_the_roof(2302)
	var first := _alive()
	check(first > 0 and first <= 12, "§8ф.7 the first wave, its way in counted: %d" % first)
	var most := first
	var core := _director.house_core()
	if first >= 9:
		check_eq(core.waves_called, 0, "the roof full: the core calls nobody yet")
	for step in 120:
		await physics_frames(6)
		most = maxi(most, _alive())
		if core.waves_called >= 1:
			break
		# The roof's enemies down as they come: room for the core's next wave.
		if step >= 10:
			for enemy in _waves.get_enemies():
				if not (enemy is HouseCore or enemy is RoofAntenna):
					(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(9999.0, HitInfo.KIND_MELEE))
	check(most <= 12, "§8ф.7 never past 12 alive: %d" % most)
	check(core.waves_called >= 1, "the room made: the core called a wave: %d" % core.waves_called)
	# The roof full: a call sends nobody.
	Tuning.add_modifier(SOURCE, &"roof/alive_max", Tuning.Op.SET, float(_alive()))
	check_eq(_roof().call_wave(), 0, "§8ф.7 the roof full: the next wave waits")
	return true


func test_the_core_s_fall_drops_the_roof_counts_the_pass_and_wins_the_run() -> bool:
	_knob(&"roof/fall_sec", 0.3)
	await _on_the_roof(2303)
	var passes := MetaStore.passes()
	var core := _director.house_core()
	for antenna in core.standing():
		antenna.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	var others: Array[Node3D] = []
	for step in 200:
		await physics_frames(2)
		others.clear()
		for enemy in _waves.get_enemies():
			if not (enemy is HouseCore or enemy is RoofAntenna):
				others.append(enemy)
		if not others.is_empty() and _waves.pending_count() == 0:
			break
	check(not others.is_empty(), "control: enemies on the roof")
	var kills := _director.run.kills
	# §8х.1: an ending chosen - the story's next pass brings nothing and holds no roof, so the roof's
	# time wins the run (a breakthrough's scene holds it: test_passes21, test_qa_cutscene19).
	MetaStore.set_ending(MetaStore.ENDING_WAKE)
	core.hurtbox.take_hit(HitInfo.make(99999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(2)
	check_eq(_fell.size(), 1, "§8ф.4 core_fell")
	check_eq(_event.size(), 1, "Events.roof_core_fell")
	check_eq(MetaStore.passes(), passes + 1, "§8ф.4 the pass counted")
	if not _fell.is_empty():
		check_eq(int(_fell[0].get("passes", 0)), passes + 1, "its info: the passes")
		check(_fell[0].has("light") and _fell[0].has("hatch"), "its info: the two spots")
	for enemy in others:
		check(not is_instance_valid(enemy) or (enemy.get_node(^"Health") as Health).is_dead(), "§8х.10 every enemy of the roof drops")
	check_eq(_director.run.kills, kills + 1, "the core the hero's kill, the dropped ones none")
	check_eq(_director.state, RunDirector.State.CLEARED, "the roof quiet")
	check(get_tree_nodes(RoofBeam.GROUP).is_empty(), "no beam")
	await seconds(0.5)
	check_eq(_director.state, RunDirector.State.VICTORY, "§8ф.4 the run won")
	check_eq(_ended.size(), 1, "run_ended")
	return true


func test_hold_roof_keeps_the_run_till_finish_roof() -> bool:
	_knob(&"roof/fall_sec", 0.2)
	await _on_the_roof(2304)
	_director.core_fell.connect(func(_passes: int, _breakthroughs: int, _light: Vector3, _hatch: Vector3) -> void: _director.hold_roof())
	var core := _director.house_core()
	for antenna in core.standing():
		antenna.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(3)
	core.hurtbox.take_hit(HitInfo.make(99999.0, HitInfo.KIND_DRUM, _player))
	await seconds(0.5)
	check_eq(_director.state, RunDirector.State.CLEARED, "§8х held: no win by the time")
	check(_ended.is_empty(), "no run_ended")
	var spots := _director.roof_spots()
	check(spots.has("light") and spots.has("hatch"), "§8х.10 the roof's two spots")
	_director.finish_roof(&"stay")
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.VICTORY, "finish_roof: won")
	check_eq(_director.roof_end(), &"stay", "how it ended")
	return true


## The run's record of the roof says the core fell, as any boss's room does of its own; till then it is not won.
func test_the_record_of_the_roof_says_the_core_fell() -> bool:
	await _on_the_roof(2306)
	var record := RunLog.new()
	add_node(record)
	record.setup(_director, null, _player)
	check(not _roof_won(record), "the core stands: not won")
	var core := _director.house_core()
	for antenna in core.standing():
		antenna.hurtbox.take_hit(HitInfo.make(9999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(3)
	core.hurtbox.take_hit(HitInfo.make(99999.0, HitInfo.KIND_DRUM, _player))
	await physics_frames(2)
	check_eq(_fell.size(), 1, "control: the core fell")
	check(_roof_won(record), "won")
	_director.finish_roof(&"stay")
	await physics_frames(2)
	check_eq(_director.state, RunDirector.State.VICTORY, "control: the run won")
	check(_roof_won(record), "won in the finished run's too")
	check_eq(_director.run.bosses_won, 1, "one boss, counted once")
	return true


## What the playtest's file says of the room in progress, the last one: its boss fell.
static func _roof_won(record: RunLog) -> bool:
	return PlaytestExport.summary(record.snapshot())["rooms"][-1]["boss_won"]


## The stairs' «ОТДЫХ: ...» caption ends at the stairs.
func test_the_stairs_rest_caption_ends_at_the_stairs() -> bool:
	_knob(&"run/tiers", 2.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	MetaPerks.open_tier(3)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2305)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var overlay: RunOverlay = _scene.get(&"overlay")
	check(director.on_stairs() and director.on_roof(), "control: the roof's stairs")
	check_eq(overlay.hud.get_room_text(), "Лестница на крышу", "§8ф the stairs' line")
	check(overlay.hud.shot_caption.shown_text().begins_with("ОТДЫХ"), "control: the rest's caption: %s" % overlay.hud.shot_caption.shown_text())
	RunSteps.answer_finds(director)
	director.basement_talk().exit_asked.emit()
	await RunSteps.room_built(director)
	check_eq(director.run.room, 1, "the roof")
	check(not overlay.hud.shot_caption.shown_text().begins_with("ОТДЫХ"), "the rest's caption ended at the stairs: %s" % overlay.hud.shot_caption.shown_text())
	check(overlay.hud.get_room_text().begins_with("Крыша"), "§8ф the roof's line: %s" % overlay.hud.get_room_text())
	return true


func get_tree_nodes(group: StringName) -> Array[Node]:
	return tree.get_nodes_in_group(group)
