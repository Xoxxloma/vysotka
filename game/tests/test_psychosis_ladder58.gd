## Rules §8яу.36-47 (task 58): the psychosis ladder - its steps at 20 / 40 / 60 / 80
## of psychosis whole, piling up, moved by «Порог»; `psychosis/ladder` 0 as before;
## «Резвые» (walk ×1.15 from 40), «Злые» (damage ×1.15 from 60), «Без передышки»
## (pauses ×0.67 from 80, a phantom of every 4th killed, never of a phantom), no
## windup shorter, the boss only «Злые»; the phantoms 1, 2, 1, 2 by waves; the
## false zones (no damage, 3 m off a real one, none in a boss's room); the strong
## glitches and the scrap ×1.5 from 60; the floor never at 60; «Шум» on the boards;
## the mark 70 gone (§8яу.41); the run's log (§8яу.46). The rig as Stage.add_drum lays it.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const LADDER := preload("res://drum/psychosis_ladder.gd")
const LOG_PART := preload("res://run/run_log_ladder.gd")
const SOURCE := &"test_psychosis_ladder58"

var _player: Player
var _controller: DrumController
var _loop: PsychosisLoop
var _ladder: Node


## A stand-in for the room's waves: what it was asked to stand up.
class FakeWaves extends RoomWaves:
	var spawned: Array[Vector3] = []
	## What spawn_at() answers: a body of its own, freed with it.
	var body := Node3D.new()

	func _ready() -> void:
		add_to_group(Groups.WAVE_DIRECTORS)
		add_child(body)

	func spawn_at(_scene: PackedScene, at: Vector3) -> Node3D:
		spawned.append(at)
		return body


## A stand-in for the director: the room's type.
class FakeDirector extends Node:
	var type: StringName = Tiers.FIGHT

	func _ready() -> void:
		add_to_group(Groups.RUN_DIRECTOR)

	func room_type() -> StringName:
		return type


