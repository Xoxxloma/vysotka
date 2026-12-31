extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const Contracts := preload("res://tests/stubs/contracts.gd")
const DECREE_HUD := preload("res://ui/decree_hud.gd")
## UI sizes the layout must hold at. With stretch canvas_items + expand and a
## 1600 x 900 base: 1280 x 720 -> 1600 x 900, 2560 x 1080 -> 2133 x 900, 4:3 -> 1600 x 1200.
const UI_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1600, 1200)]

var _restarts: Array[int] = []


## The death's screen at once for the tests (rules §8г.22 delays it).
const NO_DELAY := &"test_ui_overlay"


## Its numbers are of a hero of 100 health.
func pinned() -> Dictionary:
	return OLD_HERO


func cleanup() -> void:
	Tuning.public_build = false
	Tuning.remove_modifiers(NO_DELAY)
	super.cleanup()


func _overlay(parent: Node = null) -> RunOverlay:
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


func _room(level: int, room: int, rooms: int) -> RoomInfo:
	return Contracts.room({"level": level, "room": room, "rooms": rooms, "fight": true, "layout": &"open", "waves": 2})


func _summary(victory: bool) -> RunSummary:
	return Contracts.summary({
		"victory": victory, "level": 2 if victory else 1, "room": 6 if victory else 3, "rooms": 6,
		"seed": 123456, "killer": "" if victory else "Громила", "time_sec": 65.4, "kills": 23, "scrap": 2,
	})


func test_health_bar_and_dash_follow_the_player() -> bool:
	Tuning.remove_modifiers(&"test")
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var overlay := _overlay()
	var director := _director()
	overlay.bind_director(director)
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


## §8в.12: a burst of the screen's glitch shakes the HUD, and it stands where it stood after.
func test_the_glitch_shakes_the_hud_and_lets_it_go() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var overlay := _overlay()
	overlay.bind_drum(rig.drum)
	await frames(2)
	var rest := overlay.hud.position
	var most := 0.0
	rig.psychosis.burst(2)
	for i in 8:
		await frames(1)
		most = maxf(most, (overlay.hud.position - rest).length())
	check(most > 0.0, "§8в.12 the HUD shaken in the burst (%.1f px)" % most)
	await seconds(0.6)
	check(not rig.psychosis.is_bursting(), "control: the burst over")
	check(overlay.hud.position.is_equal_approx(rest), "the HUD back where it stood")
	return true


func test_room_line_comes_from_the_director_and_the_waves() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind_director(director)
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


## §10.6: the build for people says neither the tier nor the room nor the wave; what the player needs of that place
## stays - the delivery's count on the line, the decree's name and rule on its own plate.
func test_the_public_build_has_no_room_line() -> bool:
	Tuning.public_build = true
	var overlay := _overlay()
	var director := _director()
	overlay.bind_director(director)
	var line := overlay.hud.get_node(^"RoomLine") as Control
	director.room_started.emit(_room(1, 3, 6))
	Events.wave_started.emit(0, 2)
	overlay.hud.set_tier_types("бой", "элитка")
	check_eq(overlay.hud.get_room_text(), "", "no tier, room, wave or next room")
	check(not line.visible, "and no empty line at the top")
	director.decree_started.emit(&"rush")
	check((overlay.decree_hud as DECREE_HUD).plate_text().contains(Decree.rule_of(&"rush")), "the decree's rule stays")
	overlay.hud.run_note = "доставка"
	check_eq(overlay.hud.get_room_text(), "доставка", "the delivery's count alone")
	check(line.visible, "seen in the line's place")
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
		var plate := overlay.hud.find_child("Plate", true, false) as Control
		var number := plate.find_child("Number", true, false) as Label
		check(plate.get_global_rect().grow(0.5).encloses(number.get_global_rect()), "the number sits on the plate at %s" % ui_size)
		check(plate.get_global_rect().position.y >= bar.get_global_rect().end.y - 12.0, "the plate over the dial's foot at %s" % ui_size)
		check(bar.get_global_rect().size.x >= 200.0, "the dial is big enough to read at %s" % ui_size)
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


## The controls hint stays through the first two rooms of a run, whole.
func test_controls_hint_through_the_first_two_rooms() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind_director(director)
	check(not overlay.hud.is_controls_hint_visible(), "hidden before the run starts")
	director.room_started.emit(_room(1, 1, 6))
	check(overlay.hud.is_controls_hint_visible(), "shown in the first room")
	var text := overlay.hud.get_controls_text()
	for key: String in ["WASD", "ЛКМ — удар", "ПКМ — сильный удар", "пробел — рывок", "Esc"]:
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
	second.bind_director(director)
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
	overlay.bind_director(director)
	director.room_started.emit(_room(1, 1, 6))
	check(not Settings.is_gamepad(), "the keys at first")
	Input.parse_input_event(_pad_stick(0.2))
	await frames(1)
	check(not Settings.is_gamepad(), "a resting stick is no touch")
	Input.parse_input_event(_pad_button())
	await frames(1)
	check(Settings.is_gamepad(), "a button of the gamepad: its buttons")
	var text := overlay.hud.get_controls_text()
	for key: String in ["левый стик — движение", "X — удар", "RT — сильный удар", "A — рывок", "Start — пауза"]:
		check(text.contains(key), "the gamepad hint names `%s`: %s" % [key, text])
	check(not text.contains("ЛКМ") and not text.contains("WASD"), "and no keys")
	Input.parse_input_event(_key_event())
	await frames(1)
	check(not Settings.is_gamepad(), "a key: the keys again")
	check(overlay.hud.get_controls_text().contains("ЛКМ — удар"), "named so")
	Input.parse_input_event(_pad_stick(-0.9))
	await frames(1)
	check(Settings.is_gamepad(), "a stick pushed far: the gamepad")
	# Let go: nothing stays held for the tests after.
	var button := _pad_button()
	button.pressed = false
	Input.parse_input_event(button)
	var key_up := _key_event()
	key_up.pressed = false
	Input.parse_input_event(key_up)
	Input.parse_input_event(_pad_stick(0.0))
	await frames(1)
	# The drum buttons only with a drum.
	check(GameHud.controls_text(false, true).find("RB") < 0, "no drum: no RB")
	check(GameHud.controls_text(true, true).contains("RB — выстрел") and GameHud.controls_text(true, true).contains("Y — подобрать"), "a drum: RB and Y")
	return true
