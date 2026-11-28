extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
## UI sizes the layout must hold at. With stretch canvas_items + expand and a
## 1600 x 900 base: 1280 x 720 -> 1600 x 900, 2560 x 1080 -> 2133 x 900, 4:3 -> 1600 x 1200.
const UI_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1600, 1200)]

## An enemy for the wave director in the HUD tests: the contract's methods and nothing else.
class HudStubEnemy:
	extends Node3D

	func setup(_target: Node3D, _nav: RoomNav) -> void:
		pass

	func spawn_in(_duration: float) -> void:
		pass

	func spawn_dormant() -> void:
		pass

	func wake(_delay: float) -> void:
		pass


const WAVE_DT := 1.0 / 60.0

var _picked: Array[int] = []
var _floor_target: Node3D


func _record_pick(index: int) -> void:
	_picked.append(index)


func _overlay(parent: Node = null) -> RunOverlay:
	var overlay := RunOverlay.new()
	if parent == null:
		add_node(overlay)
	else:
		parent.add_child(overlay)
	_picked = []
	overlay.implant_chosen.connect(_record_pick)
	return overlay


func _director() -> RunDirector:
	var director := RunDirector.new()
	add_node(director)
	return director


func _offer(count: int = 3) -> Array[ImplantDef]:
	var implants: Array[ImplantDef] = []
	for implant in ImplantDb.all():
		if implants.size() < count:
			implants.append(implant)
	return implants


func _action_event(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _summary(victory: bool) -> Dictionary:
	var ids: Array[StringName] = []
	for implant in ImplantDb.all():
		if ids.size() < 9:
			ids.append(implant.id)
	return {
		"victory": victory, "floor": 41 if victory else 47, "seed": 123456,
		"killer": "" if victory else "Налётчик", "time_sec": 65.4, "kills": 23, "implants": ids,
	}


func test_health_and_dash_pips_follow_the_player() -> bool:
	Tuning.remove_modifiers(&"test")
	var overlay := _overlay()
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	overlay.bind_player(player)
	var health := overlay.hud.get_health_bar()
	var dash := overlay.hud.get_dash_bar()
	check_eq(health.maximum, 6, "health pips show the maximum right after binding")
	check_eq(health.current, 6, "and the current hp")
	check_eq(dash.maximum, 1, "one dash pip by default")
	check_eq(dash.current, 1, "and it is full")

	player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_CONTACT))
	check_eq(health.current, 5, "a hit removes one pip without waiting for a frame")
	check_eq(health.color_full, UiStyle.COLOR_HEALTH, "normal colour above the last pip")

	Tuning.add_modifier(&"test", &"player/max_hp", Tuning.Op.ADD, 2.0)
	check_eq(health.maximum, 8, "a higher maximum adds pips")
	check_eq(health.current, 7, "and the heal fills them")
	Tuning.add_modifier(&"test", &"player/dash_charges", Tuning.Op.ADD, 1.0)
	await physics_frames(2)
	check_eq(dash.maximum, 2, "a second dash charge adds a pip")
	Tuning.remove_modifiers(&"test")
	await physics_frames(2)
	check_eq(dash.maximum, 1, "and removing the implant takes it away")

	overlay.hud.set_health(1.0, 6.0)
	check_eq(health.color_full, UiStyle.COLOR_HEALTH_LOW, "the last pip changes colour")
	overlay.hud.set_health(0.5, 6.0)
	check_eq(health.current, 1, "half a point of health still shows a pip")
	return true


func test_ammo_floor_and_wave_come_from_events() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	Events.ammo_changed.emit(3, 9)
	check_eq(overlay.hud.get_ammo_bar().current, 3, "ammo pips follow Events.ammo_changed")
	check_eq(overlay.hud.get_ammo_bar().maximum, 9, "including the magazine size")

	var plan := FloorPlan.new()
	plan.number = 47
	director.floor_started.emit(plan)
	check(overlay.hud.get_floor_text().contains("47"), "the floor number is shown")
	check_eq(overlay.hud.get_wave_text(), "", "no wave line before the first wave")
	Events.wave_started.emit(1, 3)
	check(overlay.hud.get_wave_text().contains("2") and overlay.hud.get_wave_text().contains("3"), "wave 2 of 3 is shown")
	Events.wave_started.emit(0, 1)
	check_eq(overlay.hud.get_wave_text(), "", "a single-wave floor shows no wave line")

	var boss_plan := FloorPlan.new()
	boss_plan.number = 41
	boss_plan.is_boss = true
	director.floor_started.emit(boss_plan)
	check(overlay.hud.get_floor_text().contains("41"), "the boss floor shows its number")
	check(overlay.hud.get_floor_text().contains("УПРАВДОМ"), "and names the boss")
	return true


func test_choice_shows_three_cards() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	check(not overlay.choice.is_open(), "closed until an offer arrives")
	var implants := _offer()
	director.offer_ready.emit(implants)
	check(overlay.choice.is_open(), "the offer opens the choice")
	check_eq(overlay.choice.card_count(), 3, "three cards")
	for index in implants.size():
		var text := overlay.choice.get_card_text(index)
		check(text.contains(implants[index].title), "card %d shows the title" % index)
		check(text.replace(" ", " ").contains(implants[index].text), "card %d shows the effect" % index)
		check(text.contains(UiStyle.tag_name(implants[index].tag)), "card %d names its group" % index)
		check(text.contains(str(index + 1)), "card %d shows its key" % index)
		check_eq(overlay.choice.get_card(index).focus_mode, Control.FOCUS_NONE, "card %d cannot be confirmed with Space" % index)
	director.implant_taken.emit(implants[0])
	check(not overlay.choice.is_open(), "taking an implant closes the choice")

	director.offer_ready.emit(_offer(2))
	check_eq(overlay.choice.card_count(), 2, "a short offer shows only what is left")
	return true


func test_early_click_is_ignored_then_accepted() -> bool:
	var overlay := _overlay()
	overlay.choice.show_offer(_offer())
	overlay.choice.get_card(1).pressed.emit()
	check_eq(_picked.size(), 0, "a click right after the screen opens does not pick")
	check(not overlay.choice.is_accepting_clicks(), "the guard is on")
	await frames(ceili(ImplantChoice.CLICK_GUARD_SEC * 60.0) - 4)
	overlay.choice.get_card(1).pressed.emit()
	check_eq(_picked.size(), 0, "still guarded just before the time is up")
	await frames(8)
	check(overlay.choice.is_accepting_clicks(), "the guard ends")
	overlay.choice.get_card(1).pressed.emit()
	check_eq(str(_picked), str([1]), "now the click picks card 2")
	return true


