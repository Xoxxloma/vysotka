## Task 80.2-80.4 (docs/tasks/80_extra_lives.md, «Решения 19 декабря»):
##   - 80.2: «Вторая попытка» opens on tier 2 (after the first win over the Trio),
##     «Живучесть» on tier 3 with 40 / 50 / 60 %; their prices as they were;
##     the presets order a row by the tier its knob opens it on (meta/<id>/tier).
##   - 80.3: «Здоровье» 40 / 55 / 90 / 150 / 240, +10 a step.
##   - 80.4: the house grows by the wins alone - the Trio 1, the Brigade 2, the
##     Kadrovik 3, tier 4's boss 4; the 10th / 15th / 20th run opens the cards' levels,
##     never the house; a run of one style 2 for both; `meta/unlock_stage` over both.
## «Средняя» gives a life: test_style_runs63 (a run of one style through the director).
extends TestCase

const SOURCE := &"test_lives_house80"
const LEVELS := preload("res://run/card_levels.gd")
const HOUSE_STAGE := preload("res://run/house_stage.gd")
const META_PRESETS := preload("res://run/meta_presets.gd")
## The task's numbers.
const HEALTH_PRICES: Array[int] = [40, 55, 90, 150, 240]
const HEALTH_STEP := 10.0
const LIVES_PRICES: Array[int] = [410, 1020, 2040]
const REVIVE_PRICES: Array[int] = [300, 600, 1200]
const REVIVE_SHARES: Array[float] = [0.40, 0.50, 0.60]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	HOUSE_STAGE.clear()
	MetaStore.lay_preset(null, {})
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A new save, the knob off (the save's stage), the house's steps at their defaults
## (TestCase pins them 0 and the stage 4).
func _fresh() -> void:
	MetaStore.new_game()
	_knob(LEVELS.STAGE_KEY, -1.0)
	for key: StringName in HOUSE_STAGE.TUNING:
		_knob(key, HOUSE_STAGE.TUNING[key])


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
	# Bought the way a player buys: «Здоровье» 5 for 575 in all, «Вторая попытка» after the Trio.
	MetaStore.add_scrap(575 + LIVES_PRICES[0])
	for step in 5:
		check(MetaPerks.buy(&"health"), "«Здоровье» %d bought" % (step + 1))
	check_eq(MetaStore.scrap(), LIVES_PRICES[0], "the five steps took 575")
	check_eq(MetaPerks.state(&"second_wind"), MetaPerks.LOCKED, "«Вторая попытка» locked before the first win over the Trio")
	MetaPerks.open_tier(2)
	check(MetaPerks.buy(&"second_wind"), "80.2 «Вторая попытка» sold at tier 2")
	check_eq(MetaPerks.lives(), 1, "one life bought")
	return true


## 80.2: the presets order a row by its tier knob - «Вторая попытка» among tier 2's
## rows, and among tier 1's when its knob says 1.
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


## 80.4: 15 runs, no win - the house at stage 0, the cards at 3; no health grows.
func test_runs_alone_open_the_cards_not_the_house() -> bool:
	_fresh()
	var run := _door(14)
	check_eq(MetaStore.count(LEVELS.RUNS), 15, "control: the 15th run")
	check_eq([run.unlock_stage, LEVELS.stage()], [3, 3], "the cards: stage 3 by the 15th run")
	check_eq([run.house_stage, HOUSE_STAGE.stage()], [0, 0], "80.4 the house: stage 0, no boss won")
	HOUSE_STAGE.enter(2, 3)
	for key: StringName in [&"creep/hp", &"boss/hp", &"kadr/hp"]:
		check(not Tuning.has_modifiers(key), "80.4 stage 0: %s grows not" % key)
	var base: float = Tuning.f(HOUSE_STAGE.COUNT_KEY, WaveDirector.TUNING_DEFAULTS[HOUSE_STAGE.COUNT_KEY])
	check_near(HOUSE_STAGE.count_scale(2, 3), base, "80.4 stage 0: the waves as they were")
	# 20 runs: the cards at 4, the house still 0.
	_door(4)
	check_eq([LEVELS.stage(), HOUSE_STAGE.stage()], [4, 0], "80.4 the 20th run: the cards 4, the house 0")
	return true


## 80.4: the house's stage is the highest boss ever won; fixed at the run's door.
func test_the_wins_grow_the_house() -> bool:
	_fresh()
	check_eq(LEVELS.wins_stage(), 0, "a new save: 0")
	var rows := [[1, 1, "the Trio"], [2, 2, "the Brigade"], [3, 3, "the Kadrovik"], [4, 4, "tier 4's boss"]]
	for row: Array in rows:
		LEVELS.note_win(int(row[0]))
		var run := _door(0)
		check_eq([run.house_stage, HOUSE_STAGE.stage()], [int(row[1]), int(row[1])], "80.4 %s won: the house at %d" % [row[2], row[1]])
		check_eq(run.unlock_stage, int(row[1]), "the cards at %d too (few runs)" % row[1])
	LEVELS.note_win(4, true)
	check_eq(LEVELS.wins_stage(), 4, "the roof adds no stage")
	# A win in the run changes not its house.
	MetaStore.new_game()
	var run := _door(0)
	LEVELS.note_win(1)
	check_eq(HOUSE_STAGE.stage(), 0, "80.4 the Trio won mid-run: the run's house as at its door")
	check_eq(LEVELS.wins_stage(), 1, "the next run's: 1")
	check(run != null, "control: the run held")
	return true


## 80.4: a run of one style - stage 2 for both, whatever the save; `meta/unlock_stage`
## over both (the decision of 80.4: F1's «play as stage N»).
func test_a_style_run_and_the_knob() -> bool:
	_fresh()
	var alone := _door(0, Styles.AGILE)
	check_eq([alone.unlock_stage, alone.house_stage], [LEVELS.STYLE_RUN_STAGE, LEVELS.STYLE_RUN_STAGE], "§8яс.24 a run of one style: stage 2 for the cards and the house")
	check_eq([LEVELS.stage(), HOUSE_STAGE.stage()], [2, 2], "both read 2 in it")
	for stage in 5:
		_knob(LEVELS.STAGE_KEY, float(stage))
		check_eq([LEVELS.stage(), HOUSE_STAGE.stage()], [stage, stage], "meta/unlock_stage %d over both" % stage)
	_knob(LEVELS.STAGE_KEY, -1.0)
	var run := _door(14)
	check_eq([LEVELS.stage(), HOUSE_STAGE.stage()], [3, 0], "-1: the run's own again (the cards 3, the house 0)")
	check(run != null, "control: the run held")
	return true
