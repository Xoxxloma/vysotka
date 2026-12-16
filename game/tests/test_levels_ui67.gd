## Task 67 (docs/tasks/67_card_levels.md; the lead's items 1-6 for game-developer-3):
## what the player sees of the levels and of the wheel.
## - A card's level words: «новая», «новая, сразу ур. 2», «ур. 2 → 3», «ур. 3 откроется
##   позже» at this run's ceiling; a rise's line its growing numbers «было → станет».
## - The drum widget: each chamber's level as three notches on its side to the middle;
##   none for an empty chamber or with no levels.
## - The wheel's mode (`drum/wheel` 1): the HUD's hint and the pause's controls say no
##   «Q — случайный выстрел» - Q none, or «Q — перещёлкнуть» with `drum/wheel_q_click`
##   1; the drum's first hints the same; the ring «до щелчка» a ratchet's teeth, as
##   many lit as the wait left, white its last 2 s.
## - The exchange's list («Перемена», the moonshiner's): each row its level, no «×N».
## - What the run opened: «ОТКРЫТО: …» on the run's summary, none when nothing opened.
extends TestCase

const LEVEL := preload("res://ui/card_level.gd")
const PIPS := preload("res://ui/level_pips.gd")
const DIAL := preload("res://ui/drum_dial_look.gd")
const RING := preload("res://ui/wheel_ring.gd")
const UNLOCK := preload("res://ui/unlock_note.gd")
const SOURCE := &"test_levels_ui67"


## A drum whose modules say their level (the core's 67.3б by the name the UI asks).
class LevelDrum extends Drum:
	var levels: Dictionary = {}

	func level_at(chamber: int) -> int:
		return int(levels.get(chamber, 1))


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super.cleanup()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## A choice's card's words by what it held and brings, under its ceiling.
func test_the_level_s_words() -> bool:
	var rows := [
		[{"level": 1, "level_from": 0}, "новая", ""],
		[{"level": 2, "level_from": 0}, "новая, сразу ур. 2", ""],
		[{"level": 3, "level_from": 2}, "ур. 2 → 3", ""],
		[{"level": 2, "level_from": 1, "level_cap": 2}, "ур. 1 → 2", "ур. 3 откроется позже"],
		[{"level": 1, "level_from": 0, "level_cap": 1}, "новая", "ур. 2 откроется позже"],
		[{"level": 2}, "ур. 2", ""],
	]
	for row: Array in rows:
		var card: Dictionary = row[0]
		card["id"] = &"karepin"
		var info := LEVEL.info(card)
		check_eq(LEVEL.caption(info), String(row[1]), "%s: its words" % [row[0]])
		check_eq(LEVEL.locked_caption(info), String(row[2]), "%s: the ceiling's line" % [row[0]])
	check(LEVEL.info({"id": &"x", "level": -1}).is_empty(), "a card with no level: nothing")
	check(LEVEL.info({"id": &"x", "teacher": true, "rarity": -1}).is_empty(), "a teacher's perk: nothing")
	return true


## A rise's line: the numbers that grow «было → станет», the rest as it was; a line
## whose words differ is shown as the new one.
func test_a_rise_writes_the_numbers_that_grow() -> bool:
	check_eq(LEVEL.rise_line("урон удара +23%", "урон удара +45%"), "урон удара +23 → +45%", "one number: «было → станет» before its unit")
	check_eq(LEVEL.rise_line("полоса 3 с, 10 урона в с", "полоса 3 с, 15 урона в с"), "полоса 3 с, 10 → 15 урона в с", "only the one that grows")
	check_eq(LEVEL.rise_line("дальность 2,8 м", "дальность 3,1 м"), "дальность 2,8 → 3,1 м", "a decimal comma")
	check_eq(LEVEL.rise_line("+1 заряд рывка", "+2 заряда, перезарядка −25%"), "+2 заряда, перезарядка −25%", "other words: the new line")
	var card := {"id": &"karepin", "level": 2, "level_from": 1, "line": "урон удара +45%", "line_from": "урон удара +23%"}
	check_eq(LEVEL.line_of(card), "урон удара +23 → +45%", "the card's line on a rise")
	card["level_from"] = 0
	check_eq(LEVEL.line_of(card), "урон удара +45%", "a new card: its own line")
	return true


