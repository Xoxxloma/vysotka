## «Hold a key to skip» (HoldSkip; rules §8н.10): the scenes', the comics', the credits' and the class's one hold.
extends TestCase

const ACTIONS: Array[StringName] = [&"interact"]

var _skip: HoldSkip
var _heard: int = 0


func cleanup() -> void:
	Input.action_release(&"interact")
	super()


func _made() -> void:
	_heard = 0
	_skip = add_node(HoldSkip.new(Cutscene.SKIP_KEY, ACTIONS)) as HoldSkip
	_skip.held_out.connect(func() -> void: _heard += 1)


func test_a_whole_hold_skips_once_a_tap_does_not() -> bool:
	_made()
	_skip.start()
	Input.action_press(&"interact")
	await seconds(HoldSkip.HOLD_SEC * 0.5)
	check(_skip.share() > 0.2 and _skip.share() < 0.9, "half held: its ring part full, %.2f" % _skip.share())
	Input.action_release(&"interact")
	await frames(2)
	check_eq([_heard, _skip.share()], [0, 0.0], "let go early: nothing, the ring empty")
	Input.action_press(&"interact")
	await seconds(HoldSkip.HOLD_SEC * 2.5)
	check_eq(_heard, 1, "held on past its time: said once")
	Input.action_release(&"interact")
	return true


func test_it_counts_only_while_started() -> bool:
	_made()
	Input.action_press(&"interact")
	await seconds(HoldSkip.HOLD_SEC * 1.3)
	check_eq([_heard, _skip.share()], [0, 0.0], "not started: a hold is nobody's")
	_skip.start(true)
	await seconds(HoldSkip.HOLD_SEC * 1.3)
	check_eq(_heard, 0, "started anew: the key held down from before does not count")
	Input.action_release(&"interact")
	await frames(2)
	Input.action_press(&"interact")
	await seconds(HoldSkip.HOLD_SEC * 1.3)
	check_eq(_heard, 1, "pressed again: it does")
	Input.action_release(&"interact")
	await frames(2)
	_skip.stop()
	Input.action_press(&"interact")
	await seconds(HoldSkip.HOLD_SEC * 1.3)
	check_eq(_heard, 1, "stopped: no more")
	return true


func test_its_key_by_the_device() -> bool:
	_made()
	check(_skip.text.contains(Settings.key_name(&"interact", false)), "the keyboard's key: %s" % _skip.text)
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_DPAD_DOWN
	press.pressed = true
	Input.parse_input_event(press)
	await frames(2)
	check(_skip.text.contains(Settings.key_name(&"interact", true)), "the gamepad's after its press: %s" % _skip.text)
	return true
