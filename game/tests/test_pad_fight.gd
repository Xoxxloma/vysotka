## Rules §9: the fight on a gamepad - a stick is no cursor. The strong strike with nobody in its arc turns to the nearest
## enemy about the stick, a shot goes at the enemies its throw would take (§8яб.7а); the mouse's go where it points.
## The rumble by the event's weight and its switch; the press that shut a screen is no blow, no dash and no shot; at
## the three's side the stick walks and the d-pad turns the menu.
extends TestCase

const Pad := preload("res://tests/stubs/pad.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const MAIN_SCENE := preload("res://main.tscn")
const MAIN := preload("res://main.gd")
const RunSteps := preload("res://tests/stubs/run_steps.gd")
const SOURCE := &"test_pad_fight"
const HP := 1000.0

var _pad: Pad
var _player: Player
var _controller: DrumController
var _swings: int = 0


func cleanup() -> void:
	if _pad != null:
		_pad.let_go()
	Input.stop_joy_vibration(Settings.pad)
	if Events.player_swung.is_connected(_on_swung):
		Events.player_swung.disconnect(_on_swung)
	Tuning.remove_modifiers(SOURCE)
	Settings.reset_all()
	Settings.last_device = &"keyboard"
	tree.paused = false
	super()


## The hero at the origin looking at -Z, `module` in chamber 2, the drum charged; the gamepad or the keyboard in hand.
func _stage(gamepad: bool, module: StringName = &"") -> void:
	_pad = Pad.new(tree)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(Vector3.FORWARD)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_controller.setup(rng)
	_controller.combat_active = true
	if module != &"":
		_controller.install(1, module)
		_controller.drum.hammer = 1
	_controller.advance(_controller.cooldown_left() + 0.01)
	if gamepad:
		await _pad.tap(JOY_BUTTON_LEFT_STICK)
	else:
		Settings.last_device = &"keyboard"
	await physics_frames(2)
	check_eq(_player.is_gamepad_mode(), gamepad, "control: the device in hand")


## A creep `degrees` right of -Z, `away` metres off, standing.
func _creep(degrees: float, away: float) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = Vector3.FORWARD.rotated(Vector3.UP, -deg_to_rad(degrees)) * away
	add_node(enemy)
	enemy.health.max_hp = HP
	enemy.health.reset()
	enemy.set_physics_process(false)
	return enemy


func _strong_strike() -> void:
	var strike := _player.weapon_mount.get_node(^"Strike") as Strike
	check(strike.try_strike(), "control: the strong strike begins")
	await seconds(strike.windup() + 0.1)


func _is_hit(enemy: Enemy) -> bool:
	return is_instance_valid(enemy) and enemy.health.hp < HP


func test_the_strong_strike_turns_to_the_nearest_on_a_gamepad() -> bool:
	await _stage(true)
	var beside := _creep(68.0, 1.8)
	var behind := _creep(150.0, 1.4)
	await physics_frames(2)
	await _strong_strike()
	check(_is_hit(beside), "nobody in the arc: the blow turned to the one beside it")
	check(not _is_hit(behind), "one at his back is out of the cone")
	return true


func test_the_strong_strike_goes_where_he_points_with_somebody_there() -> bool:
	await _stage(true)
	var ahead := _creep(0.0, 1.8)
	var beside := _creep(-72.0, 1.2)
	await physics_frames(2)
	await _strong_strike()
	check(_is_hit(ahead), "the one ahead is hit")
	check(not _is_hit(beside), "a nearer one aside of the arc turns nothing")
	return true


func test_the_mouse_s_strike_never_turns() -> bool:
	await _stage(false)
	var beside := _creep(68.0, 1.8)
	await physics_frames(2)
	await _strong_strike()
	check(not _is_hit(beside), "the mouse: where it points")
	return true


## Whether a ram takes one 13° off the aim at the end of its lane: 1.5 m aside, past its half width.
func _shot_hits(gamepad: bool) -> bool:
	await _stage(gamepad, &"ram")
	var aside := _creep(13.0, 6.6)
	await physics_frames(3)
	check(_controller.fire(), "control: the shot")
	await seconds(1.0)
	return _is_hit(aside)


func test_a_gamepad_s_shot_goes_at_the_enemy_in_its_cone() -> bool:
	check(await _shot_hits(true), "at the one aside of the stick")
	return true


func test_a_mouse_s_shot_goes_where_it_points() -> bool:
	check(not await _shot_hits(false), "past the one aside of the pointer")
	return true


# --- the rumble --------------------------------------------------------------------

func _power() -> Vector2:
	return Input.get_joy_vibration_strength(Settings.pad)


func test_the_rumble_by_the_weight_of_the_event() -> bool:
	await _stage(true)
	add_node(FeelDirector.new())
	await frames(1)
	var foe := _creep(0.0, 2.0)
	Events.enemy_hit.emit(foe, HitInfo.make(1.0, HitInfo.KIND_MELEE))
	var blow := _power()
	check(blow.x > 0.0 and is_zero_approx(blow.y), "a blow that landed: the light motor alone: %s" % blow)
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	var hurt := _power()
	check(hurt.x > blow.x and hurt.y > 0.0, "a blow on him: both, stronger: %s" % hurt)
	Events.enemy_hit.emit(foe, HitInfo.make(1.0, HitInfo.KIND_MELEE))
	check_eq(_power(), hurt, "a weaker one cuts no stronger short")
	return true


func test_no_rumble_on_the_keyboard_or_with_it_off() -> bool:
	await _stage(false)
	add_node(FeelDirector.new())
	await frames(1)
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check_eq(_power(), Vector2.ZERO, "the keyboard in hand: still")
	await seconds(0.5)
	await _pad.tap(JOY_BUTTON_LEFT_STICK)
	Settings.set_vibration(false)
	Events.player_hit.emit(HitInfo.make(10.0, HitInfo.KIND_MELEE))
	check_eq(_power(), Vector2.ZERO, "the switch off: still")
	return true


# --- the press that shut a screen --------------------------------------------------

func _on_swung() -> void:
	_swings += 1


## The tree paused under a screen that a press shuts: that press, still down as the world goes on, does nothing in it;
## the next one does.
func test_the_press_that_shuts_a_screen_does_nothing_in_the_world() -> bool:
	await _stage(true)
	_swings = 0
	Events.player_swung.connect(_on_swung)
	check(_controller.is_ready(), "control: the drum charged")
	var dashed := false
	for button: JoyButton in [JOY_BUTTON_A, JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER]:
		tree.paused = true
		await physics_frames(2)
		_pad.down(button)
		tree.paused = false
		for i in 4:
			await physics_frames(1)
			dashed = dashed or _player.is_dashing()
		_pad.up(button)
		await physics_frames(2)
	check(not dashed, "A on a screen: no dash")
	check(_controller.is_ready(), "RB on a screen: no shot")
	check_eq(_swings, 0, "X on a screen: no punch")
	await _pad.tap(JOY_BUTTON_A, 1)
	check(_player.is_dashing(), "the next A: a dash")
	await seconds(0.6)
	await _pad.tap(JOY_BUTTON_X)
	check(_swings > 0, "the next X: a punch")
	await seconds(0.6)
	await _pad.tap(JOY_BUTTON_RIGHT_SHOULDER)
	check(not _controller.is_ready(), "the next RB: the shot")
	return true


# --- the shelter -------------------------------------------------------------------

func test_the_stick_walks_and_the_d_pad_turns_the_menu() -> bool:
	_pad = Pad.new(tree)
	MetaStore.add_scrap(50)
	MAIN.pending_seed = 2701
	var scene := MAIN_SCENE.instantiate() as MAIN
	add_node(scene)
	await frames(5)
	await RunSteps.past_the_intro(scene.director)
	var talk := scene.director.basement_talk()
	var teacher: BasementAlly = null
	for ally in scene.director.get_allies():
		if ally.who == &"teacher":
			teacher = ally
	scene.player.teleport(teacher.talk_from() + Vector3(0.0, 0.0, 0.3))
	await physics_frames(5)
	await _pad.tap(JOY_BUTTON_LEFT_STICK)
	check(talk.menu_ally() == teacher and talk.menu_items(teacher).size() >= 2, "control: his menu")
	check_eq(talk.menu_focus, BasementTalk.MENU_TALK, "control: on «Поговорить»")
	await _pad.flick(Vector2(0.0, 1.0))
	check(talk.menu_ally() == teacher, "control: still by him")
	check_eq(talk.menu_focus, BasementTalk.MENU_TALK, "a step by the stick turns nothing")
	await seconds(0.3)
	await _pad.tap(JOY_BUTTON_DPAD_DOWN)
	check(talk.menu_focus != BasementTalk.MENU_TALK, "the d-pad does")
	return true
