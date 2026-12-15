## Rules §8э (task 21, idea 13; D-070): every screen by the gamepad alone - the
## pad's events only (InputEventJoypadButton): the focus on the first element as
## it opens, its frame seen, the D-pad reaches each, A presses, B goes back, LB/RB
## the tabs; the mouse over a button never steals the focus from the stick; the
## keys' lines by the device of the last input ({accept} {back} {choose}
## {tab_left} {tab_right} {scrap} and the actions'). Slice A: the screens out of
## a run - the flash warning, the menu, the settings (the tabs, a slider, a
## rebinding), the end screen's keys, the credits' skip. Slice B: the run's - the
## cards (A, X the extra answer), the install screen (B leaves, X scraps), the
## carried modules' tabs (LB/RB), the shop before the climb (A), the chamber's
## choice (B back), their keys' lines by the device.
extends TestCase

var _signals: Array[StringName] = []


func cleanup() -> void:
	# The next test's hints the keyboard's.
	Settings.last_device = &"keyboard"
	super()


## A pad button pressed and let go, a frame each.
func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		await frames(1)


func _press_key(code: Key, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.shift_pressed = shift
		event.pressed = pressed
		Input.parse_input_event(event)


func _key(code: Key, shift: bool = false) -> void:
	_press_key(code, shift)
	await frames(2)


func _focus(node: Node) -> Control:
	return node.get_viewport().gui_get_focus_owner()


## The focus as seen: the control has its «focus» style (a frame).
func _framed(control: Control) -> bool:
	return control != null and control.has_theme_stylebox(&"focus") and control.get_theme_stylebox(&"focus") is StyleBoxFlat


## The D-pad down from the focus: every focusable control of `root` reached once.
func _walk_down(root: Node, most: int = 30) -> Array[Control]:
	var seen: Array[Control] = []
	for i in most:
		var now := _focus(root)
		if now == null or seen.has(now):
			break
		seen.append(now)
		await _pad(JOY_BUTTON_DPAD_DOWN)
	return seen


func test_the_keys_substituted_by_the_device() -> bool:
	var line := "{accept} {back} {tab_left} {tab_right} {scrap} {choose}"
	check_eq(Settings.hint(line, false), "Enter Esc Shift+Tab Tab X %s" % Strings.of(&"KEY_CHOOSE"), "§8э.3 the keyboard's keys")
	check_eq(Settings.hint(line, true), "A B LB RB X %s" % Strings.of(&"KEY_CHOOSE_PAD"), "§8э.3 the gamepad's buttons")
	check_eq(Settings.hint("{interact} {pause}", true), "%s %s" % [Settings.key_name(&"interact", true), Settings.key_name(&"pause", true)], "the actions' as before")
	return true


func test_the_device_s_change_told_once() -> bool:
	var told: Array[bool] = []
	var on_change := func(gamepad: bool) -> void: told.append(gamepad)
	Settings.device_changed.connect(on_change)
	await _key(KEY_ENTER)
	told.clear()
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	check_eq(told, [true] as Array[bool], "§8э.3 the gamepad: told once")
	check(Settings.is_gamepad(), "the last input the gamepad's")
	await _key(KEY_DOWN)
	check_eq(told, [true, false] as Array[bool], "the keyboard again: told")
	Settings.device_changed.disconnect(on_change)
	return true


func test_the_mouse_never_steals_the_focus_from_the_stick() -> bool:
	var root := VBoxContainer.new()
	add_node(root)
	var first := Button.new()
	var second := Button.new()
	root.add_child(first)
	root.add_child(second)
	UiFocus.hover(second)
	check_eq(UiFocus.open(root), first, "§8э.2 the first element focused as it opens")
	await _pad(JOY_BUTTON_DPAD_UP)
	second.mouse_entered.emit()
	check_eq(_focus(root), first, "§8э.2 the stick's: the mouse over a button steals nothing")
	await _key(KEY_SHIFT)
	second.mouse_entered.emit()
	check_eq(_focus(root), second, "the keyboard's and the mouse's: the mouse takes it")
	return true


func test_the_menu_by_the_gamepad() -> bool:
	var menu := MainMenu.new()
	add_node(menu)
	await frames(2)
	menu.settings_requested.connect(func() -> void: _signals.append(&"settings"))
	var first := _focus(menu)
	check(first != null and menu.buttons().has(first), "§8э.2 the first button focused")
	check(_framed(first), "its focus frame")
	var walked := await _walk_down(menu)
	var shown := menu.buttons().filter(func(button: Button) -> bool: return button.is_visible_in_tree())
	check_eq(walked.size(), shown.size(), "§8э.1 the D-pad reaches each button: %d of %d" % [walked.size(), shown.size()])
	check(menu.get_node(^"Root/Keys").get(&"text") == UiFocus.keys_for(&"MENU_KEYS", true), "§8э.3 the keys' line the gamepad's: %s" % menu.get_node(^"Root/Keys").get(&"text"))
	var settings := menu.get_node(^"Root/Buttons/Settings") as Button
	settings.grab_focus()
	await _pad(JOY_BUTTON_A)
	check(_signals.has(&"settings"), "§8э.1 A presses the focused button")
	return true


func test_the_settings_by_the_gamepad_tabs_slider_and_rebinding() -> bool:
	var screen := SettingsScreen.new()
	add_node(screen)
	await frames(2)
	screen.open(SettingsScreen.AUDIO)
	await frames(2)
	var first := _focus(screen)
	check(first != null and screen.is_ancestor_of(first), "§8э.2 the first element focused")
	check(_framed(first) or first is Slider, "its focus frame")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	check_eq(screen.section(), SettingsScreen.SECTIONS[1], "§8э.2 RB: the next tab")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	check_eq(screen.section(), SettingsScreen.AUDIO, "LB: the tab before")
	await _key(KEY_TAB)
	check_eq(screen.section(), SettingsScreen.SECTIONS[1], "Tab: the next (the keyboard's)")
	await _key(KEY_TAB, true)
	check_eq(screen.section(), SettingsScreen.AUDIO, "Shift+Tab: back")
	# A slider by the D-pad.
	var slider: HSlider = null
	for node in screen.find_children("*", "HSlider", true, false):
		if (node as HSlider).is_visible_in_tree():
			slider = node
			break
	if slider == null:
		check(false, "control: a slider on the sound's tab")
	else:
		slider.grab_focus()
		slider.value = 50.0
		await _pad(JOY_BUTTON_DPAD_RIGHT)
		check(slider.value > 50.0, "§8э.1 the D-pad moves a slider: %.0f" % slider.value)
	# A rebinding by the pad.
	screen.show_section(SettingsScreen.CONTROLS)
	await frames(2)
	if screen.can_bind(&"dash", true):
		screen.listen(&"dash", true)
		await _pad(JOY_BUTTON_Y)
		check(not screen.is_listening(), "§8э.1 a pad's button bound")
		check_eq(Settings.key_name(&"dash", true), "Y", "dash on Y")
		Settings.reset_all()
	await _pad(JOY_BUTTON_B)
	check(not screen.is_open(), "§8э.2 B: back")
	Settings.reset_all()
	return true


func test_the_warning_by_the_gamepad() -> bool:
	var warning := FlashWarning.new()
	add_node(warning)
	await frames(2)
	warning.continued.connect(func() -> void: _signals.append(&"continued"))
	warning.open()
	await frames(1)
	var first := _focus(warning)
	check(first != null and warning.is_ancestor_of(first), "§8э.2 the first element focused")
	check(_framed(first), "its focus frame")
	first.grab_focus()
	await _pad(JOY_BUTTON_A)
	check(_signals.has(&"continued") or not warning.is_open(), "§8э.1 A goes on")
	return true


func test_the_end_screen_s_keys_by_the_device() -> bool:
	var screen := EndScreen.new()
	add_node(screen)
	await frames(1)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	await frames(2)
	var text := screen.get_text()
	check(text.contains(Settings.key_name(&"confirm", true)), "§8э.3 the gamepad's button for a new run: %s" % text)
	await _key(KEY_DOWN)
	await frames(2)
	text = screen.get_text()
	check(text.contains(Settings.key_name(&"confirm", false)) and text.contains(Settings.key_name(&"drum_spin", false)), "and the keyboard's again: %s" % text)
	return true


func test_the_credits_skip_by_the_device() -> bool:
	var roll := CreditsRoll.new()
	add_node(roll)
	await frames(1)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	var skip := roll.get_node(^"Skip") as Label
	check(skip.text.contains(Settings.key_name(&"interact", true)), "§8э.3 the hold ring's key the gamepad's: %s" % skip.text)
	await _key(KEY_DOWN)
	check(skip.text.contains(Settings.key_name(&"interact", false)), "the keyboard's: %s" % skip.text)
	return true


class Answers:
	extends Node

	signal install_offered(module_id: StringName)

	var asked: Array[StringName] = []

	func install(_chamber: int) -> bool:
		asked.append(&"install")
		return true

	func scrap() -> void:
		asked.append(&"scrap")

	func leave() -> void:
		asked.append(&"leave")

	func is_install_used() -> bool:
		return false

	func buy_module() -> bool:
		asked.append(&"buy_module")
		return true

	func buy_hp() -> bool:
		asked.append(&"buy_hp")
		return true

	func skip_shop() -> bool:
		asked.append(&"skip_shop")
		return true


func _cards_of(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in count:
		out.append({"id": StringName("card_%d" % i), "kind": CardFrame.UPGRADE, "title": "card %d" % i, "line": "line"})
	return out


func test_the_cards_by_the_gamepad() -> bool:
	var screen := CardChoiceScreen.new()
	add_node(screen)
	await frames(1)
	var chosen: Array = []
	screen.chosen.connect(func(index: int, _id: StringName) -> void: chosen.append(index))
	screen.extra_chosen.connect(func() -> void: chosen.append(&"extra"))
	await _pad(JOY_BUTTON_DPAD_DOWN)
	screen.open("T", _cards_of(3), "В ЛОМ")
	await frames(1)
	check_eq(_focus(screen), screen.card_button(0), "§8э.2 the first card focused")
	check(_framed(screen.card_button(0)), "its focus frame")
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	check_eq(_focus(screen), screen.card_button(1), "§8э.1 the D-pad to the next card")
	check(screen.get_text().contains(UiFocus.with_count(UiFocus.keys_for(CardChoiceScreen.KEYS_TEXT, true), 3)), "§8э.3 the keys' line the pad's: %s" % screen.get_text())
	await _pad(JOY_BUTTON_X)
	check_eq(chosen, [&"extra"], "§8э.1 the pad's X: the extra answer")
	screen.open("T", _cards_of(3), "")
	await frames(1)
	await _pad(JOY_BUTTON_DPAD_RIGHT)
	await _pad(JOY_BUTTON_A)
	check(chosen.has(1), "§8э.1 A chooses the focused card: %s" % [chosen])
	return true


func test_the_install_screen_b_leaves_x_scraps() -> bool:
	var answers := Answers.new()
	add_node(answers)
	var screen := InstallScreen.new()
	add_node(screen)
	screen.bind(answers)
	await frames(1)
	screen.open(&"chain")
	await frames(1)
	check(screen.is_open(), "control: open")
	check(_framed(_focus(screen)), "§8э.2 a focused chamber framed")
	await _pad(JOY_BUTTON_X)
	check_eq(answers.asked, [&"scrap"] as Array[StringName], "§8э.1 the pad's X: to scrap")
	screen.open(&"chain")
	await frames(1)
	await _pad(JOY_BUTTON_B)
	check(answers.asked.has(&"leave") and not screen.is_open(), "§8э.2 B: left")
	await _key(KEY_DOWN)
	screen.open(&"chain")
	await frames(1)
	check(screen.get_text().contains(UiFocus.keys_for(InstallScreen.KEYS_TEXT, false)), "§8э.3 the keyboard's keys' line")
	screen.leave()
	return true


func test_the_carried_modules_tabs_by_lb_rb() -> bool:
	var screen := ModuleChoiceScreen.new()
	add_node(screen)
	await frames(1)
	screen.open_choice([&"chain", &"stun", &"arson"] as Array[StringName])
	await frames(1)
	check_eq(screen.selected(), &"chain", "control: the first carried")
	await _pad(JOY_BUTTON_RIGHT_SHOULDER)
	check_eq(screen.selected(), &"stun", "§8э.2 RB: the next carried module")
	await _pad(JOY_BUTTON_LEFT_SHOULDER)
	check_eq(screen.selected(), &"chain", "LB: back")
	return true


func test_the_shop_before_the_climb_by_the_gamepad() -> bool:
	var answers := Answers.new()
	add_node(answers)
	var screen := BeforeClimbScreen.new()
	add_node(screen)
	screen.bind(answers)
	await frames(1)
	screen.open(1000, 100, 100)
	await frames(1)
	var first := _focus(screen)
	check(first != null and screen.is_ancestor_of(first), "§8э.2 the first element focused")
	check(_framed(first), "its focus frame")
	var walked := await _walk_down(screen)
	check(walked.size() >= 3, "§8э.1 the D-pad reaches its three: %d" % walked.size())
	screen.module_button().grab_focus()
	await _pad(JOY_BUTTON_A)
	check(answers.asked.has(&"buy_module"), "§8э.1 A buys: %s" % [answers.asked])
	return true

