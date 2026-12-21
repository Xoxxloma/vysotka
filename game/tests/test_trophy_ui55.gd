## Rules §8яф.2-6 (task 55; the author: «посередине барабана сделать … отсеки под …
## перка от боссов (вне камор)», «можно сделать 4 слота под 4 улучшения в целом»):
## the bosses' trophies' slots on the screens. The HUD's drum shows four in its
## middle, outside the chambers' ring and under the next chamber's name, each as
## DrumController.trophy_slot says it - closed, empty, held (its trophy's icon), the
## plan (its per cent, «ПЛАН N %» kept, over 100 too); no trophy has a pause of its
## own since task 56 (§8яф.17: `ready` 1 always); a trophy going off flashes its slot. A trophy's card wears its icon in its gear; the
## pause's «Прокачка» and the run's summary show the slots as a group of their
## own, never among the chambers. The slots' look: test_trophy_look55.
extends TestCase

const TROPHY := preload("res://ui/trophy_slots.gd")
const BUILD := preload("res://ui/pause_build_screen.gd")
const RUN_CARDS := preload("res://ui/run_cards.gd")
const SOURCE := &"test_trophy_ui55"
## The HUD's drum at 1600 x 900 (GameHud: HudDial.SIDE * HudDial.DRUM_SHARE).
const HUD_SIDE := 164.2


## A drum whose slots say what the test gives them (the contract's dictionaries).
class SaidController:
	extends DrumController

	var said: Array[Dictionary] = []

	func trophy_slot(index: int) -> Dictionary:
		if index >= 0 and index < said.size():
			return said[index]
		return {"id": &"", "boss": &"", "locked": true, "ready": 1.0, "plan": -1.0}


var _controller: SaidController
var _widget: DrumWidget
## The runner's window before a check on a 1600 x 900 screen.
var _root_size := Vector2i.ZERO


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	if _root_size != Vector2i.ZERO:
		tree.root.size = _root_size
		_root_size = Vector2i.ZERO


static func _slot(id: StringName, boss: StringName, ready: float = 1.0, plan: float = -1.0) -> Dictionary:
	return {"id": id, "boss": boss, "locked": boss == &"", "ready": ready, "plan": plan}


