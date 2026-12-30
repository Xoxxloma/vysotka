## Rules §8яс.4: the leading style's place in a choice of upgrades comes by the chance `upgrade/style_share`, thrown by
## the choice's own rng; past it every place is a random one. A run of one style and a due crossing keep their places.
extends TestCase

const SOURCE := &"test_style_place"
const HELD: Array[StringName] = [&"karepin", &"keen_eye", &"reflex", &"opening"]
const SEEDS := 400


## Every card's levels and the crossings open (§8яь.5): a whole bag at tier 3.
func pinned() -> Dictionary:
	return {&"meta/unlock_stage": 4.0}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _share(value: float) -> void:
	Tuning.add_modifier(SOURCE, Styles.SHARE, Tuning.Op.SET, value)


## A run of the agile style leading, no crossing due.
func _run() -> RunState:
	var run := RunState.new()
	run.level = 3
	for id in HELD:
		run.upgrades[id] = 1
		Styles.take(run, id)
	run.crossings_shown.append_array(StyleCards.crossings())
	return run


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, 136])
	return rng


static func _own(ids: Array[StringName]) -> bool:
	return ids.any(func(id: StringName) -> bool: return Styles.style_of(id) == Styles.AGILE)


## The share of SEEDS choices with a card of the agile style on them.
func _seen() -> float:
	var seen := 0
	for seed_value in SEEDS:
		seen += 1 if _own(Styles.draw_upgrades(_run(), _rng(seed_value))) else 0
	return float(seen) / SEEDS


func test_the_place_comes_by_its_chance() -> bool:
	check_eq(Styles.leading(_run()), Styles.AGILE, "control: the agile style leads")
	var share := Styles.share()
	_share(1.0)
	check_near(_seen(), 1.0, "§8яс.4 at 1 every choice holds a card of it", 0.0)
	_share(0.0)
	var by_chance := _seen()
	check(by_chance > 0.0 and by_chance < 0.95, "§8яс.4 at 0 no place of its own, its card comes by chance alone: %.2f" % by_chance)
	Tuning.remove_modifiers(SOURCE)
	var want := share + (1.0 - share) * by_chance
	check_near(_seen(), want, "§8яс.4 in the game: the place by `upgrade/style_share`, else by chance (%.2f)" % want, 0.07)
	return true


func test_one_seed_gives_one_choice() -> bool:
	for seed_value in 60:
		var ids := Styles.draw_upgrades(_run(), _rng(seed_value))
		check_eq(ids.size(), Upgrades.choice_size(), "seed %d: a whole choice" % seed_value)
		check_eq(Styles.draw_upgrades(_run(), _rng(seed_value)), ids, "seed %d: the same again" % seed_value)
	return true


## §8яс.18-19: in a run of one style the place is there from the first choice, whatever the chance.
func test_a_run_of_one_style_keeps_its_place() -> bool:
	_share(0.0)
	for seed_value in 60:
		var run := RunState.new()
		run.level = 3
		run.style_only = Styles.AGILE
		check(_own(Styles.draw_upgrades(run, _rng(seed_value))), "§8яс.19 seed %d: a card of the chosen style" % seed_value)
	return true


## §8яс.11: a crossing due comes on its own place, whatever the chance.
func test_a_due_crossing_keeps_its_place() -> bool:
	_share(0.0)
	for seed_value in 60:
		var run := _run()
		run.crossings_shown.clear()
		Styles.take(run, &"damper")
		var due := Styles.crossing_due(run)
		check(due != &"", "control: a crossing due")
		check(Styles.draw_upgrades(run, _rng(seed_value)).has(due), "§8яс.11 seed %d: «%s» on its place" % [seed_value, due])
	return true
