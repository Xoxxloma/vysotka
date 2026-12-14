extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
## UI sizes the layout must hold at. With stretch canvas_items + expand and a
## 1600 x 900 base: 1280 x 720 -> 1600 x 900, 2560 x 1080 -> 2133 x 900, 4:3 -> 1600 x 1200.
const UI_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1600, 1200)]

var _restarts: Array[int] = []


## The death's screen at once for the tests of the screen itself (rules §8г.22
## delays it: test_a_deaths_screen_waits_for_his_death holds that).
const NO_DELAY := &"test_ui_overlay"


## Rules §8д.21 (task 13): about the old presets (the grab, step 1) - pinned.
func pinned() -> Dictionary:
	# Task 32 (T1): its numbers are of a hero of 100 (the code's 120 now).
	return OLD_PRESETS.merged(OLD_HERO)


func cleanup() -> void:
	Tuning.remove_modifiers(NO_DELAY)
	super.cleanup()


func _overlay(parent: Node = null) -> RunOverlay:
	Tuning.remove_modifiers(NO_DELAY)
	Tuning.add_modifier(NO_DELAY, RunOverlay.DEATH_DELAY_KEY, Tuning.Op.SET, 0.0)
	var overlay := RunOverlay.new()
	if parent == null:
		add_node(overlay)
	else:
		parent.add_child(overlay)
	return overlay


func _director() -> RunDirector:
	var director := RunDirector.new()
	add_node(director)
	_restarts = []
	director.restart_requested.connect(_on_restart)
	return director


func _on_restart(run_seed: int) -> void:
	_restarts.append(run_seed)


## A tap of `action`: its press and, right after it, its release - an action
## left held would eat the first press of the next file's tests (test_run_log's
## Q and R, task 18).
func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _room(level: int, room: int, rooms: int) -> Dictionary:
	return {"level": level, "room": room, "rooms": rooms, "fight": true, "layout": &"open", "waves": 2}


func _summary(victory: bool) -> Dictionary:
	return {
		"victory": victory, "level": 2 if victory else 1, "room": 6 if victory else 3, "rooms": 6,
		"seed": 123456, "killer": "" if victory else "Громила", "time_sec": 65.4, "kills": 23, "scrap": 2,
	}


func test_health_bar_and_dash_follow_the_player() -> bool:
	Tuning.remove_modifiers(&"test")
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var bar := overlay.hud.get_health_bar()
	check_eq(overlay.hud.get_health_text(), "100 / 100", "full health is written as a number")
	check_near(bar.value, 100.0, "the bar is full")
	check_near(bar.max_value, 100.0, "out of 100")
	check_eq(overlay.hud.get_dash_charges(), Vector2i(1, 1), "one dash charge, ready")

	player.hurtbox.take_hit(HitInfo.make(25.0, HitInfo.KIND_AREA))
	check_eq(overlay.hud.get_health_text(), "75 / 100", "a brute's slam takes 25")
	check_near(bar.value, 75.0, "the bar follows")
	var fill := bar.get_theme_stylebox(&"fill") as StyleBoxFlat
	check(fill.bg_color.is_equal_approx(HudDial.COLOR_HEALTH), "§8як.8 plenty of health: the hero's teal")
	# Past the i-frames of the first hit: straight to Health.
	player.health.invulnerable = false
	player.health.apply_hit(HitInfo.make(55.0, HitInfo.KIND_AREA))
	check_eq(overlay.hud.get_health_text(), "20 / 100", "20 left")
	check(fill.bg_color.is_equal_approx(UiStyle.COLOR_HEALTH_LOW), "a quarter or less: the alarm colour")
	player.health.heal(0.4)
	check_eq(overlay.hud.get_health_text(), "21 / 100", "a part of a point is shown as a whole one: never 0 while alive")

	await physics_frames(2)
	Input.action_press(&"dash")
	await physics_frames(3)
	Input.action_release(&"dash")
	check_eq(overlay.hud.get_dash_charges(), Vector2i(0, 1), "the dash spent its charge")
	await seconds(1.0)
	check_eq(overlay.hud.get_dash_charges(), Vector2i(1, 1), "and the charge came back")

	Tuning.add_modifier(&"test", &"player/max_hp", Tuning.Op.ADD, 50.0)
	check_near(bar.max_value, 150.0, "a new maximum reaches the bar")
	Tuning.remove_modifiers(&"test")
	return true