func test_keys_pick_only_while_the_choice_is_open() -> bool:
	var overlay := _overlay()
	overlay._unhandled_input(_action_event(&"choose_2"))
	check_eq(_picked.size(), 0, "keys do nothing while the choice is closed")
	overlay.choice.show_offer(_offer())
	overlay._unhandled_input(_action_event(&"choose_3"))
	check_eq(str(_picked), str([2]), "key 3 picks the third card at once")
	overlay._unhandled_input(_action_event(&"dash"))
	check_eq(_picked.size(), 1, "other keys pick nothing")
	overlay.choice.show_offer(_offer(2))
	overlay._unhandled_input(_action_event(&"choose_3"))
	check_eq(_picked.size(), 1, "a key without a card picks nothing")
	return true


func test_death_and_victory_screens() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	overlay.choice.show_offer(_offer())
	director.run_ended.emit(_summary(false))
	check(overlay.end_screen.is_open(), "the end screen opens")
	check(not overlay.choice.is_open(), "and the choice closes")
	var text := overlay.end_screen.get_text()
	check(text.contains("ТЫ УБИТ"), "death title")
	for expected: String in ["47", "Налётчик", "123456", "1:05", "23", "R", "N", "тем же сидом", "новый забег"]:
		check(text.contains(expected), "death screen shows `%s`" % expected)
	for id: StringName in _summary(false)["implants"]:
		check(text.contains(ImplantDb.find(id).title), "death screen lists implant %s" % id)

	director.run_ended.emit(_summary(true))
	text = overlay.end_screen.get_text()
	check(text.contains("ПОБЕДА"), "victory title")
	check(not text.contains("ТЫ УБИТ"), "the death title is gone")
	check(not text.contains("Убил"), "victory has no killer line")
	check(text.contains("123456") and text.contains("1:05"), "victory shows seed and time")

	var empty := _summary(false)
	empty["implants"] = []
	empty["killer"] = "bullet"
	director.run_ended.emit(empty)
	text = overlay.end_screen.get_text()
	check(text.contains("нет"), "no implants is said in words")
	check(text.contains("выстрел"), "a hit kind is translated")

	var plan := FloorPlan.new()
	director.floor_started.emit(plan)
	check(not overlay.end_screen.is_open(), "a new floor closes the end screen")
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
		overlay.hud.set_health(8.0, 8.0)
		overlay.hud.set_ammo(9, 9)
		overlay.hud.set_dash_charges(2, 2)
		overlay.hud.set_floor(41, true)
		overlay.hud.set_wave(1, 3)
		await frames(2)  # containers sort a frame later
		overlay.hud.set_controls_hint_visible(true)
		await frames(1)
		for line in _off_screen(overlay.hud, screen):
			failures.append("HUD off-screen at %s: %s" % [ui_size, line])
		var controls := overlay.hud.get_node(^"ControlsHint") as Control
		check(controls.get_global_rect().end.x > ui_size.x - 60.0, "controls hint hugs the right edge at %s" % ui_size)
		check(controls.get_global_rect().end.y > ui_size.y - 60.0, "controls hint hugs the bottom edge at %s" % ui_size)
		check(not controls.get_global_rect().intersects((overlay.hud.get_node(^"Resources") as Control).get_global_rect()), "controls hint does not cover the pips at %s" % ui_size)

		var resources := overlay.hud.get_node(^"Resources") as Control
		var floor_line := overlay.hud.get_node(^"FloorLine") as Control
		check(resources.get_global_rect().position.x < 60.0, "resources hug the left edge at %s" % ui_size)
		check(resources.get_global_rect().end.y > ui_size.y - 60.0, "resources hug the bottom edge at %s" % ui_size)
		check_near(floor_line.get_global_rect().get_center().x, ui_size.x * 0.5, "floor line is centred at %s" % ui_size, 1.0)
		check(not resources.get_global_rect().intersects(floor_line.get_global_rect()), "HUD blocks do not overlap at %s" % ui_size)

		overlay.choice.show_offer(_offer())
		await frames(2)
		for line in _off_screen(overlay.choice, screen):
			failures.append("choice off-screen at %s: %s" % [ui_size, line])
		var first := overlay.choice.get_card(0).get_global_rect()
		var last := overlay.choice.get_card(2).get_global_rect()
		check_near((first.position.x + last.end.x) * 0.5, ui_size.x * 0.5, "cards are centred at %s" % ui_size, 1.0)
		check(not first.intersects(last), "cards do not overlap at %s" % ui_size)
		for index in 3:
			var card := overlay.choice.get_card(index)
			for node in card.find_children("*", "Label", true, false):
				var label := node as Label
				check(card.get_global_rect().grow(0.5).encloses(label.get_global_rect()), "card %d text fits its card at %s" % [index, ui_size])
		overlay.choice.close()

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
	overlay.hud.set_health(6.0, 6.0)
	for node in overlay.hud.find_children("*", "Control", true, false):
		check_eq((node as Control).mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s ignores the mouse" % node.name)
	check_eq(overlay.hud.mouse_filter, Control.MOUSE_FILTER_IGNORE, "the HUD root ignores the mouse")
	check(overlay.layer < 100, "the debug HUD layer stays above the run UI")
	return true


func test_controls_hint_only_until_the_first_wave_is_dead() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	check(not overlay.hud.is_controls_hint_visible(), "hidden before the run starts")
	var first := FloorPlan.new()
	first.number = 50
	director.floor_started.emit(first)
	check(overlay.hud.is_controls_hint_visible(), "shown on floor 50")
	var text := overlay.hud.get_controls_text()
	for key: String in ["WASD", "ЛКМ", "ПКМ", "пробел", "Esc"]:
		check(text.contains(key), "the hint names `%s`" % key)
	check(not text.to_lower().contains("патрон"), "the hint does not explain the ammo rule")
	Events.wave_started.emit(0, 2)
	check(overlay.hud.is_controls_hint_visible(), "still shown during the first wave")
	Events.wave_started.emit(1, 2)
	check(not overlay.hud.is_controls_hint_visible(), "hidden once the first wave is dead")

	director.floor_started.emit(first)
	Events.room_cleared.emit()
	check(not overlay.hud.is_controls_hint_visible(), "a cleared room hides it too")
	director.floor_started.emit(first)
	director.run_ended.emit(_summary(false))
	check(not overlay.hud.is_controls_hint_visible(), "and so does the end of the run")

	var second := FloorPlan.new()
	second.number = 49
	director.floor_started.emit(second)
	check(not overlay.hud.is_controls_hint_visible(), "not shown on later floors")
	return true


func test_ammo_gain_pops_and_dry_fire_alerts() -> bool:
	var overlay := _overlay()
	var ammo := overlay.hud.get_ammo_bar()
	Events.ammo_changed.emit(6, 6)
	check(not ammo.is_flashing(), "the first value is not a gain")
	Events.ammo_changed.emit(4, 6)
	check(not ammo.is_flashing(), "spending rounds does not flash")
	Events.ammo_changed.emit(4, 9)
	check(not ammo.is_flashing(), "a bigger magazine alone does not flash")
	Events.ammo_changed.emit(5, 9)
	check(ammo.is_flashing(), "a round coming back flashes")
	check_eq(ammo.flashing_range(), Vector2i(4, 5), "exactly the pip that was filled")
	await frames(ceili(PipBar.FLASH_SEC * 60.0) + 4)
	check(not ammo.is_flashing(), "the flash ends")
	check(not ammo.is_processing(), "and the bar stops processing")

	check(not ammo.is_alerting(), "no alert before a dry fire")
	Events.player_dry_fired.emit()
	check(ammo.is_alerting(), "a dry fire alerts the ammo row")
	await frames(ceili(PipBar.ALERT_SEC * 60.0) + 4)
	check(not ammo.is_alerting(), "the alert ends")
	return true


func _speaker(at: Vector3, parent: Node = null) -> Node3D:
	var speaker := Node3D.new()
	if parent == null:
		add_node(speaker)
	else:
		parent.add_child(speaker)
	speaker.global_position = at
	return speaker


## A camera straight above the origin: world +X is right on the screen, +Z is down.
## At this height and angle about 12 m to each side and 7 m up and down are in the frame.
func _top_camera(parent: Node = null) -> Camera3D:
	var camera := Camera3D.new()
	if parent == null:
		add_node(camera)
	else:
		parent.add_child(camera)
	# Like the game's camera rig: not interpolated. A camera made this frame would
	# otherwise be drawn from the origin for one frame.
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.global_position = Vector3(0.0, 20.0, 0.0)
	camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	camera.fov = 40.0
	camera.make_current()
	return camera


func test_hunt_line_follows_the_level() -> bool:
	var overlay := _overlay()
	var meter := overlay.hud.get_hunt_meter()
	check(not meter.visible, "no hunt line before any hunt")
	Events.hunt_level_changed.emit(0.4)
	check(meter.visible, "a level above zero shows the line")
	check_near(meter.fill(), 0.4, "the bar shows the level")
	check_eq(meter.get_caption_text(), HuntMeter.CAPTION_IDLE, "the caption names the hunt")
	check(not meter.is_processing(), "the level alone needs no per-frame work")
	Events.hunt_level_changed.emit(1.7)
	check_near(meter.fill(), 1.0, "the level is clamped to a full bar")
	Events.hunt_level_changed.emit(0.0)
	check(not meter.visible, "level zero hides the line")
	return true


func test_hunt_call_counts_down_in_game_time() -> bool:
	var overlay := _overlay()
	var meter := overlay.hud.get_hunt_meter()
	var speaker := _speaker(Vector3(40.0, 0.0, 0.0))
	Events.hunt_call_started.emit(speaker, 3.0)
	check(meter.visible, "a call shows the line even at level zero")
	check(meter.is_calling(), "the line is in its call look")
	check_near(meter.time_left(), 3.0, "the countdown starts at the duration from the signal")
	check_eq(meter.get_caption_text(), "%s · 3.0" % HuntMeter.CAPTION_CALL, "the caption shows the seconds left")
	check_near(meter.fill(), 1.0, "the bar starts full")

	await frames(30)  # 0.5 s at the fixed 60 fps of the test run
	check_near(meter.time_left(), 2.5, "half a second later", 0.05)
	check_eq(meter.get_caption_text(), "%s · %.1f" % [HuntMeter.CAPTION_CALL, meter.time_left()], "the caption follows the countdown")
	check_near(meter.fill(), meter.time_left() / 3.0, "the bar empties with the time")

	var before := meter.time_left()
	tree.paused = true
	await frames(10)
	tree.paused = false
	check_near(meter.time_left(), before, "the countdown stands still while the game is paused")

	before = meter.time_left()
	Engine.time_scale = 0.5
	await frames(12)
	Engine.time_scale = 1.0
	check_near(before - meter.time_left(), 0.1, "slowed time slows the countdown", 0.03)

	meter.advance(10.0)
	check_near(meter.time_left(), 0.0, "the countdown never goes below zero")
	check(meter.is_calling(), "at zero the line waits for the outcome of the call")
	check_near(meter.fill(), 0.0, "with an empty bar")
	return true


func test_hunt_call_ends_three_ways() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	_top_camera()
	var meter := overlay.hud.get_hunt_meter()
	var pointer := overlay.hud.get_hunt_pointer()
	var speaker := _speaker(Vector3(40.0, 0.0, 0.0))
	await frames(1)

	Events.hunt_level_changed.emit(0.6)
	Events.hunt_call_started.emit(speaker, 3.0)
	check(pointer.is_arrow_visible(), "the arrow is up during the call")
	Events.hunt_call_interrupted.emit(speaker)
	check(not meter.is_calling(), "a shot speaker ends the countdown")
	check_near(meter.time_left(), 0.0, "no time left to show")
	check(not meter.is_processing(), "the line stops its per-frame work")
	check_eq(meter.get_caption_text(), HuntMeter.CAPTION_IDLE, "the line is back in its level look")
	check_near(meter.fill(), 0.6, "with the last level it was given")
	check(not pointer.is_tracking(), "the arrow lets go of the speaker")
	check(not pointer.is_arrow_visible(), "and is gone")
	check(not pointer.is_processing(), "the arrow stops its per-frame work")

	Events.hunt_call_started.emit(speaker, 3.0)
	Events.hunt_reinforcements_called.emit(speaker, 4)
	check(not meter.is_calling(), "the arriving reinforcements end the countdown")
	check(not pointer.is_arrow_visible(), "and remove the arrow")
	check(meter.visible, "the level line stays")

	Events.hunt_call_started.emit(speaker, 3.0)
	Events.hunt_stopped.emit()
	check(not meter.is_calling(), "hunt_stopped ends the countdown")
	check(not meter.visible, "and hides the whole line")
	check_near(meter.level, 0.0, "the level is forgotten")
	check(not pointer.is_arrow_visible(), "the arrow is gone too")

	Events.hunt_level_changed.emit(0.5)
	Events.hunt_call_started.emit(speaker, 3.0)
	director.run_ended.emit(_summary(false))
	check(not meter.visible, "the end screen shows no hunt line")
	check(not pointer.is_arrow_visible(), "and no arrow")

	Events.hunt_level_changed.emit(0.5)
	Events.hunt_call_started.emit(speaker, 3.0)
	var plan := FloorPlan.new()
	plan.number = 49
	director.floor_started.emit(plan)
	check(not meter.visible, "a new floor starts with no hunt line")
	check(not meter.is_calling(), "no call")
	check(not pointer.is_arrow_visible(), "and no arrow")

	check_eq(UiStyle.COLOR_HUNT_CALL, Loudspeaker.ALARM, "the call has one colour: the speaker's own")
	return true


func test_hunt_arrow_points_at_a_speaker_outside_the_frame() -> bool:
	var overlay := _overlay()
	var pointer := overlay.hud.get_hunt_pointer()
	_top_camera()
	await frames(1)
	var view := pointer.size
	var margin := HuntPointer.EDGE_MARGIN
	check(not pointer.is_arrow_visible(), "no arrow without a call")
	check(not pointer.is_processing(), "and no per-frame work")

	var speaker := _speaker(Vector3(40.0, 0.0, 0.0))
	Events.hunt_call_started.emit(speaker, 4.0)
	check(pointer.is_tracking(), "the call gives the arrow its speaker")
	check(pointer.is_arrow_visible(), "a speaker far to the right is outside the frame")
	check(pointer.get_arrow_direction().x > 0.99, "the arrow points right")
	check_eq(pointer.get_label_text(), HuntPointer.LABEL_TEXT, "the arrow is named after the speaker")
	check_eq(pointer.get_color(), UiStyle.COLOR_HUNT_CALL, "and has the colour of the call")
	check_near(pointer.get_arrow_position().x, view.x - margin, "the arrow sits at the right edge", 0.5)
	check_near(pointer.get_arrow_position().y, view.y * 0.5, "level with the screen centre", 1.0)

	speaker.global_position = Vector3(0.0, 0.0, 40.0)
	await frames(2)
	check(pointer.get_arrow_direction().y > 0.99, "the arrow follows the speaker: now it points down")
	check_near(pointer.get_arrow_position().y, view.y - margin, "at the bottom edge", 0.5)

	speaker.global_position = Vector3(-40.0, 0.0, -40.0)
	await frames(2)
	var at := pointer.get_arrow_position()
	var direction := pointer.get_arrow_direction()
	check(direction.x < -0.5 and direction.y < -0.5, "up and to the left")
	check(Rect2(Vector2.ZERO, view).grow(-margin + 0.5).has_point(at), "the arrow stays inside the screen")
	check(absf(at.y - margin) < 0.5 or absf(at.x - margin) < 0.5, "on the edge line")

	speaker.global_position = Vector3(1.0, 0.0, 1.0)
	await frames(2)
	check(not pointer.is_arrow_visible(), "no arrow while the speaker is in the frame")
	check(pointer.is_tracking(), "but the speaker is still watched")
	speaker.global_position = Vector3(40.0, 0.0, 0.0)
	await frames(2)
	check(pointer.is_arrow_visible(), "the arrow returns when the speaker leaves the frame")

	speaker.free()
	await frames(2)
	check(not pointer.is_arrow_visible(), "a removed speaker leaves no arrow behind")
	Events.hunt_call_interrupted.emit(null)
	check(not pointer.is_processing(), "the call is over")

	var screen := Vector2(1600.0, 900.0)
	check_eq(HuntPointer.edge_point(Vector2(5000.0, 450.0), screen, 64.0), Vector2(1536.0, 450.0), "edge point straight to the right")
	check_eq(HuntPointer.edge_point(Vector2(800.0, -3000.0), screen, 64.0), Vector2(800.0, 64.0), "edge point straight up")
	check(HuntPointer.is_in_frame(Vector2(800.0, 450.0), screen, 24.0), "the centre is in the frame")
	check(not HuntPointer.is_in_frame(Vector2(1590.0, 450.0), screen, 24.0), "a point on the very edge is not")
	return true


func test_hunt_layout_holds_at_other_window_sizes() -> bool:
	for ui_size in UI_SIZES:
		var viewport := SubViewport.new()
		viewport.size = ui_size
		add_node(viewport)
		var overlay := _overlay(viewport)
		_top_camera(viewport)
		var screen := Rect2(Vector2.ZERO, Vector2(ui_size))
		var meter := overlay.hud.get_hunt_meter()
		var pointer := overlay.hud.get_hunt_pointer()
		var resources := overlay.hud.get_node(^"Resources") as Control
		overlay.hud.set_health(8.0, 8.0)
		overlay.hud.set_ammo(9, 9)
		overlay.hud.set_dash_charges(2, 2)
		overlay.hud.set_floor(41, true)
		overlay.hud.set_wave(1, 3)
		overlay.hud.set_hunt_level(0.5)
		overlay.hud.set_controls_hint_visible(true)
		await frames(2)  # containers sort a frame later
		check_near(meter.get_global_rect().get_center().x, ui_size.x * 0.5, "hunt line is centred at %s" % ui_size, 1.0)
		check(meter.get_global_rect().position.y < 140.0, "hunt line is at the top at %s" % ui_size)
		check(not meter.get_global_rect().intersects(resources.get_global_rect()), "hunt line does not cover the pips at %s" % ui_size)

		# Every corner and side: the arrow and its word stay on the screen.
		for at: Vector3 in [
			Vector3(60.0, 0.0, 0.0), Vector3(-60.0, 0.0, 0.0), Vector3(0.0, 0.0, 60.0), Vector3(0.0, 0.0, -60.0),
			Vector3(60.0, 0.0, 60.0), Vector3(-60.0, 0.0, 60.0), Vector3(60.0, 0.0, -60.0), Vector3(-60.0, 0.0, -60.0),
		]:
			var speaker := _speaker(at, viewport)
			overlay.hud.start_hunt_call(speaker, 3.0)
			await frames(2)
			check(pointer.is_arrow_visible(), "arrow for a speaker at %s at %s" % [at, ui_size])
			check(screen.grow(-HuntPointer.EDGE_MARGIN + 0.5).has_point(pointer.get_arrow_position()), "arrow for %s is on the screen at %s" % [at, ui_size])
			check(not pointer.get_label_rect().grow(HuntPointer.ARROW_SIZE * 0.5).has_point(pointer.get_arrow_position()), "the word does not cover the arrow for %s at %s" % [at, ui_size])
			var arrow_box := Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(HuntPointer.ARROW_SIZE)
			for block_name: String in ["FloorLine", "Resources", "ControlsHint"]:
				var block := (overlay.hud.get_node(block_name) as Control).get_global_rect()
				check(not arrow_box.intersects(block), "the arrow for %s keeps clear of %s at %s" % [at, block_name, ui_size])
				check(not pointer.get_label_rect().intersects(block), "its word for %s keeps clear of %s at %s" % [at, block_name, ui_size])
			for line in _off_screen(overlay.hud, screen):
				failures.append("HUD off-screen during a call at %s, speaker %s: %s" % [ui_size, at, line])
			overlay.hud.end_hunt_call()
			speaker.queue_free()
	return true


func _hud_enemy_scene() -> PackedScene:
	var root := HudStubEnemy.new()
	root.name = "HudStub"
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	root.add_child(health)
	health.owner = root
	var scene := PackedScene.new()
	scene.pack(root)
	root.free()
	return scene


## A wide plain room, a target with Health at `target_at` and a wave director the overlay is bound to.
func _floor(overlay: RunOverlay, target_at: Vector3) -> WaveDirector:
	var arena := Arena.new()
	var layout := RoomLayout.new()
	layout.size = Vector2(160.0, 40.0)
	arena.layout = layout
	add_node(arena)
	_floor_target = Node3D.new()
	var health := Health.new()
	health.name = "Health"
	_floor_target.add_child(health)
	add_node(_floor_target)
	_floor_target.global_position = target_at
	var waves := WaveDirector.new()
	add_node(waves)
	overlay.bind_waves(waves, _floor_target)
	waves.set_meta(&"arena", arena)
	return waves


func _start_floor(waves: WaveDirector, defs: Array[WaveDef]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	waves.start(defs, waves.get_meta(&"arena") as Arena, _floor_target, rng)


func _hall(scene: PackedScene, posts: Array[Vector3]) -> WaveDef:
	var def := WaveDef.new().add(scene, posts.size())
	def.posts = PackedVector3Array(posts)
	# The halls of these tests never contain the target: nobody wakes by entering.
	def.zone = Rect2(posts[0].x - 1.0, posts[0].z - 1.0, 2.0, 2.0)
	return def


func _kill_enemy(enemy: Node3D) -> void:
	(enemy.get_node(^"Health") as Health).apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))


