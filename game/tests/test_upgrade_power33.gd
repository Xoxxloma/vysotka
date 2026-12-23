## Rules §8ян.7, §8б.15: upgrade/power - each run upgrade's gain × it, on its knob and its card;
## drum/cooldown_scale - the loop's recharge × it, outside the cap. The caps grow with the power (the fists' ×,
## the drum's floor ÷) for upgrades, tier rewards and «Наладчик в отгуле». pinned() lays both at 1 and puts back
## what a test turns.
extends TestCase

const SOURCE := &"test_upgrade_power33"
const POWER := &"upgrade/power"
const SCALE := &"drum/cooldown_scale"
const PLAYER_SCENE := preload("res://player/player.tscn")
const COOLDOWN := 6.0
const PSYCH_EFFECTS := preload("res://run/psych_effects.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
## docs/catalog.md's «Улучшения».
const CATALOG := preload("res://tests/qa/catalog_table.gd")

var _bases: Dictionary = {}


## No psychosis ladder (psychosis/ladder 0): this file's own numbers at a psychosis level; the ladder's steps are test_psychosis_ladder58's.
## The catalog's numbers (upgrade/power 1) and recharge (drum/cooldown_scale 1) till a test turns them (§8ян.7).
## §8яс.14: step 1 (`upgrade/styles_step` 1; the game's is 2) - the test of step 1's caps, pool or chambers
## (§8яс.10: step 2 has no caps, its own cards and augments).
## §8яь.5: the cards' and the modules' levels grow up to the opening's stage - the test's levels 1-3 and
## crossings at stage 4, every one open.
func pinned() -> Dictionary:
	return {&"psychosis/ladder": 0.0, POWER: 1.0, SCALE: 1.0, &"upgrade/styles_step": 1.0, &"meta/unlock_stage": 4.0}


func cleanup() -> void:
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in _bases:
		Tuning.set_value(key, float(_bases[key]))
	_bases.clear()


## `key`'s base set to `value` for this test (put back after it).
func _set_base(key: StringName, value: float, default: float) -> void:
	if not _bases.has(key):
		_bases[key] = Tuning.base(key, default)
	Tuning.set_value(key, value)


## Each upgrade alone at level 1: [id, its knob, the knob's owner default,
## how it changes it (add / mul / set), at power 1.5, at power 1].
func _rows() -> Array[Array]:
	return [
		[&"serum", &"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"], "add", 38.0, 25.0],
		[&"karepin", &"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"], "add", 0.225, 0.15],
		[&"servo", &"fists/range", Fists.TUNING[&"fists/range"], "set", 2.8, 2.6],
		[&"synapse", &"player/dash_charges", Player.TUNING_DEFAULTS[&"player/dash_charges"], "add", 1.0, 1.0],
		[&"reflex", &"fists/interval", Fists.TUNING[&"fists/interval"], "mul", 1.0 / 1.3, 1.0 / 1.2],
		[&"thrust", &"player/speed", Player.TUNING_DEFAULTS[&"player/speed"], "mul", 1.15, 1.1],
		[&"tupolin", &"player/dash_speed", Player.TUNING_DEFAULTS[&"player/dash_speed"], "mul", 1.5, 1.0 + 0.5 / 1.5],
		# «Разгон» the third punch's recovery, −55 % in the game (0.45 -> 0.20 s).
		[&"windup", &"fists/finisher_recovery", Fists.TUNING[&"fists/finisher_recovery"], "mul", 1.0 - 0.55, 1.0 - 0.55 / 1.5],
		[&"hydraulics", PlayerDamage.KNOCKBACK_KEY, PlayerDamage.KNOCKBACK_DEFAULT, "mul", 1.3, 1.2],
		# −20 % in the game.
		[&"tsiatim", &"drum/cooldown", DrumController.TUNING[&"drum/cooldown"], "mul", 1.0 - 0.133 * 1.5, 0.867],
		[&"damper", &"player/damage_taken_scale", Player.TUNING_DEFAULTS[&"player/damage_taken_scale"], "mul", 0.775, 0.85],
		# §8яу.18: the fourth style's two - their rates a unit over the floor (PsychEffects).
		[&"n7", &"psy/held_per", PSYCH_EFFECTS.TUNING[&"psy/held_per"], "add", 0.02, 0.02 / 1.5],
		[&"nobrakes", &"psy/fists_per", PSYCH_EFFECTS.TUNING[&"psy/fists_per"], "add", 0.0075, 0.005],
	]


