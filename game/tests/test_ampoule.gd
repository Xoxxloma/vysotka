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


func test_the_prick_to_the_floor_the_floor_plus_five_the_hero_still() -> bool:
	_stage()
	await physics_frames(3)
	_controller.raise_floor_to(10.0)
	_controller.set_psychosis_total(60.0)
	check_eq(_controller.ampoules_left(), 1, "§8яа.3 one a run")
	check(_controller.can_use_ampoule(), "control: may be pricked")
	await _hold(0.1)
	check_near(_controller.psychosis_total(), 60.0, "§8яа.8а a short press: nothing", 0.001)
	Input.action_press(&"ampoule")
	await seconds(0.4)
	check_near(_controller.psychosis_floor(), 15.0, "§8яа.3 held 0.3 s: the floor +5", 0.001)
	check_near(_controller.psychosis_total(), 15.0, "psychosis to the floor", 0.001)
	check(_player.is_stunned(), "§8яа.3 the hero still (0.5 s)")
	Input.action_release(&"ampoule")
	await seconds(0.4)
	check(not _player.is_stunned(), "and moving again")
	check_eq(_controller.ampoules_left(), 0, "spent")
	_controller.set_psychosis_total(60.0)
	await _hold(0.5)
	check_near(_controller.psychosis_total(), 60.0, "§8яа.3 none left: nothing", 0.001)
	return true


func test_not_spent_at_the_floor() -> bool:
	_stage()
	await physics_frames(3)
	_controller.raise_floor_to(20.0)
	check_near(_controller.psychosis_total(), 20.0, "control: at the floor")
	check(not _controller.can_use_ampoule(), "§8яа.3 at the floor it may not be pricked")
	await _hold(0.5)
	check_eq(_controller.ampoules_left(), 1, "not spent")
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
	await _hold(0.4)
	check(_controller.psychosis_total() < 50.0, "a fresh hold pricks")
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
	check_eq(MetaPerks.line(&"stabilizer", 1), "ампула поднимает дно на 4, а не на 5", "the shop's line, step 1")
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
	check(ram.contains(Strings.of(&"INSTALL_SHOT_PSY") % 5), "§8яа.8а a handmade one: +5 a shot: %s" % ram)
	check(chain.contains(Strings.of(&"INSTALL_SHOT_PSY") % 3), "an active one: +3: %s" % chain)
	check(not ram.contains(Strings.of(&"INSTALL_GAIN").get_slice("%", 0)), "no base line")
	for id in ModuleDb.ids():
		var def := ModuleDb.get_def(id)
		if def != null and def.passive:
			check(not InstallScreen.traits_text(def).contains(Strings.of(&"INSTALL_SHOT_PSY").get_slice("%", 0)), "§8яа.8а a passive one: no line (%s)" % id)
			break
	return true
