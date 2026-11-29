extends TestCase


func test_a_run_starts_in_the_first_room_with_empty_counters() -> bool:
	var run := RunState.start(424242)
	check_eq(run.run_seed, 424242, "the seed is kept")
	check_eq(run.level, 1, "level 1")
	check_eq(run.room, 1, "room 1")
	check_eq(run.kills, 0, "no kills")
	check_eq(run.scrap, 0, "no scrap")
	check(not run.install_used, "the install of the level is not spent")
	return true


func _draw(run: RunState, stream: int) -> Array[int]:
	var rng := run.rng(stream)
	var out: Array[int] = []
	for i in 6:
		out.append(rng.randi())
	return out


func test_streams_are_reproducible_and_apart() -> bool:
	seed(1)
	var first := _draw(RunState.start(77), 1)
	seed(2)  # the global generator must not matter
	check_eq(_draw(RunState.start(77), 1), first, "the same seed and stream give the same numbers")
	check(_draw(RunState.start(77), 2) != first, "another stream gives other numbers")
	check(_draw(RunState.start(78), 1) != first, "another seed gives other numbers")
	var later := RunState.start(77)
	later.room = 2
	check(_draw(later, 1) != first, "another room gives other numbers")
	later.room = 1
	later.level = 2
	check(_draw(later, 1) != first, "another level gives other numbers")
	return true


func test_random_seed_is_short_enough_to_type() -> bool:
	var seen: Dictionary[int, bool] = {}
	for i in 20:
		var value := RunState.random_seed()
		check(value >= 100000 and value <= 999999, "six digits, got %d" % value)
		seen[value] = true
	check(seen.size() > 1, "and not the same every time")
	return true