func test_each_upgrade_s_gain_times_the_power() -> bool:
	Upgrades.register()
	# «Циатим»'s ×0.7 clear of the 4 s cap whatever a test before left on the base.
	_set_base(&"drum/cooldown", 10.0, DrumController.TUNING[&"drum/cooldown"])
	check(Tuning.has_key(POWER) and is_equal_approx(Tuning.default_of(POWER), 1.5), "33.8 %s 1.5 by default, known (F1) with the upgrades" % POWER)
	for power: float in [1.5, 1.0]:
		Tuning.set_value(POWER, power)
		for row in _rows():
			Upgrades.clear()
			var key: StringName = row[1]
			var before := Tuning.f(key, float(row[2]))
			Upgrades.apply({row[0]: 1})
			var after := Tuning.f(key, float(row[2]))
			var got := after - before if row[3] == "add" else (after if row[3] == "set" else after / maxf(before, 0.0001))
			var want: float = row[4] if is_equal_approx(power, 1.5) else row[5]
			var id: StringName = row[0]
			check_near(got, want, "33.8 power %.2f: «%s» on %s %s %.4f" % [power, Upgrades.title_of(id), key, row[3], want], 0.0005)
	Upgrades.clear()
	return true


func test_the_cards_say_the_powered_numbers() -> bool:
	Tuning.set_value(POWER, 1.5)
	var want: Dictionary[StringName, String] = {
		&"serum": "Максимум здоровья +38. Столько же лечит сразу.",
		&"karepin": "Урон кулака и сильного удара +23%.",
		&"servo": "Кулак достаёт на 2,8 м вместо 2,2.",
		&"synapse": "+1 заряд рывка.",
		&"reflex": "Кулак бьёт на 30% чаще.",
		# upgrade/thrust 1.1.
		&"thrust": "Скорость бега +15%.",
		# The dash hits on its way; «Разгон» the third blow's recovery; +50 % at level 1, 25 % of a fist.
		&"tupolin": "Рывок на 50% длиннее и бьёт всех на пути: 25% урона кулака.",
		&"windup": "Пауза после третьего удара серии короче на 55%.",
		&"hydraulics": "Отброшенный враг летит в 1,7 раза дальше.",
		&"tsiatim": "Перезарядка барабана −20%.",
		&"recuperator": "Каждый попавший взмах кулака снимает с перезарядки барабана ещё 0,3 с.",
		&"damper": "Входящий урон −23%.",
		&"nanorem": "Ниже 30% здоровья лечит 1,5 в секунду, до 30 за комнату. После удара — пауза 3 с.",
		&"n7": "Чем выше психоз, тем сильнее удар по оглушённому и замедленному: +2% за единицу над кобальтом, до +60%.",
		&"nobrakes": "Чем выше психоз, тем сильнее кулак: +3% за каждые 4 над кобальтом.",
		# No gain of theirs under the power (their numbers §8яо.4-5's).
		&"chronotrail": "Рывок оставляет след на 3 с: враги в нём получают 10 урона в секунду.",
		&"hard_landing": "В конце рывка удар вокруг на 2,5 м: треть урона кулака и отброс.",
	}
	for id: StringName in StyleCards.offered_ids(1):
		check_eq(Upgrades.line(id), want.get(id, "?"), "33.8 power 1.5: «%s»'s card" % Upgrades.title_of(id))
	# Power 1: the catalog's lines, word for word.
	Tuning.set_value(POWER, 1.0)
	var catalog := _catalog()
	check(catalog.size() >= StyleCards.offered_ids(1).size(), "control: the catalog's table read (%d rows)" % catalog.size())
	for id: StringName in StyleCards.offered_ids(1):
		check_eq(Upgrades.line(id), catalog.get(Upgrades.title_of(id), "?"), "33.8 power 1: «%s» as the catalog" % Upgrades.title_of(id))
	return true


## docs/catalog.md's table «Улучшения»: the name -> its effect.
static func _catalog() -> Dictionary:
	var out: Dictionary = {}
	for name: String in CATALOG.UPGRADES:
		out[name] = CATALOG.UPGRADES[name][0]
	return out


