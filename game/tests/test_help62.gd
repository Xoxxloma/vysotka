## Task 62.3 (the author, 15 Dec 2026: «кажется всю эту механику должны рассказывать в
## убежище и где то в настройках еще раз объясняться»): «Как это работает» - a button
## of the pause (after «Управление») and a tab of the settings; the mechanics in the
## order the player meets them, a list of titles and the text of the one picked (the
## focus picks; the game's keys in it by the device). Esc or B back to the pause; both
## within 1600 x 900 for every section; cream and ochre. Its numbers are the knobs'.
extends TestCase

const SCREEN := Vector2i(1600, 900)
const HelpView := preload("res://ui/help_view.gd")

var _size_was := Vector2i.ZERO


func pin() -> void:
	super.pin()
	_size_was = tree.root.size
	tree.root.size = SCREEN


func cleanup() -> void:
	tree.paused = false
	if _size_was != Vector2i.ZERO:
		tree.root.size = _size_was
	super.cleanup()


func _press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)


func _fits(view: HelpView, where: String) -> void:
	var screen := Rect2(Vector2.ZERO, Vector2(SCREEN))
	for index in HelpView.SECTIONS.size():
		view.pick(index)
		await frames(1)
		var text := view.find_child("Text", true, false) as Label
		var page := view.find_child("Page", true, false) as Control
		var rect := text.get_global_rect()
		check(screen.encloses(rect), "%s %s: the text on the screen: %s" % [where, HelpView.SECTIONS[index], rect])
		check(rect.end.y <= page.get_global_rect().end.y + 1.0, "%s %s: inside its page (%s in %s)" % [where, HelpView.SECTIONS[index], rect, page.get_global_rect()])


func test_every_section_has_its_words() -> bool:
	check(HelpView.SECTIONS.size() >= 22, "the drafts' sections: %d" % HelpView.SECTIONS.size())
	for id in HelpView.SECTIONS:
		for key: StringName in [HelpView.title_key(id), HelpView.text_key(id)]:
			check(Strings.of(key) != String(key), "%s in the strings table" % key)
		for gamepad: bool in [false, true]:
			check(not Settings.hint(Strings.of(HelpView.text_key(id)), gamepad).contains("{"), "%s: the game's keys in it" % id)
		var text := Strings.of(HelpView.text_key(id))
		for gone: String in [" дно", " дна", " дне ", "фиолет"]:
			check(not text.contains(gone), "%s: no «%s»" % [id, gone])
	for key: StringName in [&"HELP_TITLE", &"PAUSE_HELP", &"SET_TAB_HELP"]:
		check(Strings.of(key) != String(key), "%s in the table" % key)
	return true


## The numbers the page says are the knobs' (an author's change of one shows up red here).
func test_its_numbers_are_the_knobs() -> bool:
	var floor_text := Strings.of(&"HELP_FLOOR_TEXT")
	for row: Array in [[&"psychosis/floor_t2", "ярус 2 — не меньше %d"], [&"psychosis/floor_roof", "крыша — %d"],
			[&"psychosis/breakdown_floor", "срыв +%d"], [&"psychosis/ampoule_floor", "ампула +%d"]]:
		var said: String = row[1] % roundi(PsychosisLoop.TUNING[row[0]])
		check(floor_text.contains(said), "«%s» (%s)" % [said, row[0]])
	check(Strings.of(&"HELP_BREAK_TEXT").contains("%d с" % roundi(PsychosisLoop.TUNING[&"psychosis/breakdown_sec"])), "the breakdown's seconds")
	check(Strings.of(&"HELP_OVERCLOCK_TEXT").contains("+%d психоза" % roundi(PsychosisLoop.TUNING[&"psychosis/overclock_shot"])), "the overclocked shot's psychosis")
	check(Strings.of(&"HELP_AMPOULE_TEXT").contains("Полсекунды") and is_equal_approx(PsychosisLoop.TUNING[&"psychosis/ampoule_sec"], 0.5), "half a second after the prick")
	return true


func test_the_pause_s_help() -> bool:
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.leaves = false
	pause.set_paused(true)
	await frames(2)
	var names: Array = pause.buttons().map(func(button: Button) -> String: return String(button.name))
	check_eq(names, ["Resume", "Build", "Controls", "Help", "Settings", "ToMenu"], "«Как это работает» after «Управление»")
	check_eq(pause.buttons()[3].text, "Как это работает", "its word")
	pause.buttons()[3].pressed.emit()
	await frames(2)
	check(pause.is_help_open(), "pressed: the page")
	var view := pause.help_screen().view
	check_eq(view.picked(), 0, "on the first section")
	check(view.button(0).has_focus(), "the focus on its title")
	check_eq(view.text(), Settings.hint(Strings.of(&"HELP_FIGHT_TEXT"), false), "its text")
	view.button(8).grab_focus()
	await frames(1)
	check_eq(view.picked(), 8, "the focus picks")
	check_eq(view.text(), Settings.hint(Strings.of(HelpView.text_key(HelpView.SECTIONS[8])), false), "its text follows")
	check(HelpView.SECTIONS[8] == &"FLOOR" and view.text().contains("кобальт"), "the cobalt's section")
	await _fits(view, "pause")
	var panel := pause.help_screen().find_child("Panel", true, false) as Control
	check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(panel.get_global_rect()), "the panel within 1600 x 900: %s" % panel.get_global_rect())
	_press(&"ui_cancel")
	await frames(2)
	check(not pause.is_help_open() and pause.is_paused(), "Esc or B: back to the pause")
	check(pause.buttons()[3].has_focus(), "the focus on «Как это работает»")
	pause.set_paused(false)
	return true


func test_the_settings_tab() -> bool:
	var screen := add_node(SettingsScreen.new()) as SettingsScreen
	await frames(1)
	screen.open()
	check(SettingsScreen.SECTIONS.has(SettingsScreen.HELP), "a section of the settings")
	check_eq(screen.tab(SettingsScreen.HELP).text, "Как это работает", "its tab")
	screen.show_section(SettingsScreen.HELP)
	await frames(2)
	var view := screen.find_child("HelpView", true, false) as HelpView
	check(view != null and view.is_visible_in_tree(), "the page shown")
	check(view.button(0).has_focus(), "the focus on its first title")
	await _fits(view, "settings")
	var panel := screen.find_child("Panel", true, false) as Control
	check(Rect2(Vector2.ZERO, Vector2(SCREEN)).encloses(panel.get_global_rect()), "the settings within 1600 x 900: %s" % panel.get_global_rect())
	var tabs := screen.find_child("Tabs", true, false) as Control
	check(panel.get_global_rect().encloses(tabs.get_global_rect()), "the six tabs inside the panel: %s" % tabs.get_global_rect())
	screen.close()
	return true