## The rewards' drum (six chambers) with the game's two bosses' slots open, and
## the HUD's widget of it.
func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.STEP_3))
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	_controller = SaidController.new()
	add_node(_controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	_controller.setup(rng)
	_controller.combat_active = true
	_say([_slot(&"", &"trio"), _slot(&"", &"brigade"), _slot(&"", &""), _slot(&"", &"")])
	_widget = DrumWidget.new()
	_widget.dial_look = true
	add_node(_widget)
	_widget.size = Vector2(HUD_SIDE, HUD_SIDE)
	_widget.bind(_controller)
	await frames(2)


func _say(slots: Array[Dictionary]) -> void:
	_controller.said = slots
	if _widget != null:
		_widget.advance(0.0)


func _states() -> Array[StringName]:
	var out: Array[StringName] = []
	for index in Drum.TROPHY_SLOTS:
		out.append(_widget.trophy_slot_state(index))
	return out


func test_the_widget_shows_four_slots_as_the_controller_says_them() -> bool:
	await _stage()
	check(_controller.rewards(), "control: the rewards' drum")
	check(_widget.trophy_slots_shown(), "§8яф.6 the HUD's drum shows the slots")
	check_eq(_states(), [TROPHY.EMPTY, TROPHY.EMPTY, TROPHY.LOCKED, TROPHY.LOCKED] as Array[StringName], "a run's start: the two bosses' slots empty, tiers 3 and 4's closed")
	for index in Drum.TROPHY_SLOTS:
		check_eq(_widget.trophy_slot_icon(index), &"", "slot %d: no icon yet" % (index + 1))
	_say([_slot(&"thermo_loop", &"trio"), _slot(&"", &"brigade"), _slot(&"", &""), _slot(&"", &"")])
	check_eq(_widget.trophy_slot_state(0), TROPHY.HELD, "the Trio's trophy taken: her slot held")
	check_eq(_widget.trophy_slot_icon(0), &"thermo_loop", "a held slot wears its own trophy's icon")
	check(TROPHY.texture_of(_widget.trophy_slot_icon(0)) != null, "and the icon is drawn")
	check_eq(_widget.trophy_slot_state(1), TROPHY.EMPTY, "the Brigade's still empty")
	# §8яф.17 (task 56): «Таран-привод» and «Сцепка» have no pause - `ready` 1, held, full.
	_say([_slot(&"ram_drive", &"trio", 1.0), _slot(&"coupling", &"brigade", 1.0), _slot(&"", &""), _slot(&"", &"")])
	check_eq(_states().slice(0, 2), [TROPHY.HELD, TROPHY.HELD] as Array[StringName], "«Таран-привод» and «Сцепка»: held, never waiting")
	check_near(_widget.trophy_slot_fill(0), 1.0, "«Таран-привод»'s socket full")
	check_near(_widget.trophy_slot_fill(1), 1.0, "«Сцепка»'s socket full")
	check_eq(_widget.trophy_slot_icon(0), &"ram_drive", "its icon")
	return true


## §8яф.17 (task 56): what the game's own controller says of a slot - `ready` 1 for
## every trophy, before it went off and after.
func test_the_controller_says_every_slot_ready() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", float(DrumPresets.STEP_3))
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 56
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	for pair: Array in [[&"ram_drive", &"coupling"], [&"thermo_loop", &"smoke_break"], [&"watch_code", &"counter_plan"]]:
		rig.drum.setup(rng)
		for id: StringName in pair:
			check(rig.drum.take_trophy(id) >= 0, "control: %s into its slot" % id)
		for id: StringName in pair:
			Events.trophy_worked.emit(id, Trophies.PROC, 1.0)
		rig.trophies.advance(0.1)
		for index in 2:
			var info := rig.drum.trophy_slot(index)
			check_eq(info["id"], pair[index], "control: slot %d holds %s" % [index + 1, pair[index]])
			check_near(float(info["ready"]), 1.0, "§8яф.17 %s: `ready` 1 - no pause of its own" % pair[index])
			check_eq(TROPHY.state_of(info), TROPHY.PLAN if pair[index] == &"counter_plan" else TROPHY.HELD, "%s drawn held (the plan: as the plan)" % pair[index])
	return true


func test_the_plan_s_slot_fills_and_its_words_stay() -> bool:
	await _stage()
	check_eq(_widget.plan_text(), "", "no «Встречный план»: no plan's words")
	_say([_slot(&"watch_code", &"trio"), _slot(&"counter_plan", &"brigade", 1.0, 70.0), _slot(&"", &""), _slot(&"", &"")])
	check_eq(_widget.trophy_slot_state(1), TROPHY.PLAN, "§8яф.6 «Встречный план»: the plan's slot")
	check_near(_widget.trophy_slot_fill(1), 0.7, "filled by the plan's per cent")
	check_eq(_widget.plan_text(), "ПЛАН 70 %", "§8яф.6 «ПЛАН N %» is kept")
	_say([_slot(&"watch_code", &"trio"), _slot(&"counter_plan", &"brigade", 1.0, 100.0), _slot(&"", &""), _slot(&"", &"")])
	check_near(_widget.trophy_slot_fill(1), 1.0, "a full plan: full")
	check_eq(_widget.plan_text(), "ПЛАН 100 %", "and said")
	# §8яф.14 (task 56): the plan has no top - the board says it over 100, the socket stays full.
	_say([_slot(&"watch_code", &"trio"), _slot(&"counter_plan", &"brigade", 1.0, 240.0), _slot(&"", &""), _slot(&"", &"")])
	check_near(_widget.trophy_slot_fill(1), 1.0, "over 100: full, no more")
	check_eq(_widget.plan_text(), "ПЛАН 240 %", "§8яф.14 «ПЛАН 240 %»")
	# §8яф.6: what the middle said before is still said.
	check(_widget.misfire_text().begins_with(Strings.of(DrumWidget.NEXT_TEXT).get_slice("%", 0)) or _widget.misfire_text() == Strings.of(DrumWidget.NEXT_MISFIRE_TEXT), "«дальше: …» still in the middle: %s" % _widget.misfire_text())
	check_near(_widget.ring_fill(), 1.0, "the drum's charge ring still its own")
	return true


## In the middle, outside the chambers: a row inside the chambers' ring whatever
## the circle's turn, under the next chamber's name, large enough to read.
func test_the_slots_stand_in_the_middle_outside_the_chambers() -> bool:
	await _stage()
	check_eq(_controller.drum.chamber_count(), 6, "control: six chambers")
	var centre := _widget.circle_center()
	var inner := INF
	for chamber in _controller.drum.chamber_count():
		var panel := _widget.chamber_node(chamber)
		inner = minf(inner, (panel.position + panel.size * 0.5 - centre).length() - panel.size.x * 0.5)
	var last := Rect2()
	for index in Drum.TROPHY_SLOTS:
		var rect := _widget.trophy_slot_rect(index)
		check(rect.size.x >= 14.0 and is_equal_approx(rect.size.x, rect.size.y), "slot %d a square of 14 px or more on the HUD at 1600 x 900: %s" % [index + 1, rect.size])
		for corner: Vector2 in [rect.position, rect.end, Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y)]:
			check((corner - centre).length() < inner - 1.0, "slot %d inside the chambers' ring at any turn: %.1f of %.1f" % [index + 1, (corner - centre).length(), inner])
		check(rect.position.y > centre.y, "slot %d under the next chamber's name" % (index + 1))
		if index > 0:
			check(rect.position.x >= last.end.x + 1.0 and is_equal_approx(rect.position.y, last.position.y), "slot %d right of slot %d, on its line" % [index + 1, index])
		last = rect
	check_near((_widget.trophy_slot_rect(0).position.x + _widget.trophy_slot_rect(3).end.x) * 0.5, centre.x, "the row centred on the drum", 0.5)
	# Outside the chambers: a trophy in a slot is no chamber of the drum's.
	check(not _controller.drum.module_ids().has(&"thermo_loop"), "the chambers hold no trophy")
	return true


