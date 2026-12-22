## Rules §8яс.25-26 (task 65.4; the author on build task-64: «тебе может попастся
## предположим рывок +1 и сразу в этом же месте рывок +1 и 25 хп / выбор как бы
## очевиден»; «в аиде … не может попастся сдвоенный дар и обычный такой же»): no
## choice of upgrades holds a card and one that covers it - gives all it gives and
## more. «Вездеход» (+1 dash charge, +25 health) covers «Синапс» (+1 dash charge);
## at upgrade/power 1 «Сыворотка Неверова» (+25) too, at the game's 1.5 not (+38).
## The covered card is not drawn beside it, another comes: the choice as big as ever.
extends TestCase

const SOURCE := &"test_card_cover65"
## The teacher's three perks, each of a style: in the bag as a run has them.
const PERKS: Array[StringName] = [&"shpargalka", &"otlichnik", &"konspekt"]
## Seeds a case draws over.
const SEEDS := 200
const ARMORED := &"armored"
## Two of the heavyweight and two of the agile one, «Синапс» not among them: both
## crossings of the pair open; the agile one taken last leads (§8яс.3).
const OPENING: Array[StringName] = [&"karepin", &"hydraulics", &"reflex", &"tupolin"]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	Upgrades.clear()
	super()


func _step2(power: float) -> void:
	Tuning.add_modifier(SOURCE, CardMarks.STEP_KEY, Tuning.Op.SET, 2.0)
	Tuning.add_modifier(SOURCE, Styles.KEY, Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, Upgrades.POWER, Tuning.Op.SET, power)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


## Card `id` taken in `run` as the director takes it.
func _take(run: RunState, id: StringName) -> void:
	run.upgrades[id] = int(run.upgrades.get(id, 0)) + 1
	Styles.take(run, id)


## A run with «Наскок» and «Вездеход» open (OPENING); `shown` the crossings already
## shown on their place (then in the bag as any card).
func _open_run(shown: Array[StringName]) -> RunState:
	var run := RunState.new()
	for id in OPENING:
		_take(run, id)
	run.crossings_shown.append_array(shown)
	return run


## What one copy of `id` alone adds to `key` on the hero (the game's knobs).
func _gain(id: StringName, key: StringName) -> float:
	Upgrades.apply({id: 1})
	var with := Tuning.f(key, Player.TUNING_DEFAULTS[key])
	Upgrades.clear()
	return with - Tuning.f(key, Player.TUNING_DEFAULTS[key])


## Every card a choice of upgrades may hold at step 2: the upgrades, the crossings, the teacher's perks.
func _every_card() -> Array[StringName]:
	var out: Array[StringName] = Upgrades.pool()
	out.append_array(StyleCards.crossings())
	out.append_array(PERKS)
	return out


## The pairs «a covers b» among every card, as "a>b", sorted.
func _pairs() -> Array[String]:
	var out: Array[String] = []
	var cards := _every_card()
	for a in cards:
		for b in cards:
			if Upgrades.covers(a, b):
				out.append("%s>%s" % [a, b])
	out.sort()
	return out


## The covering pairs in `ids` ("" none).
func _clash(ids: Array[StringName]) -> String:
	for a in ids:
		for b in ids:
			if Upgrades.covers(a, b):
				return "«%s» beside «%s» %s" % [Upgrades.title_of(a), Upgrades.title_of(b), ids]
	return ""


## §8яс.25: the cards themselves - «Вездеход» gives the hero a dash charge as «Синапс»
## does and 25 health more; at power 1 the health «Сыворотка» gives too, at 1.5 less.
func test_what_the_cards_give() -> bool:
	_step2(1.5)
	var dash := &"player/dash_charges"
	var health := &"player/max_hp"
	check_near(_gain(Upgrades.SYNAPSE, dash), 1.0, "«Синапс»: +1 dash charge")
	check_near(_gain(ARMORED, dash), 1.0, "«Вездеход»: +1 dash charge")
	check_near(_gain(ARMORED, health), 25.0, "«Вездеход»: +25 health")
	check_near(_gain(Upgrades.SERUM, health), 38.0, "power 1.5: «Сыворотка» +38 health, more than «Вездеход»'s")
	check(Upgrades.covers(ARMORED, Upgrades.SYNAPSE), "§8яс.25 «Вездеход» covers «Синапс»")
	check(not Upgrades.covers(Upgrades.SYNAPSE, ARMORED), "«Синапс» covers no «Вездеход»")
	check(not Upgrades.covers(ARMORED, Upgrades.SERUM), "power 1.5: «Вездеход» covers no «Сыворотка» (25 < 38)")
	Tuning.remove_modifiers(SOURCE)
	_step2(1.0)
	check_near(_gain(Upgrades.SERUM, health), 25.0, "power 1: «Сыворотка» +25 health")
	check(Upgrades.covers(ARMORED, Upgrades.SERUM), "§8яс.25 power 1: «Вездеход» covers «Сыворотка» (+25 and a dash)")
	return true


