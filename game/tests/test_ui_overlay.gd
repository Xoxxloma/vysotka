extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
## UI sizes the layout must hold at. With stretch canvas_items + expand and a
## 1600 x 900 base: 1280 x 720 -> 1600 x 900, 2560 x 1080 -> 2133 x 900, 4:3 -> 1600 x 1200.
const UI_SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(2133, 900), Vector2i(1600, 1200)]

var _picked: Array[int] = []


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
			for line in _off_screen(overlay.hud, screen):
				failures.append("HUD off-screen during a call at %s, speaker %s: %s" % [ui_size, at, line])
			overlay.hud.end_hunt_call()
			speaker.queue_free()
	return true