## Rules §8ян.7: the caps grow with the power - at 1.5 the fists' +45 %, the drum's
## floor 2.67 s; «Карепин» ур. 2 +45 % whole, «Циатим» ур. 2 ×0.72 (−28 %);
## past them held. At power 1 +30 % and 4 s. Step 1 only (§8яс.10).
func test_the_caps_grow_with_the_power() -> bool:
	_set_base(&"reward/punch_max", 0.3, TierRewards.TUNING[&"reward/punch_max"])
	_set_base(&"reward/drum_cooldown_min", 4.0, TierRewards.TUNING[&"reward/drum_cooldown_min"])
	Tuning.set_value(POWER, 1.5)
	check_near(TierRewards.punch_cap(), 0.45, "§8ян.7 the fists' cap 0.3 × 1.5")
	check_near(TierRewards.drum_floor(), 4.0 / 1.5, "§8ян.7 the drum's floor 4 ÷ 1.5 = 2.67 s")
	check_near(Upgrades.punch(1), 0.225, "33.8 «Карепин» ур. 1: +0.225")
	check_near(Upgrades.punch(2), 0.45, "§8ян.7 «Карепин» ур. 2: +0.45 whole")
	check_near(Upgrades.punch(3), 0.45, "§8б.15 ур. 3 past the cap: held at +0.45")
	check(Upgrades.candidates({&"karepin": 1}).has(&"karepin"), "§8ян.7 «Карепин» offered a level up")
	Upgrades.apply({&"karepin": 2})
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.45, "§8ян.7 on the knob: the fists ×1.45")
	Upgrades.clear()
	# The loop's base 6 s: «Циатим» ×0.8 = 4.8 s, twice ×0.64 = 3.84 s - over 2.67 s.
	var once := 1.0 - 0.133 * 1.5
	_set_base(&"drum/cooldown", COOLDOWN, DrumController.TUNING[&"drum/cooldown"])
	var second := 1.0 - 0.28
	check_near(Upgrades.drum_factor(1), once, "44.5 «Циатим» ур. 1: ×0.8")
	check_near(Upgrades.drum_factor(2), second, "task 67 «Циатим» ур. 2: ×0.72 (4.32 s of 6)")
	check(Upgrades.candidates({&"tsiatim": 1}).has(&"tsiatim"), "33.8 and offered a level up")
	Upgrades.apply({&"tsiatim": 2})
	check_near(Tuning.f(&"drum/cooldown", COOLDOWN), COOLDOWN * second, "§8ян.7 on the knob: 4.32 s")
	Upgrades.clear()
	# drum/cooldown_scale on top, outside the cap (as the fists' charge): the same.
	Tuning.set_value(SCALE, 0.75)
	check_near(Upgrades.drum_factor(2), second, "§8ян.7 the scale outside the cap: ур. 2 ×0.72 at 0.75 too")
	# A base the floor holds: 3.2 s × 0.72 = 2.3 s - held at 2.67 s, at it after ур. 1 (2.56 s).
	_set_base(&"drum/cooldown", 3.2, DrumController.TUNING[&"drum/cooldown"])
	check_near(Upgrades.drum_factor(2), (4.0 / 1.5) / 3.2, "§8б.15 under the floor: held at 2.67 s")
	check(not Upgrades.candidates({&"tsiatim": 1}).has(&"tsiatim"), "§8б.15 at the floor: not offered")
	# Power 1: the catalog's caps; 5 s × 0.76 (ур. 3) = 3.8 s - held at 4.
	Tuning.set_value(POWER, 1.0)
	_set_base(&"drum/cooldown", 5.0, DrumController.TUNING[&"drum/cooldown"])
	check_near(TierRewards.punch_cap(), 0.3, "power 1: the fists' cap +30 %")
	check_near(TierRewards.drum_floor(), 4.0, "power 1: the floor 4 s")
	check_near(Upgrades.punch(3), 0.3, "power 1: «Карепин» held at +0.3")
	check_near(Upgrades.drum_factor(3), 4.0 / 5.0, "power 1: «Циатим» ур. 3 held at 4 s of 5")
	return true