## No slots on a drum that is not the HUD's dial of the rewards (the old drum's
## chances stand in that middle).
func test_no_slots_without_the_rewards_drum() -> bool:
	await _stage()
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	_controller.setup(rng)
	_widget.refresh()
	await frames(1)
	check(not _controller.rewards(), "control: the old drum")
	check(not _widget.trophy_slots_shown(), "no slots in the old drum's middle")
	return true


func test_a_trophy_going_off_flashes_its_slot() -> bool:
	await _stage()
	_say([_slot(&"thermo_loop", &"trio"), _slot(&"smoke_break", &"brigade"), _slot(&"", &""), _slot(&"", &"")])
	check_near(_widget.trophy_slot_flash(0), 0.0, "at rest: no flash")
	# The trophies' own slice of the task says it by Events.trophy_worked.
	if Events.has_signal(&"trophy_worked"):
		Events.emit_signal(&"trophy_worked", &"thermo_loop", &"proc", 1.0)
	else:
		_widget.call(&"_on_trophy_worked", &"thermo_loop", &"proc", 1.0)
	check(_widget.trophy_slot_flash(0) > 0.9, "«Термоконтур» went off: its slot flashes")
	check_near(_widget.trophy_slot_flash(1), 0.0, "the other does not")
	_widget.advance(TROPHY.FLASH_SEC * 0.5)
	check(_widget.trophy_slot_flash(0) > 0.3 and _widget.trophy_slot_flash(0) < 0.7, "the flash fades")
	_widget.advance(TROPHY.FLASH_SEC)
	check_near(_widget.trophy_slot_flash(0), 0.0, "a short one: gone in %.2f s" % TROPHY.FLASH_SEC)
	check(TROPHY.FLASH_SEC <= 0.5, "short")
	# «Перекур»'s every healed point is no flash: only its break beginning.
	_widget.call(&"_on_trophy_worked", &"smoke_break", &"healed", 1.0)
	check_near(_widget.trophy_slot_flash(1), 0.0, "a healed point: no flash")
	return true


