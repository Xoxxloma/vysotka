## Acceptance, rules 8н.3 with 8б.22 and 10.9 (task 47.3, the author of 11 December: «на
## паузе меню должно быть достаточно чистым», «управление вынести в отдельный блок меню»,
## «показывать текущую прокачку… оформить карточки красиво»; game-developer-3's eb61d786 over
## dev1's 08a11d8c): a clean pause and its two screens.
## - The pause: Продолжить · Прокачка · Управление · Как это работает · Настройки · Выйти в меню (and the room's
##   decree) - no controls' words, no list of what was taken.
## - «Прокачка»: every card the run has taken - its poster when it has one, the same card with
##   no picture when it has none (the author: «постеры пока не делаем»), its level's marks
##   (§8яь.1, task 67: a card taken again is its level, ●●○ - the «×N» gone); the drum's
##   chambers; the styles' counts.
## - «Управление»: the keys of the device (its words as get_controls_text(); Q and R, F and E
##   by the drum - test_qa_host); on a gamepad the pause's own line its buttons alone.
## - No white words and no signal colour (red, teal, violet - the art bible) on the pause or
##   its screens: the game's inks. Nor the allies' gold (the lead's 25fc96f4, §8н.3: the
##   headings and the focus a muted ochre, Palette.UI_HEAD, its saturation under 0.6 - not
##   Palette.ALLY): neither on the words, nor on the buttons' focus frames, nor on the plates'
##   panels (their rim and fill; test_qa_colors scans the pause closed) - but the teacher's
##   tasks and his perk's note, his gold (§8л.12; the lead's word on ebbd23e7).
## - The gamepad: the focus; B back to the pause, the focus on the screen's button. Esc too.
## The code by name (the lead's list of 11 December): PauseOverlay buttons() Resume, Build,
## Controls, Settings, ToMenu; open_build/open_controls, is_build_open/is_controls_open,
## build_screen/controls_screen, get_controls_text, get_taken_text; BuildScreen card_ids,
## card_button, card_poster, chambers, get_text; ControlsScreen key_names, get_text.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
## Task 67: a card's level marks (ui/level_pips.gd, its «Pips» node's marks()).
const LEVEL_PIPS := preload("res://ui/level_pips.gd")
## §8яч.6 (task 62.3): «Как это работает» after «Управление» - six buttons.
const BUTTONS: Array[String] = ["Resume", "Build", "Controls", "Help", "Settings", "ToMenu"]
const TEXTS: Array[String] = ["Продолжить", "Прокачка", "Управление", "Как это работает", "Настройки", "Выйти в меню"]
const POSTERS := "res://art/ui/posters/"
## A word this light and this grey reads white (the author: «без белого шрифта»); the cream
## of the pause's words is warmer than this.
const WHITE_SAT := 0.1
const WHITE_VALUE := 0.75
## The actions the controls' lines name (strings.csv PAUSE_CONTROLS_*).
const ACTIONS: Array[String] = ["движение", "прицел", "удар", "рывок", "захват"]
## No decree in the room: the pause's buttons alone (its decree is §8н.3's own and none of 47.3's).
const NO_DECREE := {&"decree/enabled": 0.0}

var pause: PauseOverlay


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, NO_DECREE.merged(knobs, true))
	no_hit_stop()
	pause = main.get_node(^"PauseOverlay") as PauseOverlay
	pause.set(&"leaves", false)


func _names() -> Array:
	return pause.buttons().map(func(button: Button) -> String: return String(button.name))


func _button(name: String) -> Button:
	return pause.find_child(name, true, false) as Button


## The cards of the catalog the screen may show: the upgrades and the styles' cards.
static func _cards() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in Upgrades.ALL + StyleCards.all_ids():
		if not out.has(id):
			out.append(id)
	return out


static func _title(id: StringName) -> String:
	return String(Upgrades.card(id).get("title", id))


static func _has_poster(id: StringName) -> bool:
	return ResourceLoader.exists(POSTERS + String(id) + ".jpg")


## The run takes `taken` (id -> times): its upgrades and its cards in order, as a choice
## records them (the screen reads what was taken, not how).
func _take(taken: Dictionary) -> void:
	var run: RunState = director.get(&"run")
	for id: StringName in taken:
		run.upgrades[id] = int(run.upgrades.get(id, 0)) + int(taken[id])
		for i in int(taken[id]):
			run.cards_taken.append(id)


## The colour a Label's words are drawn in.
static func _ink(label: Label) -> Color:
	var color := label.label_settings.font_color if label.label_settings != null else label.get_theme_color(&"font_color")
	return color * label.modulate * label.self_modulate


