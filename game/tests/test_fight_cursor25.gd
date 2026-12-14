## Rules §8яд section 11 with §8яд.5б and §8яд.5г (task 25; the author: «прицел 2
## / прицел форма 3 / все средние»): the game's own cursor. In a fight with the
## mouse the open ring (form 2): teal, dim recharging, bright with a glow
## charged, violet for an overclocked chamber (§8яу.6); its dot the next chamber's family
## colour, grey and hollow for a misfire ahead. The aim open: form 3. No hero,
## a pause, the shelter: the arrow. The gamepad: none. Its size: three steps,
## medium by default.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_fight_cursor25"

var _player: Player
var _controller: DrumController
var _cursor: FightCursor
var _size: int = Settings.CURSOR_MEDIUM
var _device: StringName = &"keyboard"


func cleanup() -> void:
	tree.paused = false
	Settings.set_cursor_size(_size)
	Settings.last_device = _device
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super()


func _cursor_up() -> void:
	_size = Settings.cursor_size()
	_device = Settings.last_device
	Settings.last_device = &"keyboard"
	_cursor = FightCursor.new()
	add_node(_cursor)


## The hero, the loop's drum: «Импульс» in chamber 0, `ids` after it; in a fight, charged.
func _stage(ids: Array[StringName]) -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.LOOP))
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"run/structure", Tuning.Op.SET, 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, _player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_controller.setup(rng)
	_controller.combat_active = true
	for i in ids.size():
		_controller.install(i + 1, ids[i])


func test_the_arrow_with_no_fight_and_none_on_the_pad() -> bool:
	_cursor_up()
	await frames(2)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.ARROW, "§8яд no hero (a menu): the arrow")
	check_near(float(_cursor.shown.get("scale", 0.0)), 1.0, "§8яд.5г medium by default", 0.001)
	check_eq(Settings.DEFAULTS[&"access/cursor_size"], Settings.CURSOR_MEDIUM, "the setting's default: medium")
	Settings.set_cursor_size(Settings.CURSOR_SMALL)
	await frames(1)
	check(float(_cursor.shown.get("scale", 0.0)) < 1.0, "small: smaller")
	Settings.set_cursor_size(Settings.CURSOR_LARGE)
	await frames(1)
	check(float(_cursor.shown.get("scale", 0.0)) > 1.0, "large: larger")
	Settings.set_cursor_size(Settings.CURSOR_MEDIUM)
	Settings.last_device = &"gamepad"
	await frames(1)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.NONE, "§8яд the gamepad: no cursor (the arrow at his ring)")
	return true


func test_the_open_ring_by_the_drum() -> bool:
	_cursor_up()
	_stage([&"kinetic", &"chain"])
	await physics_frames(3)
	var shown := _cursor.shown
	check_eq(shown.get("kind"), FightCursor.Kind.RETICLE, "§8яд.5г a fight: form 2, the open ring")
	check(_controller.can_act(), "control: charged")
	check_eq(shown.get("ring"), FightCursor.TEAL_BRIGHT, "§8яд.5б charged: the ring bright")
	check(shown.get("glow", false), "with its glow")
	check_eq(shown.get("dot"), ChamberMark.TEAL, "§8яд.5б «Импульс» next: a teal dot")
	_controller.strike_shot()
	await physics_frames(2)
	shown = _cursor.shown
	check_eq(shown.get("ring"), FightCursor.TEAL_REST, "§8яд recharging: the ring dim")
	check(not shown.get("glow", true), "no glow")
	check(shown.get("hollow", false) and shown.get("dot") == FightCursor.GREY, "§8яд.5б a passive next: the dot grey, hollow (a misfire ahead)")
	# §8яд.7 (the critic): charged with the misfire still ahead - dim, as the fist is dark.
	_controller.advance(_controller.cooldown_left() + 0.01)
	await physics_frames(1)
	check(_controller.can_act() and _cursor.shown.get("hollow", false), "control: charged, the misfire ahead")
	check(_cursor.shown.get("ring") == FightCursor.TEAL_REST and not _cursor.shown.get("glow", true), "§8яд.7 a misfire ahead: the ring dim, no glow")
	check_eq(DrumLoop.glow_of(_controller), DrumLoop.Glow.NONE, "control: the fist dark")
	for chamber in _controller.drum.chamber_count():
		if _controller.drum.module_at(chamber) == &"chain":
			_controller.drum.hammer = chamber
	await physics_frames(1)
	# Task 30 (question 44): by type at chamber/mark_colors 0 (the default) - the hero's teal.
	check_eq(_cursor.shown.get("dot"), Palette.HERO, "§8яд.5б «Разрядник» next: by type, the hero's teal")
	check_eq(_cursor.shown.get("icon"), &"chain", "task 30: its icon by the ring")
	_controller.advance(_controller.cooldown_left() + 0.01)
	_controller.drum.overclock(&"chain")
	await physics_frames(1)
	check_eq(_cursor.shown.get("ring"), FightCursor.GLITCH_BRIGHT, "§8яу.6 an overclocked one next: the ring the glitch's white (task 57)")
	check_eq(_cursor.shown.get("dot"), Palette.HERO, "its dot its type's still")
	_controller.combat_active = false
	await physics_frames(1)
	check(_cursor.shown.get("dot") == null and _cursor.shown.get("kind") == FightCursor.Kind.RETICLE, "no fight in the room: the ring, no dot")
	# Two frames: a frame's process_frame comes before its nodes' _process.
	tree.paused = true
	await frames(2)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.ARROW, "§8яд a pause: the arrow")
	tree.paused = false
	_player.calm = true
	await frames(2)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.ARROW, "§8яд the shelter: the arrow")
	_player.calm = false
	return true


