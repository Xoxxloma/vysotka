## Rules §8яа.1-6 with §8яа.8а (task 22, D-073; the lead's §8яа.5): psychosis
## with a floor. No base of the modules; a shot +3 (a handmade one's +5), the
## cursed +12, a misfire 0; a phantom killed nothing (task 44: phantom_kill 0; the
## knob's -3 never under the floor); any rest
## and the stairs to the floor; the breakdown over - to the floor, the floor +10;
## the tiers' floors 0/10, the roof's 20; every boss down - to the floor; a new
## run (a death) - the floor 0. psychosis/floor_mode 0: the old rules.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const PHANTOM_SCENE := preload("res://enemies/phantom_creep.tscn")
const SOURCE := &"test_psychosis_floor"

var _player: Player
var _controller: DrumController
var _loop: PsychosisLoop
var _scene: Node


func cleanup() -> void:
	# The main scene out first: a knob put back under it would restart its run.
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _stage(floor_mode: float = 1.0) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/start_accumulated", 0.0], [&"psychosis/gain_scale", 1.0], [&"drum/cooldown", 0.01],
			[&"psychosis/floor_mode", floor_mode], [&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
		_knob(row[0], row[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_loop = rig.psychosis
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true


func _total() -> float:
	return _controller.psychosis_total()


## The chamber `chamber` under the hammer, fired by the strong strike (charged).
func _shoot_at(chamber: int) -> Dictionary:
	_controller.drum.hammer = chamber
	_controller.set(&"_cooldown_left", 0.0)
	return _controller.strike_shot()


## `id` put into chamber 1 and fired.
func _shoot(id: StringName) -> Dictionary:
	_controller.install(1, id)
	return _shoot_at(1)


func test_no_base_and_the_shots_grow_it() -> bool:
	_stage()
	_controller.install(2, &"chain")
	_controller.install(3, &"ram")
	check_eq(_controller.drum.module_at(3), &"ram", "control: «Таран» in chamber 3")
	check_near(_total(), 0.0, "§8яа.1 no base of the modules: 0 with two installed", 0.001)
	var before := _total()
	var out := _shoot_at(2)
	if out["outcome"] == DrumController.STRIKE_SHOT:
		check_near(_total() - before, 3.0, "§8яа.2 a shot +3", 0.001)
	else:
		check(false, "control: the shot fired (%s)" % out["outcome"])
	before = _total()
	out = _shoot_at(3)
	if out["outcome"] == DrumController.STRIKE_SHOT:
		check_near(_total() - before, 5.0, "§8яа.8а a handmade one's +5", 0.001)
	return true


func test_the_cursed_twelve_and_a_misfire_nought() -> bool:
	_stage()
	var drum := _controller.drum
	drum.sealed = false
	drum.glitch_loaded = true
	drum.hammer = drum.black_chamber()
	var before := _total()
	_controller.set(&"_cooldown_left", 0.0)
	var out := _controller.strike_shot()
	check_eq(out["outcome"], DrumController.STRIKE_CURSED, "control: the cursed shot")
	check_near(_total() - before, 12.0, "§8яа.2 the cursed +12", 0.001)
	_controller.relieve_psychosis(100.0)
	# A passive chamber: a misfire, nothing.
	var passive := StringName()
	for id in ModuleDb.ids():
		var def := ModuleDb.get_def(id)
		if def != null and def.passive:
			passive = id
			break
	if passive != &"":
		before = _total()
		out = _shoot(passive)
		check_eq(out["outcome"], DrumController.STRIKE_MISFIRE, "control: a passive misfire")
		check_near(_total(), before, "§8яа.2 a misfire: 0", 0.001)
	return true


func test_the_floor_relief_rest_breakdown_boss() -> bool:
	_stage()
	_controller.set_psychosis_total(60.0)
	check_near(_controller.raise_floor_to(20.0), 20.0, "control: the floor 20")
	# A phantom killed: nothing (task 44, §8в: psychosis/phantom_kill 0 - the author:
	# psychosis unfelt, the phantoms put it out themselves); at the knob's old -3,
	# never under the floor.
	var phantom := PHANTOM_SCENE.instantiate() as Node3D
	add_node(phantom)
	Events.enemy_died.emit(phantom, HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check_near(_total(), 60.0, "§8яа.3 (task 44) a phantom killed: nothing", 0.001)
	Tuning.add_modifier(SOURCE, &"psychosis/phantom_kill", Tuning.Op.SET, 3.0)
	Events.enemy_died.emit(phantom, HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check_near(_total(), 57.0, "§8яа.3 at the knob's 3: -3", 0.001)
	_controller.set_psychosis_total(21.0)
	Events.enemy_died.emit(phantom, HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check_near(_total(), 20.0, "§8яа.3 never under the floor", 0.001)
	_controller.set_psychosis_total(50.0)
	Events.enemy_died.emit(phantom, HitInfo.make(10.0, HitInfo.KIND_DRUM, null, Vector3.ZERO, 0.0, ModuleEffects.CURSED_TAG))
	check_near(_total(), 50.0, "§8яб.7а a phantom the cursed chamber killed: nothing", 0.001)
	# Any rest, the one before the boss too, and the boss: to the floor.
	_controller.set_psychosis_total(70.0)
	_controller.relieve_rest(false)
	check_near(_total(), 20.0, "§8яа.3 a rest: to the floor", 0.001)
	_controller.set_psychosis_total(70.0)
	_controller.relieve_rest(true)
	check_near(_total(), 20.0, "§8яа.5 the rest before the boss too", 0.001)
	_controller.set_psychosis_total(70.0)
	_controller.clear_psychosis()
	check_near(_total(), 20.0, "§8яа.5 a boss down: to the floor", 0.001)
	# The breakdown over: to the floor, the floor +10.
	_controller.set_psychosis_total(100.0)
	_controller.after_breakdown()
	check_near(_controller.psychosis_floor(), 30.0, "§8яа.4 the breakdown: the floor +10")
	check_near(_total(), 30.0, "and psychosis at it", 0.001)
	# A new run (a death): the floor 0.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	_controller.setup(rng)
	check_near(_controller.psychosis_floor(), 0.0, "§8яа.1 a new run: the floor 0")
	return true


func test_the_breakdown_s_end_through_the_loop() -> bool:
	_stage()
	_knob(&"psychosis/breakdown_sec", 0.3)
	_controller.raise_floor_to(10.0)
	_controller.set_psychosis_total(100.0)
	await physics_frames(3)
	check(_loop.is_breaking(), "control: the breakdown at 100")
	await seconds(0.6)
	check(not _loop.is_breaking(), "control: over")
	check_near(_controller.psychosis_floor(), 20.0, "§8яа.4 the floor 10 + 10", 0.001)
	check_near(_total(), 20.0, "psychosis to the floor", 0.001)
	return true


func test_the_old_rules_by_the_floor_mode_0() -> bool:
	_stage(0.0)
	_controller.install(2, &"chain")
	var before := _total()
	_shoot_at(2)
	check_near(_total(), before, "floor_mode 0: a shot adds nothing", 0.001)
	_controller.set_psychosis_total(60.0)
	_controller.relieve_rest(false)
	check_near(_total(), 60.0 - 60.0 * PsychosisLoop.tuned(&"psychosis/rest_share"), "the rest's share", 0.01)
	check_near(_controller.psychosis_floor(), 0.0, "no floor")
	return true


func test_the_tiers_floors_through_the_director() -> bool:
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	_knob(&"psychosis/floor_mode", 1.0)
	_knob(&"run/tiers", 2.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2903)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var drum: DrumController = _scene.get(&"drum")
	check(drum.floor_on(), "control: the loop's psychosis with a floor")
	check_near(drum.psychosis_floor(), PsychosisLoop.tuned(&"psychosis/floor_t1"), "§8яа.5 tier 1's floor: 0")
	director.call(&"_enter_tier", 2)
	await physics_frames(2)
	check_near(drum.psychosis_floor(), 10.0, "§8яа.5 tier 2's floor: 10")
	check(drum.psychosis_total() >= 10.0, "psychosis lifted to it")
	check_near(PsychosisLoop.tuned(&"psychosis/floor_roof"), 20.0, "§8яа.5 the roof's: 20")
	return true


func test_the_floor_is_the_code_s_default() -> bool:
	# No knob of this test's: what the tests before it left (QA's legacy pins put back).
	check_eq(PsychosisLoop.tuned(&"psychosis/floor_mode"), 1.0, "§8яа psychosis with a floor - the default, whatever a test before pinned")
	check_eq(Tuning.f(&"psychosis/base_normal", -1.0), 0.0, "§8яа.1 no base - the default")
	return true