## The HUD drum: each loaded chamber's level as three notches on its side to the
## middle (●●○ its words); an empty one none; a drum with no levels none.
func test_the_widget_notches_each_chamber_s_level() -> bool:
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 67
	controller.setup(rng)
	var widget := DrumWidget.new()
	widget.dial_look = true
	widget.size = Vector2(164.0, 164.0)
	add_node(widget)
	widget.bind(controller)
	await frames(2)
	var loaded := -1
	var empty := -1
	for chamber in widget.chamber_count():
		if controller.drum.module_at(chamber) != ModuleDb.NONE and loaded < 0:
			loaded = chamber
		elif controller.drum.module_at(chamber) == ModuleDb.NONE and empty < 0:
			empty = chamber
	check(loaded >= 0, "control: a loaded chamber")
	if not controller.drum.has_method(&"level_at") and not controller.drum.has_method(&"module_level"):
		check_eq(widget.chamber_level_text(loaded), "", "no levels in the drum yet: no notches")
	var levels := LevelDrum.new()
	levels.setup_chambers([&"wave", &"chain", ModuleDb.NONE] as Array[StringName])
	levels.levels = {0: 2, 1: 3}
	check_eq(LEVEL.chamber_level(levels, 0), 2, "the drum's level read")
	check_eq(LEVEL.chamber_level(levels, 2), 0, "an empty chamber: none")
	check_eq(PIPS.glyphs(PIPS.marks_of(2, 2, 3)), "●●○", "level 2 of 3: ●●○")
	if loaded >= 0:
		var angles := DIAL.notch_angles(widget, loaded)
		check_eq(angles.size(), 3, "three notches")
		var inward := (widget.circle_center() - widget._chamber_centers[loaded]).angle()
		check(absf(angle_difference(angles[1], inward)) < 0.001, "the middle notch on the chamber's side to the drum's middle")
		check(angles[0] < angles[1] and angles[1] < angles[2], "in a row round its rim")
	if empty >= 0:
		check_eq(widget.chamber_level(empty), 0, "an empty chamber: no level")
	return true


## The wheel's mode: no «Q — случайный выстрел» on the HUD's hint or the pause's
## controls; Q nothing, or «перещёлкнуть» with `drum/wheel_q_click` 1; without the
## wheel the loop's lines as they were.
func test_q_under_the_wheel_says_its_own() -> bool:
	var q := Settings.key_name(&"drum_click", false)
	_knob(&"drum/wheel", 0.0)
	var before := GameHud.controls_text(true, false, false, true, true)
	check(before.contains(Settings.hint(Strings.of(&"HINT_LOOP"), false)), "control: no wheel - the loop's line")
	_knob(&"drum/wheel", 1.0)
	_knob(&"drum/wheel_q_click", 0.0)
	var hud := GameHud.controls_text(true, false, false, true, true)
	var pause := PauseOverlay.controls_text(true, false)
	for row: Array in [["the HUD's hint", hud], ["the pause", pause]]:
		check(not String(row[1]).contains("случайн"), "%s under the wheel: no random shot: %s" % row)
		check(not String(row[1]).contains(q + " —"), "%s: Q says nothing" % row[0])
	for id: StringName in [FirstHints.DRUM_FULL, FirstHints.MISFIRE]:
		check(not Strings.of(FirstHints.text_key(id)).contains("случайн"), "the drum's first hint %s: no random shot" % id)
	_knob(&"drum/wheel_q_click", 1.0)
	hud = GameHud.controls_text(true, false, false, true, true)
	pause = PauseOverlay.controls_text(true, false)
	for row: Array in [["the HUD's hint", hud], ["the pause", pause]]:
		check(String(row[1]).contains(q + " — перещёлкнуть"), "%s with Q's click: «%s — перещёлкнуть»: %s" % [row[0], q, row[1]])
		check(not String(row[1]).contains("случайн"), "%s: no random shot" % row[0])
	return true


