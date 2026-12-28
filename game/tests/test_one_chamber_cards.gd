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
	check(_draws(_taken([]), &"overload") > 0, "control: a run with no card of Псих draws it")
	var run := _taken([&"nobrakes"])
	var drum := Drum.new()
	drum.install(0, &"wave")
	check(Upgrades.PSYCH_CARDS.on_drum(run, &"nobrakes", drum) == 0, "control: the first card of Псих overclocks the chamber")
	check_eq(Upgrades.PSYCH_CARDS.overload(drum), -1, "control: «Перепрошивка» would find nothing now")
	check_eq(_draws(run, &"overload"), 0, "so it does not come")
	check_eq(_draws(_taken([&"overload"]), &"overload"), 0, "nor its next level")
	return true


func test_no_crossing_of_the_wheel() -> bool:
	var run := _taken([&"nobrakes", &"n7", &"clip", &"bolt"])
	run.overclocked = true
	check(Styles.open_crossings(run).has(&"overheat"), "control: the pair's other crossing opens")
	check_eq(_draws(run, &"double_count"), 0, "«Больше хрома» never")
	return true
