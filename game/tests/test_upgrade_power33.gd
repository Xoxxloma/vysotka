## Task 33.8 (the author on build task-31d: «кажется, что нужно в любом случае
## увеличивать силу перков и снижать кд барабана… но насколько и как, пока понять
## не могу»; rules §8ян.7, the author's choice): upgrade/power 1.5 - each run
## upgrade's gain × it (a number's, a factor's part over or under 1, the servo's
## reach over the base; counts rounded, dash charges whole), on its knob and on its
## card; drum/cooldown_scale 0.75 - the loop's recharge × it (outside the cap, as the
## fists' charge), the other presets as they are. TestCase pins both at 1: this file
## sets its own. The caps of §8б.15 grow with the power (§8ян.7, the author 10 Dec:
## «поднять потолок урона вместе с силой» - «да», «потолки всем перкам тоже поднять
## да»): the fists' × it, the drum's floor ÷ it - for the upgrades, the tier's
## rewards, «Рекуператор» and «Наладчик в отгуле»; at power 1 as they were.
extends TestCase

const SOURCE := &"test_upgrade_power33"
const POWER := &"upgrade/power"
const SCALE := &"drum/cooldown_scale"
const PLAYER_SCENE := preload("res://player/player.tscn")
const COOLDOWN := 6.0
const PSYCH_EFFECTS := preload("res://run/psych_effects.gd")

var _bases: Dictionary = {}


func cleanup() -> void:
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	Tuning.remove_modifiers(TierRewards.SOURCE)
	for key: StringName in _bases:
		Tuning.set_value(key, float(_bases[key]))
	_bases.clear()
	DrumController.numbers_of = -99


## `key`'s base set to `value` for this test (put back after it).
func _set_base(key: StringName, value: float, default: float) -> void:
	if not _bases.has(key):
		_bases[key] = Tuning.base(key, default)
	Tuning.set_value(key, value)


## Each upgrade alone at level 1 (task 67): [id, its knob, the knob's owner default,
## how it changes it (add / mul / set), at power 1.5, at power 1].
func _rows() -> Array[Array]:
	return [
		[Upgrades.SERUM, &"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"], "add", 38.0, 25.0],
		[Upgrades.KAREPIN, &"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"], "add", 0.225, 0.15],
		[Upgrades.SERVO, &"fists/range", Fists.TUNING[&"fists/range"], "set", 2.8, 2.6],
		[Upgrades.SYNAPSE, &"player/dash_charges", Player.TUNING_DEFAULTS[&"player/dash_charges"], "add", 1.0, 1.0],
		[Upgrades.REFLEX, &"fists/interval", Fists.TUNING[&"fists/interval"], "mul", 1.0 / 1.3, 1.0 / 1.2],
		[Upgrades.THRUST, &"player/speed", Player.TUNING_DEFAULTS[&"player/speed"], "mul", 1.15, 1.1],
		[Upgrades.TUPOLIN, &"player/dash_speed", Player.TUNING_DEFAULTS[&"player/dash_speed"], "mul", 1.5, 1.0 + 0.5 / 1.5],
		# Task 44.5 (both steps): «Разгон» the third punch's recovery, −55 % in the game (0.45 -> 0.20 s).
		[Upgrades.WINDUP, &"fists/finisher_recovery", Fists.TUNING[&"fists/finisher_recovery"], "mul", 1.0 - 0.55, 1.0 - 0.55 / 1.5],
		[Upgrades.HYDRAULICS, PlayerDamage.KNOCKBACK_KEY, PlayerDamage.KNOCKBACK_DEFAULT, "mul", 1.3, 1.2],
		# Task 44.5 (the critic's v3 fix: the loop's 4.5 s): −20 % in the game.
		[Upgrades.TSIATIM, &"drum/cooldown", DrumController.TUNING[&"drum/cooldown"], "mul", 1.0 - 0.133 * 1.5, 0.867],
		[Upgrades.DAMPER, &"player/damage_taken_scale", Player.TUNING_DEFAULTS[&"player/damage_taken_scale"], "mul", 0.775, 0.85],
		# §8яу.18 (task 50): the fourth style's two - their rates a unit over the floor (PsychEffects).
		[Upgrades.N7, &"psy/held_per", PSYCH_EFFECTS.TUNING[&"psy/held_per"], "add", 0.02, 0.02 / 1.5],
		[Upgrades.NOBRAKES, &"psy/fists_per", PSYCH_EFFECTS.TUNING[&"psy/fists_per"], "add", 0.0075, 0.005],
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
			check_near(got, want, "33.8 power %.2f: «%s» on %s %s %.4f" % [power, Upgrades.TITLES[row[0]], key, row[3], want], 0.0005)
	Upgrades.clear()
	return true