## The ring «до щелчка»: as many teeth lit as the wait left, all after a click, none
## at it; white its last 2 s, steel before.
func test_the_wheel_ring_is_a_ratchet() -> bool:
	check_eq(RING.lit_teeth(1.0), RING.TEETH, "full after a click")
	check_eq(RING.lit_teeth(0.5), RING.TEETH / 2, "half the wait: half the teeth")
	check_eq(RING.lit_teeth(0.0), 0, "none at the click")
	check_eq(RING.lit_color(5.0, 0.0), RING.COLOR_LEFT, "steel while more than 2 s left")
	var soon := RING.lit_color(1.5, 0.0)
	check(soon.r > 0.99 and soon.g > 0.99 and soon.b > 0.99, "white its last 2 s")
	var colours := load("res://tests/qa/test_qa_colors.gd") as GDScript
	for color: Color in [RING.COLOR_LEFT, RING.COLOR_BACK]:
		check_eq(colours.call(&"signal_of", color), &"", "no signal colour: %s" % color)
	return true


## The exchange's list: each row its level's marks and «ур. N», no «×N»; the frame and
## the heading in the UI's ochre, not the three's gold.
func test_the_exchange_rows_wear_their_level() -> bool:
	var swap := UpgradeSwapScreen.new()
	add_node(swap)
	await frames(1)
	var cards: Array[Dictionary] = [
		{"id": &"karepin", "title": "Карепин", "line": "урон удара +45%", "level": 2},
		{"id": &"synapse", "title": "Синапс", "line": "+1 заряд рывка", "level": 1},
	]
	swap.open(cards)
	await frames(1)
	var row := swap.row(&"karepin")
	var pips := row.find_child("Pips", true, false) if row != null else null
	check(pips != null and PIPS.glyphs(pips.call(&"marks")) == "●●○", "«Карепин» ур. 2: ●●○")
	var word := row.find_child("Word", true, false) as Label if row != null else null
	check(word != null and word.text == LEVEL.caption({"level": 2, "from": 2, "cap": 3, "top": 3}), "its words «ур. 2»")
	check(not swap.find_child("Title", true, false).text.is_empty(), "the heading")
	check_eq((swap.find_child("Title", true, false) as Label).get_theme_color(&"font_color"), Palette.UI_HEAD, "the heading in the UI's ochre")
	swap.close()
	await frames(1)
	check(not tree.paused, "closed: the game goes on")
	return true


## What the run opened: «ОТКРЫТО» and its lines on the summary; the stages passed one
## line each; nothing opened - no strip.
func test_the_summary_says_what_opened() -> bool:
	var plate := SummaryPlate.new()
	add_node(plate)
	await frames(1)
	plate.show_summary({"level": 1, "rooms_done": 5, "scrap": 40, "psychosis": 0.0, "unlock_from": 0, "unlock_to": 1})
	await frames(1)
	check(plate.unlock_text().contains(UNLOCK.lines_of({"unlock_from": 0, "unlock_to": 1})[0]), "stage 1: its line: %s" % plate.unlock_text())
	check_eq(UNLOCK.lines_of({"unlock_from": 0, "unlock_to": 2}).size(), 2, "two stages passed: two lines")
	check_eq(UNLOCK.lines_of({"unlocked": ["ступени стилей"]}), PackedStringArray(["ступени стилей"]), "the core's own words first")
	plate.close()
	plate.show_summary({"level": 1, "rooms_done": 5, "scrap": 40, "psychosis": 0.0})
	await frames(1)
	check_eq(plate.unlock_text(), "", "nothing opened: no strip")
	plate.close()
	return true
