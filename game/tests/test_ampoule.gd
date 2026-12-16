## Rules §8яа.3, 7 with §8яа.8а (task 22, D-073): the ampoule - held 0.3 s on its
## key (C, the pad's B): psychosis to the floor, the floor +5 (+4, +3 with the
## doctor's «Стабилизатор»), the hero still 0.5 s; one a run (+1 with «Сброс»);
## not spent at the floor; not read the first 0.2 s after a screen. The install
## screen: «психоз за выстрел: +N» for an active module, none for a passive one.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_ampoule"

var _player: Player
var _controller: DrumController


func cleanup() -> void:
	Input.action_release(&"ampoule")
	Tuning.remove_modifiers(SOURCE)
	MetaPerks.clear()
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _knob(key: StringName, value: float, op: Tuning.Op = Tuning.Op.SET) -> void:
	Tuning.add_modifier(SOURCE, key, op, value)


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"run/structure", 1.0], [&"psychosis/start_accumulated", 0.0],
			[&"psychosis/floor_mode", 1.0], [&"psychosis/base_normal", 0.0], [&"psychosis/base_handmade", 0.0]]:
		_knob(row[0], row[1])
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.input_enabled = true


## The key held `seconds` (game time), then let go.
func _hold(seconds: float) -> void:
	Input.action_press(&"ampoule")
	await seconds(seconds)
	Input.action_release(&"ampoule")
	await physics_frames(2)


## §8яд (task 25, section 4): a press pricks (no hold) - psychosis to the floor,
## the floor +5, the hero still; one a run - with none left a press says
## «Ампул нет» beside him and does nothing.
func test_the_prick_to_the_floor_the_floor_plus_five_the_hero_still() -> bool:
	_stage()
	await physics_frames(3)
	_controller.raise_floor_to(10.0)
	_controller.set_psychosis_total(60.0)
	check_eq(_controller.ampoules_left(), 1, "§8яа.3 one a run")
	check(_controller.can_use_ampoule(), "control: may be pricked")
	check_near(_controller.ampoule_hold_share(), 1.0, "§8яд its ring full: one may be pricked", 0.001)
	await _hold(0.05)
	check_near(_controller.psychosis_floor(), 15.0, "§8яд a press: the floor +5", 0.001)
	check_near(_controller.psychosis_total(), 15.0, "psychosis to the floor", 0.001)
	check(_player.is_stunned(), "§8яа.3 the hero still (0.5 s)")
	await seconds(0.6)
	check(not _player.is_stunned(), "and moving again")
	check_eq(_controller.ampoules_left(), 0, "spent")
	check_near(_controller.ampoule_hold_share(), 0.0, "its ring empty", 0.001)
	_controller.set_psychosis_total(60.0)
	await _hold(0.05)
	check_near(_controller.psychosis_total(), 60.0, "§8яа.3 none left: nothing", 0.001)
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has(Strings.of(ChamberMark.NO_AMPOULES_TEXT)), "§8яд «Ампул нет» beside him")
	return true


## §8яд: at the floor a press spends nothing and says «Психоз на дне».
func test_not_spent_at_the_floor() -> bool:
	_stage()
	await physics_frames(3)
	_controller.raise_floor_to(20.0)
	check_near(_controller.psychosis_total(), 20.0, "control: at the floor")
	check(not _controller.can_use_ampoule(), "§8яа.3 at the floor it may not be pricked")
	await _hold(0.05)
	check_eq(_controller.ampoules_left(), 1, "not spent")
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has(Strings.of(ChamberMark.AT_FLOOR_TEXT)), "§8яд «Психоз на дне» beside him")
	return true


func test_deaf_the_first_fifth_of_a_second_after_a_screen() -> bool:
	_stage()
	await physics_frames(3)
	_controller.set_psychosis_total(50.0)
	# A screen: the drum's input off; B held as it closes.
	_controller.input_enabled = false
	Input.action_press(&"ampoule")
	await physics_frames(3)
	_controller.input_enabled = true
	await seconds(0.6)
	check_near(_controller.psychosis_total(), 50.0, "§8яа.8а B held from the screen's close: no prick", 0.001)
	Input.action_release(&"ampoule")
	await physics_frames(2)
	await _hold(0.05)
	check(_controller.psychosis_total() < 50.0, "§8яд a fresh press pricks")
	return true


