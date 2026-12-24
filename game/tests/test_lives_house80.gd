## Extra lives and the house: «Вторая попытка» opens on tier 2, «Живучесть» on tier 3, the presets
## order rows by meta/<id>/tier; «Здоровье»'s steps; the runs and the wins open the cards' stage.
## «Средняя» gives a life: test_style_runs63.
extends TestCase

const SOURCE := &"test_lives_house80"
const LEVELS := preload("res://run/card_levels.gd")
const META_PRESETS := preload("res://run/meta_presets.gd")
## The expected numbers.
const HEALTH_PRICES: Array[int] = [20, 55, 90, 150, 240]
const HEALTH_STEP := 10.0
const LIVES_PRICES: Array[int] = [410, 1020, 2040]
const REVIVE_PRICES: Array[int] = [300, 600, 1200]
const REVIVE_SHARES: Array[float] = [0.40, 0.50, 0.60]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	MetaStore.lay_preset(null, {})
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A new save, the knob off (the save's stage).
func _fresh() -> void:
	MetaStore.new_game()
	_knob(LEVELS.STAGE_KEY, -1.0)


## `runs` runs begun before this one; this one's door: its RunState.
func _door(runs: int, style: StringName = &"") -> RunState:
	for index in runs:
		MetaStore.add_count(LEVELS.RUNS)
	var run := RunState.new()
	run.style_only = style
	LEVELS.begin_run(run)
	return run


func test_the_prices_and_the_tiers() -> bool:
	MetaPerks.register()
	for step in HEALTH_PRICES.size():
		check_eq(MetaPerks.price_of(&"health", step + 1), HEALTH_PRICES[step], "80.3 «Здоровье» %d: %d" % [step + 1, HEALTH_PRICES[step]])
	check_near(MetaPerks.tuned(&"meta/health/hp"), HEALTH_STEP, "80.3 «Здоровье» +10 a step")
	for step in 3:
		check_eq(MetaPerks.price_of(&"second_wind", step + 1), LIVES_PRICES[step], "80.2 «Вторая попытка» %d: %d" % [step + 1, LIVES_PRICES[step]])
		check_eq(MetaPerks.price_of(&"revive_hp", step + 1), REVIVE_PRICES[step], "80.2 «Живучесть» %d: %d" % [step + 1, REVIVE_PRICES[step]])
		check_near(MetaPerks.revive_share(step + 1), REVIVE_SHARES[step], "80.2 «Живучесть» %d: %d %%" % [step + 1, roundi(REVIVE_SHARES[step] * 100.0)])
	check_eq([MetaPerks.opens_on(&"second_wind"), MetaPerks.opens_on(&"revive_hp")], [2, 3], "80.2 the lives on tier 2, «Живучесть» on 3")
	# Bought the way a player buys: «Здоровье» 5 for 555 in all, «Вторая попытка» after the Trio.
	MetaStore.add_scrap(555 + LIVES_PRICES[0])
	for step in 5:
		check(MetaPerks.buy(&"health"), "«Здоровье» %d bought" % (step + 1))
	check_eq(MetaStore.scrap(), LIVES_PRICES[0], "the five steps took 555")
	check_eq(MetaPerks.state(&"second_wind"), MetaPerks.LOCKED, "«Вторая попытка» locked before the first win over the Trio")
	MetaPerks.open_tier(2)
	check(MetaPerks.buy(&"second_wind"), "80.2 «Вторая попытка» sold at tier 2")
	check_eq(MetaPerks.lives(), 1, "one life bought")
	return true


## The presets order a row by its tier knob - «Вторая попытка» among tier 2's rows, and
## among tier 1's when its knob says 1.
func test_the_presets_order_by_the_tier_knob() -> bool:
	MetaPerks.register()
	var steps := _ordered()
	var life := steps.find("second_wind:1")
	check(life > _last_of_tier(steps, 1), "tier 2 by its knob: after every step of tier 1 (%d)" % life)
	check(life < steps.find("revive_hp:1"), "before «Живучесть» (tier 3)")
	_knob(&"meta/second_wind/tier", 1.0)
	steps = _ordered()
	life = steps.find("second_wind:1")
	check(life < _first_above(steps, 1), "its knob at 1: among tier 1's steps (%d)" % life)
	check(life < steps.find("purge:1"), "its knob at 1: before tier 2's «Сброс»")
	return true


## The steps of the preset «100» in their order: "id:step" each.
func _ordered() -> Array:
	return META_PRESETS.steps_of(100).map(func(entry: Array) -> String: return "%s:%d" % [entry[0], entry[1]])


## The index of the last step of a row opening on tier `tier` or below.
func _last_of_tier(steps: Array, tier: int) -> int:
	var out := -1
	for index in steps.size():
		if MetaPerks.opens_on(StringName(String(steps[index]).get_slice(":", 0))) <= tier:
			out = index
	return out


## The index of the first step of a row opening above tier `tier`.
func _first_above(steps: Array, tier: int) -> int:
	for index in steps.size():
		if MetaPerks.opens_on(StringName(String(steps[index]).get_slice(":", 0))) > tier:
			return index
	return steps.size()


## 15 runs, no win: the cards at 3; 20 - at 4.
func test_runs_alone_open_the_cards() -> bool:
	_fresh()
	var run := _door(14)
	check_eq(MetaStore.count(LEVELS.RUNS), 15, "control: the 15th run")
	check_eq([run.unlock_stage, LEVELS.stage()], [3, 3], "the cards: stage 3 by the 15th run")
	check_eq(LEVELS.wins_stage(), 0, "no boss won")
	_door(4)
	check_eq(LEVELS.stage(), 4, "the 20th run: the cards 4")
	return true


## The cards' stage by the wins is the highest boss ever won; fixed at the run's door.
func test_the_wins_open_the_cards() -> bool:
	_fresh()
	check_eq(LEVELS.wins_stage(), 0, "a new save: 0")
	var rows := [[1, "the Trio"], [2, "the Brigade"], [3, "the Kadrovik"], [4, "tier 4's boss"]]
	for row: Array in rows:
		LEVELS.note_win(int(row[0]))
		var run := _door(0)
		check_eq([run.unlock_stage, LEVELS.stage()], [int(row[0]), int(row[0])], "%s won: the cards at %d (few runs)" % [row[1], row[0]])
	LEVELS.note_win(4, true)
	check_eq(LEVELS.wins_stage(), 4, "the roof adds no stage")
	MetaStore.new_game()
	var run := _door(0)
	LEVELS.note_win(1)
	check_eq(LEVELS.stage(), 0, "the Trio won mid-run: the run's cards as at its door")
	check_eq(LEVELS.wins_stage(), 1, "the next run's: 1")
	check(run != null, "control: the run held")
	return true


## A run of one style - stage 2, whatever the save; `meta/unlock_stage` over it (F1's «play as stage N»).
func test_a_style_run_and_the_knob() -> bool:
	_fresh()
	var alone := _door(0, Styles.AGILE)
	check_eq([alone.unlock_stage, LEVELS.stage()], [LEVELS.STYLE_RUN_STAGE, LEVELS.STYLE_RUN_STAGE], "§8яс.24 a run of one style: the cards at stage 2")
	for stage in 5:
		_knob(LEVELS.STAGE_KEY, float(stage))
		check_eq(LEVELS.stage(), stage, "meta/unlock_stage %d over it" % stage)
	_knob(LEVELS.STAGE_KEY, -1.0)
	var run := _door(14)
	check_eq(LEVELS.stage(), 3, "-1: the run's own again")
	check(run != null, "control: the run held")
	return true