## The choice of a trophy: its card wears the icon its slot will wear, in its gear.
func test_a_trophy_s_card_wears_its_icon() -> bool:
	var cards := CardChoiceScreen.new()
	add_node(cards)
	await frames(1)
	var shown: Array[Dictionary] = []
	for id in ModuleDb.trophy_ids(&"trio"):
		shown.append({"id": id, "kind": CardFrame.ELITE, "title": ModuleDb.get_def(id).title, "line": ModuleDb.augment_line(id), "note": ""})
	cards.open("", shown)
	await frames(2)
	for index in shown.size():
		var button := cards.card_button(index)
		var icon := button.find_child("TrophyIcon", true, false) as TextureRect
		# Task 56 (§8яф.18): her fourth («Рассинхрон») has no icon yet - its name in its gear.
		if not TROPHY.has_icon(shown[index]["id"]):
			var named := button.find_child("Title", true, false) as Label
			check(icon == null and named != null and named.get_parent() is CardFrame, "%s's card: no icon yet - its name in its gear" % shown[index]["id"])
			continue
		check(icon != null and icon.texture == TROPHY.texture_of(shown[index]["id"], ""), "%s's card: its icon" % shown[index]["id"])
		if icon == null:
			continue
		check(icon.get_parent() is CardFrame and (icon.get_parent() as CardFrame).kind == CardFrame.ELITE, "in the trophy's gear")
		check_eq(icon.modulate, ModuleDb.TROPHY_COLOR, "in the trophies' cold white")
		var half := (icon.get_parent() as Control).size.x * 0.5
		check((icon.size * 0.5).length() <= half * 0.7, "inside the gear's inner ring")
		var title := button.find_child("Title", true, false) as Label
		check(title != null and not (title.get_parent() is CardFrame), "its name under the gear, not in it")
	cards.close()
	return true


## «Прокачка»: the trophies a group of their own beside the drum, not among its chambers.
func test_the_build_shows_the_slots_apart_from_the_chambers() -> bool:
	_root_size = tree.root.size
	tree.root.size = Vector2i(1600, 900)
	await _stage()
	_say([_slot(&"watch_code", &"trio", 0.4), _slot(&"", &"brigade"), _slot(&"", &""), _slot(&"", &"")])
	var screen := BUILD.new() as Control
	add_node(screen)
	await frames(1)
	screen.call(&"refresh", null, _controller)
	screen.call(&"open")
	await frames(3)
	var slots: Array = screen.call(&"slots")
	check_eq(slots, [[TROPHY.HELD, &"watch_code"], [TROPHY.EMPTY, &""], [TROPHY.LOCKED, &""], [TROPHY.LOCKED, &""]], "§8яф.6 the four slots; a waiting one at rest in the pause")
	var chambers: Array = screen.call(&"chambers")
	check_eq(chambers.size(), 6, "the drum's six chambers")
	for chamber: Array in chambers:
		check(not ModuleDb.is_trophy(chamber[1]), "no trophy among the chambers")
	var group := screen.find_child("Slots", true, false) as Control
	var drum := screen.find_child("Drum", true, false) as Control
	check(group != null and drum != null and group.get_child_count() == 4 and group.get_parent() != drum and not drum.is_ancestor_of(group), "a group of their own")
	if group != null and drum != null:
		check(group.is_visible_in_tree() and group.get_global_rect().position.x >= drum.get_global_rect().end.x, "beside the drum's row")
		var panel := screen.find_child("Panel", true, false) as Control
		check(panel.get_global_rect().grow(1.0).encloses(group.get_global_rect()), "on the screen's plate at 1600 x 900: %s in %s" % [group.get_global_rect(), panel.get_global_rect()])
	check(String(screen.call(&"taken_text")).contains("«Код вахты»"), "the screen's words name the trophy: %s" % screen.call(&"taken_text"))
	# Its large view: the trophy's card.
	var cell := screen.find_child("Slot_0", true, false) as Button
	check(cell != null, "its cell")
	if cell != null:
		cell.grab_focus()
		await frames(2)
		check_eq(screen.call(&"shown_id"), &"watch_code", "in focus: shown large")
		check(String(screen.call(&"get_text")).contains("«Код вахты»"), "its name large")
	return true