func test_the_cards_say_the_powered_numbers() -> bool:
	Tuning.set_value(POWER, 1.5)
	var want: Dictionary[StringName, String] = {
		Upgrades.SERUM: "Максимум здоровья +38. Столько же лечит сразу.",
		Upgrades.KAREPIN: "Урон кулака и сильного удара +23%.",
		Upgrades.SERVO: "Кулак достаёт на 2,8 м вместо 2,2.",
		Upgrades.SYNAPSE: "+1 заряд рывка.",
		Upgrades.REFLEX: "Кулак бьёт на 30% чаще.",
		# Task 51: upgrade/thrust 1.1 (1.15 before).
		Upgrades.THRUST: "Скорость бега +15%.",
		# Task 44.5 (the catalog, both steps): the dash hits on its way; «Разгон» the third blow's recovery.
		# Task 67 (the critic's table: +50 % at level 1; the lead: 25 % of a fist at 1).
		Upgrades.TUPOLIN: "Рывок на 50% длиннее и бьёт всех на пути: 25% урона кулака.",
		Upgrades.WINDUP: "Пауза после третьего удара серии короче на 55%.",
		Upgrades.HYDRAULICS: "Отброшенный враг летит в 1,7 раза дальше.",
		Upgrades.TSIATIM: "Перезарядка барабана −20%.",
		Upgrades.RECUPERATOR: "Каждый попавший взмах кулака снимает с перезарядки барабана ещё 0,3 с.",
		Upgrades.DAMPER: "Входящий урон −23%.",
		Upgrades.NANOREM: "Ниже 30% здоровья лечит 1,5 в секунду, до 30 за комнату. После удара — пауза 3 с.",
		Upgrades.N7: "Чем выше психоз, тем сильнее удар по оглушённому и замедленному: +2% за единицу над кобальтом, до +60%.",
		Upgrades.NOBRAKES: "Чем выше психоз, тем сильнее кулак: +3% за каждые 4 над кобальтом.",
		# Task 34's two: no gain of theirs under the power (their numbers §8яо.4-5's).
		Upgrades.CHRONOTRAIL: "Рывок оставляет след на 3 с: враги в нём получают 10 урона в секунду.",
		Upgrades.HARD_LANDING: "В конце рывка удар вокруг на 2,5 м: треть урона кулака и отброс.",
	}
	for id: StringName in Upgrades.ALL:
		check_eq(Upgrades.line(id), want.get(id, "?"), "33.8 power 1.5: «%s»'s card" % Upgrades.TITLES[id])
	# Power 1: the catalog's lines, word for word.
	Tuning.set_value(POWER, 1.0)
	var catalog := _catalog()
	check(catalog.size() >= Upgrades.ALL.size(), "control: the catalog's table read (%d rows)" % catalog.size())
	for id: StringName in Upgrades.ALL:
		check_eq(Upgrades.line(id), catalog.get(Upgrades.TITLES[id], "?"), "33.8 power 1: «%s» as the catalog" % Upgrades.TITLES[id])
	return true


