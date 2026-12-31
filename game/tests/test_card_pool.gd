## Rules §8яяд.2: what a run's choices bring - the cards off the draw never come, every style still has its cards on each
## tier. (Their deeds are tested by the cards themselves, laid by hand.)
extends TestCase

const SEEDS := 60
## The catalogue's names of the ones off the draw (their ids).
const SHELVED: Array[StringName] = [&"scavenger", &"cover", &"haze", &"breach", &"payback", &"tumbler", &"berserk", &"double_count", &"overload"]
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


## The psych's cards wait for nothing: they come from the first tier; one taken first leads, the style's rung is due with
## STEP of its cards.
func test_the_psych_s_road() -> bool:
	check(_open_of(_run(1), &"psych").size() >= Styles.STEP, "open on tier 1: %s" % [_open_of(_run(1), &"psych")])
	var run := _run(2, [&"nobrakes"])
	check_eq(Styles.leading(run), &"psych", "taken first, it leads")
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
					var id := ids[rng.randi_range(0, ids.size() - 1)]
					run.upgrades[id] = run.card_level(id) + 1
					Styles.take(run, id)
			check_eq(short, 0, "stage %d, style «%s»: choices short of a card" % [stage, only])
			check_eq(twice, 0, "stage %d, style «%s»: a card twice in a choice" % [stage, only])
	return true


## §8яяд.2: a shelved trophy comes after no boss, its row stays; its boss still gives a whole choice of three.
func test_a_shelved_trophy_is_not_given() -> bool:
	var shelved: Dictionary[int, StringName] = {1: &"desync", 2: &"smoke_break", 4: &"six_batons"}
	for tier in shelved:
		var id := shelved[tier]
		check(not ModuleDb.trophies_of_tier(tier).has(id), "«%s» is not given" % ModuleDb.get_def(id).title)
		check_eq(ModuleDb.trophies_of_tier(tier).size(), 3, "tier %d: the other three are" % tier)
		check(ModuleDb.trophy_ids(TierDef.tier_boss(tier).id).has(id), "its row stays")
	return true
