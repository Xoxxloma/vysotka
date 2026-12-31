## §8яа.1-6 with §8яа.8а (D-073) psychosis with a floor: no base of the modules; §8яу.4, §8яу.7 a plain shot nothing,
## an overclocked one +10, a passive's misfire 0 (§8яу.4а); §8яу.8 the floor capped; a phantom killed nothing; a rest
## takes 10, never under the floor; a breakdown's end to the floor (+10 after it); a tier and the roof raise no floor;
## a run with no ampoule says nothing of it; a new run 0.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const PHANTOM_SCENE := preload("res://enemies/phantom_creep.tscn")
const SOURCE := &"test_psychosis_floor"
const HelpView := preload("res://ui/help_view.gd")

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
	MetaPerks.clear()
	Input.action_release(&"ampoule")
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	for row: Array in [[&"psychosis/start_accumulated", 0.0], [&"psychosis/gain_scale", 1.0], [&"drum/cooldown", 0.01],
			[&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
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
	return _controller.loop_shot()


## `id` put into chamber 1 and fired.
func _shoot(id: StringName) -> Dictionary:
	_controller.install(1, id)
	return _shoot_at(1)


func test_no_base_and_only_overclocked_shots_grow_it() -> bool:
	_stage()
	_controller.install(2, &"chain")
	_controller.install(3, &"ram")
	check_eq(_controller.drum.module_at(3), &"ram", "control: «Таран» in chamber 3")
	check_near(_total(), 0.0, "§8яа.1 no base of the modules: 0 with two installed", 0.001)
	var out := _shoot_at(2)
	check_eq(out["outcome"], DrumController.LOOP_SHOT, "control: the shot fired")
	check_near(_total(), 0.0, "§8яу.7 a plain shot: nothing", 0.001)
	_shoot_at(3)
	check_near(_total(), 0.0, "§8яу.7 a handmade one's plain shot: nothing too", 0.001)
	_controller.drum.overclock(&"chain")
	out = _shoot_at(2)
	check_eq(out["outcome"], DrumController.LOOP_SHOT, "control: the overclocked one fired")
	check_near(_total(), PsychosisLoop.tuned(&"psychosis/overclock_shot"), "§8яу.4 an overclocked shot +10", 0.001)
	check_near(PsychosisLoop.TUNING[&"psychosis/overclock_shot"], 10.0, "§8яу.4 its knob 10", 0.0001)
	var before := _total()
	out = _shoot(&"heartburst")
	check_eq(out["outcome"], DrumController.LOOP_SHOT, "control: «Синтез» fired")
	check(_controller.drum.is_overclocked(&"heartburst"), "§8яу.3 «Синтез» overclocked always")
	check_near(_total() - before, 10.0, "§8яу.3 «Синтез» +10 (its overclock), once", 0.001)
	return true


func test_a_passive_s_misfire_never_costs_psychosis() -> bool:
	_stage()
	# §8яу.51: a drum with no firing chamber - F fires the passive one.
	_controller.drum.setup_augments(ModuleDb.NONE, [&"nozzle"] as Array[StringName])
	var before := _total()
	var out := _shoot_at(0)
	check_eq(out["outcome"], DrumController.LOOP_MISFIRE, "control: a passive misfire")
	check_near(_total(), before, "§8яу.4 a plain passive's misfire: 0", 0.001)
	check(not _controller.drum.overclock(&"nozzle"), "§8яу.4а (task 64.5) a passive one is never overclocked")
	out = _shoot_at(0)
	check_eq(out["outcome"], DrumController.LOOP_MISFIRE, "control: it misfires again")
	check_near(_total(), before, "§8яу.4а its misfire: 0 still", 0.001)
	return true


## §8яу.8: a breakdown and an ampoule never lift the floor over `psychosis/floor_max` 60.
func test_the_floor_never_over_60() -> bool:
	_stage()
	_knob(&"psychosis/ampoules", 1.0)
	check_near(PsychosisLoop.TUNING[&"psychosis/floor_max"], 60.0, "§8яу.8 task 60.10: its knob 60")
	_controller.raise_floor_to(55.0)
	_controller.set_psychosis_total(100.0)
	check_near(_controller.after_breakdown(), 5.0, "§8яу.8 the breakdown lifts it 5, to 60", 0.001)
	check_near(_controller.psychosis_floor(), 60.0, "§8яу.8 the floor 60, not 65")
	_controller.after_breakdown()
	check_near(_controller.psychosis_floor(), 60.0, "§8яу.8 a breakdown at 60: stays 60")
	_controller.set_psychosis_total(80.0)
	check(_controller.use_ampoule(), "control: the ampoule pricked")
	check_near(_controller.psychosis_floor(), 60.0, "§8яу.8 the ampoule at 60: stays 60")
	check_near(_total(), 60.0, "psychosis to the floor", 0.001)
	return true


func test_the_floor_relief_rest_breakdown() -> bool:
	_stage()
	_controller.set_psychosis_total(60.0)
	check_near(_controller.raise_floor_to(20.0), 20.0, "control: the floor 20")
	# A phantom killed: nothing (§8в: psychosis/phantom_kill 0 - else the phantoms would put
	# psychosis out themselves); at -3, never under the floor.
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
	# A rest takes its share, never under the floor.
	_controller.set_psychosis_total(70.0)
	check_near(_controller.relieve_rest(10.0), 10.0, "§8яа.3 a rest of 10 takes 10", 0.001)
	check_near(_total(), 60.0, "70 -> 60", 0.001)
	_controller.set_psychosis_total(24.0)
	check_near(_controller.relieve_rest(10.0), 4.0, "§8яа.3 at 24 over a floor of 20 it takes 4", 0.001)
	check_near(_total(), 20.0, "never under the floor", 0.001)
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


func test_the_tiers_floors_through_the_director() -> bool:
	_knob(&"run/tiers", 2.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 2903)
	_scene = (load("res://main.tscn") as PackedScene).instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director: RunDirector = _scene.get(&"director")
	var drum: DrumController = _scene.get(&"drum")
	check(drum.floor_on(), "control: the loop's psychosis with a floor")
	check_near(drum.psychosis_floor(), 0.0, "§8яа.5 tier 1: no floor")
	drum.set_psychosis_total(50.0)
	director.services.rooms.enter_tier(2)
	await physics_frames(2)
	check(director.on_stairs(), "control: the stairs")
	check_near(drum.psychosis_floor(), 0.0, "§8яа.5 tier 2 raises no floor")
	check_near(drum.psychosis_total(), 50.0, "the stairs leave psychosis as it was")
	return true


## The game gives no ampoule, and the doctor's «Сброс» and «Стабилизатор» bring none: the key does nothing and says
## nothing, the scale has no row of it, the help no section.
func test_a_run_with_no_ampoule_says_nothing_of_it() -> bool:
	MetaStore.set_steps(&"purge", 1)
	MetaStore.set_steps(&"stabilizer", 2)
	_stage()
	MetaPerks.apply()
	_controller.input_enabled = true
	_controller.set_psychosis_total(60.0)
	var bar := PsychosisBar.new()
	bar.size = Vector2(360.0, 90.0)
	add_node(bar)
	bar.bind(_controller)
	var refused: Array[StringName] = []
	_controller.ampoule_refused.connect(func(reason: StringName) -> void: refused.append(reason))
	await seconds(0.4)
	check(not _controller.has_ampoules() and _controller.ampoules_left() == 0, "none, with «Сброс» bought too")
	check(not _controller.can_use_ampoule(), "none to prick (the first hint waits for this)")
	Input.action_press(&"ampoule")
	await physics_frames(3)
	Input.action_release(&"ampoule")
	await physics_frames(2)
	check_near(_total(), 60.0, "the key: psychosis as it was", 0.001)
	check(refused.is_empty(), "and no word of it: %s" % [refused])
	check_eq(bar.ampoule_text(), "", "no row of it by the scale")
	var help := HelpView.new()
	add_node(help)
	await frames(1)
	var at := HelpView.SECTIONS.find(&"AMPOULE")
	check(not help.button(at).visible, "no section of it in the help")
	check(help.button(0).visible, "control: the others listed")
	return true

