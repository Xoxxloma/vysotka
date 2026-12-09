## Task 33.8 (the author on build task-31d: «кажется, что нужно в любом случае
## увеличивать силу перков и снижать кд барабана… но насколько и как, пока понять
## не могу»; rules §8ян.7, the author's choice): upgrade/power 1.5 - each run
## upgrade's gain × it (a number's, a factor's part over or under 1, the servo's
## reach over the base; counts rounded, dash charges whole), on its knob and on its
## card, the caps as they were; drum/cooldown_scale 0.75 - the loop's recharge × it
## (outside the cap, as the fists' charge), the other presets as they are. TestCase
## pins both at 1: this file sets its own.
extends TestCase

const SOURCE := &"test_upgrade_power33"
const POWER := &"upgrade/power"
const SCALE := &"drum/cooldown_scale"
const PLAYER_SCENE := preload("res://player/player.tscn")
const COOLDOWN := 6.0

var _bases: Dictionary = {}


func cleanup() -> void:
	super.cleanup()
	Upgrades.clear()
	Tuning.remove_modifiers(SOURCE)
	for key: StringName in _bases:
		Tuning.set_value(key, float(_bases[key]))
	_bases.clear()
	DrumController.numbers_of = -99


## `key`'s base set to `value` for this test (put back after it).
func _set_base(key: StringName, value: float, default: float) -> void:
	if not _bases.has(key):
		_bases[key] = Tuning.base(key, default)
	Tuning.set_value(key, value)


