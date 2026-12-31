## Rules §8яяг: a run's drum has one firing chamber - a card that gives nothing with one is held back: «Перепрошивка»
## once it is overclocked, «Больше хрома» at all.
extends TestCase

const DRAWS := 200


## The crossings come at the last stage of the opening (CardLevels): a player's of many runs.
func pinned() -> Dictionary:
	return {Upgrades.LEVELS.STAGE_KEY: 4.0}


func _draws(run: RunState, id: StringName) -> int:
	var out := 0
	for seed_value in DRAWS:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		if Styles.draw_upgrades(run, rng).has(id):
			out += 1
	return out


func _taken(ids: Array[StringName]) -> RunState:
	var run := RunState.new()
	run.level = 2
	for id in ids:
		run.upgrades[id] = run.card_level(id) + 1
		Styles.take(run, id)
	return run


func test_no_reflash_of_a_chamber_already_reflashed() -> bool:
	check(not Styles.held_back(_taken([])).has(&"overload"), "control: a plain chamber has a use for it")
	var run := _taken([&"nobrakes"])
	check(not Styles.held_back(run).has(&"overload"), "§8яяд.5 with a card of the psych taken too: that one overclocks nothing")
	run.overclocked = true
	check(Styles.held_back(run).has(&"overload"), "overclocked already: held back")
	return true


## Rules §8яяд.5: from the second tier.
func test_no_reflash_on_the_first_tier() -> bool:
	var run := _taken([])
	run.level = 1
	check(Styles.held_back(run).has(&"overload"), "not on tier 1")
	run.level = 3
	check(not Styles.held_back(run).has(&"overload"), "on tier 3")
	return true


func test_no_crossing_of_the_wheel() -> bool:
	var run := _taken([&"nobrakes", &"n7", &"clip", &"bolt"])
	check(Styles.open_crossings(run).has(&"overheat"), "control: the pair's other crossing opens")
	check_eq(_draws(run, &"double_count"), 0, "«Больше хрома» never")
	return true
