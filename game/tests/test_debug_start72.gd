## The author's debug start (lead's task 72б): run/start_tier 3 with run/start_draws N
## and run/start_augments M - the run comes onto tier 3's stairs with N levels of
## cards (drawn as «Фора» draws them) and M augmentations in the drum's empty
## chambers (the loop, drum/preset 7); with both at 0 nothing is given.
extends TestCase

const SOURCE := &"test_debug_start72"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const META := "user://test_debug_start72_meta.cfg"

var _director: RunDirector
var _drum: DrumController


func cleanup() -> void:
	tree.paused = false
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	DirAccess.remove_absolute(META)
	MetaStore.path = ""
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


func _start(draws: int, augments: int) -> void:
	tree.paused = false
	Tuning.remove_modifiers(SOURCE)
	MetaStore.path = META
	DirAccess.remove_absolute(META)
	_knob(&"drum/preset", float(DrumPresets.LOOP))
	_knob(&"run/structure", 1.0)
	_knob(&"run/rewards", 1.0)
	_knob(&"run/tiers", 3.0)
	_knob(&"run/roof", 1.0)
	_knob(&"run/start_tier", 3.0)
	_knob(&"run/start_at_boss", 0.0)
	_knob(&"run/basement", 0.0)
	_knob(&"meta/shop", 0.0)
	_knob(&"wave/spawn_telegraph", 0.0)
	_knob(&"run/start_draws", float(draws))
	_knob(&"run/start_augments", float(augments))
	var arena := Arena.new()
	add_node(arena)
	var player := CharacterBody3D.new()
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 100.0
	health.hp = 100.0
	player.add_child(health)
	add_node(player)
	var waves := WaveDirector.new()
	add_node(waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {}
	for role: StringName in [&"creep", &"brute", &"support", &"shooter", RunDirector.BOSS]:
		scenes[role] = StubEnemy.make_scene(role, String(role))
	_director.setup(arena, player, waves, scenes)
	_drum = DrumController.new()
	add_node(_drum)
	_director.bind_drum(_drum)
	_director.begin(7272)
	await physics_frames(3)


func _card_levels() -> int:
	var sum := 0
	for id: StringName in _director.run.upgrades:
		sum += int(_director.run.upgrades[id])
	return sum


func _modules() -> int:
	var count := 0
	for chamber in _drum.drum.chamber_count():
		if not _drum.drum.is_empty_chamber(chamber) and _drum.drum.module_at(chamber) != ModuleDb.NONE:
			count += 1
	return count


func test_zero_gives_nothing() -> bool:
	await _start(0, 0)
	check_eq(Tiers.TUNING[&"run/start_draws"], 0.0, "run/start_draws is off by default")
	check_eq(Tiers.TUNING[&"run/start_augments"], 0.0, "run/start_augments is off by default")
	check_eq(_director.run.level, 3, "the run is on tier 3")
	check_eq(_card_levels(), 0, "no card with start_draws 0")
	var empty := 0
	for chamber in _drum.drum.chamber_count():
		if _drum.drum.is_empty_chamber(chamber):
			empty += 1
	check(empty >= 3, "the loop's drum has at least 3 empty chambers to start (%d)" % empty)
	return true


func test_eight_cards_three_modules() -> bool:
	await _start(0, 0)
	var base := _modules()
	for node in _nodes:
		if is_instance_valid(node):
			node.free()
	_nodes.clear()
	Upgrades.clear()
	await _start(8, 3)
	check_eq(_director.run.level, 3, "the run is on tier 3")
	check_eq(_card_levels(), 8, "8 levels of cards (%s)" % str(_director.run.upgrades))
	check_eq(_modules(), base + 3, "3 modules more in the drum (%s)" % str(_drum.drum.module_ids()))
	for id: StringName in _director.run.upgrades:
		check(int(_director.run.upgrades[id]) <= Upgrades.LEVELS.cap(id), "%s within its cap" % id)
	return true


func test_more_modules_than_chambers() -> bool:
	await _start(0, 30)
	var empty := 0
	for chamber in _drum.drum.chamber_count():
		if _drum.drum.is_empty_chamber(chamber):
			empty += 1
	check_eq(empty, 0, "every empty chamber filled, the rest not given")
	return true
