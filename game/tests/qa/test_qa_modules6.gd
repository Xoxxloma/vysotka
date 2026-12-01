## Acceptance, rules 8a.10-14 «Модули», «Смерть и победа» (D-043; after the critic
## 2cd3ec4). 10: every elite drops a module - 2-3 a tier, no other source - one of
## 3a's (wave, lunge, stun, chain, arson, casing) and the heartburst that the drum
## does not hold yet. 11: picked with E, kept till the rest before the boss, shown in
## a corner. 12: there a screen to choose which to install and in which chamber;
## the installed one replaces what was there; one only, the others scrap +5 each
## (`reward/module_scrap`); with none the rest only heals. 14: death drops the
## modules and the psychosis, keeps the scrap, the run starts again; the scrap kept
## between launches in user://meta.cfg.
##
## The code (game-developer's names, slice 3): RunDirector.tier_module(rng),
## carried_modules(), install_carried(id, chamber), scrap_carried(), state INSTALL;
## Events.module_picked / module_resolved; MetaStore (path, scrap(), add_scrap()).
## Read by name at run time; until the code holds `func tier_module`, PENDING.
extends "res://tests/qa/qa_base.gd"

const POOL: Array[StringName] = [&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst"]
const META_PATH := "user://qa_meta_test.cfg"
const QUIET := {
	&"run/structure": 1.0, &"player/max_hp": 1000.0, &"creep/damage": 0.0, &"brute/damage": 0.0,
	&"shooter/rivet_damage": 0.0, &"wave/spawn_telegraph": 0.0, &"env/count_max": 0.0,
}

static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _meta() -> Script:
	return global_script(&"MetaStore")


func _use_test_meta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	_meta().set(&"path", META_PATH)


func _drop_test_meta() -> void:
	_meta().set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))


## 10: a module is one of the pool the drum and the hands do not hold.
func test_an_elite_s_module_is_one_the_drum_does_not_hold() -> bool:
	if not awaits_text("func tier_module", "rules 8a.10: the elites' modules"):
		return true
	await start_main(6501, QUIET.merged({&"drum/preset": 1.0}, true))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6501
	var seen: Dictionary = {}
	for i in 200:
		var id: StringName = director.call(&"tier_module", rng)
		seen[id] = true
	var ids: Array = seen.keys()
	ids.sort()
	check(ids.all(func(id: StringName) -> bool: return POOL.has(id)), "§8a.10 only 3a's modules and the heartburst: %s" % [ids])
	for held: StringName in [&"wave", &"lunge", &"stun"]:
		check(not seen.has(held), "§8a.10 not the %s, in the drum of step 1" % held)
	for wanted: StringName in [&"chain", &"arson", &"casing", &"heartburst"]:
		check(seen.has(wanted), "§8a.10 the %s comes, the drum lacking it: %s" % [wanted, ids])
	await finish()
	return true


## 14: the scrap is kept between launches (its own file in the test).
func test_the_scrap_is_kept_between_launches() -> bool:
	if not awaits_text("func add_scrap", "rules 8a.14: the scrap between launches"):
		return true
	_use_test_meta()
	var meta := _meta()
	var before := float(meta.call(&"scrap"))
	meta.call(&"add_scrap", 15)
	check_near(float(meta.call(&"scrap")), before + 15.0, "§8a.14 the scrap adds up")
	var config := ConfigFile.new()
	check_eq(config.load(META_PATH), OK, "§8a.14 it is written to its file")
	check_near(float(config.get_value("meta", "scrap", -1)), before + 15.0, "§8a.14 the file holds it ([meta] scrap)")
	_drop_test_meta()
	return true


## 11-12, 14: a whole tier - the elites' modules picked, at the rest before the boss
## one installed, the other scrapped for 5; then death keeps the scrap and drops
## the modules and the psychosis.
func test_a_tier_s_modules_one_installed_before_the_boss_the_rest_scrapped() -> bool:
	if not awaits_text("func install_carried", "rules 8a.11-12: installing before the boss"):
		return true
	# 918a409: no carrying, the install at once - test_qa_modules7.
	if code_mentions("meta/module_price"):
		pending("rules 8a.11-12 (task 6): carried to the rest before the boss - replaced by 918a409, see test_qa_modules7")
		return true
	_use_test_meta()
	await start_main(6510, QUIET.merged({&"drum/preset": 1.0}, true))
	no_hit_stop()
	var install_state := int((RunDirector.State as Dictionary).get("INSTALL", -1))
	var reached := false
	for room in 14:
		if director.state == RunDirector.State.FIGHT:
			await clear_room(90.0)
		await physics_frames(5)
		await _pick_modules()
		if int(director.state) == install_state:
			reached = true
			break
		var kind := _a_door()
		if kind == &"" or not await walk_through(kind):
			await physics_frames(5)
			if int(director.state) == install_state:
				reached = true
			break
	var carried: Array = director.call(&"carried_modules")
	check(reached, "§8a.12 the rest before the boss offers the choice (state INSTALL) - carried %s" % [carried])
	if reached:
		check(tree.paused, "§8a.12 the game waits on the screen")
		check(carried.size() >= 2, "§8a.10 the tier's elites gave 2-3 modules: %s" % [carried])
		var meta_before := float(_meta().call(&"scrap"))
		var pick: StringName = carried[0]
		check(bool(director.call(&"install_carried", pick, 1)), "§8a.12 one installed in chamber 1")
		await physics_frames(2)
		check_eq(drum.drum.module_at(1), pick, "§8a.12 it replaces what chamber 1 held")
		var scrapped := Array(resolved).filter(func(r: String) -> bool: return r.contains(":scrap:"))
		check_eq(scrapped.size(), carried.size() - 1, "§8a.12 the others go to scrap: %s" % [resolved])
		check_near(float(_meta().call(&"scrap")) - meta_before, 5.0 * (carried.size() - 1), "§8a.12 +5 scrap each, kept between launches")
		check((director.call(&"carried_modules") as Array).is_empty(), "§8a.12 none left in the hands")
		# 14: death drops the modules and the psychosis, keeps the scrap.
		tree.paused = false
		var kept := float(_meta().call(&"scrap"))
		catch_restarts()
		player.health.apply_hit(HitInfo.make(100000.0, HitInfo.KIND_MELEE))
		await game_seconds(1.0)
		await reload(restarts[0] if not restarts.is_empty() else 6511)
		check((director.call(&"carried_modules") as Array).is_empty(), "§8a.14 after death no module in the hands")
		check_near(drum.psychosis_total(), 0.0, "§8a.14 the psychosis is dropped")
		check_near(float(_meta().call(&"scrap")), kept, "§8a.14 the scrap stays")
	await finish()
	_drop_test_meta()
	return true


## The modules lying in the room, picked by the hero with E.
func _pick_modules() -> void:
	var pickups: Array[Node3D] = []
	for node in main.find_children("*", "", true, false):
		var script := node.get_script() as Script
		if script != null and script.get_global_name() == &"ModulePickup":
			pickups.append(node as Node3D)
	for node in pickups:
		# A pick frees what it picked.
		if not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		place_player((node as Node3D).global_position + Vector3(0.6, 0.0, 0.0))
		await physics_frames(2)
		await tap(&"interact")
		await physics_frames(3)


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""
