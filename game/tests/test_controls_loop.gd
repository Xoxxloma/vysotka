## Rules §8д.20-21 (task 13): the drum's loop is the code's default - the game with
## no config (the author's frames, the editor) names its controls as his build:
## «ПКМ — сильный удар» (RT), «F — выстрел» (RB; §8ящ, task 65), «Q — случайный выстрел» (LB; §8яу.12, the
## author's name, task 50); no grab, no R, no «ЗАХВАТ» bar, no «осечка N %». No pins here: the code's defaults.
extends TestCase

const MAIN_SCENE := preload("res://main.tscn")


func test_the_code_s_defaults_are_the_loop() -> bool:
	check_near(DrumController.TUNING[&"drum/preset"], 7.0, "§8д.21 drum/preset 7: the loop")
	check_near(Grab.TUNING[&"grab/enabled"], 0.0, "§8д.21 grab/enabled 0")
	check_near(TierRewards.TUNING[&"run/rewards"], 1.0, "§8д.21 run/rewards 1")
	check_near(Psychosis.DEFAULTS[&"psychosis/bonus_max"], 0.0, "§8д.21 psychosis/bonus_max 0 (the author)")
	Tuning.reset_all()
	check(Guards.loop_on() and Strike.is_on(), "the loop on, the strike on the right button")
	return true


func test_the_pause_names_the_loop_s_controls() -> bool:
	# The code's defaults: whatever another test left changed goes.
	Tuning.reset_all()
	for gamepad: bool in [false, true]:
		var text := PauseOverlay.controls_text(true, false, gamepad)
		var button := "RT" if gamepad else "ПКМ"
		var turn := "LB" if gamepad else "Q"
		var fire := "RB" if gamepad else "F"
		check(text.contains("%s — сильный удар" % button) and not text.contains("%s — сильный удар / выстрел" % button), "§8д.20, §8ящ the pause: %s — сильный удар, no shot on it\n%s" % [button, text])
		check(text.contains("%s — выстрел" % fire), "§8ящ.2 the pause: %s — выстрел" % fire)
		check(text.contains("%s — случайный выстрел" % turn), "§8д.20 the pause: %s — случайный выстрел" % turn)
		check(not text.contains("захват"), "no grab in the pause")
		check(not text.contains("выстрел барабана") and not text.contains("прокрутка"), "no old F's words, no R in the loop")
	return true


## The HUD of the real main scene on the code's defaults: its controls line and
## no «ЗАХВАТ» bar, the drum's widget with no «осечка N %».
func test_the_hud_of_the_game_names_the_loop_s_controls() -> bool:
	Tuning.reset_all()
	var main := add_node(MAIN_SCENE.instantiate())
	for i in 30:
		await frames(1)
	var hud := main.find_child("GameHud", true, false) as GameHud
	check(hud != null, "control: the HUD")
	if hud == null:
		return true
	var text := hud.get_controls_text()
	check(text.contains("ПКМ — сильный удар") and not text.contains("ПКМ — сильный удар / выстрел"), "§8д.20, §8ящ the HUD: ПКМ — сильный удар\n%s" % text)
	check(text.contains("Q — случайный выстрел"), "§8д.20 the HUD: Q — случайный выстрел")
	check(not text.contains("захват") and text.contains("F — выстрел"), "no grab; §8ящ.2 F — выстрел")
	check(hud.get_grab_readiness() < 0.0, "§8д.20 no «ЗАХВАТ» bar")
	var widget := main.find_child("DrumWidget", true, false) as DrumWidget
	check(widget != null, "control: the drum's widget")
	if widget != null:
		check(not widget.misfire_text().contains("%"), "§8д.20 no «осечка N %%»: %s" % widget.misfire_text())
	return true