func test_the_doctor_stabilizer_and_purge() -> bool:
	MetaStore.set_steps(&"stabilizer", 2)
	MetaStore.set_steps(&"purge", 1)
	_knob(&"meta/shop", 1.0)
	_stage()
	MetaPerks.apply()
	await physics_frames(3)
	check_near(PsychosisLoop.tuned(&"psychosis/ampoule_floor"), 3.0, "§8яа.7 «Стабилизатор» 2: the floor +3")
	check_eq(_controller.ampoules_left(), 2, "§8яа.7 «Сброс»: one more ampoule")
	check_eq(MetaPerks.line(&"stabilizer", 1), "от ампулы кобальт +4 вместо +5", "the shop's line, step 1")
	check_eq(MetaPerks.line(&"purge", 1), "+1 ампула на забег", "and «Сброс»'s")
	check_eq((MetaPerks.PRICES[&"stabilizer"] as Array).size(), 2, "§8яа.7 two steps")
	_controller.raise_floor_to(10.0)
	_controller.set_psychosis_total(60.0)
	check(_controller.use_ampoule(), "control: pricked")
	check_near(_controller.psychosis_floor(), 13.0, "the floor +3")
	return true


func test_the_install_screen_s_shot_line() -> bool:
	var ram := InstallScreen.traits_text(ModuleDb.get_def(&"ram"))
	var chain := InstallScreen.traits_text(ModuleDb.get_def(&"chain"))
	var synth := InstallScreen.traits_text(ModuleDb.get_def(&"heartburst"))
	var line := Strings.of(&"INSTALL_SHOT_PSY").get_slice("%", 0)
	check(not ram.contains(line) and not chain.contains(line), "§8яу.7 a plain shot no psychosis: no line (%s / %s)" % [ram, chain])
	check(synth.contains(Strings.of(&"INSTALL_SHOT_PSY") % 10), "§8яу.3 «Синтез», overclocked always: +10 a shot: %s" % synth)
	check(not ram.contains(Strings.of(&"INSTALL_GAIN").get_slice("%", 0)), "no base line")
	for id in ModuleDb.ids():
		var def := ModuleDb.get_def(id)
		if def != null and def.passive:
			check(not InstallScreen.traits_text(def).contains(Strings.of(&"INSTALL_SHOT_PSY").get_slice("%", 0)), "§8яа.8а a passive one: no line (%s)" % id)
			break
	return true


## §8яд (task 25, section 6): «Сыворотка Неверова» one rule - +25 to the
## maximum, those 25 full at once, no second heal: 150/200 -> 175/225.
func test_the_serum_exactly_plus_25() -> bool:
	# Its base 200 (a SET modifier would stand over the serum's ADD).
	var base := Tuning.base(&"player/max_hp", 100.0)
	Tuning.set_value(&"player/max_hp", 200.0)
	_stage()
	await physics_frames(3)
	_player.health.apply_hit(HitInfo.make(50.0, HitInfo.KIND_AREA))
	check_near(_player.health.hp, 150.0, "control: 150/200", 0.01)
	Upgrades.apply({Upgrades.SERUM: 1})
	await physics_frames(2)
	check_near(_player.health.max_hp, 225.0, "§8яд the maximum +25", 0.01)
	check_near(_player.health.hp, 175.0, "§8яд 150/200 -> 175/225: the 25 full, no second heal", 0.01)
	check(not Upgrades.TUNING.has(&"upgrade/serum_heal"), "its second heal gone")
	check_eq(Upgrades.line(Upgrades.SERUM), "Максимум здоровья +25. Столько же лечит сразу.", "§8яд its card (the author's words)")
	Upgrades.apply({})
	Tuning.set_value(&"player/max_hp", base)
	return true


## §8яд (task 25, section 6): a rest to the floor - the bar drains in 1 s, the
## caption «Отдых: психоз до дна» beside him (the sigh's file to come).
func test_the_rest_drains_the_bar_in_a_second() -> bool:
	_stage()
	await physics_frames(3)
	var bar := PsychosisBar.new()
	bar.size = Vector2(360.0, 90.0)
	add_node(bar)
	bar.bind(_controller)
	_controller.raise_floor_to(10.0)
	_controller.set_psychosis_total(50.0)
	await physics_frames(2)
	var drained: Array[float] = []
	var heard := func(from: float, to: float) -> void: drained.append_array([from, to])
	Events.psychosis_drained.connect(heard)
	_controller.relieve_rest()
	await physics_frames(1)
	Events.psychosis_drained.disconnect(heard)
	check_eq(drained, [50.0, 10.0] as Array[float], "§8яд the rest's drain told: 50 -> 10")
	check_near(_controller.psychosis_total(), 10.0, "psychosis at the floor at once", 0.01)
	check(bar.is_draining() and bar.drawn_total() > 30.0, "§8яд the bar still drawing it high: %.1f" % bar.drawn_total())
	await seconds(0.5)
	check(bar.drawn_total() > 15.0 and bar.drawn_total() < 40.0, "§8яд half way down at 0.5 s: %.1f" % bar.drawn_total())
	await seconds(0.6)
	check(not bar.is_draining(), "§8яд gone down in 1 s")
	check_near(bar.drawn_total(), 10.0, "at the floor", 0.01)
	var caption := HeroCaption.of(_player)
	check(caption != null and caption.said.has(Strings.of(ChamberMark.REST_TEXT)), "§8яд «Отдых: психоз до дна» beside him")
	return true
