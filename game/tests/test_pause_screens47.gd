## Task 47.3 (the author, 11 Dec; design.md §8н.3, §8б.22, §10.9): a clean pause -
## its buttons Продолжить · Прокачка · Управление · Настройки · Выйти в меню and
## nothing else (no controls, no list of what was taken); «Прокачка» the run's
## cards, each with its poster when it has one (a frame when not), its level's marks
## (task 67: «×N» on one taken again became its level), the styles' paths; «Управление» the device's keys; Esc or B on
## either back to the pause; both within 1600 x 900; no white words, no signal
## colour on a word.
extends TestCase

const SCREEN := Vector2i(1600, 900)
const PIPS := preload("res://ui/level_pips.gd")
## The run's cards of the check: posters (karepin, synapse, reflex, windup, tupolin,
## damper, serum, servo, thrust, hydraulics), and a teacher's perk with none.
const POSTERED: Array[StringName] = [&"karepin", &"synapse", &"reflex", &"windup", &"tupolin",
	&"damper", &"serum", &"servo", &"thrust", &"hydraulics"]

var _size_was := Vector2i.ZERO


## The run's director for the pause: its run and what it has taken.
class DirectorStub extends Node:
	var run := RunState.new()

	func taken_upgrades() -> Dictionary[StringName, int]:
		var out: Dictionary[StringName, int] = {}
		out.merge(run.upgrades)
		return out


## The old presets (the grab, the revolver's F and Q), as test_pause_overlay's.
func pinned() -> Dictionary:
	return OLD_PRESETS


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


func _director(upgrades: Dictionary) -> DirectorStub:
	var director := DirectorStub.new()
	director.add_to_group(&"run_director")
	for id: StringName in upgrades:
		director.run.upgrades[id] = int(upgrades[id])
		for i in int(upgrades[id]):
			director.run.cards_taken.append(id)
	add_node(director)
	return director


func _perk() -> StringName:
	return TeacherTasks.PERKS.keys()[0]


func _labels_seen(root: Node) -> Array[Label]:
	var out: Array[Label] = []
	for node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if label.is_visible_in_tree() and not label.text.is_empty():
			out.append(label)
	return out


func test_the_pause_is_its_buttons_alone() -> bool:
	var taken := {&"karepin": 2, &"synapse": 1}
	_director(taken)
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.leaves = false
	pause.set_paused(true)
	await frames(2)
	check_eq(pause.buttons().map(func(button: Button) -> String: return button.text),
		["Продолжить", "Прокачка", "Управление", "Как это работает", "Настройки", "Выйти в меню"], "§8н.3 the five; task 62.3 «Как это работает»")
	check(pause.buttons()[0].has_focus(), "the focus on «Продолжить»")
	var words := "\n".join(_labels_seen(pause).map(func(label: Label) -> String: return label.text))
	for gone: String in ["ЛКМ — удар", "WASD", "Esc — продолжить", "Улучшения:", "«Карепин»", Strings.of(&"PAUSE_TASKS_TITLE")]:
		check(not words.contains(gone), "§8н.3 not on the pause: «%s»\n%s" % [gone, words])
	check(not pause.is_build_open() and not pause.is_controls_open(), "neither screen open")
	# The words the tests read stay: the screens' (design.md §8н.3).
	check(pause.get_controls_text().contains("ЛКМ — удар"), "get_controls_text: «Управление»'s words")
	check_eq(pause.get_taken_text(), "Улучшения: «Карепин» ×2 · «Синапс»", "get_taken_text: «Прокачка»'s words")
	pause.set_paused(false)
	return true


