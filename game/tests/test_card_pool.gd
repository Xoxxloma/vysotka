## Rules §8яяд.2: what a run's choices bring - the cards off the draw never come, every style still has its cards on each
## tier. (Their deeds are tested by the cards themselves, laid by hand.)
extends TestCase

const SEEDS := 60
## The catalogue's names of the ones off the draw (their ids).
const SHELVED: Array[StringName] = [&"scavenger", &"cover", &"haze", &"breach", &"payback", &"tumbler", &"berserk", &"double_count"]
const TIERS := 4
const RUNS := 200
const CHOICES := 5


## The player of many runs: every card and crossing open.
func pinned() -> Dictionary:
	return {Upgrades.LEVELS.STAGE_KEY: 4.0}


func _run(level: int, taken: Array[StringName] = []) -> RunState:
	var run := RunState.new()
	run.level = level
	for id in taken:
		run.upgrades[id] = run.card_level(id) + 1
		Styles.take(run, id)
	return run


func test_the_cards_off_the_draw_never_come() -> bool:
	# Two of each style: the pairs of «Пробой», «Инерция» and «Больше хрома» are full.
	var taken: Array[StringName] = [&"karepin", &"windup", &"tsiatim", &"clip", &"nobrakes", &"n7"]
	for level in range(1, TIERS + 1):
		var seen: Dictionary[StringName, bool] = {}
		for at in SEEDS:
			for run: RunState in [_run(level), _run(level, taken)]:
				var rng := RandomNumberGenerator.new()
				rng.seed = 129000 + at
				for id in Styles.draw_upgrades(run, rng):
					seen[id] = true
		check(seen.size() > 20, "control: tier %d draws many different (%d)" % [level, seen.size()])
		for id in SHELVED:
			check(not seen.has(id), "§8яяд.2 «%s» on tier %d" % [Upgrades.title_of(id), level])
	return true


func test_every_style_has_cards_on_every_tier() -> bool:
	for level in range(1, TIERS + 1):
		var run := _run(level)
		run.overclocked = true  # The psych's wait for it: test_the_psych_s_road.
		var held := Styles.held_back(run)
		var open := Upgrades.pool().filter(func(id: StringName) -> bool: return not held.has(id))
		for style: StringName in Styles.ORDER:
			var of_style := open.filter(func(id: StringName) -> bool: return Styles.style_of(id) == style)
			check(of_style.size() >= Styles.STEP, "tier %d, «%s»: enough for its rung: %s" % [level, Styles.name_of(style), of_style])
			check(StyleCards.rung_of(style) != &"", "«%s» has its rung" % Styles.name_of(style))
	return true


## What a choice of `run` may hold of `style` now.
func _open_of(run: RunState, style: StringName) -> Array:
	var held := Styles.held_back(run)
	return Upgrades.pool().filter(func(id: StringName) -> bool: return Styles.style_of(id) == style and not held.has(id))


## Rules §8яяд.5: «Перепрошивка» alone opens the psych; taken first, it leads, its rung is due with STEP of the style.
func test_the_psych_s_road() -> bool:
	check_eq(_open_of(_run(1), &"psych"), [], "tier 1: none")
	var run := _run(2)
	check_eq(_open_of(run, &"psych"), [&"overload"], "tier 2: «Перепрошивка» first")
	run = _run(2, [&"overload"])
	run.overclocked = true
	check_eq(Styles.leading(run), &"psych", "taken first, it leads")
	check(_open_of(run, &"psych").size() >= Styles.STEP, "the rest of the style is open: %s" % [_open_of(run, &"psych")])
	run.bosses_won = 1
	var rng := RandomNumberGenerator.new()
	rng.seed = 129500
	for step in range(1, Styles.STEP):
		check_eq(Styles.rung_due(run), &"", "no rung yet")
		var ids := Styles.draw_upgrades(run, rng)
		var own := ids.filter(func(each: StringName) -> bool: return Styles.style_of(each) == &"psych")
		check(not own.is_empty(), "the leading style has its place: %s" % [ids])
		if own.is_empty():
			return true
		var id: StringName = own[0]
		run.upgrades[id] = run.card_level(id) + 1
		Styles.take(run, id)
	check_eq(Styles.rung_due(run), StyleCards.rung_of(&"psych"), "its rung")
	return true


## A thousand choices in a row on tier 1, CHOICES a run, a card taken from each: every one whole, no card twice in it - at
## each stage of the opening, in a run of any style and in one of the psych alone.
func test_a_thousand_choices_of_tier_1_are_whole() -> bool:
	for stage in range(1, 5):
		Tuning.set_value(Upgrades.LEVELS.STAGE_KEY, float(stage))
		for only: StringName in [&"", &"psych"]:
			var short := 0
			var twice := 0
			for at in RUNS:
				var run := _run(1)
				run.style_only = only
				var rng := RandomNumberGenerator.new()
				rng.seed = 129100 + at
				for choice in CHOICES:
					var ids := Styles.draw_upgrades(run, rng)
					var seen := {}
					for id in ids:
						seen[id] = true
					short += 1 if ids.size() < Upgrades.choice_size() else 0
					twice += ids.size() - seen.size()
					if ids.is_empty():
						continue
					var id: StringName = &"overload" if ids.has(&"overload") else ids[rng.randi_range(0, ids.size() - 1)]
					run.overclocked = run.overclocked or id == &"overload"
					run.upgrades[id] = run.card_level(id) + 1
					Styles.take(run, id)
			check_eq(short, 0, "stage %d, style «%s»: choices short of a card" % [stage, only])
			check_eq(twice, 0, "stage %d, style «%s»: a card twice in a choice" % [stage, only])
	return true


func test_the_brigade_gives_no_smoke_break() -> bool:
	check(not ModuleDb.trophies_of_tier(2, true).has(&"smoke_break"), "§8яяд.2 «Перекур» is not given")
	check_eq(ModuleDb.trophies_of_tier(2, true).size(), 3, "the other three are")
	check(ModuleDb.trophy_ids(&"brigade").has(&"smoke_break"), "its row stays")
	return true
