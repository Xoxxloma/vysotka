## Acceptance, rules 8d.20-21 (task 13, D-048; game-developer's interface): the hints and
## the bars after task 10, in the game as it comes with no config - the code's own
## defaults, no knob of the test.
## 20: no «захват / бросок», no bar «ЗАХВАТ», no «осечка N %» (a misfire is only the
##     passive chamber's, seen by it, rules 8b.20); RMB «сильный удар» (the pad: RT) and F
##     «выстрел» (RB) since §8ящ (task 65, `[АВТОР]` 16.12), Q «случайный выстрел» (LB; «провернуть камору» before task 50: §8яу.12 and the
##     names' table of tasks/50_psych_overclock.md). The same in the pause - on its «Управление»
##     since task 47.3 (eb61d786: the pause itself its buttons alone).
## 21: the drum's loop is the code's default: drum/preset 7, grab/enabled 0,
##     run/rewards 1.
## The interface's code is awaited by the rules' own words, «провернуть камору».
extends "res://tests/qa/qa_base.gd"

## The keyboard's and the pad's words of 20.
const STRIKE_KEYS := "ПКМ — сильный удар"
const STRIKE_PAD := "RT — сильный удар"
## §8ящ: the shot on F (RB), never on RMB.
const SHOT_KEYS := "F — выстрел"
const SHOT_PAD := "RB — выстрел"
const SPIN_KEYS := "Q — случайный выстрел"
const SPIN_PAD := "LB — случайный выстрел"

## «осечка 0 %», «осечка 43 %»: a share of misfire, whatever the number.
var _misfire_share := RegEx.create_from_string("осечк\\S*\\s*\\d+\\s*%")


## 21: the defaults of the code, and the game with no config is in the loop.
func test_the_drums_loop_is_the_codes_default() -> bool:
	code_defaults = true
	await start_main(13001)
	for row: Array in [[&"drum/preset", 7.0], [&"grab/enabled", 0.0], [&"run/rewards", 1.0]]:
		check_near(Tuning.default_of(row[0]), row[1], "§8d.21 %s %s by default" % row, 0.0001)
		check_near(Tuning.f(row[0], -99.0), row[1], "§8d.21 %s %s in the game with no config" % row, 0.0001)
	check(Guards.loop_on(), "§8d.21 the game with no config is in the drum's loop")
	await finish()
	return true


## What a screen says against 20: no grab, no throw, no share of misfire; the strong
## blow on RMB (RT), the shot on F (RB), the random shot on Q (LB) - §8ящ.
func _judge(text: String, pad: bool, where: String) -> void:
	var low := text.to_lower()
	check(not low.contains("захват"), "§8d.20 %s: no «захват» (the hint, the bar «ЗАХВАТ»): %s" % [where, text.c_escape()])
	check(not low.contains("бросок"), "§8d.20 %s: no «бросок»: %s" % [where, text.c_escape()])
	var share := _misfire_share.search(low)
	check(share == null, "§8d.20 %s: no share of misfire - «%s»" % [where, share.get_string() if share != null else ""])
	var strike := STRIKE_PAD if pad else STRIKE_KEYS
	var spin := SPIN_PAD if pad else SPIN_KEYS
	check(text.contains(strike), "§8d.20 %s: «%s»: %s" % [where, strike, text.c_escape()])
	check(text.contains(spin), "§8d.20 %s: «%s»: %s" % [where, spin, text.c_escape()])
	var shot := SHOT_PAD if pad else SHOT_KEYS
	check(text.contains(shot), "§8ящ.4 %s: «%s»: %s" % [where, shot, text.c_escape()])
	check(not text.contains(strike + " / выстрел"), "§8ящ.4 %s: no shot on RMB: %s" % [where, text.c_escape()])


## The pause menu that is open, or null.
func _open_menu() -> PauseOverlay:
	for node in tree.get_nodes_in_group(PauseOverlay.GROUP):
		if (node as PauseOverlay).is_paused():
			return node
	return null


## 20: the HUD of the first room (its hint up) and the pause, the keys and the pad.
func test_the_hints_name_no_grab_and_no_misfire_share() -> bool:
	code_defaults = true
	await start_main(13002)
	no_hit_stop()
	await stage()
	await frames(2)
	for pad: bool in [false, true]:
		var device := "the pad" if pad else "the keys"
		if pad:
			# L3: a button of the pad that does nothing in a fight.
			await press_pad(JOY_BUTTON_LEFT_STICK)
			await frames(2)
		check_eq(overlay.hud.is_gamepad(), pad, "control: the HUD names %s" % device)
		check(overlay.hud.is_controls_hint_visible(), "control: the hint is up in room 1·1")
		_judge("\n".join(visible_texts(main)), pad, "the HUD, %s" % device)
		if pad:
			await press_pad(JOY_BUTTON_START)
		else:
			await press_key(KEY_ESCAPE)
		await frames(2)
		var menu := _open_menu()
		check(menu != null, "control: the pause is open (%s)" % device)
		if menu != null:
			# Task 47.3 (eb61d786, §8н.3): the controls on the pause's «Управление».
			menu.open_controls()
			await frames(3)
			check(menu.is_controls_open(), "control: «Управление» open (%s)" % device)
			# Its words «key — action» (get_controls_text, the screen's own: a key on its plate
			# beside its action).
			_judge(menu.get_controls_text(), pad, "the pause's «Управление», %s" % device)
			menu.controls_screen().close()
			await frames(2)
		if pad:
			await press_pad(JOY_BUTTON_START)
		else:
			await press_key(KEY_ESCAPE)
		await frames(2)
		check(_open_menu() == null, "control: the pause closed (%s)" % device)
	await finish()
	return true