func test_the_build_shows_each_card_with_its_poster() -> bool:
	var taken := {}
	for id in POSTERED:
		taken[id] = 1
	taken[&"karepin"] = 2
	taken[_perk()] = 1
	_director(taken)
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.set_paused(true)
	pause.open_build()
	await frames(2)
	var build := pause.build_screen()
	check(pause.is_build_open() and build.is_visible_in_tree(), "«Прокачка» open")
	check(not (pause.get_node(^"Dim/Centre/Menu") as Control).visible, "the menu under it hidden")
	var ids := build.card_ids()
	check_eq(ids.size(), taken.size(), "§8б.22 every card taken: %s" % [ids])
	check_eq(ids[-1], _perk(), "the teacher's perk last")
	for id in ids:
		var button := build.card_button(id)
		check(button != null and button.is_visible_in_tree(), "%s: its card" % id)
		var poster := CardChoiceScreen.poster_of(id)
		if poster != null:
			check(build.card_poster(id) == poster, "%s: its poster" % id)
		else:
			check(build.card_poster(id) == null and button.find_child("Frame", true, false) != null, "%s: no poster - its frame" % id)
	# Task 67: the copies are levels - the one taken twice ур. 2 (●●○), no «×N».
	var level := build.card_button(&"karepin").find_child("Pips", true, false)
	check(level != null and PIPS.glyphs(level.call(&"marks")) == "●●○", "the one taken twice: level 2, ●●○")
	check(build.card_button(&"karepin").find_child("Times", true, false) == null, "no «×2»: a level now")
	check(build.card_button(ids[0]).has_focus(), "the focus on the first card")
	check_eq(build.shown_id(), ids[0], "the first card large")
	build.card_button(&"synapse").grab_focus()
	await frames(1)
	check_eq(build.shown_id(), &"synapse", "the card in focus large")
	check(build.get_text().contains(CardChoiceScreen.typeset(Upgrades.line(&"synapse")).left(20)), "its line of effect: %s" % build.get_text())
	_press(&"ui_cancel")
	await frames(2)
	check(not pause.is_build_open() and pause.is_paused(), "B: back to the pause, still paused")
	check((pause.get_node(^"Dim/Centre/Menu") as Control).visible, "the menu again")
	check(pause.buttons()[1].has_focus(), "the focus on «Прокачка»")
	pause.open_build()
	await frames(1)
	_press(&"pause")
	await frames(2)
	check(not pause.is_build_open() and pause.is_paused(), "Esc: back to the pause too")
	pause.set_paused(false)
	return true


func test_the_build_shows_the_styles_paths() -> bool:
	Tuning.add_modifier(&"test", Styles.KEY, Tuning.Op.SET, 1.0)
	_director({&"karepin": 1, &"windup": 1, &"synapse": 1})
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.set_paused(true)
	pause.open_build()
	await frames(1)
	var words := pause.build_screen().get_text()
	check(words.contains("Тяжеловес 2/3") and words.contains("Проныра 1/3") and words.contains("Стрелок 0/3") and words.contains("Любитель хрома 0/3"), "§8яс.2, §8яу.17 each style's path: %s" % words)
	Tuning.add_modifier(&"test", Styles.KEY, Tuning.Op.SET, 0.0)
	pause.set_paused(false)
	pause.set_paused(true)
	pause.open_build()
	await frames(1)
	check(not pause.build_screen().get_text().contains("Тяжеловес"), "styles off: no paths")
	Tuning.remove_modifiers(&"test")
	pause.set_paused(false)
	return true


func test_nothing_taken_says_so() -> bool:
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.set_paused(true)
	pause.open_build()
	await frames(1)
	check(pause.build_screen().get_text().contains(Strings.of(&"BUILD_NONE")), "«%s»" % Strings.of(&"BUILD_NONE"))
	check_eq(pause.get_taken_text(), "", "no words of taken")
	check((pause.build_screen().find_child("Back", true, false) as Button).has_focus(), "the focus on «Назад»")
	pause.set_paused(false)
	return true


func test_the_controls_name_the_device_s_keys() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/mode", 1.0)
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.set_paused(true)
	pause.open_controls()
	await frames(1)
	var screen := pause.controls_screen()
	check(pause.is_controls_open() and screen.is_visible_in_tree(), "«Управление» open")
	var keys := screen.key_names()
	for key: String in ["WASD", "ЛКМ", "F", "Q", "Esc"]:
		check(keys.has(key), "§10.9 the keyboard's «%s»: %s" % [key, keys])
	check((screen.find_child("Back", true, false) as Button).has_focus(), "the stick's focus on «Назад»")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_START
	button.pressed = true
	pause._input(button)
	await frames(1)
	keys = screen.key_names()
	for key: String in ["X", "RT", "A", "RB", "LB"]:
		check(keys.has(key), "§10.9 the gamepad's «%s»: %s" % [key, keys])
	check(not keys.has("ЛКМ"), "and not the mouse's")
	check(not keys.has("Esc") and not keys.has("F11"), "the pause's own: the gamepad's buttons alone (the author, 11 Dec): %s" % [keys])
	check(keys.has("B или Start"), "B or Start: %s" % [keys])
	_press(&"ui_cancel")
	await frames(2)
	check(not pause.is_controls_open() and pause.is_paused(), "B: back to the pause")
	check(pause.buttons()[2].has_focus(), "the focus on «Управление»")
	pause.set_paused(false)
	for key: StringName in [&"drum/enabled", &"drum/mode"]:
		Tuning.set_value(key, Tuning.default_of(key))
	return true