## The run's summary: the slots a group of their own by the cards' heading, by the
## summary's "trophies"; the shelter's plate no taller for them.
func test_the_summary_shows_the_run_s_trophies() -> bool:
	await _stage()
	var view := RUN_CARDS.new() as Control
	add_node(view)
	await frames(1)
	view.call(&"show_cards", {}, [])
	check(not view.visible, "no cards, no trophies: nothing")
	view.call(&"show_cards", {}, [&"", &"smoke_break", &"", &""] as Array[StringName])
	await frames(1)
	check(view.visible, "a trophy taken: shown")
	check_eq(view.call(&"trophies"), [&"smoke_break"] as Array[StringName], "the run's trophy")
	check(String(view.call(&"get_text")).contains("«Перекур»"), "named: %s" % view.call(&"get_text"))
	var row := view.find_child("Trophies", true, false) as Control
	var grid := view.find_child("Grid", true, false) as Control
	check(row != null and row.visible and row.get_parent() != grid and not grid.is_ancestor_of(row), "a group of its own, not among the cards")
	var sockets := 0
	for index in Drum.TROPHY_SLOTS:
		var socket := row.get_node_or_null("Slot_%d" % index)
		sockets += 1 if socket != null else 0
		if socket != null:
			# §8яф.22 (task 101): the Kadrovik's third slot open - empty; the fourth closed.
			var want: StringName = TROPHY.HELD if index == 1 else (TROPHY.LOCKED if index == 3 else TROPHY.EMPTY)
			check_eq(TROPHY.state_of(socket.get(&"info")), want, "slot %d as the run ended" % (index + 1))
	check_eq(sockets, 4, "four sockets")
	# The summary takes them off the drum as the run ends.
	_controller.take_trophy(&"thermo_loop")
	var summary := {}
	TROPHY.into_summary(summary, tree)
	check_eq(summary.get("trophies", []), _controller.trophy_slots(), "the summary's «trophies»: the drum's slots")
	# The shelter's plate: the same cards with and without trophies - as tall.
	var cards := {&"karepin": 2, &"reflex": 1, &"synapse": 1}
	view.call(&"show_cards", cards, [])
	await frames(2)
	var plain := view.get_combined_minimum_size()
	view.call(&"show_cards", cards, [&"watch_code", &"counter_plan", &"", &""] as Array[StringName])
	await frames(2)
	check(view.get_combined_minimum_size().y <= plain.y + 4.0, "the trophies add no height to the plate: %.0f against %.0f" % [view.get_combined_minimum_size().y, plain.y])
	check(String(view.call(&"get_text")).contains("«Карепин»") and String(view.call(&"get_text")).contains("«Встречный план»"), "the cards and the trophies both said")
	return true


