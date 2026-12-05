## Rules §8н.3 (task 19): the pause's «Выйти в меню» - RunDirector.quit_run().
## Mid-run it counts as a death: no noise, no summary, no end screen; the run's
## scrap stays (MetaStore), its upgrades and lasting rewards are off the knobs;
## the playtest record says "quit". In the shelter there is no run to quit:
## is_mid_run() false, quit_run() does nothing.
extends TestCase

const SOURCE := &"test_quit_run"
const MAIN_SCENE := preload("res://main.tscn")


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _main(basement: bool) -> Node:
	MetaStore.path = meta_test_path()
	Tuning.add_modifier(SOURCE, &"run/basement", Tuning.Op.SET, 1.0 if basement else 0.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 1901)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await physics_frames(3)
	return scene


func test_quitting_mid_run_is_a_death_without_its_screens() -> bool:
	var scene := await _main(false)
	var director: RunDirector = scene.get(&"director")
	var log: RunLog = scene.get(&"run_log")
	check_eq(director.state, RunDirector.State.FIGHT, "control: the run in its first room's fight")
	check(director.is_mid_run(), "§8н.3 in a fight: mid-run - the pause asks before leaving")
	# Scrap the run brought, an upgrade it took: the one stays, the other goes.
	director.call(&"_add_scrap", 7)
	var punch := Tuning.f(&"fists/damage_scale", 1.0)
	director.grant_upgrade(Upgrades.KAREPIN)
	check(Tuning.f(&"fists/damage_scale", 1.0) > punch, "control: «Карепин» taken in the run")
	var ended: Array[Dictionary] = []
	var quit: Array[Dictionary] = []
	director.run_ended.connect(func(summary: Dictionary) -> void: ended.append(summary))
	director.run_quit.connect(func(summary: Dictionary) -> void: quit.append(summary))
	check(director.quit_run(), "§8н.3 quit_run() mid-run")
	check_eq(director.state, RunDirector.State.DEAD, "§8н.3 counted as a death")
	check(not director.is_mid_run(), "and no run goes on now")
	check_eq(ended.size(), 0, "§8н.3 no death's noise, no summary: run_ended never comes")
	check_eq(quit.size(), 1, "run_quit once")
	check(not director.quit_run(), "a second quit does nothing")
	check_eq(MetaStore.scrap(), 7, "§8н.3 the run's scrap stays")
	check_near(Tuning.f(&"fists/damage_scale", 1.0), punch, "§8н.3 the run's upgrades off the knobs")
	var result: Dictionary = log.snapshot()["result"]
	check_eq(result.get("outcome"), RunLog.OUTCOME_QUIT, "§8н.3 the playtest record: \"quit\"")
	check(not log.snapshot()["events"].any(func(event: Dictionary) -> bool: return event.get("type") == "death"), "no death event: nobody killed him")
	await physics_frames(2)
	var overlay: RunOverlay = scene.get(&"overlay")
	check(not overlay.end_screen.visible, "§8н.3 no end screen")
	return true


func test_the_shelter_is_no_run_to_quit() -> bool:
	var scene := await _main(true)
	var director: RunDirector = scene.get(&"director")
	check(director.in_basement(), "control: the run opens in the shelter")
	check(not director.is_mid_run(), "§8н.3 the shelter: not mid-run - leaving for the menu asks nothing")
	check(not director.quit_run(), "quit_run() there does nothing")
	check_eq(director.state, RunDirector.State.BASEMENT, "the shelter as it was")
	return true