## The inks of `root`'s visible words that are white or a signal: ["<words>: <colour> <what>"].
static func _wrong_inks(root: Node) -> PackedStringArray:
	var out := PackedStringArray()
	for node in root.find_children("*", "", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		var inks: Array[Color] = []
		var words := ""
		if control is Label:
			words = (control as Label).text
			inks.append(_ink(control as Label))
		elif control is Button:
			words = (control as Button).text
			for key: StringName in [&"font_color", &"font_focus_color", &"font_hover_color"]:
				inks.append(control.get_theme_color(key))
			# The focus frame of a button, a card's too (§8н.3, 25fc96f4: the muted ochre, not gold).
			var focus := control.get_theme_stylebox(&"focus") as StyleBoxFlat
			if focus != null and COLORS.signal_of(focus.border_color) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET, COLORS.GOLD]:
				out.append("%s's focus frame: %s %s" % [control.name, focus.border_color.to_html(false), COLORS.signal_of(focus.border_color)])
		# A plate's panel - its rim and its fill (§8н.3, 25fc96f4: the panels' rim the muted ochre, no gold).
		if control is PanelContainer or control is Panel:
			var panel := control.get_theme_stylebox(&"panel") as StyleBoxFlat
			if panel != null:
				for part: Array in [["rim", panel.border_color], ["fill", panel.bg_color]]:
					var colour: Color = part[1]
					if colour.a > 0.15 and COLORS.signal_of(colour) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET, COLORS.GOLD]:
						out.append("%s's panel %s: %s %s" % [control.name, part[0], colour.to_html(false), COLORS.signal_of(colour)])
		if words.strip_edges().is_empty():
			continue
		# §8л.12 (the lead after 25fc96f4): the teacher's tasks and his perk's note keep his gold.
		var teachers := control is Label and (String(control.name) == "Tasks" or words.contains(Strings.of(&"CARD_TEACHER")))
		for ink in inks:
			var what := ""
			if ink.s < WHITE_SAT and ink.v > WHITE_VALUE:
				what = "white"
			elif COLORS.signal_of(ink) in [COLORS.RED, COLORS.TEAL, COLORS.VIOLET] or COLORS.signal_of(ink) == COLORS.GOLD and not teachers:
				what = String(COLORS.signal_of(ink))
			if not what.is_empty():
				out.append("«%s»: %s %s" % [words.left(30), ink.to_html(false), what])
				break
	return out


## 1: the pause its five buttons and their words; no controls' words, no list of the taken,
## though the run has taken cards; the two screens closed.
func test_the_pause_is_clean() -> bool:
	await _setup(47301)
	var cards := _cards()
	_take({cards[0]: 2, cards[1]: 1})
	await press_key(KEY_ESCAPE)
	await frames(2)
	check(pause.is_paused() and tree.paused, "control: Esc pauses")
	check_eq(_names(), BUTTONS, "§8н.3 (47.3) the pause: Продолжить · Прокачка · Управление · Как это работает · Настройки · Выйти в меню")
	var texts := visible_texts(pause)
	for word: String in TEXTS:
		check(texts.has(word), "§8н.3 (47.3) the pause says «%s»: %s" % [word, texts])
	check(not pause.is_build_open() and not pause.is_controls_open(), "§8н.3 (47.3) the screens closed on the pause")
	var controls := pause.get_controls_text()
	check(controls.contains(" — "), "control: the controls' words are there (on «Управление»): %s" % controls)
	# A line of the controls is «key — action»; none of them, nor any of its actions, on the pause.
	var on_pause: Array[String] = []
	for text: String in texts:
		if text.contains(" — ") or ACTIONS.any(func(action: String) -> bool: return text.contains(action)):
			on_pause.append(text)
	check(on_pause.is_empty(), "§8н.3, §10.9 (47.3) no controls' words on the pause: %s" % [on_pause])
	var taken := pause.get_taken_text()
	check(taken.contains(_title(cards[0])), "control: the taken words name «%s» (on «Прокачка»): %s" % [_title(cards[0]), taken])
	var listed: Array[String] = []
	for text: String in texts:
		if text.contains("«") or text.contains(_title(cards[0])) or text.contains(_title(cards[1])):
			listed.append(text)
	check(listed.is_empty(), "§8н.3, §8б.22 (47.3) no list of the taken on the pause: %s" % [listed])
	await finish()
	return true