## The hero and the game's drum, the loop (as test_drum_loop's stage), its recharge
## drum/cooldown 6 s; in a fight, charged.
func _drum() -> DrumController:
	_set_base(&"drum/enabled", 1.0, DrumController.TUNING[&"drum/enabled"])
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"drum/cooldown", Tuning.Op.SET, COOLDOWN)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var controller := Stage.add_drum(holder, player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	controller.setup(rng)
	controller.combat_active = true
	return controller


func test_the_loop_s_recharge_times_the_scale() -> bool:
	var loop := _drum()
	check(Tuning.has_key(SCALE) and is_equal_approx(Tuning.default_of(SCALE), 0.75), "33.8 %s 0.75 by default, known (F1) from the run's start" % SCALE)
	Tuning.set_value(SCALE, 0.75)
	check(loop.is_enabled(), "control: the loop")
	check_eq(loop.loop_shot()["outcome"], DrumController.LOOP_SHOT, "control: the strike fired the drum")
	check_near(loop.cooldown_left(), COOLDOWN * 0.75, "33.8 the loop's recharge 6 × 0.75 = 4.5 s", 0.001)
	# Live: the knob turned in F1 counts from the next recharge.
	Tuning.set_value(SCALE, 0.5)
	loop.cut_cooldown(100.0)
	check(loop.cooldown_left() <= 0.0, "control: charged again by the fists")
	loop.loop_shot()
	check_near(loop.cooldown_left(), COOLDOWN * 0.5, "33.8 turned to 0.5: the next one 3 s", 0.001)
	return true


## Rules §8ян.7: the tier's rewards (+10 % fists, −10 % recharge) meet the same
## grown caps - at 1.5 the fists to +45 %, the recharge to 2.67 s; at 1 the base caps.
func test_the_tier_s_rewards_meet_the_grown_caps() -> bool:
	_set_base(&"reward/punch_max", 0.3, TierRewards.TUNING[&"reward/punch_max"])
	_set_base(&"reward/drum_cooldown_min", 4.0, TierRewards.TUNING[&"reward/drum_cooldown_min"])
	Tuning.set_value(POWER, 1.5)
	check(TierRewards.candidates(0.0, 0.3, 0.0, COOLDOWN).has(TierRewards.PUNCH), "§8ян.7 +30 % of +45 %: the fists offered still")
	check(not TierRewards.candidates(0.0, 0.45, 0.0, COOLDOWN).has(TierRewards.PUNCH), "§8ян.7 at +45 %: not offered")
	check_near(TierRewards.punch_after(0.3, 0.1), 0.4, "§8ян.7 +30 % and +10 %: +40 %")
	check_near(TierRewards.punch_after(0.4, 0.1), 0.45, "§8ян.7 held at +45 %")
	# 6 s cut by a third: 4 s - over 2.67 s, offered still; past it held.
	check(TierRewards.candidates(0.0, 0.0, 1.0 / 3.0, COOLDOWN).has(TierRewards.DRUM), "§8ян.7 at 4 s: the recharge offered still")
	check_near(TierRewards.drum_cut_after(0.5, 0.1, COOLDOWN), 1.0 - (4.0 / 1.5) / COOLDOWN, "§8ян.7 held at 2.67 s of 6")
	Tuning.set_value(POWER, 1.0)
	check(not TierRewards.candidates(0.0, 0.3, 0.0, COOLDOWN).has(TierRewards.PUNCH), "power 1: +30 % the cap")
	check_near(TierRewards.punch_after(0.3, 0.1), 0.3, "power 1: held at +30 %")
	check(not TierRewards.candidates(0.0, 0.0, 1.0 / 3.0, COOLDOWN).has(TierRewards.DRUM), "power 1: 4 s the floor")
	check_near(TierRewards.drum_cut_after(0.5, 0.1, COOLDOWN), 1.0 - 4.0 / COOLDOWN, "power 1: held at 4 s of 6")
	return true


## Rules §8ян.7 on what the director does: the off-shift's fists (§8ш.6) have room
## under the grown cap, and a reward of the fists makes them give way only past it.
## (The loop's fists charge the drum outside the cap: «Рекуператор» meets no floor.)
func test_the_director_meets_the_grown_caps() -> bool:
	_set_base(&"reward/punch_max", 0.3, TierRewards.TUNING[&"reward/punch_max"])
	Tuning.set_value(POWER, 1.5)
	var director := RunDirector.new()
	director.run = RunState.new()
	director.run.punch = 0.3
	check_near(float(director.services.events.call(&"_fists_room")), 0.15, "§8ян.7 «Наладчик в отгуле»: +30 % of +45 %, room for 15 %")
	director.run.punch = 0.2
	director.run.punch_tier = 0.2
	director.services.rewards.give(TierRewards.PUNCH, 0.1)
	check_near(director.run.punch, 0.3, "control: the reward +10 %")
	check_near(director.run.punch_tier, 0.15, "§8ян.7 the off-shift's fists give way to +45 %: 0.15 kept")
	Tuning.set_value(POWER, 1.0)
	check_near(float(director.services.events.call(&"_fists_room")), 0.0, "power 1: +30 % and +15 % - no room")
	director.free()
	return true