## The final pass (the scriptwriter: the names' line reached the plate's edge at «Код
## вахты» · «Перекур»): the longest pair, «Таран-привод» · «Встречный план», keeps
## to the names' box - both names whole, in two lines, the row no taller and the
## shelter's plate and the end screen on the screen at 1600 x 900.
func test_the_summary_s_longest_names_keep_to_their_box() -> bool:
	_root_size = tree.root.size
	tree.root.size = Vector2i(1600, 900)
	var view := RUN_CARDS.new() as Control
	add_node(view)
	await frames(1)
	var cards := {&"karepin": 2, &"reflex": 1, &"synapse": 1}
	view.call(&"show_cards", cards, [])
	await frames(2)
	var plain := view.get_combined_minimum_size()
	var longest: Array[StringName] = [&"ram_drive", &"counter_plan", &"", &""]
	view.call(&"show_cards", cards, longest)
	await frames(2)
	var names := view.find_child("Names", true, false) as Label
	var box := view.find_child("NamesBox", true, false) as Control
	check(names != null and box != null, "the names beside the sockets")
	if names == null or box == null:
		return true
	check(names.text.contains("«Таран-привод»") and names.text.contains("«Встречный план»"), "both names whole, none shortened: %s" % names.text)
	check_eq(names.text.split("\n").size(), 2, "the longest pair in two lines")
	check(names.text.split("\n")[0].ends_with("·"), "the dot kept at the first line's end: %s" % names.text.split("\n")[0])
	check(box.custom_minimum_size.x <= RUN_CARDS.NAMES_WIDTH + 0.5, "no wider than the names' box: %.0f of %.0f px" % [box.custom_minimum_size.x, RUN_CARDS.NAMES_WIDTH])
	check(names.get_theme_font_size(&"font_size") >= RUN_CARDS.NAME_FONT_MIN, "its letters no smaller than a card's name's smallest: %d" % names.get_theme_font_size(&"font_size"))
	check(view.get_combined_minimum_size().y <= plain.y + 4.0, "two lines add no height to the plate: %.0f against %.0f" % [view.get_combined_minimum_size().y, plain.y])
	var row := view.find_child("Trophies", true, false) as Control
	# The two lines on the sockets' row: centred on it, their letters' pitch a line's (the
	# label's own box is taller by its font's line gap, which is empty).
	check(absf(names.get_global_rect().get_center().y - row.get_global_rect().get_center().y) <= 1.5, "the two lines centred on the sockets' row: %s in %s" % [names.get_global_rect(), row.get_global_rect()])
	var pitch := names.get_line_height() + names.get_theme_constant(&"line_spacing")
	var px := names.get_theme_font_size(&"font_size")
	check(pitch >= px and pitch + px <= row.get_global_rect().size.y + 4.0, "two lines of %d px letters %d px apart on a row %.0f px tall" % [px, pitch, row.get_global_rect().size.y])
	check(names.get_global_rect().size.x <= RUN_CARDS.NAMES_WIDTH + 8.0, "the words themselves inside the box: %.0f px" % names.get_global_rect().size.x)
	# A pair that fits stays one line in the cards' names' letters.
	view.call(&"show_cards", cards, [&"thermo_loop", &"coupling", &"", &""] as Array[StringName])
	await frames(2)
	names = view.find_child("Names", true, false) as Label
	check_eq(names.text, "«Термоконтур» · «Сцепка»", "a short pair: one line")
	check_eq(view.call(&"trophies_text"), "«Термоконтур» · «Сцепка»", "the words for the screens' text one line always")
	# On the shelter's plate and the end screen, with the longest results and cards.
	var summary: Dictionary = preload("res://tests/test_run_stats26.gd").long_summary()
	summary["trophies"] = longest
	var plate := SummaryPlate.new()
	add_node(plate)
	plate.show_summary(summary)
	await frames(3)
	var screen := plate.panel.get_viewport_rect().size
	var rect := plate.panel.get_global_rect()
	check(rect.position.x >= 0.0 and rect.end.x <= screen.x and rect.end.y < screen.y * GameHud.HOUSE_LOW, "§8яж.6 the plate with the longest names on the screen, over the house's: %s of %s" % [rect, screen])
	var on_plate := plate.panel.find_child("NamesBox", true, false) as Control
	check(on_plate != null and rect.grow(1.0).encloses(on_plate.get_global_rect()), "the names on the plate")
	plate.panel.visible = false
	# Few cards: the names' row is the widest thing in the right column.
	summary["cards"] = {&"karepin": 1}
	var end_screen := EndScreen.new()
	add_node(end_screen)
	end_screen.show_summary(summary)
	await frames(3)
	var panel := end_screen.get_panel().get_global_rect()
	check(panel.position.x >= 0.0 and panel.end.x <= screen.x and panel.end.y <= screen.y, "the end screen with the longest names on the screen: %s of %s" % [panel, screen])
	var on_end := end_screen.find_child("NamesBox", true, false) as Control
	check(on_end != null and panel.grow(1.0).encloses(on_end.get_global_rect()), "the names on the end screen's plate")
	var label := on_end.get_child(0) as Label
	check(label.get_global_rect().end.x <= panel.end.x - 20.0, "the names clear of the plate's edge: end %.0f, the plate's %.0f" % [label.get_global_rect().end.x, panel.end.x])
	return true