## docs/catalog.md's table «Улучшения»: the name -> its effect.
static func _catalog() -> Dictionary:
	var text := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/catalog.md").simplify_path())
	var out: Dictionary = {}
	var inside := false
	for line in text.split("\n"):
		if line.begins_with("## "):
			inside = line.strip_edges() == "## Улучшения"
		elif inside and line.begins_with("| «"):
			var cells := line.split("|")
			out[cells[1].strip_edges().trim_prefix("«").trim_suffix("»")] = cells[2].strip_edges()
	return out


## Rules §8ян.7: the caps grow with the power - at 1.5 the fists' +45 %, the drum's
## floor 2.67 s; «Карепин» ур. 2 +45 % whole, «Циатим» ур. 2 ×0.72 (task 67's −28 %);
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
	check(Upgrades.candidates({Upgrades.KAREPIN: 1}).has(Upgrades.KAREPIN), "§8ян.7 «Карепин» offered a level up")
	Upgrades.apply({Upgrades.KAREPIN: 2})
	check_near(Tuning.f(&"fists/damage_scale", 1.0), 1.45, "§8ян.7 on the knob: the fists ×1.45")
	Upgrades.clear()
	# The loop's base 6 s: «Циатим» ×0.8 = 4.8 s, twice ×0.64 = 3.84 s - over 2.67 s.
	var once := 1.0 - 0.133 * 1.5
	_set_base(&"drum/preset", 7.0, DrumController.TUNING[&"drum/preset"])
	_set_base(&"drum/cooldown", COOLDOWN, DrumController.TUNING[&"drum/cooldown"])
	var second := 1.0 - 0.28
	check_near(Upgrades.drum_factor(1), once, "44.5 «Циатим» ур. 1: ×0.8")
	check_near(Upgrades.drum_factor(2), second, "task 67 «Циатим» ур. 2: ×0.72 (4.32 s of 6)")
	check(Upgrades.candidates({Upgrades.TSIATIM: 1}).has(Upgrades.TSIATIM), "33.8 and offered a level up")
	Upgrades.apply({Upgrades.TSIATIM: 2})
	check_near(Tuning.f(&"drum/cooldown", COOLDOWN), COOLDOWN * second, "§8ян.7 on the knob: 4.32 s")
	Upgrades.clear()
	# drum/cooldown_scale on top, outside the cap (as the fists' charge): the same.
	Tuning.set_value(SCALE, 0.75)
	check_near(Upgrades.drum_factor(2), second, "§8ян.7 the scale outside the cap: ур. 2 ×0.72 at 0.75 too")
	# A base the floor holds: 3.2 s × 0.72 = 2.3 s - held at 2.67 s, at it after ур. 1 (2.56 s).
	_set_base(&"drum/cooldown", 3.2, DrumController.TUNING[&"drum/cooldown"])
	check_near(Upgrades.drum_factor(2), (4.0 / 1.5) / 3.2, "§8б.15 under the floor: held at 2.67 s")
	check(not Upgrades.candidates({Upgrades.TSIATIM: 1}).has(Upgrades.TSIATIM), "§8б.15 at the floor: not offered")
	# Power 1: the catalog's caps, as before; 5 s × 0.76 (ур. 3) = 3.8 s - held at 4.
	Tuning.set_value(POWER, 1.0)
	_set_base(&"drum/cooldown", 5.0, DrumController.TUNING[&"drum/cooldown"])
	check_near(TierRewards.punch_cap(), 0.3, "power 1: the fists' cap +30 %")
	check_near(TierRewards.drum_floor(), 4.0, "power 1: the floor 4 s")
	check_near(Upgrades.punch(3), 0.3, "power 1: «Карепин» held at +0.3")
	check_near(Upgrades.drum_factor(3), 4.0 / 5.0, "power 1: «Циатим» ур. 3 held at 4 s of 5")
	return true