## 2: «Прокачка» by a click - every card taken, its poster where the game has one, the card
## with no picture where not, ●●○ on the one taken twice, ●○○ on the others (§8яь.1); the drum's
## chambers; the styles' counts; Esc back to the pause, the focus on «Прокачка».
func test_the_build_shows_every_taken_card() -> bool:
	await _setup(47302)
	var with_poster: Array[StringName] = []
	var without: Array[StringName] = []
	for id in _cards():
		if _has_poster(id) and with_poster.size() < 2:
			with_poster.append(id)
		elif not _has_poster(id) and without.size() < 2:
			without.append(id)
	# Task 53: every card of the catalog has its poster - the card with no picture is checked while the catalog has one.
	check(with_poster.size() == 2 and (without.size() == 2 or _cards().all(func(id: StringName) -> bool: return _has_poster(id))), "control: cards with posters %s and without %s" % [with_poster, without])
	var taken := {}
	for id in with_poster + without:
		taken[id] = 1
	taken[with_poster[0]] = 2
	_take(taken)
	await press_key(KEY_ESCAPE)
	await frames(2)
	await click(_button("Build"))
	await frames(3)
	check(pause.is_build_open(), "§8н.3 (47.3) «Прокачка» opens its screen")
	check(pause.is_paused() and tree.paused, "§8н.3 (47.3) the game stays paused under it")
	var menu_words := visible_texts(pause)
	check(not menu_words.has("Продолжить"), "§8н.3 (47.3) the pause's buttons gone under the screen: %s" % [menu_words])
	var build := pause.build_screen()
	var shown: Array = build.card_ids()
	var missing: Array[StringName] = []
	for id: StringName in taken:
		if not shown.has(id):
			missing.append(id)
	check(missing.is_empty(), "§8н.3 (47.3) every card taken on «Прокачка»: missing %s of %s" % [missing, shown])
	check_eq(shown.size(), taken.size(), "§8н.3 (47.3) a card once, however often taken: %s" % [shown])
	for id: StringName in taken:
		var card := build.card_button(id)
		if card == null:
			continue
		check(card.is_visible_in_tree(), "§8н.3 (47.3) the card «%s» on the screen" % _title(id))
		var poster := build.card_poster(id)
		if _has_poster(id):
			var expected := load(POSTERS + String(id) + ".jpg") as Texture2D
			check(poster != null and poster == expected, "§8н.3 (47.3) «%s» shows its poster: %s" % [_title(id), poster])
		else:
			check(poster == null and card.find_child("Art", true, false) == null, "§8н.3 (47.3) «%s» has no poster: the card with no picture" % _title(id))
		var words := Array(visible_texts(card))
		check(words.has(_title(id)), "§8н.3 (47.3) the card «%s» names itself: %s" % [_title(id), words])
		# §8яь.1 (task 67): a card taken again is its level - its marks, ●●○ at 2, ●○○ at 1; no «×N».
		var pips := card.find_child("Pips", true, false)
		var marks := LEVEL_PIPS.glyphs(pips.call(&"marks")) if pips != null else ""
		check_eq(marks, "●●○" if int(taken[id]) > 1 else "●○○", "§8н.3, §8яь.1 «%s» taken %d: its level's marks" % [_title(id), int(taken[id])])
		check(not words.any(func(w: String) -> bool: return w.begins_with("×")), "§8яь.1 «%s»: no «×N»: %s" % [_title(id), words])
	# The drum's chambers, each its module, in order.
	var chambers: Array = build.chambers()
	var expected_ids: Array = []
	for i in drum.drum.chamber_count():
		expected_ids.append(drum.drum.module_at(i))
	check_eq(chambers.map(func(row: Array) -> StringName: return row[1]), expected_ids, "§8н.3 (47.3) the drum's chambers on «Прокачка»")
	# The styles: each its count of the cards taken.
	if Styles.on():
		var counts := Styles.count((director.get(&"run") as RunState).cards_taken)
		var text := build.get_text()
		for style: StringName in Styles.ORDER:
			var said := "%s %d" % [Styles.NAMES[style], int(counts.get(style, 0))]
			check(text.contains(said), "§8н.3 (47.3) the style «%s» and its count: «%s» in %s" % [Styles.NAMES[style], said, text.split("\n").slice(0, 6)])
	# Esc: back to the pause, the focus on «Прокачка».
	await press_key(KEY_ESCAPE)
	await frames(2)
	check(not pause.is_build_open() and pause.is_paused(), "§8н.3 (47.3) Esc on «Прокачка»: back to the pause")
	var focused := tree.root.gui_get_focus_owner()
	check(focused != null and String(focused.name) == "Build", "§8э (47.3) the focus back on «Прокачка»: %s" % [focused.name if focused != null else "none"])
	await finish()
	return true