func test_room_line_comes_from_the_director_and_the_waves() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	director.room_started.emit(_room(1, 3, 6))
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 3/6", "level and room from room_started")
	Events.wave_started.emit(0, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 3/6 · волна 1/2", "the wave is added when it starts")
	Events.wave_started.emit(1, 2)
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 3/6 · волна 2/2", "and counts on")
	director.room_started.emit(_room(2, 1, 6))
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · комната 1/6", "a new room starts without a wave")
	Events.wave_started.emit(0, 0)
	check_eq(overlay.hud.get_room_text(), "Ярус 2 · комната 1/6", "a room without waves shows none")
	return true


func test_death_and_victory_screens() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	check(not overlay.end_screen.is_open(), "closed during the run")
	director.run_ended.emit(_summary(false))
	check(overlay.end_screen.is_open(), "the end screen opens")
	var text := overlay.end_screen.get_text()
	check(text.contains("ПОЙМАН"), "death title")
	for expected: String in ["Ярус 1 · комната 3/6", "Громила", "123456", "1:05", "23", "Лом", "Enter", "R", "тем же сидом", "новый забег"]:
		check(text.contains(expected), "death screen shows `%s`" % expected)

	director.run_ended.emit(_summary(true))
	text = overlay.end_screen.get_text()
	check(text.contains("ЯРУС ПРОЙДЕН"), "victory title")
	check(not text.contains("ПОЙМАН"), "the death title is gone")
	check(not text.contains("Убил"), "victory has no killer line")
	check(text.contains("Ярус 2 · комната 6/6"), "victory shows the level and the room")
	check(text.contains("123456") and text.contains("1:05"), "victory shows seed and time")

	var nameless := _summary(false)
	# §8яу.1 (task 50, bafc2a81): no glitch's hit any more - a kind that is left.
	nameless["killer"] = "area"
	director.run_ended.emit(nameless)
	check(overlay.end_screen.get_text().contains("удар по площади"), "a hit kind is translated")
	check_eq(EndScreen.killer_text("area"), "удар по площади", "the kinds of enemy attacks have names")
	check_eq(EndScreen.killer_text(""), "неизвестно", "and so has nobody at all")

	director.room_started.emit(_room(1, 1, 6))
	check(not overlay.end_screen.is_open(), "a new room closes the end screen")
	return true


func test_end_screen_takes_enter_and_r() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	director.run = RunState.start(777)
	_press(&"confirm")
	_press(&"drum_spin")
	await frames(2)
	check_eq(_restarts.size(), 0, "in the middle of a run Enter and a bare R restart nothing")

	director.run_ended.emit(_summary(false))
	_press(&"drum_spin")
	await frames(2)
	check_eq(_restarts, [777] as Array[int], "R on the end screen: the same run again")
	_press(&"confirm")
	await frames(2)
	check_eq(_restarts, [777, 0] as Array[int], "Enter on the end screen: a new run")

	# Under the pause menu the end screen leaves the keys to the menu - which
	# takes no R since §8н.3 (task 19): the restarts are F1's.
	var pause := PauseOverlay.new()
	add_node(pause)
	pause.set_paused(true)
	_press(&"drum_spin")
	await frames(2)
	check_eq(_restarts, [777, 0] as Array[int], "§8н.3 with the pause menu open R restarts nothing")
	check(pause.is_paused() and tree.paused, "and the menu stays")
	pause.set_paused(false)
	return true


func _pad_a() -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_A
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventJoypadButton.new()
	release.button_index = JOY_BUTTON_A
	release.pressed = false
	Input.parse_input_event(release)


func test_end_screen_ignores_the_dash_button_for_a_moment() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	director.run = RunState.start(777)
	director.run_ended.emit(_summary(false))
	# A is also the dash: still mashed as the run ends, it must not skip the summary.
	_pad_a()
	await frames(2)
	check_eq(_restarts.size(), 0, "A right after the end screen opens starts nothing")
	check(overlay.end_screen.is_open(), "the summary stays")
	_press(&"confirm")
	await frames(2)
	check_eq(_restarts, [0] as Array[int], "a key acts at once: Enter starts a new run")
	_restarts.clear()
	director.run_ended.emit(_summary(false))
	await frames(RunOverlay.END_PAD_DELAY_FRAMES + 2)
	_pad_a()
	await frames(2)
	check_eq(_restarts, [0] as Array[int], "after the moment A starts a new run like Enter")
	return true


## Every visible control must be inside the screen; returns what is not.
func _off_screen(root: Node, screen: Rect2) -> PackedStringArray:
	var bad := PackedStringArray()
	for node in root.find_children("*", "Control", true, false):
		var control := node as Control
		if control.is_visible_in_tree() and not screen.grow(0.5).encloses(control.get_global_rect()):
			bad.append("%s %s" % [root.get_path_to(control), control.get_global_rect()])
	return bad


func test_layout_holds_at_other_window_sizes() -> bool:
	for ui_size in UI_SIZES:
		var viewport := SubViewport.new()
		viewport.size = ui_size
		add_node(viewport)
		var overlay := _overlay(viewport)
		var screen := Rect2(Vector2.ZERO, Vector2(ui_size))
		overlay.hud.set_health(100.0, 100.0)
		overlay.hud.set_dash_charges(2, 2)
		overlay.hud.set_room(2, 6, 6)
		overlay.hud.set_wave(2, 3)
		await frames(2)  # containers sort a frame later
		overlay.hud.set_controls_hint_visible(true)
		await frames(1)
		for line in _off_screen(overlay.hud, screen):
			failures.append("HUD off-screen at %s: %s" % [ui_size, line])
		var controls := overlay.hud.get_node(^"ControlsHint") as Control
		var resources := overlay.hud.get_node(^"Resources") as Control
		var room_line := overlay.hud.get_node(^"RoomLine") as Control
		check(controls.get_global_rect().end.x > ui_size.x - 60.0, "controls hint hugs the right edge at %s" % ui_size)
		check(controls.get_global_rect().end.y > ui_size.y - 60.0, "controls hint hugs the bottom edge at %s" % ui_size)
		check(not controls.get_global_rect().intersects(resources.get_global_rect()), "controls hint does not cover the health bar at %s" % ui_size)
		check(resources.get_global_rect().position.x < 60.0, "resources hug the left edge at %s" % ui_size)
		check(resources.get_global_rect().end.y > ui_size.y - 60.0, "resources hug the bottom edge at %s" % ui_size)
		check_near(room_line.get_global_rect().get_center().x, ui_size.x * 0.5, "room line is centred at %s" % ui_size, 1.0)
		check(not resources.get_global_rect().intersects(room_line.get_global_rect()), "HUD blocks do not overlap at %s" % ui_size)
		# Rules §8як.8: the health an arc of the dial, its number on the plate under it.
		var bar := overlay.hud.get_health_bar()
		var plate := resources.find_child("Plate", true, false) as Control
		var number := plate.find_child("Number", true, false) as Label
		check(plate.get_global_rect().grow(0.5).encloses(number.get_global_rect()), "the number sits on the plate at %s" % ui_size)
		check(plate.get_global_rect().position.y >= bar.get_global_rect().end.y - 12.0, "the plate over the dial's foot at %s" % ui_size)
		check(bar.get_global_rect().size.x >= 200.0, "the dial is big enough to read at %s" % ui_size)

		overlay.end_screen.show_summary(_summary(false))
		await frames(2)
		for line in _off_screen(overlay.end_screen, screen):
			failures.append("end screen off-screen at %s: %s" % [ui_size, line])
		var panel := overlay.end_screen.get_panel()
		check(panel != null, "end panel exists at %s" % ui_size)
		if panel != null:
			check_near(panel.get_global_rect().get_center().x, ui_size.x * 0.5, "end panel is centred at %s" % ui_size, 1.0)
			check(panel.get_global_rect().size.y < ui_size.y - 40.0, "end panel fits the height at %s" % ui_size)
	return true


func test_hud_never_blocks_the_mouse() -> bool:
	var overlay := _overlay()
	overlay.hud.set_health(100.0, 100.0)
	overlay.hud.set_dash_charges(1, 1)
	for node in overlay.hud.find_children("*", "Control", true, false):
		check_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % node.name)
	check_eq(overlay.hud.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the HUD root ignores the mouse")
	check(overlay.layer < 100, "the debug HUD layer stays above the run UI")
	return true


## D-037: the author never found the grab, the hint went away with the first
## wave. Now it stays through the first two rooms of a run, whole.
func test_controls_hint_through_the_first_two_rooms() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	check(not overlay.hud.is_controls_hint_visible(), "hidden before the run starts")
	director.room_started.emit(_room(1, 1, 6))
	check(overlay.hud.is_controls_hint_visible(), "shown in the first room")
	var text := overlay.hud.get_controls_text()
	for key: String in ["WASD", "ЛКМ — удар", "ПКМ — захват / бросок", "пробел — рывок", "Esc"]:
		check(text.contains(key), "the hint names `%s`" % key)
	check(not text.contains("выстрел") and not text.to_lower().contains("патрон"), "the hint has nothing about a gun")
	Events.wave_started.emit(0, 2)
	Events.wave_started.emit(1, 2)
	Events.room_cleared.emit()
	check(overlay.hud.is_controls_hint_visible(), "still shown when the first room is cleared")
	director.room_started.emit(_room(1, 2, 6))
	check(overlay.hud.is_controls_hint_visible(), "and through the second room")
	Events.wave_started.emit(1, 2)
	Events.room_cleared.emit()
	check(overlay.hud.is_controls_hint_visible(), "to its end")
	director.room_started.emit(_room(1, 3, 6))
	check(not overlay.hud.is_controls_hint_visible(), "not in the third room")
	director.room_started.emit(_room(1, 4, 6))
	check(not overlay.hud.is_controls_hint_visible(), "nor later")

	director.run_ended.emit(_summary(false))
	check(not overlay.hud.is_controls_hint_visible(), "the end of the run hides it")
	director.room_started.emit(_room(1, 1, 6))
	check(overlay.hud.is_controls_hint_visible(), "a new run shows it again")
	director.room_started.emit(_room(1, 2, 6))
	check(overlay.hud.is_controls_hint_visible(), "for its first two rooms")
	# A run started on the second level: its own first two rooms.
	var second := _overlay()
	second.bind(director)
	director.room_started.emit(_room(2, 1, 6))
	check(second.hud.is_controls_hint_visible(), "a run from the second level shows it in its first room")
	return true


func _key_event() -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_W
	event.pressed = true
	return event


func _pad_button() -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = JOY_BUTTON_X
	event.pressed = true
	return event


func _pad_stick(value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = value
	return event


## Rules, section 9: the gamepad's buttons once the player plays with one.
func test_controls_hint_names_the_gamepad_buttons() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	director.room_started.emit(_room(1, 1, 6))
	check(not overlay.hud.is_gamepad(), "the keys at first")
	overlay._input(_pad_stick(0.2))
	check(not overlay.hud.is_gamepad(), "a resting stick is no touch")
	overlay._input(_pad_button())
	check(overlay.hud.is_gamepad(), "a button of the gamepad: its buttons")
	var text := overlay.hud.get_controls_text()
	for key: String in ["левый стик — движение", "X — удар", "RT — захват / бросок", "A — рывок", "Start — пауза"]:
		check(text.contains(key), "the gamepad hint names `%s`: %s" % [key, text])
	check(not text.contains("ЛКМ") and not text.contains("WASD"), "and no keys")
	overlay._input(_key_event())
	check(not overlay.hud.is_gamepad(), "a key: the keys again")
	check(overlay.hud.get_controls_text().contains("ЛКМ — удар"), "named so")
	overlay._input(_pad_stick(-0.9))
	check(overlay.hud.is_gamepad(), "a stick pushed far: the gamepad")
	# The drum buttons only with a drum, LB and LT only in the revolver.
	check(GameHud.controls_text(false, false, true).find("RB") < 0, "no drum: no RB")
	check(GameHud.controls_text(true, false, true).contains("RB — барабан") and GameHud.controls_text(true, false, true).contains("Y — подобрать модуль"), "a drum: RB and Y")
	check(GameHud.controls_text(true, false, true).find("LB") < 0, "the roulette: no LB")
	check(GameHud.controls_text(true, true, true).contains("LB — пропуск") and GameHud.controls_text(true, true, true).contains("LT — прокрутка"), "the revolver: LB and LT")
	return true


## Rules §8г.22 (3f7537e): a death's end screen opens ui/death_screen_delay
## (1.2 s) after it - his death is seen; meanwhile R and Enter do nothing; the
## gamepad's guard counts from the opening; a victory's opens at once; a new
## room drops one still waiting.
func test_a_deaths_screen_waits_for_his_death() -> bool:
	var overlay := _overlay()
	Tuning.remove_modifiers(NO_DELAY)
	check_near(Tuning.f(RunOverlay.DEATH_DELAY_KEY, -1.0), 1.2, "§8г.22 ui/death_screen_delay 1.2 s")
	var director := _director()
	overlay.bind(director)
	director.run = RunState.start(777)
	director.run_ended.emit(_summary(false))
	await frames(2)
	check(not overlay.end_screen.is_open(), "§8г.22 not at once: his death is seen")
	check(overlay.is_end_pending(), "it waits")
	_press(&"drum_spin")
	_press(&"confirm")
	await frames(2)
	check_eq(_restarts.size(), 0, "§8г.22 R and Enter do nothing meanwhile")
	await seconds(RunOverlay.DEATH_DELAY + 0.1)
	check(overlay.end_screen.is_open(), "§8г.22 after 1.2 s it opens")
	_pad_a()
	await frames(2)
	check_eq(_restarts.size(), 0, "the gamepad's guard counts from the opening")
	overlay.end_screen.close()
	director.run_ended.emit(_summary(true))
	await frames(1)
	check(overlay.end_screen.is_open(), "a victory's screen at once")
	overlay.end_screen.close()
	director.run_ended.emit(_summary(false))
	director.room_started.emit({"level": 1, "room": 1, "rooms": 6, "fight": true})
	await seconds(RunOverlay.DEATH_DELAY + 0.1)
	check(not overlay.end_screen.is_open(), "a new room drops a screen still waiting")
	return true