## The final pass: the slots' heading is the scriptwriter's «Трофеи»; an empty and a
## closed slot's words («пусто», «закрыто») and a slot's title («Отсек яруса N») fit
## «Прокачка» at 1600 x 900.
func test_the_build_s_slots_words_fit() -> bool:
	_root_size = tree.root.size
	tree.root.size = Vector2i(1600, 900)
	check_eq(TROPHY.heading(), "Трофеи", "the heading: the strings' BUILD_TROPHIES")
	await _stage()
	_say([_slot(&"ram_drive", &"trio"), _slot(&"", &"brigade"), _slot(&"", &""), _slot(&"", &"")])
	var screen := BUILD.new() as Control
	add_node(screen)
	await frames(1)
	screen.call(&"refresh", null, _controller)
	screen.call(&"open")
	await frames(3)
	var want := ["Таран-привод", "пусто", "закрыто", "закрыто"]
	var cell_width := BUILD.SLOT_WIDTH
	for index in Drum.TROPHY_SLOTS:
		var cell := screen.find_child("Slot_%d" % index, true, false) as Button
		check(cell != null, "slot %d's cell" % (index + 1))
		if cell == null:
			continue
		var word := cell.find_child("Name", true, false) as Label
		check_eq(word.text, want[index], "slot %d's word" % (index + 1))
		var font := word.get_theme_font(&"font")
		var px := word.get_theme_font_size(&"font_size")
		for part in word.text.replace("-", "- ").split(" ", false):
			check(font.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= cell_width - 4.0, "«%s» inside its cell (%d px letters)" % [part, px])
		check(cell.get_global_rect().grow(1.0).encloses(word.get_global_rect()), "slot %d's word on its cell: %s in %s" % [index + 1, word.get_global_rect(), cell.get_global_rect()])
		cell.grab_focus()
		await frames(2)
		var text := String(screen.call(&"get_text"))
		if index == 0:
			check(text.contains("«Таран-привод»") and text.contains("Сильный удар бьёт шире"), "its card large: its name and its line")
		else:
			check(text.contains("Отсек яруса %d" % (index + 1)), "slot %d large: «Отсек яруса %d»" % [index + 1, index + 1])
			check(text.contains("Сейчас пуст." if index == 1 else "Пока закрыт."), "and what it waits for")
	var panel := screen.find_child("Panel", true, false) as Control
	var detail := screen.find_child("Line", true, false) as Control
	check(detail == null or panel.get_global_rect().grow(1.0).encloses(detail.get_global_rect()), "the large view's line on the screen's plate")
	return true