## 3: «Управление» by a click - the controls' words with their keys; on a gamepad the
## pause's own line «B или Start — продолжить», no Esc or F11.
func test_the_controls_screen() -> bool:
	await _setup(47303)
	await press_key(KEY_ESCAPE)
	await frames(2)
	await click(_button("Controls"))
	await frames(3)
	check(pause.is_controls_open(), "§8н.3, §10.9 (47.3) «Управление» opens its screen")
	var screen := pause.controls_screen()
	var text := pause.get_controls_text()
	check_eq(screen.get_text(), text, "control: the screen's words are get_controls_text()")
	var keys: PackedStringArray = screen.key_names()
	check(keys.size() >= 6, "§10.9 (47.3) the keys on their plates: %s" % [keys])
	var words := Array(visible_texts(screen))
	for action: String in ["движение", "удар", "рывок"]:
		check(words.any(func(w: String) -> bool: return w.contains(action)), "§10.9 (47.3) «Управление» names «%s»: %s" % [action, words])
	check(text.contains("Esc"), "§10.9 (47.3) on the keys the pause's key Esc: %s" % text)
	await press_key(KEY_ESCAPE)
	await frames(2)
	check(not pause.is_controls_open() and pause.is_paused(), "§8н.3 (47.3) Esc on «Управление»: back to the pause")
	# The gamepad: its buttons.
	await press_pad(JOY_BUTTON_DPAD_DOWN)
	await frames(2)
	var pad_text := pause.get_controls_text()
	check(pause.is_gamepad(), "control: the pause knows the gamepad now")
	check(pad_text.contains("B или Start — продолжить"), "§10.9 (47.3) on a gamepad «B или Start — продолжить»: %s" % pad_text)
	check(not pad_text.contains("Esc") and not pad_text.contains("F11"), "§10.9 (47.3) on a gamepad no Esc, no F11: %s" % pad_text)
	await finish()
	return true


## 4: no white words and no red, teal, violet or gold ones, no gold focus frame - on the
## pause, on «Прокачка» (cards with and without posters, «×2», the chambers) and on
## «Управление» (§8н.3 with 25fc96f4).
func test_no_white_or_signal_words() -> bool:
	await _setup(47304)
	var cards := _cards()
	var taken := {cards[0]: 2}
	for id in cards:
		if not _has_poster(id):
			taken[id] = 1
			break
	_take(taken)
	await press_key(KEY_ESCAPE)
	await frames(2)
	var wrong := _wrong_inks(pause)
	check(wrong.is_empty(), "§8н.3 (47.3, 25fc96f4) the pause: no white, signal or gold words or focus: %s" % [wrong])
	pause.open_build()
	await frames(3)
	check(pause.is_build_open(), "control: «Прокачка» open")
	wrong = _wrong_inks(pause.build_screen())
	check(wrong.is_empty(), "§8н.3 (47.3, 25fc96f4) «Прокачка»: no white, signal or gold words or focus: %s" % [wrong])
	pause.build_screen().close()
	await frames(2)
	pause.open_controls()
	await frames(3)
	check(pause.is_controls_open(), "control: «Управление» open")
	wrong = _wrong_inks(pause.controls_screen())
	check(wrong.is_empty(), "§8н.3 (47.3, 25fc96f4) «Управление»: no white, signal or gold words or focus: %s" % [wrong])
	await finish()
	return true


## 5: the gamepad - Start pauses, the focus on «Продолжить»; down to «Прокачка», A opens
## it, B back to the pause with the focus on «Прокачка»; down to «Управление», A, B the
## same; B on the pause lets the game run.
func test_the_gamepad_b_back_to_the_pause() -> bool:
	await _setup(47305)
	await press_pad(JOY_BUTTON_START)
	await frames(2)
	check(pause.is_paused(), "§8э (47.3) Start pauses")
	var focused := tree.root.gui_get_focus_owner()
	check(focused != null and String(focused.name) == "Resume", "§8э the focus on «Продолжить»: %s" % [focused.name if focused != null else "none"])
	for row: Array in [["Build", 1], ["Controls", 2]]:
		var name: String = row[0]
		for i in int(row[1]):
			await press_pad(JOY_BUTTON_DPAD_DOWN)
		focused = tree.root.gui_get_focus_owner()
		check(focused != null and String(focused.name) == name, "§8э (47.3) down to «%s»: %s" % [name, focused.name if focused != null else "none"])
		await press_pad(JOY_BUTTON_A)
		await frames(3)
		var open := pause.is_build_open() if name == "Build" else pause.is_controls_open()
		check(open, "§8э (47.3) A opens «%s»" % name)
		await press_pad(JOY_BUTTON_B)
		await frames(3)
		open = pause.is_build_open() if name == "Build" else pause.is_controls_open()
		check(not open and pause.is_paused(), "§8н.3 (47.3) B on «%s»: back to the pause, still paused" % name)
		focused = tree.root.gui_get_focus_owner()
		check(focused != null and String(focused.name) == name, "§8э (47.3) the focus back on «%s»: %s" % [name, focused.name if focused != null else "none"])
		# Up to «Продолжить» for the next row.
		for i in int(row[1]):
			await press_pad(JOY_BUTTON_DPAD_UP)
	await press_pad(JOY_BUTTON_B)
	await frames(2)
	check(not pause.is_paused() and not tree.paused, "§8н.3 B on the pause: the game runs")
	await finish()
	return true
