## Rules §8э.3, §8н.4: the device in hand - the one touched last, one for the whole game: a screen that takes the press
## hides it from nobody, a stick at rest and a still mouse change nothing, a gamepad unplugged gives the keyboard back;
## the hints follow it at once; what a gamepad rebinds and what it cannot; the vibration's row in the settings.
extends TestCase

const Pad := preload("res://tests/stubs/pad.gd")
const INSTALL_OFFER := preload("res://run/director/install_offer.gd")
const CARD_OFFER := preload("res://run/director/card_offer.gd")

var _pad: Pad


func cleanup() -> void:
	if _pad != null:
		_pad.let_go()
	Settings.reset_all()
	Settings.last_device = &"keyboard"
	tree.paused = false
	super()


func _begin() -> void:
	_pad = Pad.new(tree)
	Settings.last_device = &"keyboard"


func _mouse(relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(400.0, 300.0)
	event.relative = relative
	Input.parse_input_event(event)
	await frames(1)


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await frames(1)


## A screen that lets no event past its own _input.
class Greedy extends Node:
	func _input(_event: InputEvent) -> void:
		get_viewport().set_input_as_handled()


func test_a_screen_that_takes_the_press_hides_no_device() -> bool:
	_begin()
	add_node(Greedy.new())
	await frames(1)
	await _pad.tap(JOY_BUTTON_A)
	check(Settings.is_gamepad(), "the press taken by a screen: the gamepad in hand all the same")
	await _key(KEY_ENTER)
	check(not Settings.is_gamepad(), "and the key after it: the keyboard")
	return true


func test_a_resting_stick_and_a_still_mouse_change_nothing() -> bool:
	_begin()
	await _pad.flick(Vector2(0.2, -0.15))
	check(not Settings.is_gamepad(), "a stick's drift is no touch")
	await _pad.flick(Vector2(0.0, 1.0))
	check(Settings.is_gamepad(), "a push is")
	await _mouse(Vector2.ZERO)
	check(Settings.is_gamepad(), "the cursor told of where it stands: no touch of the mouse")
	await _mouse(Vector2(12.0, 0.0))
	check(not Settings.is_gamepad(), "the mouse moved: the keyboard and the mouse again")
	return true


func test_the_gamepad_unplugged_gives_the_keyboard_back() -> bool:
	_begin()
	await _pad.tap(JOY_BUTTON_A)
	Input.joy_connection_changed.emit(Settings.pad + 1, false)
	check(Settings.is_gamepad(), "another one gone: nothing")
	Input.joy_connection_changed.emit(Settings.pad, false)
	check(not Settings.is_gamepad(), "the one in hand gone: the keys' hints and the mouse's cursor")
	return true


func _never(_module: StringName, _chamber: int) -> bool:
	return false


## The screens of a run redraw their line on the spot, no second press.
func test_the_run_s_screens_change_their_line_at_once() -> bool:
	_begin()
	var cards := CardChoiceScreen.new()
	add_node(cards)
	var modules := ModuleChoiceScreen.new()
	add_node(modules)
	await frames(1)
	cards.show_offer(CARD_OFFER.new("T", [{"id": &"a", "kind": CardKind.UPGRADE, "title": "a", "line": "l"}] as Array[Dictionary]))
	modules.show_offer(INSTALL_OFFER.new([&"chain", &"stun"] as Array[StringName], Drum.new(), _never, func() -> void: pass))
	await frames(1)
	for step: Array in [[true, "A — "], [false, "Enter"], [true, "A — "]]:
		var gamepad: bool = step[0]
		if gamepad:
			await _pad.flick(Vector2.RIGHT)
		else:
			await _key(KEY_SHIFT)
		check(cards.get_text().contains(UiFocus.with_count(UiFocus.keys_for(CardChoiceScreen.KEYS_TEXT, gamepad), 1)), "the cards' line, gamepad %s: %s" % [gamepad, cards.get_text()])
	return true


## Every pair of lines: the gamepad's one names no key, no mouse and leaves no {place}.
func test_no_gamepad_line_names_a_key() -> bool:
	_begin()
	var keys: PackedStringArray = ["Esc", "Enter", "Shift", "Tab", "WASD", "ЛКМ", "ПКМ", "пробел", "мыш", "курсор", "{"]
	var pairs := 0
	# The table itself: a loaded translation keeps no list of its keys.
	var table := FileAccess.open("res://text/strings.csv", FileAccess.READ)
	while not table.eof_reached():
		var key := table.get_csv_line()[0]
		if not key.ends_with("_PAD") or key.begins_with("KEY_") or key.begins_with("SET_"):
			continue
		pairs += 1
		var line := Settings.hint(Strings.of(StringName(key)), true)
		for word in keys:
			check(not line.contains(word), "%s: «%s» names «%s»" % [key, line, word])
	check(pairs >= 15, "control: the lines are there: %d" % pairs)
	return true


## §8н.4: the shot, the pause and the sticks stay where they are; Start cancels as Esc does.
func test_what_a_gamepad_rebinds() -> bool:
	_begin()
	var screen := SettingsScreen.new()
	add_node(screen)
	await frames(2)
	screen.open(SettingsScreen.CONTROLS)
	await frames(2)
	var was := Settings.key_name(&"dash", true)
	screen.listen(&"dash", true)
	await _pad.tap(JOY_BUTTON_START)
	check(not screen.is_listening() and screen.is_open(), "Start: the assignment called off, the settings stay")
	check_eq(Settings.key_name(&"dash", true), was, "the button as it was")
	for axis: JoyAxis in Settings.STICKS:
		var push := InputEventJoypadMotion.new()
		push.axis = axis
		push.axis_value = 1.0
		check(not Settings.bindable(push), "axis %d of a stick is not given to an action" % axis)
	var start := InputEventJoypadButton.new()
	start.button_index = JOY_BUTTON_START
	check(not Settings.bindable(start), "nor Start")
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_LEFT
	trigger.axis_value = 1.0
	check(Settings.bindable(trigger), "a trigger is")
	screen.listen(&"dash", true)
	await _pad.tap(JOY_BUTTON_LEFT_STICK)
	check_eq(Settings.key_name(&"dash", true), "LS", "a free button taken")
	return true


func test_the_vibration_s_row() -> bool:
	_begin()
	check(Settings.vibration(), "on by default")
	var screen := SettingsScreen.new()
	add_node(screen)
	await frames(2)
	screen.open(SettingsScreen.ACCESS)
	await frames(2)
	var row := screen.control("Vibration")
	check(row != null and row.is_visible_in_tree(), "its row is there")
	row.grab_focus()
	await _pad.tap(JOY_BUTTON_DPAD_RIGHT)
	check(not Settings.vibration(), "the d-pad on it: off")
	await _pad.tap(JOY_BUTTON_DPAD_LEFT)
	check(Settings.vibration(), "and on again")
	return true


## The language's list opened by A: B shuts the list alone, A on a line of it chooses.
func test_the_language_s_list() -> bool:
	_begin()
	var screen := SettingsScreen.new()
	add_node(screen)
	await frames(2)
	screen.open(SettingsScreen.ACCESS)
	await frames(2)
	var language := screen.control("Language") as OptionButton
	for section in SettingsScreen.SECTIONS:
		if not language.is_visible_in_tree():
			screen.show_section(section)
			await frames(1)
	language.grab_focus()
	await _pad.tap(JOY_BUTTON_A)
	check(language.get_popup().visible, "A opens the list")
	await _pad.tap(JOY_BUTTON_B)
	check(not language.get_popup().visible and screen.is_open(), "B shuts it, the settings stay")
	check_eq(screen.get_viewport().gui_get_focus_owner(), language, "the focus where it was")
	var was := Settings.locale()
	await _pad.tap(JOY_BUTTON_A)
	await _pad.tap(JOY_BUTTON_DPAD_DOWN)
	await _pad.tap(JOY_BUTTON_A)
	check(not language.get_popup().visible, "A on a line: the list shut")
	check(Settings.locale() != was or Settings.LANGUAGES.offered().size() < 2, "and another language on: %s" % Settings.locale())
	Settings.reset_all()
	return true