## Both screens within 1600 x 900 with a long run (every poster's card, a perk, the
## longest line of effect large); every word inside its panel.
func test_the_screens_fit_the_screen() -> bool:
	var taken := {}
	for id in Upgrades.ALL:
		taken[id] = 1
	taken[_perk()] = 1
	_director(taken)
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.set_paused(true)
	check_eq(Vector2i(tree.root.get_visible_rect().size), SCREEN, "control: the screen 1600 x 900")
	var screen_rect := Rect2(Vector2.ZERO, Vector2(SCREEN))
	pause.open_build()
	await frames(3)
	var build := pause.build_screen()
	var panel := build.find_child("Panel", true, false) as Control
	check(screen_rect.encloses(panel.get_global_rect()), "§8м.1 «Прокачка» within the screen: %s" % panel.get_global_rect())
	var scroll := build.find_child("Cards", true, false) as Control
	for id in build.card_ids():
		var card := build.card_button(id)
		card.grab_focus()
		await frames(2)
		# The cards scroll (a scrolled-out one is no overflow): the one in focus inside the scroll.
		check(scroll.get_global_rect().grow(1.0).encloses(card.get_global_rect()), "%s: its card in sight" % id)
		for label in _labels_seen(build):
			if not scroll.is_ancestor_of(label):
				check(panel.get_global_rect().grow(1.0).encloses(label.get_global_rect()), "«%s» (%s large) inside" % [label.text.left(30), id])
	pause.build_screen().close()
	pause.open_controls()
	await frames(3)
	panel = pause.controls_screen().find_child("Panel", true, false) as Control
	check(screen_rect.encloses(panel.get_global_rect()), "§8м.1 «Управление» within the screen: %s" % panel.get_global_rect())
	for label in _labels_seen(pause.controls_screen()):
		check(panel.get_global_rect().grow(1.0).encloses(label.get_global_rect()), "«%s» inside" % label.text.left(30))
	pause.set_paused(false)
	return true


## The author: «без белого шрифта» - no word of the pause or its screens in the
## interface's white; none in red, teal or violet (the signals' own).
func test_no_white_words() -> bool:
	var taken := {&"karepin": 2, &"synapse": 1}
	taken[_perk()] = 1
	_director(taken)
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.set_paused(true)
	await frames(1)
	var seen: Array[Label] = _labels_seen(pause)
	pause.open_build()
	await frames(1)
	seen.append_array(_labels_seen(pause.build_screen()))
	pause.build_screen().close()
	pause.open_controls()
	await frames(1)
	seen.append_array(_labels_seen(pause.controls_screen()))
	check(seen.size() > 20, "control: the words seen: %d" % seen.size())
	for label in seen:
		var colour := label.get_theme_color(&"font_color")
		check(colour != UiStyle.COLOR_TEXT, "«%s» not white" % label.text.left(30))
		var red := (colour.h < 0.03 or colour.h > 0.95) and colour.s > 0.5
		var teal := colour.h > 0.4 and colour.h < 0.55 and colour.s > 0.35
		var violet := colour.h > 0.7 and colour.h < 0.85 and colour.s > 0.3
		check(not red and not teal and not violet, "«%s» of no signal: %s" % [label.text.left(30), colour])
	for button: Button in pause.buttons():
		check(button.get_theme_color(&"font_color") == PauseOverlay.PAPER, "«%s» in cream" % button.text)
	# §8н.3 (QA's find): the headings, the focus and the panels' rim the muted ochre,
	# out of the allies' gold band (test_qa_colors: hue 0.10-0.145, s and v 0.6 up).
	var inks: Array[Color] = [PauseOverlay.INK_HEAD, (pause.buttons()[0].get_theme_stylebox(&"focus") as StyleBoxFlat).border_color,
		PauseOverlay.panel_box().border_color, (pause.get_node(^"Dim/Centre/Menu/Title") as Label).get_theme_color(&"font_color")]
	for ink in inks:
		var gold := ink.a >= 0.15 and ink.h >= 0.1 and ink.h <= 0.145 and ink.s >= 0.6 and ink.v >= 0.6
		check(not gold, "§8н.3 not the allies' gold: %s (h %.3f s %.2f v %.2f)" % [ink, ink.h, ink.s, ink.v])
	check_eq(PauseOverlay.INK_HEAD, Palette.UI_HEAD, "the interface's ochre")
	pause.set_paused(false)
	return true