## §8яс.26: the pairs of the catalog - at the game's power one, at power 1 two; no
## other card of a choice (upgrades of both steps, crossings, the teacher's perks) covers another.
func test_the_pairs_of_the_catalog() -> bool:
	_step2(1.5)
	check_eq(_pairs(), ["armored>synapse"] as Array[String], "§8яс.26 power 1.5: «Вездеход» > «Синапс» only")
	Tuning.remove_modifiers(SOURCE)
	_step2(1.0)
	check_eq(_pairs(), ["armored>serum", "armored>synapse"] as Array[String], "§8яс.26 power 1: and «Вездеход» > «Сыворотка»")
	return true


## §8яс.25: «Вездеход» on its own place (due) and the agile style leading - the
## leading place never «Синапс»; the choice still three cards with «Вездеход» in it.
func test_the_due_crossing_keeps_what_it_covers_out() -> bool:
	_step2(1.5)
	var synapse_led := 0
	for seed_value in SEEDS:
		var run := _open_run([&"dash_ram"])
		check_eq(Styles.crossing_due(run), ARMORED, "control: «Вездеход» due")
		var ids := Styles.draw_upgrades(run, _rng(seed_value), PERKS)
		check_eq(ids.size(), Upgrades.choice_size(), "seed %d: the choice as big as ever: %s" % [seed_value, ids])
		check(ids.has(ARMORED), "seed %d: «Вездеход» on its place" % seed_value)
		check(not ids.has(Upgrades.SYNAPSE), "§8яс.25 seed %d: no «Синапс» beside «Вездеход»: %s" % [seed_value, ids])
		check(ids.any(func(id: StringName) -> bool: return Styles.style_of(id) == Styles.AGILE), "seed %d: the leading style's place kept: %s" % [seed_value, ids])
		# Control: the same cards, no crossing in the bag - «Синапс» leads now and then.
		var plain := _open_run([])
		var other := Upgrades.draw(plain.upgrades, _rng(seed_value), PERKS, Styles.held_back(plain), Styles.leading(plain))
		synapse_led += 1 if other.has(Upgrades.SYNAPSE) else 0
	check(synapse_led > 0, "control: with no «Вездеход» «Синапс» comes (%d of %d)" % [synapse_led, SEEDS])
	return true


## §8яс.25: the covered card the only one of the leading style - its place goes to
## another card, the choice not smaller.
func test_another_card_comes_in_its_stead() -> bool:
	_step2(1.5)
	for seed_value in SEEDS:
		var run := _open_run([&"dash_ram"])
		# Every agile card but «Синапс» taken to its top level (task 67: its cap).
		for id: StringName in Upgrades.pool():
			if id != Upgrades.SYNAPSE and Styles.style_of(id) == Styles.AGILE:
				run.upgrades[id] = Upgrades.LEVELS.cap(id)
		var ids := Styles.draw_upgrades(run, _rng(seed_value), PERKS)
		check_eq(ids.size(), Upgrades.choice_size(), "seed %d: three cards: %s" % [seed_value, ids])
		check(ids.has(ARMORED) and not ids.has(Upgrades.SYNAPSE), "§8яс.25 seed %d: «Вездеход», no «Синапс»: %s" % [seed_value, ids])
	return true


## §8яс.25: both in the bag (shown already) - whichever is drawn, the other never beside it.
func test_from_the_bag_either_way() -> bool:
	for power in [1.5, 1.0]:
		Tuning.remove_modifiers(SOURCE)
		_step2(power)
		var both := 0
		for seed_value in SEEDS:
			var run := _open_run([&"dash_ram", ARMORED] as Array[StringName])
			var ids := Styles.draw_upgrades(run, _rng(seed_value), PERKS)
			check_eq(ids.size(), Upgrades.choice_size(), "power %.1f seed %d: three cards" % [power, seed_value])
			var clash := _clash(ids)
			check(clash.is_empty(), "§8яс.25 power %.1f seed %d: %s" % [power, seed_value, clash])
			both += 1 if ids.has(ARMORED) or ids.has(Upgrades.SYNAPSE) else 0
		check(both > 0, "control power %.1f: «Вездеход» or «Синапс» drawn (%d)" % [power, both])
	return true


## §8яс.25 over whole runs: runs of ten choices at step 2, any style, a card taken
## from each - no choice holds a covering pair, every one as big as ever.
func test_runs_hold_no_pair() -> bool:
	for power in [1.5, 1.0]:
		Tuning.remove_modifiers(SOURCE)
		_step2(power)
		var pick := _rng(65)
		var armored_seen := 0
		for index in SEEDS / 10:
			var run := RunState.new()
			for choice in 10:
				var ids := Styles.draw_upgrades(run, _rng(index * 100 + choice), PERKS)
				check_eq(ids.size(), Upgrades.choice_size(), "power %.1f run %d choice %d: %s" % [power, index, choice, ids])
				var clash := _clash(ids)
				check(clash.is_empty(), "§8яс.25 power %.1f run %d choice %d: %s" % [power, index, choice, clash])
				armored_seen += 1 if ids.has(ARMORED) else 0
				if not ids.is_empty():
					_take(run, ids[pick.randi_range(0, ids.size() - 1)])
		check(armored_seen > 0, "control power %.1f: «Вездеход» came in the runs (%d)" % [power, armored_seen])
	return true