## The hero and the loop's drum (as test_drum_loop's stage) under `preset`, its
## recharge drum/cooldown 6 s; in a fight, charged.
func _drum(preset: float) -> DrumController:
	_set_base(&"drum/enabled", 1.0, DrumController.TUNING[&"drum/enabled"])
	_set_base(&"drum/preset", preset, DrumController.TUNING[&"drum/preset"])
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"psychosis/bonus_max", Tuning.Op.SET, 0.0)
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
	var loop := _drum(7.0)
	check(Tuning.has_key(SCALE) and is_equal_approx(Tuning.default_of(SCALE), 0.75), "33.8 %s 0.75 by default, known (F1) from the run's start" % SCALE)
	Tuning.set_value(SCALE, 0.75)
	check(loop.is_loop(), "control: the loop")
	check_eq(loop.loop_shot()["outcome"], DrumController.LOOP_SHOT, "control: the strike fired the drum")
	check_near(loop.cooldown_left(), COOLDOWN * 0.75, "33.8 the loop's recharge 6 × 0.75 = 4.5 s", 0.001)
	# Live: the knob turned in F1 counts from the next recharge.
	Tuning.set_value(SCALE, 0.5)
	loop.cut_cooldown(100.0, 0.0)
	check(loop.cooldown_left() <= 0.0, "control: charged again by the fists")
	loop.loop_shot()
	check_near(loop.cooldown_left(), COOLDOWN * 0.5, "33.8 turned to 0.5: the next one 3 s", 0.001)
	loop.get_parent().queue_free()
	# Another preset (step 3, F fires): its recharge as it was.
	var step := _drum(3.0)
	check(not step.is_loop(), "control: step 3")
	check(step.fire(), "control: the shot")
	check_near(step.cooldown_left(), COOLDOWN, "33.8 out of the loop: 6 s, no scale", 0.001)
	return true


## Rules §8ян.7: the tier's rewards (+10 % fists, −10 % recharge) meet the same
## grown caps - at 1.5 the fists to +45 %, the recharge to 2.67 s; at 1 as before.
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


## Rules §8ян.7 on what the director does: «Рекуператор» cuts the recharge to the
## grown floor (out of the loop: the loop's fists charge it outside the cap); the
## off-shift's fists (§8ш.6) have room under the grown cap, and a reward of the
## fists makes them give way only past it.
func test_the_director_meets_the_grown_caps() -> bool:
	_set_base(&"reward/punch_max", 0.3, TierRewards.TUNING[&"reward/punch_max"])
	_set_base(&"reward/drum_cooldown_min", 4.0, TierRewards.TUNING[&"reward/drum_cooldown_min"])
	Tuning.set_value(POWER, 1.5)
	var step := _drum(3.0)
	var director := RunDirector.new()
	director.run = RunState.new()
	director._drum = step
	director.run.upgrades[Upgrades.RECUPERATOR] = 1
	check(not step.is_loop() and step.fire(), "control: step 3, the shot")
	director.call(&"_on_swing_resolved", 1, 0)
	check_near(step.cooldown_left(), COOLDOWN - 0.3, "control: ур. 1 −0.3 s a swing at 1.5")
	for i in 20:
		director.call(&"_on_swing_resolved", 1, 0)
	check_near(step.cooldown_left(), 4.0 / 1.5, "§8ян.7 «Рекуператор»: ready 2.67 s after the shot, not sooner", 0.02)
	director.run.upgrades.clear()
	director.run.punch = 0.3
	check_near(float(director._events_part.call(&"_fists_room")), 0.15, "§8ян.7 «Наладчик в отгуле»: +30 % of +45 %, room for 15 %")
	director.run.punch = 0.2
	director.run.punch_tier = 0.2
	director._rewards_part.call(&"_give", TierRewards.PUNCH, 0.1)
	check_near(director.run.punch, 0.3, "control: the reward +10 %")
	check_near(director.run.punch_tier, 0.15, "§8ян.7 the off-shift's fists give way to +45 %: 0.15 kept")
	Tuning.set_value(POWER, 1.0)
	check_near(float(director._events_part.call(&"_fists_room")), 0.0, "power 1: +30 % and +15 % - no room")
	director.free()
	return true