func pinned() -> Dictionary:
	return {&"psychosis/ladder": 1.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"psychosis/start_accumulated", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_loop = rig.psychosis
	_ladder = LADDER.of(_player.get_tree())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	_controller.setup(rng)
	_controller.combat_active = true


## Psychosis at `total`, the ladder's step taken at once (its tick).
func _at(total: float) -> void:
	_controller.set_psychosis_total(total)
	_ladder.call(&"_physics_process", 0.0)


func _creep(at: Vector3 = Vector3(4.0, 0.0, 0.0)) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = at
	add_node(creep)
	return creep


func test_the_knobs_are_the_rules() -> bool:
	var knobs := {
		&"psychosis/ladder": 1.0, &"psychosis/step_noise": 20.0, &"psychosis/step_double": 40.0,
		&"psychosis/step_swap": 60.0, &"psychosis/step_lie": 80.0, &"ladder/haste": 1.15,
		&"ladder/angry": 1.15, &"ladder/rest": 0.67, &"ladder/lie_every": 6.0, &"ladder/ghost_every": 4.0,
		&"ladder/lie_gap": 3.0, &"ladder/noise_sec": 1.5, &"ladder/noise_every": 3.0, &"ladder/caption_sec": 2.0,
		&"ladder/psych_cards": 1.05,
	}
	for key: StringName in knobs:
		check_near(Tuning.default_of(key) if Tuning.has_key(key) else float(LADDER.TUNING.get(key, Psychosis.DEFAULTS.get(key, -1.0))), knobs[key], "§8яу.36-45 `%s`" % key, 0.0001)
	# §8яу.41: the mark 70 gone - its phantoms' knobs, «Мания» and «Инерция» at 60.
	for gone: StringName in [&"psychosis/phantoms_70_min", &"psychosis/phantoms_70_max", &"psychosis/phantom_shooter"]:
		check(not PsychosisLoop.TUNING.has(gone), "§8яу.41 no `%s`" % gone)
	check_near(preload("res://run/psych_effects.gd").TUNING[&"mania/from"], 60.0, "§8яу.41 «Мания» (mania/from) 60")
	check_near(Strike.TUNING[&"strike/berserk_from"], 60.0, "§8яу.41 «Инерция» from 60")
	check_near(TeacherTasks.PSY_TEST, 60.0, "§8яу.41 the test: three rooms at 60+")
	# §8яу.43's «the floor never at «Подмена»» undone by the author (task 60.10: «дно психоза 60»).
	check_near(PsychosisLoop.TUNING[&"psychosis/floor_max"], Psychosis.DEFAULTS[&"psychosis/step_swap"], "task 60.10: floor_max at the step 60")
	return true


func test_the_steps_by_psychosis_whole_piling_up() -> bool:
	_stage()
	check(_ladder != null and _ladder.is_in_group(Groups.PSYCHOSIS_LADDER), "the ladder's node in its group")
	var changes: Array = []
	_ladder.connect(&"step_changed", func(step: int, was: int) -> void: changes.append([step, was]))
	var want := {0.0: 0, 19.0: 0, 20.0: 1, 39.0: 1, 40.0: 2, 59.0: 2, 60.0: 3, 79.0: 3, 80.0: 4, 100.0: 4}
	for total: float in want:
		_at(total)
		check_eq(int(_ladder.call(&"step")), want[total], "§8яу.36 psychosis %d: step %d" % [roundi(total), want[total]])
		check_eq(LADDER.now(), want[total], "the enemies' hooks read the same step")
	check_eq(changes[0], [1, 0], "step_changed(1, 0) at 20")
	# The floor in psychosis whole: a floor of 40 holds «Двоение».
	_controller.set_psychosis_total(0.0)
	_controller.call(&"_floor_to", 40.0)
	_ladder.call(&"_physics_process", 0.0)
	check_eq(int(_ladder.call(&"step")), 2, "§8яу.36 the floor 40: «Двоение» (counted from nought, the floor in it)")
	return true


func test_the_threshold_perk_moves_all_four() -> bool:
	MetaStore.set_steps(&"threshold", 2)
	var shift := MetaPerks.threshold_shift()
	check(shift > 0.0, "control: «Порог» bought moves the thresholds (%.0f)" % shift)
	check_eq(Psychosis.thresholds(), [20.0 + shift, 40.0 + shift, 60.0 + shift, 80.0 + shift] as Array[float], "§8яу.36 «Порог» moves all four")
	check_eq(Psychosis.step_of(20.0 + shift - 1.0), 0, "under the first moved: none")
	check_eq(Psychosis.step_of(80.0 + shift), 4, "the fourth moved")
	return true


func test_off_as_before() -> bool:
	Tuning.set_value(&"psychosis/ladder", 0.0)
	_stage()
	_at(90.0)
	check_eq(int(_ladder.call(&"step")), 0, "§8яу.36 ladder 0: no step")
	var creep := _creep()
	check_near(creep.pace(), 1.0, "no «Резвые»")
	check_near(creep.tune(&"creep/damage"), 8.0, "no «Злые»")
	check_near(creep.rest_scale(), 1.0, "no «Без передышки»")
	var seen := {}
	for i in 200:
		seen[_loop.phantom_scenes().size()] = true
	check(seen.has(3) and seen.has(4) and seen.size() == 2, "as before: 3 or 4 at 70+: %s" % [seen.keys()])
	_controller.set_psychosis_total(65.0)
	check_eq(_loop.glitch_level(), 1, "as before: 65 the light glitches")
	check_near(PsychosisLoop.scrap_scale_of(65.0), 1.25, "as before: the scrap ×1.25 under 70")
	return true


func test_the_enemies_by_the_steps() -> bool:
	_stage()
	var creep := _creep()
	var windup := creep.tune(&"creep/windup")
	_at(30.0)
	check_near(creep.pace(), 1.0, "under 40: its walk as ever")
	_at(40.0)
	check_near(creep.pace(), 1.15, "§8яу.38 «Резвые» from 40: walk ×1.15")
	check_near(creep.tune(&"creep/damage"), 8.0, "40: damage as ever")
	_at(60.0)
	check_near(creep.tune(&"creep/damage"), 8.0 * 1.15, "§8яу.39 «Злые» from 60: damage ×1.15")
	check_near(creep.rest_scale(), 1.0, "60: pauses as ever")
	_at(80.0)
	check_near(creep.rest_scale(), 0.67, "§8яу.40 «Без передышки» from 80: pauses ×0.67")
	check_near(creep.pace(), 1.15, "the steps pile up: «Резвые» at 80")
	check_near(creep.tune(&"creep/windup"), windup, "§8яу.38 no windup shorter on any step")
	creep.make_elite()
	check_near(creep.tune(&"creep/damage"), 8.0 * 1.15 * Tuning.f(&"elite/damage_scale", 1.3), "an elite: both")
	check_near(Enemy.damage_scale_of(null), 1.15, "what an enemy leaves behind and the Brigade's: «Злые»")
	# §8яу.42: the boss himself only «Злые» - the Trio, the Brigade's workers, the Host, the roof's core.
	var boss := Boss.new()
	boss.role = Boss.ROLE
	check_near(boss.tune(&"boss/cook/ladle_damage"), Boss.TUNING[&"boss/cook/ladle_damage"] * 1.15, "§8яу.42 the boss: «Злые»")
	check_near(boss.tune(&"boss/glitch_damage"), Boss.TUNING[&"boss/glitch_damage"], "what hurts her no more for it")
	for body: Enemy in [boss, BrigadeWorker.new(), Host.new(), HouseCore.new()]:
		check_near(body.pace(), 1.0, "§8яу.42 %s: its walk as ever" % body.role)
		check_near(body.rest_scale(), 1.0, "§8яу.42 %s: its pauses as ever" % body.role)
		body.free()
	return true


func test_the_steps_follow_their_knobs_live() -> bool:
	_stage()
	var creep := _creep()
	_at(80.0)
	Tuning.add_modifier(SOURCE, &"ladder/haste", Tuning.Op.SET, 1.3)
	Tuning.add_modifier(SOURCE, &"ladder/angry", Tuning.Op.SET, 1.5)
	Tuning.add_modifier(SOURCE, &"ladder/rest", Tuning.Op.SET, 0.5)
	check_near(creep.pace(), 1.3, "§8яу.38 ladder/haste changed on the step: its walk at once")
	check_near(creep.tune(&"creep/damage"), 8.0 * 1.5, "§8яу.39 ladder/angry: its damage at once")
	check_near(creep.rest_scale(), 0.5, "§8яу.40 ladder/rest: its pauses at once")
	return true


func test_out_of_the_loop_the_enemies_as_ever() -> bool:
	_stage()
	var creep := _creep()
	_at(80.0)
	check_near(creep.pace(), 1.15, "control: «Резвые» at 80")
	_loop.get_parent().remove_child(_loop)
	check_near(creep.pace(), 1.0, "the ladder gone: its walk as ever")
	check_near(creep.tune(&"creep/damage"), 8.0, "its damage as ever")
	check_near(creep.rest_scale(), 1.0, "its pauses as ever")
	check_near(Enemy.damage_scale_of(null), 1.0, "and the Brigade's")
	_loop.free()
	return true


func test_a_phantom_of_every_fourth_killed() -> bool:
	_stage()
	var waves := FakeWaves.new()
	add_node(waves)
	_at(70.0)
	var creep := _creep()
	for i in 4:
		Events.enemy_died.emit(creep, HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check(waves.spawned.is_empty(), "under 80: none")
	_at(85.0)
	var phantom := _creep(Vector3(-3.0, 0.0, 0.0))
	phantom.set_meta(Phantom.META, true)
	for i in 8:
		Events.enemy_died.emit(phantom, HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check(waves.spawned.is_empty(), "§8яу.40 a phantom never leaves one")
	for i in 3:
		Events.enemy_died.emit(creep, HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check(waves.spawned.is_empty(), "three killed: none yet")
	Events.enemy_died.emit(creep, HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check_eq(waves.spawned.size(), 1, "§8яу.40 the 4th killed leaves a phantom")
	check(waves.spawned.size() == 1 and waves.spawned[0].distance_to(creep.global_position) < 0.01, "where it died")
	for i in 4:
		Events.enemy_died.emit(creep, HitInfo.make(1.0, HitInfo.KIND_MELEE, _player))
	check_eq(waves.spawned.size(), 2, "the 8th too")
	return true


func test_the_phantoms_one_two_by_waves() -> bool:
	_stage()
	_at(30.0)
	check(_loop.phantom_scenes().is_empty(), "under 40: none")
	_at(50.0)
	var sizes: Array[int] = []
	for i in 5:
		var scenes := _loop.phantom_scenes()
		sizes.append(scenes.size())
		check(scenes.all(func(scene: PackedScene) -> bool: return scene.resource_path == Phantom.SCENE_CREEP), "no shooter")
	check_eq(sizes, [1, 2, 1, 2, 1] as Array[int], "§8яу.38 1, 2, 1, 2 by waves, no chance")
	Events.tier_room_started.emit({"fight": true, "type": Tiers.FIGHT})
	check_eq(_loop.phantom_scenes().size(), 1, "a new room: its first wave 1")
	_at(95.0)
	var high: Array[int] = []
	for i in 4:
		high.append(_loop.phantom_scenes().size())
	check_eq(high, [2, 1, 2, 1] as Array[int], "§8яу.41 no 3-4 at 70+: the same turns")
	return true


func test_glitches_and_scrap_from_60() -> bool:
	_stage()
	var want := {30.0: [0, 1.0], 45.0: [1, 1.25], 65.0: [2, 1.5], 85.0: [2, 1.5]}
	for total: float in want:
		_at(total)
		check_eq(_loop.glitch_level(), want[total][0], "§8яу.39 psychosis %d: glitch level %d" % [roundi(total), want[total][0]])
		check_near(_controller.scrap_scale(), want[total][1], "§8яу.41 psychosis %d: the scrap ×%.2f" % [roundi(total), want[total][1]])
	return true


func test_the_false_zones() -> bool:
	_stage()
	var director := FakeDirector.new()
	add_node(director)
	_player.global_position = Vector3.ZERO
	var creep := _creep(Vector3(12.0, 0.0, 0.0))
	_at(70.0)
	_ladder.call(&"_tick_lies", 7.0)
	check(_player.get_tree().get_nodes_in_group(LADDER.LIE_GROUP).is_empty(), "under 80: none")
	_at(85.0)
	_ladder.call(&"_tick_lies", 5.9)
	check(_player.get_tree().get_nodes_in_group(LADDER.LIE_GROUP).is_empty(), "§8яу.40 not before its 6 s")
	_ladder.call(&"_tick_lies", 0.2)
	var zones := _player.get_tree().get_nodes_in_group(LADDER.LIE_GROUP)
	check_eq(zones.size(), 1, "§8яу.40 a false zone every 6 s")
	var zone := zones[0] as Node3D if not zones.is_empty() else null
	check(zone != null and zone.global_position.distance_to(_player.global_position) <= 3.01, "by the hero")
	check(zone != null and float(zone.get(&"radius")) > 0.0 and float(zone.get(&"life")) > 0.0, "the contract: radius, life")
	var red := zone.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node is Telegraph and node.visible) if zone != null else []
	check_eq(red.size(), 1, "§8яу.40 drawn as a red zone of a blow")
	var hp := _player.health.hp
	await seconds(1.2)
	check_near(_player.health.hp, hp, "§8яу.40 no damage")
	check(not is_instance_valid(zone), "gone after its life")
	# Not within 3 m of a real zone: a creep's circle on the hero leaves it no place.
	var real := creep.make_telegraph()
	real.show_circle(Vector3.ZERO, 1.5, 0.5)
	check(_ladder.call(&"lay_lie") == null, "§8яу.40 never within 3 m of a real zone")
	real.show_circle(Vector3(12.0, 0.0, 0.0), 1.5, 0.5)
	var far := _ladder.call(&"lay_lie") as Node3D
	check(far != null, "a real zone far off: it is laid")
	if far != null:
		var gap := far.global_position.distance_to(Vector3(12.0, 0.0, 0.0)) - 1.5 - float(far.get(&"radius"))
		check(gap >= 3.0 - 0.15, "§8яу.40 3 m off it: %.2f" % gap)
	real.visible = false
	# A boss's room: none.
	for node in _player.get_tree().get_nodes_in_group(LADDER.LIE_GROUP):
		node.free()
	director.type = Tiers.BOSS
	_ladder.call(&"_tick_lies", 7.0)
	check(_player.get_tree().get_nodes_in_group(LADDER.LIE_GROUP).is_empty(), "§8яу.40 none in a boss's room")
	return true


func test_the_noise_on_the_boards() -> bool:
	_stage()
	var line := "ВЫХОДЫ ЗАКРЫТЫ"
	var stuttered := LADDER.stutter(line)
	check(stuttered != line and stuttered.length() > line.length(), "§8яу.37 a line stutters: %s" % stuttered)
	check_eq(LADDER.stutter(line), stuttered, "the same line, the same stutter (no chance)")
	var board := LedBoard.new()
	board.length = 2.0
	add_node(board)
	_at(10.0)
	check_eq(board.call(&"_noisy", line), line, "under 20: the line as it is")
	_at(25.0)
	var shown: Array[String] = []
	for i in 3:
		shown.append(String(board.call(&"_noisy", line)))
	check_eq(shown[0], stuttered, "§8яу.37 20+: it stutters")
	check(shown[2] != stuttered and board.is_noise_shown(), "§8яу.37 the 3rd change: a false line (%s)" % shown[2])
	board.call(&"_tick_noise", 1.4)
	check(board.is_noise_shown(), "for 1.5 s")
	board.call(&"_tick_noise", 0.2)
	check(not board.is_noise_shown() and board.shown == stuttered, "then the true line back")
	return true


func test_the_step_sounds_and_captions() -> bool:
	_stage()
	var sounds: Array[StringName] = []
	var captions: Array[String] = []
	var on_sfx := func(id: StringName, _at_point: Vector3) -> void: sounds.append(id)
	var on_caption := func(text: String, _kind: StringName, _sec: float) -> void: captions.append(text)
	Events.sfx.connect(on_sfx)
	Events.caption_requested_for.connect(on_caption)
	_at(25.0)
	_at(5.0)
	_at(25.0)
	Events.sfx.disconnect(on_sfx)
	Events.caption_requested_for.disconnect(on_caption)
	check_eq(sounds, [LADDER.UP_SOUND, LADDER.DOWN_SOUND, LADDER.UP_SOUND] as Array[StringName], "§8яу.44 up, down, up: their sounds")
	check_eq(captions.size(), 1, "§8яу.44 a step's caption once a run")
	return true


func test_the_runs_log() -> bool:
	_stage()
	var log := RunLog.new()
	var part := LOG_PART.new(log)
	part.begin_room()
	_at(45.0)
	part.tick(2.0)
	_at(85.0)
	part.tick(1.0)
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_MELEE, null))
	Events.psychosis_changed.emit(30.0, 0.0, 30.0)
	part.call(&"_on_ampoule")
	var room: Dictionary = part.room_record()
	check_eq(room["step_sec"], [0.0, 0.0, 2.0, 0.0, 1.0], "§8яу.46 seconds on each step")
	check_eq(room["step_damage"], [0.0, 0.0, 0.0, 0.0, 10.0], "§8яу.46 the hero's damage on each step")
	check_eq((room["ampoules"] as Array).size(), 1, "§8яу.46 an ampoule")
	check(room.has("lies") and room.has("lie_dashes"), "§8яу.46 the false zones")
	var end := part.run_record()
	check(end.has("end_step") and end.has("end_floor"), "§8яу.46 the step and the floor at the end")
	log.free()
	return true