func test_the_aim_s_small_ring() -> bool:
	_cursor_up()
	_stage([])
	_controller.install(1, &"heartburst")
	_controller.drum.hammer = 1
	await physics_frames(3)
	var strike := _player.find_child("Strike", true, false) as Strike
	check(strike != null, "control: the strike")
	if strike == null:
		return true
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.RETICLE, "«Синтез» under the hammer: still the open ring")
	strike.press()
	await physics_frames(2)
	check(strike.is_aiming(), "control: the aim open")
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.AIM, "§8яд.5г the aim open: form 3")
	check_eq(_cursor.shown.get("dot"), Palette.HERO, "its dot «Синтез»'s: by type, the hero's teal")
	Input.action_press(&"punch")
	await physics_frames(2)
	Input.action_release(&"punch")
	await physics_frames(1)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.RETICLE, "closed: the open ring again")
	return true


## §8яд.7 (the critic's check of 21f93d2): a talk's window open in a fight room -
## the arrow; the story's film (a comic, a scene, the decay, the credits) - none,
## the system's hidden too; a drop-down list open (an embedded window draws over
## every canvas layer) - none of ours, the system's shown.
func test_the_talks_the_films_and_the_lists() -> bool:
	_cursor_up()
	_stage([&"kinetic"])
	await physics_frames(3)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.RETICLE, "control: a fight, the ring")
	var hud := GameHud.new()
	add_node(hud)
	hud.set_talk_open(true)
	await frames(2)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.ARROW, "§8яд.7 a talk's window open: the arrow")
	hud.set_talk_open(false)
	await frames(2)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.RETICLE, "the talk shut: the ring again")
	var story := StoryDirector.new()
	add_node(story)
	story.scene_started.emit(&"test_film")
	await frames(2)
	check(story.in_film(), "control: a film on")
	check(_cursor.shown.get("kind") == FightCursor.Kind.NONE and not _cursor.shown.get("system", true), "§8яд.7 a film: none of ours, nor the system's")
	story.scene_finished.emit(&"test_film")
	await frames(2)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.RETICLE, "the film over: the ring")
	var list := OptionButton.new()
	list.add_item("a")
	list.add_item("b")
	add_node(list)
	list.show_popup()
	await frames(2)
	var popped := not tree.root.get_embedded_subwindows().is_empty()
	check(popped, "control: the list open, embedded")
	check(_cursor.shown.get("kind") == FightCursor.Kind.NONE and _cursor.shown.get("system", false), "§8яд.7 a list open: the system's cursor, not ours under it")
	list.get_popup().hide()
	await frames(2)
	check_eq(_cursor.shown.get("kind"), FightCursor.Kind.RETICLE, "the list shut: the ring")
	return true
