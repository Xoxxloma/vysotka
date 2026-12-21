## Acceptance, rules 8a.10-14 «Модули», «Смерть и победа» (D-043; after the critic
## 2cd3ec4). 10: every elite drops a module - 2-3 a tier, no other source - one of
## 3a's (wave, lunge, stun, chain, arson, casing) and the heartburst that the drum
## does not hold yet. 11: picked with E, kept till the rest before the boss, shown in
## a corner. 12: there a screen to choose which to install and in which chamber;
## the installed one replaces what was there; one only, the others scrap +5 each
## (`reward/module_scrap`); with none the rest only heals - rewritten by 918a409, see
## test_qa_modules7 (the carrying test is gone with 051d92c). 14: death drops the
## modules and the psychosis, keeps the scrap, the run starts again; the scrap kept
## between launches in user://meta.cfg.
##
## The code (game-developer's names, slice 3): RunDirector.tier_module(rng),
## carried_modules(), install_carried(id, chamber), scrap_carried(), state INSTALL;
## Events.module_picked / module_resolved; MetaStore (path, scrap(), add_scrap()).
## Read by name at run time; until the code holds `func tier_module`, PENDING.
extends "res://tests/qa/qa_base.gd"

## With rules 8yao (task 34) and game-developer's 05fd76f7 (the lead after QA's find: an elite's module and the
## one before the climb drawn from the augments' actives, 8b.17): «Манекен» and «Четвёртое измерение» too.
## Rules §8яу.19, 32 (task 50): the same actives' pool with «Гиперболоид», «Гарпун» and «Белый шум».
const POOL: Array[StringName] = [
	&"wave", &"lunge", &"stun", &"chain", &"arson", &"casing", &"heartburst", &"decoy", &"slowtime",
	&"rail", &"harpoon", &"white_noise",
]
var META_PATH: String = qa_meta_path("test")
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
	await start_main(6501, QUIET.merged({&"drum/preset": 7.0}, true))
	var rng := RandomNumberGenerator.new()
	rng.seed = 6501
	var seen: Dictionary = {}
	for i in 200:
		var id: StringName = director.call(&"tier_module", rng)
		seen[id] = true
	var ids: Array = seen.keys()
	ids.sort()
	check(ids.all(func(id: StringName) -> bool: return POOL.has(id)), "§8a.10/§8яо/§8яу.19, 32 only 3a's modules, the heartburst and the actives of tasks 34 and 50: %s" % [ids])
	var held: Array[StringName] = drum.drum.module_ids()
	check(held.has(&"wave"), "control: the drum holds the wave: %s" % [held])
	for id: StringName in held:
		check(not seen.has(id), "§8a.10 not the %s, in the drum" % id)
	for wanted: StringName in [&"chain", &"arson", &"casing", &"heartburst", &"rail", &"harpoon"]:
		if not held.has(wanted):
			check(seen.has(wanted), "§8a.10 the %s comes, the drum lacking it: %s" % [wanted, ids])
	await finish()
	return true


## 14: the scrap is kept between launches (its own file in the test).
func test_the_scrap_is_kept_between_launches() -> bool:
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