func test_halls_line_replaces_the_wave_line() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	var waves := _floor(overlay, Vector3.ZERO)
	var scene := _hud_enemy_scene()
	var plan := FloorPlan.new()
	plan.number = 47

	director.floor_started.emit(plan)
	check_eq(overlay.hud.get_wave_text(), "", "nothing under the floor before the floor is placed")
	var east: Array[Vector3] = [Vector3(40.0, 0.0, 0.0), Vector3(40.0, 0.0, 5.0)]
	var west: Array[Vector3] = [Vector3(-40.0, 0.0, 0.0)]
	var halls: Array[WaveDef] = [_hall(scene, east), _hall(scene, west)]
	_start_floor(waves, halls)
	check_eq(overlay.hud.get_wave_text(), "залы 0 из 2", "a floor of garrisons shows its halls")
	var first := waves.get_garrison_enemies(0)
	_kill_enemy(first[0])
	check_eq(overlay.hud.get_wave_text(), "залы 0 из 2", "a hall with a survivor is not cleared")
	_kill_enemy(first[1])
	check_eq(overlay.hud.get_wave_text(), "залы 1 из 2", "the last kill in a hall counts it, with no frame in between")
	_kill_enemy(waves.get_garrison_enemies(1)[0])
	check_eq(overlay.hud.get_wave_text(), "залы 2 из 2", "both halls cleared")

	director.floor_started.emit(plan)
	check_eq(overlay.hud.get_wave_text(), "", "a new floor forgets the halls of the old one")
	var mixed: Array[WaveDef] = [WaveDef.new().add(scene, 1), WaveDef.new().add(scene, 1), _hall(scene, west)]
	_start_floor(waves, mixed)
	check_eq(overlay.hud.get_wave_text(), "залы 0 из 1", "with both waves and halls the halls are shown")

	director.floor_started.emit(plan)
	var only_waves: Array[WaveDef] = [WaveDef.new().add(scene, 1), WaveDef.new().add(scene, 1)]
	_start_floor(waves, only_waves)
	check_eq(overlay.hud.get_wave_text(), "волна 1 из 2", "a floor without halls shows its waves as before")
	waves.stop()
	return true


