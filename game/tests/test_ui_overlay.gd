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
