## Rules §8яяг.12, 15: a run played in the real scene with its one chamber - what the choices and the shop make of it.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const RUN_SEED := 1250
const DRAWS := 200
const SOURCE := &"test_one_chamber_run"

var _scene: Node


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
	_scene = null
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	if tree != null:
		tree.paused = false
	super()


func _run(run_seed: int = RUN_SEED) -> RunDirector:
	(load("res://main.gd") as GDScript).set(&"pending_seed", run_seed)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	return _scene.get(&"director") as RunDirector


func _reflashes(run: RunState) -> int:
	var out := 0
	for seed_value in DRAWS:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		out += 1 if Styles.draw_upgrades(run, rng).has(&"overload") else 0
	return out


## The chamber's next level comes overclocked with it: no card of Псих held, and yet nothing is left for «Перепрошивка».
func test_no_reflash_of_a_chamber_its_level_reflashed() -> bool:
	# The levels open: a new game's first stage raises none.
	Tuning.add_modifier(SOURCE, &"meta/unlock_stage", Tuning.Op.SET, 4.0)
	var director := await _run()
	var drum := director.ctx.drum as DrumController
	var chamber := AugmentDraw.chamber_of(drum.drum)
	check(_reflashes(director.run) > 0, "control: a plain chamber - the card comes")
	var ids: Array[StringName] = [chamber]
	director.services.rewards.open_augment_choice(ids, ids)
	director.set_state(RunDirector.State.CHOOSE)
	check(director.services.rewards.take_augment(chamber, -1), "control: its next level taken")
	check(drum.drum.is_overclocked(chamber), "control: overclocked with it")
	check_eq(_reflashes(director.run), 0, "§8яяг.12 nothing left to overclock: the card does not come")
	return true


## «Второй модуль на старте»: the run begins with one passive beside its chamber - never one more that fires, never a
## shelved one; without the purchase the chamber alone. (The row is not on sale yet: its step is put in the save.)
func test_the_second_module_is_one_passive() -> bool:
	check_eq((await _modules_at_start(RUN_SEED)).size(), 1, "control: with no purchase the chamber alone")
	MetaStore.set_steps(&"second_module", 1)
	var met: Dictionary[StringName, bool] = {}
	for index in 8:
		var ids := await _modules_at_start(RUN_SEED + index)
		var passives := ids.filter(ModuleDb.is_passive)
		check(ids.size() == 2 and passives.size() == 1, "run %d: its chamber and one passive: %s" % [index, ids])
		check(not passives.any(AugmentDraw.SHELVED.has), "run %d: none of the shelved: %s" % [index, ids])
		for id: StringName in passives:
			met[id] = true
	check(met.size() > 1, "a random one: %s" % [met.keys()])
	return true


func _modules_at_start(run_seed: int) -> Array[StringName]:
	if _scene != null:
		_scene.queue_free()
		await physics_frames(2)
	var director := await _run(run_seed)
	director.services.purchases.lay_meta()
	return (director.ctx.drum as DrumController).drum.module_ids()