func test_enemy_arrow_points_at_the_nearest_enemy_out_of_the_frame() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	_top_camera()
	var pointer := overlay.hud.get_enemy_pointer()
	var delay_frames := ceili(EnemyPointer.SHOW_DELAY * 60.0)
	check(not pointer.is_active(), "off before bind_waves")
	var waves := _floor(overlay, Vector3.ZERO)
	var scene := _hud_enemy_scene()
	await frames(1)
	check(not pointer.is_active(), "off before a floor is placed")
	check(not pointer.is_processing(), "and no per-frame work")

	# The camera sees about 12 m to each side: both enemies are far outside the frame.
	var far: Array[WaveDef] = [_hall(scene, [Vector3(40.0, 0.0, 0.0)]), _hall(scene, [Vector3(-60.0, 0.0, 0.0)])]
	_start_floor(waves, far)
	check(pointer.is_active(), "on once the floor is placed")
	await frames(10)
	check(not pointer.is_arrow_visible(), "no arrow in the first moments without an enemy in the frame")
	await frames(delay_frames)
	check(pointer.is_arrow_visible(), "then the arrow comes up")
	check(pointer.get_arrow_direction().x > 0.99, "towards the nearer enemy, on the right")
	check_eq(pointer.get_label_text(), EnemyPointer.LABEL_TEXT, "the arrow is named")
	check_eq(pointer.get_color(), UiStyle.COLOR_ENEMY, "and has the enemies' colour")
	check_eq(pointer.get_pointed(), waves.get_garrison_enemies(0)[0], "it points at that enemy")

	_floor_target.global_position = Vector3(-30.0, 0.0, 0.0)
	await frames(2)
	check(pointer.get_arrow_direction().x < -0.99, "nearest is measured from the player: now the one on the left")
	_floor_target.global_position = Vector3.ZERO

	var near := waves.get_garrison_enemies(0)[0]
	near.global_position = Vector3(2.0, 0.0, 2.0)
	await frames(2)
	check(not pointer.is_arrow_visible(), "no arrow while an enemy is in the frame")
	near.global_position = Vector3(40.0, 0.0, 0.0)
	await frames(10)
	check(not pointer.is_arrow_visible(), "an enemy that left the frame is not pointed at right away")
	await frames(delay_frames)
	check(pointer.is_arrow_visible(), "only after the delay")

	_kill_enemy(near)
	await frames(2)
	check(pointer.is_arrow_visible(), "the arrow stays for the enemies that are left")
	check(pointer.get_arrow_direction().x < -0.99, "and turns to the last one")
	_kill_enemy(waves.get_garrison_enemies(1)[0])
	await frames(2)
	check(not pointer.is_arrow_visible(), "nobody left: no arrow")
	waves.advance(WAVE_DT)
	waves.advance(5.0)
	check(not pointer.is_active(), "a cleared floor switches the arrow off")
	check(not pointer.is_processing(), "and its per-frame work")

	_start_floor(waves, far)
	await frames(delay_frames + 10)
	check(pointer.is_arrow_visible(), "the next floor has its arrow again")
	director.run_ended.emit(_summary(false))
	check(not pointer.is_arrow_visible(), "the end screen shows no arrow")
	check(not pointer.is_active(), "and switches it off")
	_start_floor(waves, far)
	check(pointer.is_active(), "a new floor after that switches it on")
	var plan := FloorPlan.new()
	plan.number = 46
	director.floor_started.emit(plan)
	check(not pointer.is_active(), "between floor_started and the placed floor it is off")
	waves.stop()
	return true


