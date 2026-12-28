## Rules §8яяд.2: what a run's choices bring - the cards off the draw never come, every style still has its cards on each
## tier. (Their deeds are tested by the cards themselves, laid by hand.)
extends TestCase

const SEEDS := 60
## The catalogue's names of the ones off the draw (their ids).
const SHELVED: Array[StringName] = [&"scavenger", &"cover", &"haze", &"breach", &"payback", &"tumbler", &"berserk", &"double_count"]
const TIERS := 4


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
		var held := Styles.held_back(run)
		var open := Upgrades.pool().filter(func(id: StringName) -> bool: return not held.has(id))
		for style: StringName in Styles.ORDER:
			var of_style := open.filter(func(id: StringName) -> bool: return Styles.style_of(id) == style)
			check(of_style.size() >= Styles.STEP, "tier %d, «%s»: enough for its rung: %s" % [level, Styles.name_of(style), of_style])
			check(StyleCards.rung_of(style) != &"", "«%s» has its rung" % Styles.name_of(style))
	return true


func test_the_brigade_gives_no_smoke_break() -> bool:
	check(not ModuleDb.trophies_of_tier(2, true).has(&"smoke_break"), "§8яяд.2 «Перекур» is not given")
	check_eq(ModuleDb.trophies_of_tier(2, true).size(), 3, "the other three are")
	check(ModuleDb.trophy_ids(&"brigade").has(&"smoke_break"), "its row stays")
	return true
