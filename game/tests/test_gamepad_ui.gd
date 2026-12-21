## The gamepad on the screens (rules 9, §8н.3): the pause menu by the pad. The real
## input map.
extends TestCase


## A pad button pressed and let go, a frame each.
func _pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		Input.parse_input_event(event)
		await frames(1)


## Rules §8н.3 (task 19): Продолжить · Настройки · Выйти в меню, the focus on
## the first; A presses it, B goes back to the game.
func test_the_pause_menu_on_the_gamepad() -> bool:
	var overlay := PauseOverlay.new()
	overlay.leaves = false
	add_node(overlay)
	var left := [0]
	overlay.menu_requested.connect(func() -> void: left[0] += 1)
	await _pad(JOY_BUTTON_START)
	check(overlay.is_paused(), "Start pauses")
	check(overlay.buttons()[0].has_focus(), "§8н.3 the gamepad's focus on «Продолжить»")
	await _pad(JOY_BUTTON_B)
	check(not overlay.is_paused() and not tree.paused, "B goes back to the game")
	await _pad(JOY_BUTTON_START)
	await _pad(JOY_BUTTON_A)
	check(not overlay.is_paused() and not tree.paused, "§8н.3 A on «Продолжить»: the game again")
	check_eq(left[0], 0, "nobody left")
	return true


func cleanup() -> void:
	super.cleanup()
	# After the nodes are queued away: no overlay of this test starts a run for it.
	# The pads this test pressed leave the device a gamepad: the next test's lines keyboard's again.
	Settings.last_device = &"keyboard"
