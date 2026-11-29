extends TestCase


func _make_hud() -> DebugHud:
	var hud := DebugHud.new()
	add_node(hud)
	return hud


func test_lists_registered_keys_and_new_ones() -> bool:
	Tuning.f(&"hudtest/first", 1.5)
	var hud := _make_hud()
	check(hud.get_spin_box(&"hudtest/first") != null, "key registered before the HUD has a row")
	Tuning.f(&"hudtest/late", 3.0)
	await frames(2)
	var late := hud.get_spin_box(&"hudtest/late")
	check(late != null, "key registered after the HUD gets a row")
	if late != null:
		check_near(late.value, 3.0, "row shows the current value")
	return true


func test_spin_box_and_tuning_stay_in_sync() -> bool:
	Tuning.f(&"hudtest/sync", 2.0)
	var hud := _make_hud()
	var spin := hud.get_spin_box(&"hudtest/sync")
	check(spin != null, "row exists")
	if spin == null:
		return true
	spin.value = 4.25
	check_near(Tuning.f(&"hudtest/sync", 2.0), 4.25, "editing the spin box writes Tuning")
	Tuning.set_value(&"hudtest/sync", 0.5)
	check_near(spin.value, 0.5, "Tuning changes update the spin box")
	check(hud.changed_values_text().contains("hudtest/sync = 0.5"), "changed values are reported")
	Tuning.reset_all()
	check_near(spin.value, 2.0, "reset_all restores the spin box")
	return true


func test_toggle_hides_panel_and_pointer_check() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	check(not hud.is_panel_visible(), "panel is closed at start so it does not cover the arena")
	check(not hud.is_pointer_over(), "a hidden panel never captures the pointer")
	hud.toggle()
	check(hud.is_panel_visible(), "toggle opens the panel")
	hud.toggle()
	check(not hud.is_panel_visible(), "toggle closes it again")
	return true


func test_panel_state_survives_a_new_hud() -> bool:
	DebugHud.panel_open = false
	var first := _make_hud()
	first.toggle()
	var second := _make_hud()
	check(second.is_panel_visible(), "a HUD created after a reload opens in the state the last one had")
	second.toggle()
	check(not DebugHud.panel_open, "closing is remembered too")
	return true


func test_status_shows_fps_and_no_ammo() -> bool:
	var hud := _make_hud()
	await frames(2)
	var status := hud.get_node(^"Status") as Label
	check(status.text.contains("FPS"), "status line shows fps, got `%s`" % status.text)
	check(status.text.contains("HP"), "status line shows hp, got `%s`" % status.text)
	check(not status.text.contains("AMMO"), "there is no ammo in the game any more, got `%s`" % status.text)
	return true


func test_closed_panel_builds_no_rows_until_it_is_opened() -> bool:
	DebugHud.panel_open = false
	var hud := _make_hud()
	var rows := hud.find_child("Panel", true, false).find_children("*", "SpinBox", true, false)
	check_eq(rows.size(), 0, "a closed panel has built nothing")
	for index in 30:
		Tuning.f(StringName("hudtest/lazy_%d" % index), float(index))
	await frames(2)
	rows = hud.find_child("Panel", true, false).find_children("*", "SpinBox", true, false)
	check_eq(rows.size(), 0, "new keys cost nothing while it is closed")
	hud.toggle()
	check(hud.get_spin_box(&"hudtest/lazy_29") != null, "opening the panel builds every row")
	hud.toggle()
	return true