func _screen_point(node: Node3D) -> Vector2:
	return tree.root.get_camera_3d().unproject_position(node.global_position)


## The point of the floor that the current camera shows at `screen`.
func _floor_under(screen: Vector2) -> Vector3:
	var camera := tree.root.get_camera_3d()
	var from := camera.project_ray_origin(screen)
	var along := camera.project_ray_normal(screen)
	return from - along * (from.y / along.y)


## The game's own view: 24 m away, tilted 55 degrees, looking north.
func _tilted_camera() -> Camera3D:
	var camera := Camera3D.new()
	add_node(camera)
	var pitch := deg_to_rad(55.0)
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.global_position = Vector3(0.0, sin(pitch), cos(pitch)) * 24.0
	camera.rotation = Vector3(-pitch, 0.0, 0.0)
	camera.fov = 38.0
	camera.make_current()
	return camera


## QA Q6-3 and N-5: the arrow lay on the floor block at the top centre, and a
## speaker in the frame but under that block had no arrow at all.
func test_arrows_step_aside_from_the_top_block() -> bool:
	var overlay := _overlay()
	_top_camera()
	var pointer := overlay.hud.get_hunt_pointer()
	overlay.hud.set_floor(45, false)
	overlay.hud.set_wave(0, 3)
	overlay.hud.set_hunt_level(0.5)
	await frames(2)
	var block := (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	var view := pointer.size
	var edge_spot := Vector2(view.x * 0.5, HuntPointer.EDGE_MARGIN)
	check(block.has_point(edge_spot), "the top-centre edge point lies on the block: the case under test")

	var speaker := _speaker(Vector3(0.0, 0.0, -40.0))
	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(2)
	block = (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	var arrow_box := Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(HuntPointer.ARROW_SIZE)
	check(pointer.is_arrow_visible(), "a speaker straight ahead still has its arrow")
	check(pointer.get_arrow_direction().y < -0.99, "pointing up")
	check(not arrow_box.intersects(block), "the arrow does not lie on the floor block (Q6-3)")
	check(not pointer.get_label_rect().intersects(block), "and neither does its word")
	check(Rect2(Vector2.ZERO, view).encloses(arrow_box), "the arrow is still on the screen")
	check(pointer.get_arrow_position().distance_to(edge_spot) < 220.0, "it stepped aside, not across the screen")

	# In the frame, but under the block.
	speaker.global_position = _floor_under(block.get_center())
	await frames(2)
	var on_screen := _screen_point(speaker)
	check(HuntPointer.is_in_frame(on_screen, view, HuntPointer.FRAME_INSET) and block.has_point(on_screen), "the speaker is in the frame and under the block: the case under test")
	check(not pointer.is_point_seen(on_screen), "such a point does not count as seen")
	arrow_box = Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(HuntPointer.ARROW_SIZE)
	check(pointer.is_arrow_visible(), "a speaker hidden under the block has an arrow (N-5)")
	check(not arrow_box.intersects(block), "next to the block, not on it")
	check((on_screen - pointer.get_arrow_position()).normalized().dot(pointer.get_arrow_direction()) > 0.99, "pointing at the speaker")

	speaker.global_position = Vector3(6.0, 0.0, -3.0)
	await frames(2)
	check(pointer.is_point_seen(_screen_point(speaker)), "a point in the open part of the frame is seen")
	check(pointer.is_in_sight(speaker), "and so is the speaker standing there")
	check(not pointer.is_arrow_visible(), "a speaker in plain sight has no arrow")

	# Seed 42, floor 49: a speaker on the north wall stands just below the block,
	# but its lamp is drawn higher and is under it.
	speaker.global_position = _floor_under(Vector2(view.x * 0.5, block.end.y + 15.0))
	await frames(2)
	var foot := _screen_point(speaker)
	var lamp := tree.root.get_camera_3d().unproject_position(speaker.global_position + Vector3.UP * GameHud.SPEAKER_AIM_HEIGHT)
	check(pointer.is_point_seen(foot) and block.has_point(lamp), "the foot is in the open and the lamp is under the block: the case under test")
	check(not pointer.is_in_sight(speaker), "a speaker with a hidden lamp is not in sight")
	arrow_box = Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(HuntPointer.ARROW_SIZE)
	check(pointer.is_arrow_visible(), "it has an arrow")
	check(not arrow_box.intersects(block), "next to the block")
	check((lamp - pointer.get_arrow_position()).normalized().dot(pointer.get_arrow_direction()) > 0.99, "pointing at the lamp")

	# A block that is not shown is not in the way: the controls hint in the bottom right.
	var hint := overlay.hud.get_node(^"ControlsHint") as Control
	speaker.global_position = Vector3(60.0, 0.0, 60.0)
	await frames(2)
	var corner_spot := HuntPointer.edge_point(_screen_point(speaker), view, HuntPointer.EDGE_MARGIN)
	check(pointer.get_arrow_position().distance_to(corner_spot) < 0.5, "with the hint hidden the arrow sits in the corner")
	overlay.hud.set_controls_hint_visible(true)
	await frames(2)
	arrow_box = Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(HuntPointer.ARROW_SIZE)
	check(pointer.get_arrow_position().distance_to(corner_spot) > 5.0, "with the hint shown it steps out of the corner")
	check(not arrow_box.intersects(hint.get_global_rect()), "and does not lie on the hint")
	overlay.hud.set_controls_hint_visible(false)
	Events.hunt_stopped.emit()

	# The same rule for the enemy arrow: an enemy under the block is not "in the frame".
	var waves := _floor(overlay, Vector3.ZERO)
	await frames(2)
	block = (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	var hidden: Array[WaveDef] = [_hall(_hud_enemy_scene(), [_floor_under(block.get_center())])]
	_start_floor(waves, hidden)
	await frames(ceili(EnemyPointer.SHOW_DELAY * 60.0) + 10)
	var enemy_pointer := overlay.hud.get_enemy_pointer()
	block = (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	check(block.has_point(_screen_point(waves.get_enemies()[0])), "the enemy is under the block: the case under test")
	check(enemy_pointer.is_arrow_visible(), "an enemy hidden under the block gets the arrow")
	var enemy_box := Rect2(enemy_pointer.get_arrow_position(), Vector2.ZERO).grow(EnemyPointer.ARROW_SIZE)
	check(not enemy_box.intersects(block), "next to the block")
	# Feet in the open, body under the block: still not in sight.
	var enemy := waves.get_enemies()[0]
	enemy.global_position = _floor_under(Vector2(view.x * 0.5, block.end.y + 12.0))
	await frames(2)
	var body := tree.root.get_camera_3d().unproject_position(enemy.global_position + Vector3.UP * GameHud.BODY_AIM_HEIGHT)
	check(enemy_pointer.is_point_seen(_screen_point(enemy)) and block.has_point(body), "the enemy's feet are in the open and its body under the block: the case under test")
	check(enemy_pointer.is_arrow_visible(), "the arrow stays for an enemy whose body is hidden")
	enemy.global_position = Vector3(5.0, 0.0, 2.0)
	await frames(2)
	check(not enemy_pointer.is_arrow_visible(), "and goes when the enemy is in plain sight")
	waves.stop()
	return true


func test_running_snitch_has_its_line_and_arrow() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	_top_camera()
	var meter := overlay.hud.get_hunt_meter()
	var runner_arrow := overlay.hud.get_runner_pointer()
	var speaker_arrow := overlay.hud.get_hunt_pointer()
	var runner := _speaker(Vector3(40.0, 0.0, 0.0))
	var speaker := _speaker(Vector3(40.0, 0.0, -5.0))
	var other_speaker := _speaker(Vector3(-40.0, 0.0, -5.0))
	await frames(1)
	check(not meter.visible, "no hunt line before the snitch runs")
	check(not runner_arrow.is_processing(), "and no per-frame work for its arrow")

	Events.hunt_runner_started.emit(runner, speaker)
	check(meter.visible, "a running snitch shows the hunt line, even at level zero")
	check(meter.is_runner_shown(), "in its snitch look")
	check_eq(meter.get_caption_text(), HuntMeter.CAPTION_RUNNER, "the line says that the snitch runs")
	check(not meter.is_calling(), "there is no countdown")
	check(not meter.is_processing(), "and no per-frame work for the line")
	check(not (meter.get_node(^"Bar") as Control).visible, "the bar is not drawn: there is nothing to measure")
	check(runner_arrow.is_arrow_visible(), "a snitch outside the frame has an arrow")
	check(runner_arrow.get_arrow_direction().x > 0.99, "towards the snitch")
	check_eq(runner_arrow.get_label_text(), HuntPointer.RUNNER_LABEL_TEXT, "named after the snitch")
	check_eq(runner_arrow.get_color(), UiStyle.COLOR_HUNT_CALL, "in the colour of the alarm")
	check(not speaker_arrow.is_tracking(), "the speaker arrow waits for the call")
	await frames(2)
	for line in _off_screen(overlay.hud, Rect2(Vector2.ZERO, overlay.hud.size)):
		failures.append("HUD off-screen while the snitch runs: %s" % line)

	runner.global_position = Vector3(3.0, 0.0, 2.0)
	await frames(2)
	check(not runner_arrow.is_arrow_visible(), "no arrow while the snitch is in the frame")
	check(meter.is_runner_shown(), "the line stays")
	# Feet in the open, body under the floor block: the snitch is not in sight.
	var block := (overlay.hud.get_node(^"FloorLine") as Control).get_global_rect()
	runner.global_position = _floor_under(Vector2(overlay.hud.size.x * 0.5, block.end.y + 12.0))
	await frames(2)
	var body := tree.root.get_camera_3d().unproject_position(runner.global_position + Vector3.UP * GameHud.BODY_AIM_HEIGHT)
	check(runner_arrow.is_point_seen(_screen_point(runner)) and block.has_point(body), "the snitch's feet are in the open and its body under the block: the case under test")
	check(runner_arrow.is_arrow_visible(), "a snitch whose body is under the floor block has an arrow")
	runner.global_position = Vector3(40.0, 0.0, 0.0)
	await frames(2)

	# A call somewhere else does not mean that this snitch has arrived.
	Events.hunt_call_started.emit(other_speaker, 3.0)
	check(meter.is_calling(), "a call is shown instead of the snitch line")
	check(not meter.is_runner_shown(), "one line at a time")
	check(runner_arrow.is_tracking(), "but the snitch is still pointed at")
	Events.hunt_call_interrupted.emit(other_speaker)
	check(meter.is_runner_shown(), "and its line returns when that call is over")

	Events.hunt_call_started.emit(speaker, 3.0)
	check(not runner_arrow.is_tracking(), "the snitch reached its speaker: its arrow goes")
	check(not runner_arrow.is_processing(), "with its per-frame work")
	check(speaker_arrow.is_tracking(), "the speaker arrow takes over")
	check(meter.is_calling(), "the line counts the call down")
	Events.hunt_call_interrupted.emit(speaker)
	check(not meter.visible, "after the call nothing of the snitch is left on the screen")

	# The snitch picks the next speaker and reports again.
	Events.hunt_runner_started.emit(runner, other_speaker)
	check(meter.is_runner_shown(), "the next run brings the line back")
	check(runner_arrow.is_tracking(), "and the arrow")
	Events.enemy_died.emit(other_speaker, HitInfo.make(1.0, HitInfo.KIND_BULLET))
	check(meter.is_runner_shown(), "somebody else dying changes nothing")
	Events.enemy_died.emit(runner, HitInfo.make(1.0, HitInfo.KIND_BULLET))
	check(not meter.visible, "the snitch is dead: the line goes")
	check(not runner_arrow.is_tracking(), "and the arrow")
	Events.hunt_call_started.emit(other_speaker, 3.0)
	Events.hunt_call_interrupted.emit(other_speaker)
	check(not meter.visible, "a dead snitch does not come back with a later call")

	Events.hunt_runner_started.emit(runner, speaker)
	Events.hunt_stopped.emit()
	check(not meter.visible, "hunt_stopped removes the snitch line")
	check(not runner_arrow.is_tracking(), "and its arrow")
	Events.hunt_call_started.emit(speaker, 3.0)
	Events.hunt_call_interrupted.emit(speaker)
	check(not meter.visible, "and the snitch is forgotten")

	Events.hunt_runner_started.emit(runner, speaker)
	director.run_ended.emit(_summary(false))
	check(not meter.visible, "the end screen shows no snitch line")
	check(not runner_arrow.is_tracking(), "and no arrow")
	Events.hunt_runner_started.emit(runner, speaker)
	var plan := FloorPlan.new()
	plan.number = 48
	director.floor_started.emit(plan)
	check(not meter.visible, "a new floor starts without a snitch line")
	check(not runner_arrow.is_tracking(), "and without its arrow")

	Events.hunt_runner_started.emit(runner, speaker)
	runner.free()
	await frames(2)
	check(not runner_arrow.is_arrow_visible(), "a removed snitch leaves no arrow behind")
	Events.hunt_stopped.emit()
	return true


func test_enemy_arrow_gives_way_to_the_hunt() -> bool:
	var overlay := _overlay()
	var director := _director()
	overlay.bind(director)
	_top_camera()
	var enemy_arrow := overlay.hud.get_enemy_pointer()
	var delay_frames := ceili(EnemyPointer.SHOW_DELAY * 60.0)
	var waves := _floor(overlay, Vector3.ZERO)
	var far: Array[WaveDef] = [_hall(_hud_enemy_scene(), [Vector3(40.0, 0.0, 0.0)])]
	_start_floor(waves, far)
	await frames(delay_frames + 10)
	check(enemy_arrow.is_arrow_visible(), "the enemy arrow is up")
	check(not enemy_arrow.is_suppressed(), "nothing holds it back")

	var runner := _speaker(Vector3(-40.0, 0.0, 0.0))
	var speaker := _speaker(Vector3(-40.0, 0.0, -5.0))
	Events.hunt_runner_started.emit(runner, speaker)
	check(enemy_arrow.is_suppressed(), "a running snitch holds the enemy arrow back")
	check(not enemy_arrow.is_arrow_visible(), "it goes at once")
	await frames(delay_frames + 10)
	check(not enemy_arrow.is_arrow_visible(), "and stays away while the snitch runs")
	check(overlay.hud.get_runner_pointer().is_arrow_visible(), "only the snitch arrow is on the screen")

	Events.hunt_call_started.emit(speaker, 3.0)
	check(enemy_arrow.is_suppressed(), "the call holds it back as well")
	await frames(delay_frames + 10)
	check(not enemy_arrow.is_arrow_visible(), "no enemy arrow during a call")
	Events.hunt_call_interrupted.emit(speaker)
	check(not enemy_arrow.is_suppressed(), "after the call it is free again")
	await frames(10)
	check(not enemy_arrow.is_arrow_visible(), "but it waits its usual delay first")
	await frames(delay_frames)
	check(enemy_arrow.is_arrow_visible(), "and then returns")

	Events.hunt_runner_started.emit(runner, speaker)
	Events.enemy_died.emit(runner, HitInfo.make(1.0, HitInfo.KIND_BULLET))
	check(not enemy_arrow.is_suppressed(), "a dead snitch frees it")
	Events.hunt_runner_started.emit(runner, speaker)
	Events.hunt_stopped.emit()
	check(not enemy_arrow.is_suppressed(), "and so does hunt_stopped")
	waves.stop()
	return true


## With the game's tilted camera the upper part of a thing is drawn higher on the
## screen: a speaker can stand under the pips with its lamp above them.
func test_thing_with_hidden_foot_is_not_in_sight() -> bool:
	var overlay := _overlay()
	_tilted_camera()
	var pointer := overlay.hud.get_hunt_pointer()
	overlay.hud.set_health(6.0, 6.0)
	overlay.hud.set_ammo(6, 6)
	overlay.hud.set_dash_charges(1, 1)
	await frames(2)
	var pips := (overlay.hud.get_node(^"Resources") as Control).get_global_rect()
	var speaker := _speaker(_floor_under(Vector2(pips.get_center().x, pips.position.y + 6.0)))
	var foot := _screen_point(speaker)
	var lamp := tree.root.get_camera_3d().unproject_position(speaker.global_position + Vector3.UP * GameHud.SPEAKER_AIM_HEIGHT)
	check(pips.has_point(foot), "the foot of the speaker is under the pips: the case under test")
	check(pointer.is_point_seen(lamp), "and its lamp is in the open above them")
	check(lamp.y < foot.y - 20.0, "the tilted camera draws the lamp higher than the foot")
	check(not pointer.is_in_sight(speaker), "a speaker with a hidden foot is not in sight")
	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(2)
	var arrow_box := Rect2(pointer.get_arrow_position(), Vector2.ZERO).grow(HuntPointer.ARROW_SIZE)
	check(pointer.is_arrow_visible(), "it has an arrow")
	check(not arrow_box.intersects(pips), "next to the pips, not on them")
	speaker.global_position = _floor_under(Vector2(overlay.hud.size.x * 0.5, overlay.hud.size.y * 0.6))
	await frames(2)
	check(pointer.is_in_sight(speaker), "in the open floor the whole speaker is in sight")
	check(not pointer.is_arrow_visible(), "and has no arrow")
	Events.hunt_stopped.emit()
	return true


## A thing behind the camera, or exactly in its plane, cannot be projected on the
## screen; the arrow still points the way to it and the engine reports no error.
func test_arrow_for_a_thing_behind_the_camera() -> bool:
	var overlay := _overlay()
	_tilted_camera()
	var pointer := overlay.hud.get_hunt_pointer()
	await frames(1)
	var view := pointer.size
	var speaker := _speaker(Vector3(0.0, 0.0, 60.0))  # far to the south, behind the camera
	check(tree.root.get_camera_3d().is_position_behind(speaker.global_position), "the speaker is behind the camera: the case under test")
	check(not pointer.is_in_sight(speaker), "it is not in sight")
	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(2)
	check(pointer.is_arrow_visible(), "it has an arrow")
	check(pointer.get_arrow_direction().y > 0.99, "pointing down the screen, towards the south")
	check_near(pointer.get_arrow_position().x, view.x * 0.5, "in the middle of the bottom edge", 1.0)
	speaker.global_position = Vector3(40.0, 0.0, 60.0)
	await frames(2)
	check(pointer.get_arrow_direction().x > 0.3 and pointer.get_arrow_direction().y > 0.3, "south-east of the camera: down and to the right")
	check(Rect2(Vector2.ZERO, view).has_point(pointer.get_arrow_position()), "the arrow is on the screen")

	# Exactly in the plane of the camera, to its right.
	var camera := tree.root.get_camera_3d()
	speaker.global_position = camera.global_position + camera.global_transform.basis.x * 5.0
	await frames(2)
	check(pointer.is_arrow_visible(), "a thing in the plane of the camera has an arrow too")
	# The lamp above it is a little higher on the screen, so the arrow is not dead level.
	check(pointer.get_arrow_direction().x > 0.95, "pointing right")
	Events.hunt_stopped.emit()
	return true
