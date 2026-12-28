## Rules §8яяг: a run's drum has one firing chamber - no choice brings a card that gives nothing with one: «Перепрошивка»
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
	check(_draws(_taken([]), &"overload") > 0, "control: a plain chamber's run draws it")
	check(_draws(_taken([&"nobrakes"]), &"overload") > 0, "§8яяд.5 with a card of Псих taken too: that one overclocks nothing")
	var run := _taken([&"nobrakes"])
	run.overclocked = true
	check_eq(_draws(run, &"overload"), 0, "overclocked already: it does not come")
	return true


## Rules §8яяд.5: from the second tier.
func test_no_reflash_on_the_first_tier() -> bool:
	var run := _taken([])
	run.level = 1
	check_eq(_draws(run, &"overload"), 0, "not on tier 1")
	run.level = 3
	check(_draws(run, &"overload") > 0, "on tier 3")
	return true


func test_no_crossing_of_the_wheel() -> bool:
	var run := _taken([&"nobrakes", &"n7", &"clip", &"bolt"])
	run.overclocked = true
	check(Styles.open_crossings(run).has(&"overheat"), "control: the pair's other crossing opens")
	check_eq(_draws(run, &"double_count"), 0, "«Больше хрома» never")
	return true
