## Rules §8яд section 2 with §8яд.2 and the critic's §8яд.5б (the author's task
## 25): the aim chambers. The drum charged with «Синтез» under the hammer: the
## first press opens the aim - no blow, the charge kept; the second throws -
## the drum fires the chamber, no fist; LMB, his dash or Q closes it, the
## charge kept; not charged, a press is the plain uncharged strike.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_aim25"

var _player: Player
var _controller: DrumController
var _effects: ModuleEffects
var _strike: Strike
var _fired: Array[Dictionary] = []


func cleanup() -> void:
	for action: StringName in [&"punch", &"dash"]:
		Input.action_release(action)
	if Events.drum_fired.is_connected(_on_fired):
		Events.drum_fired.disconnect(_on_fired)
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _on_fired(result: Dictionary) -> void:
	_fired.append(result)


func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_effects = rig.effects
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	_controller.install(1, &"heartburst")
	_controller.install(2, &"stun")
	_controller.drum.hammer = 1
	_strike = _player.find_child("Strike", true, false) as Strike
	_fired.clear()
	Events.drum_fired.connect(_on_fired)


func test_the_first_press_aims_the_second_throws() -> bool:
	_stage()
	await physics_frames(3)
	check(_strike != null, "control: the strike")
	if _strike == null:
		return true
	check(_controller.can_act(), "control: charged")
	check(not _effects.is_marker_shown(), "§8яд under the hammer, charged: no outline yet")
	_strike.press()
	await physics_frames(2)
	check(_strike.is_aiming(), "§8яд the first press: the aim open")
	check(_effects.is_marker_shown(), "§8яд its outline under the cursor")
	check(_effects.marker_point().distance_to(Enemy.flat(_effects.throw_point())) < 0.05, "at the landing")
	check(not _effects.is_marker_jammed(), "§8яд.5в white, no «ПОМЕХИ»")
	check(not _strike.is_winding_up() and _strike.blows == 0, "§8яд no blow")
	check(_fired.is_empty() and _controller.can_act(), "§8яд.2 the charge kept")
	var look := _hero_look()
	_strike.press()
	if look != null and look.has_model():
		# §8яд.5а: the throw plays its chamber's clip at once (no windup of the strike's).
		check_eq(look.current_action(), "%s/%s" % [HeroLook.MIXAMO_LIBRARY, HeroLook.CAST_MOVES[&"heartburst"]], "§8яд.5а the throw: «Синтез»'s clip synth_throw")
	elif ResourceLoader.exists(HeroLook.MIXAMO_DIR.path_join("synth_throw.fbx")):
		check(false, "control: the hero's model with its clips there")
	await physics_frames(2)
	check(not _strike.is_aiming(), "the second press: closed")
	check(_fired.size() == 1 and StringName(_fired[0].get("module", &"")) == &"heartburst", "§8яд the throw: «Синтез» fired: %s" % [_fired])
	check_eq(_strike.blows, 0, "§8яд.2 the throw alone, no fist")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_THROWN, 0)), 1, "the record: thrown")
	# §8яд: its point and time seen from the throw - the blast's circle, the timer.
	var timer := _effects.find_child("SynthTimer", true, false) as ModuleEffects.SynthTimer
	check(timer != null, "§8яд the Synth's timer from the throw")
	if timer == null:
		return true
	check_near(timer.circle_radius(), Tuning.f(&"mod/synth_radius", 5.0), "§8яд its blast's circle: 5 m", 0.05)
	var share := timer.share()
	await seconds(0.5)
	check(is_instance_valid(timer) and timer.share() < share, "§8яд the timer runs down")
	await seconds(2.0)
	check(not is_instance_valid(timer) or timer.is_queued_for_deletion(), "gone at the blast")
	return true


func test_lmb_dash_and_q_close_it_the_charge_kept() -> bool:
	_stage()
	await physics_frames(3)
	if _strike == null:
		return true
	_strike.press()
	await physics_frames(1)
	check(_strike.is_aiming(), "control: aiming")
	Input.action_press(&"punch")
	await physics_frames(2)
	Input.action_release(&"punch")
	check(not _strike.is_aiming(), "§8яд LMB closes it")
	await physics_frames(1)
	check(not _effects.is_marker_shown(), "its outline gone")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_LMB, 0)), 1, "by LMB")
	await seconds(0.5)
	check(_controller.can_act() and _fired.is_empty(), "§8яд the charge kept")
	_strike.press()
	await physics_frames(1)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await physics_frames(2)
	check(not _strike.is_aiming(), "§8яд his dash closes it")
	check_eq(int(_strike.aims_closed.get(Strike.AIM_DASH, 0)), 1, "by the dash")
	await seconds(0.5)
	_strike.press()
	await physics_frames(1)
	check(_strike.is_aiming(), "control: aiming again")
	# The real Q of the loop (§8яу.12: a spin and a shot; its lock and its recharge follow).
	check(_controller.dry_click(), "control: Q spun the drum and fired")
	await physics_frames(2)
	check(not _strike.is_aiming(), "§8яд.5б Q closes it")
	# §8яу.12 (task 50): Q's shot spends the charge - Strike counts the close «lost» till
	# its _on_drum_turned also reads a Q's shot (`via` q: game/combat, the lead's word).
	check_eq(int(_strike.aims_closed.get(Strike.AIM_Q, 0)) + int(_strike.aims_closed.get(Strike.AIM_LOST, 0)), 1, "closed once")
	return true


func test_not_charged_a_press_is_the_plain_strike() -> bool:
	_stage()
	await physics_frames(3)
	if _strike == null:
		return true
	_controller.strike_shot()
	_controller.drum.hammer = 1
	await physics_frames(1)
	check(not _controller.can_act(), "control: recharging, «Синтез» under the hammer")
	_strike.press()
	await physics_frames(2)
	check(not _strike.is_aiming(), "§8яд not charged: no aim")
	check(_strike.is_winding_up() or _strike.blows > 0, "the plain uncharged strike")
	return true


## §8яд.5б: in a fixer's field the aim's outline grey with «ПОМЕХИ» at once.
func test_in_a_fixer_s_field_grey_with_its_word() -> bool:
	_stage()
	await physics_frames(3)
	if _strike == null:
		return true
	_strike.press()
	await physics_frames(2)
	check(_strike.is_aiming(), "control: aiming")
	var zone := FixerZone.make(_player.global_position)
	add_node(zone)
	await seconds(FixerZone.tuned(&"fixer/zone_warn") + 0.15)
	check(_controller.is_jammed(), "control: in the field")
	check(_strike.is_aiming() and _effects.is_marker_jammed(), "§8яд.5б grey, «ПОМЕХИ»")
	zone.cancel()
	return true


func _hero_look() -> HeroLook:
	for node in _player.find_children("*", "", true, false):
		if node is HeroLook:
			return node
	return null
