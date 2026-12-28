## Rules §8яяг.10, 12, 15: a run played in the real scene with its one chamber - what the choices and the shop make of it.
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


## Overclocked once, by whoever: nothing is left for «Перепрошивка».
func test_no_reflash_of_an_overclocked_chamber() -> bool:
	var director := await _run()
	var drum := director.ctx.drum as DrumController
	var chamber := AugmentDraw.chamber_of(drum.drum)
	check_eq(_reflashes(director.run), 0, "§8яяд.5 tier 1: the card does not come yet")
	director.run.level = 2
	check(_reflashes(director.run) > 0, "control: tier 2, a plain chamber - the card comes")
	check(drum.drum.overclock(chamber), "control: overclocked")
	Events.drum_changed.emit()
	check_eq(_reflashes(director.run), 0, "§8яяг.12 nothing left to overclock: the card does not come")
	return true


## §8яяг.10: the boss behind him, the run's chamber is a level higher on the stairs, and the stairs say so; a passive
## waits for its card. Tier 4 has no higher level to say.
func test_a_boss_raises_the_chamber() -> bool:
	var director := await _run()
	var drum := (director.ctx.drum as DrumController).drum
	var chamber := AugmentDraw.chamber_of(drum)
	drum.install(1, AugmentDraw.fresh(drum)[0])
	var said: Array[String] = []
	var heard := func(text: String, _kind: StringName) -> void: said.append(text)
	Events.caption_requested.connect(heard)
	for tier: int in [2, 3, 4]:
		said.clear()
		director.services.rooms.enter_tier(tier)
		check_eq([drum.level_of(chamber), drum.level_at(1)], [mini(tier, 3), 1], "tier %d: the chamber's level, the passive's" % tier)
		await seconds(Events.CAPTION_SEC * 2.0 + 0.5)
		var words := "КАМОРА: «%s» — ур. %d" % [ModuleDb.get_def(chamber).title, mini(tier, 3)]
		check_eq(said.has(words), tier < 4, "tier %d: «%s» of %s" % [tier, words, said])
	Events.caption_requested.disconnect(heard)
	return true


## «Второй модуль на старте»: the run begins with one of the chamber's own passives beside it; without the purchase the chamber alone. (The row is not on sale yet: its step is put in the save.)
func test_the_second_module_is_one_passive() -> bool:
	check_eq((await _modules_at_start(RUN_SEED)).size(), 1, "control: with no purchase the chamber alone")
	MetaStore.set_steps(&"second_module", 1)
	var met: Dictionary[StringName, bool] = {}
	for index in 8:
		var ids := await _modules_at_start(RUN_SEED + index)
		var passives := ids.filter(ModuleDb.is_passive)
		check(ids.size() == 2 and passives.size() == 1, "run %d: its chamber and one passive: %s" % [index, ids])
		check(passives.all(ModuleDb.own_passives(ids[0]).has), "run %d: the chamber's own: %s" % [index, ids])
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