## Each upgrade alone: [id, its knob, the knob's owner default, how it changes it
## (add / mul / set), at power 1.5, at power 1].
func _rows() -> Array[Array]:
	return [
		[Upgrades.SERUM, &"player/max_hp", Player.TUNING_DEFAULTS[&"player/max_hp"], "add", 38.0, 25.0],
		[Upgrades.KAREPIN, &"fists/damage_scale", Fists.TUNING[&"fists/damage_scale"], "add", 0.225, 0.15],
		[Upgrades.SERVO, &"fists/range", Fists.TUNING[&"fists/range"], "set", 3.1, 2.8],
		[Upgrades.SYNAPSE, &"player/dash_charges", Player.TUNING_DEFAULTS[&"player/dash_charges"], "add", 1.0, 1.0],
		[Upgrades.REFLEX, &"fists/interval", Fists.TUNING[&"fists/interval"], "mul", 1.0 / 1.3, 1.0 / 1.2],
		[Upgrades.THRUST, &"player/speed", Player.TUNING_DEFAULTS[&"player/speed"], "mul", 1.225, 1.15],
		[Upgrades.TUPOLIN, &"player/dash_speed", Player.TUNING_DEFAULTS[&"player/dash_speed"], "mul", 1.75, 1.5],
		[Upgrades.WINDUP, &"strike/windup", Strike.TUNING[&"strike/windup"], "mul", 0.5, 2.0 / 3.0],
		[Upgrades.HYDRAULICS, PlayerDamage.KNOCKBACK_KEY, PlayerDamage.KNOCKBACK_DEFAULT, "mul", 1.6, 1.4],
		[Upgrades.TSIATIM, &"drum/cooldown", DrumController.TUNING[&"drum/cooldown"], "mul", 0.7, 0.8],
		[Upgrades.DAMPER, &"player/damage_taken_scale", Player.TUNING_DEFAULTS[&"player/damage_taken_scale"], "mul", 0.775, 0.85],
		[Upgrades.N7, &"psychosis/gain_scale", Psychosis.DEFAULTS[&"psychosis/gain_scale"], "mul", 0.625, 0.75],
		[Upgrades.NOBRAKES, PlayerDamage.SCALE_KEY, PlayerDamage.SCALE_DEFAULT, "mul", 1.525, 1.35],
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
		Upgrades.SERUM: "+38 к здоровью и к максимуму",
		Upgrades.KAREPIN: "урон удара +23%",
		Upgrades.SERVO: "дальность удара 3,1 м вместо 2,2",
		Upgrades.SYNAPSE: "+1 заряд рывка",
		Upgrades.REFLEX: "скорость атаки +30%",
		Upgrades.THRUST: "скорость бега +23%",
		Upgrades.TUPOLIN: "рывок на 75% длиннее",
		Upgrades.WINDUP: "подготовка сильного удара на 50% быстрее",
		Upgrades.HYDRAULICS: "отброшенный враг летит в 2,6 раза дальше",
		Upgrades.TSIATIM: "перезарядка барабана −30%",
		Upgrades.RECUPERATOR: "усиливает зарядку кулаками: ещё −0,45 с за взмах с попаданием",
		Upgrades.DAMPER: "входящий урон −23%",
		Upgrades.NANOREM: "восстанавливает 1,5 здоровья в секунду, пока здоровье ниже 30%; после удара — пауза 3 с; второй раз поднимает порог до 50%",
		Upgrades.N7: "психоз растёт на 38% медленнее",
		Upgrades.NOBRAKES: "урон +53%, но психоз +15 сразу и растёт быстрее",
		# Task 34's two: no gain of theirs under the power (their numbers §8яо.4-5's).
		Upgrades.CHRONOTRAIL: "за рывком на 3 с — полоса искажённого времени: 10 урона в секунду тем, кто в ней",
		Upgrades.HARD_LANDING: "в конце рывка удар по площади 2,5 м: половина удара кулаком и отброс",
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


func test_the_caps_hold_at_the_power() -> bool:
	Tuning.set_value(POWER, 1.5)
	check_near(Upgrades.punch(1), 0.225, "33.8 «Карепин» once: +0.225")
	check_near(Upgrades.punch(2), TierRewards.tuned(&"reward/punch_max"), "§8б.15 twice: +0.45 held at reward/punch_max")
	# The loop's base 6 s: «Циатим» ×0.7 = 4.2 s, over the 4 s cap; twice held at 4 s.
	_set_base(&"drum/preset", 7.0, DrumController.TUNING[&"drum/preset"])
	_set_base(&"drum/cooldown", COOLDOWN, DrumController.TUNING[&"drum/cooldown"])
	check_near(Upgrades.drum_factor(1), 0.7, "33.8 «Циатим» once: ×0.7")
	check_near(Upgrades.drum_factor(2), 4.0 / COOLDOWN, "§8б.15 twice: held at 4 s of 6")
	# drum/cooldown_scale on top, outside the cap (as the fists' charge): the same.
	Tuning.set_value(SCALE, 0.75)
	check_near(Upgrades.drum_factor(1), 0.7, "33.8 the scale outside the cap: «Циатим» ×0.7 at 0.75 too")
	check(Upgrades.candidates({Upgrades.TSIATIM: 1}).has(Upgrades.TSIATIM), "33.8 and offered a second time")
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
	check_eq(loop.strike_shot()["outcome"], DrumController.STRIKE_SHOT, "control: the strike fired the drum")
	check_near(loop.cooldown_left(), COOLDOWN * 0.75, "33.8 the loop's recharge 6 × 0.75 = 4.5 s", 0.001)
	# Live: the knob turned in F1 counts from the next recharge.
	Tuning.set_value(SCALE, 0.5)
	loop.cut_cooldown(100.0, 0.0)
	check(loop.cooldown_left() <= 0.0, "control: charged again by the fists")
	loop.strike_shot()
	check_near(loop.cooldown_left(), COOLDOWN * 0.5, "33.8 turned to 0.5: the next one 3 s", 0.001)
	loop.get_parent().queue_free()
	# Another preset (step 3, F fires): its recharge as it was.
	var step := _drum(3.0)
	check(not step.is_loop(), "control: step 3")
	check(step.fire(), "control: the shot")
	check_near(step.cooldown_left(), COOLDOWN, "33.8 out of the loop: 6 s, no scale", 0.001)
	return true
