## The soak's sheet of a build (tests/soak/soak_build.gd): whole, it goes onto a run by the game's own choices, each
## thing at its level; what the rules hold back is refused by name, never put on past them, never dropped unsaid.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const BUILD := preload("res://tests/soak/soak_build.gd")
const TIER := 3
const CHAMBER := &"wave"

var _scene: MAIN


func cleanup() -> void:
	if is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Upgrades.clear()
	Tiers.clear_numbers()
	if tree != null:
		tree.paused = false
	super()


## The run straight onto the stairs before the tier: a build is of a run on its way, how it came there is no matter here.
## The crossings are open: a player's of many runs.
func pinned() -> Dictionary:
	return {&"run/start_tier": float(TIER), Upgrades.LEVELS.STAGE_KEY: 4.0}


func _on_the_stairs() -> BUILD:
	MetaPerks.open_tier(TIER)
	MAIN.pending_seed = 1
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames()
	return BUILD.new(_scene.director, _scene.drum)


func test_a_build_goes_on_whole() -> bool:
	var build := await _on_the_stairs()
	var trophies := ModuleDb.trophies_of_tier(1)
	var on := build.put_on({
		"chamber": CHAMBER, "passives": ["wave_wide:2", "wave_wall"], "cards": ["karepin:2", "caliber"], "trophies": [trophies[0]]})
	check(on and build.refused.is_empty(), "the whole sheet is on: %s" % [build.refused])
	var drum := _scene.drum.drum
	check_eq(drum.own_chamber(), CHAMBER, "the run's chamber")
	check_eq(drum.level_of(CHAMBER), Tiers.def(TIER).drum_level, "the chamber stands at its tier's level (§8яяг.10)")
	check_eq([drum.level_of(&"wave_wide"), drum.level_of(&"wave_wall")], [2, 1], "its passives at the sheet's levels")
	check_eq([_scene.director.run.card_level(&"karepin"), _scene.director.run.card_level(&"caliber")], [2, 1], "the cards at theirs")
	check(drum.trophy_slots().has(trophies[0]), "the trophy in its slot")
	check(_scene.director.state == RunDirector.State.CLEARED and not tree.paused, "no choice is left open")
	return true


func test_what_the_rules_hold_back_is_refused() -> bool:
	var build := await _on_the_stairs()
	var ahead := ModuleDb.trophies_of_tier(TIER)[0]
	var on := build.put_on({
		"chamber": CHAMBER, "passives": ["wave_wall", "wave_pull", "rail_fan"], "cards": ["haze"], "trophies": [ahead]})
	check(not on, "a sheet with things that may not be is not on")
	for id: StringName in [&"wave_pull", &"rail_fan", &"haze", ahead]:
		check(Array(build.refused).any(func(line: String) -> bool: return line.contains(id)), "%s is refused by name" % id)
	var held := _scene.drum.drum.module_ids()
	check(held.has(&"wave_wall") and not held.has(&"wave_pull") and not held.has(&"rail_fan"), "nothing refused is in the drum")
	check_eq(_scene.director.run.card_level(&"haze"), 0, "nor among the cards")
	return true


func test_a_card_waits_for_the_one_it_needs() -> bool:
	var build := await _on_the_stairs()
	var on := build.put_on({"chamber": CHAMBER, "cards": ["overheat", "caliber", "recoil", "nobrakes", "sweep"]})
	check(on, "the pair's cards first, then their crossing: %s" % [build.refused])
	check_eq(_scene.director.run.card_level(&"overheat"), 1, "the crossing is held")
	return true
