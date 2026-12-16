## Task 50, part 2 (rules §8яу.6, §8яу.29; the author's names, task 50 «Имена»): the
## interface's marks on the game's own screens. A «перепрошитый» (overclocked)
## augmentation: its card rimmed with static (task 57; was violet) with the overclock's toothed ring round its
## frame and «перепрошит: +10 психоза за выстрел» under it (task 64.5, §8яу.4а: a
## passive one is never overclocked - its card shows none of it); its chamber's edge
## of static on the drum widget, over the hero when it is next, on the pause's «Прокачка».
## Task 67 (the cards' levels in place of the rarity's OTK stamps): under a card's name
## its level - three marks and «новая» / «ур. 1 → 2», «ур. 3 откроется позже» at this
## run's ceiling; none on a teacher's perk. Every card keeps within itself at 1600 x
## 900, the longest style's name and the fullest level's words on it.
extends TestCase

const SCREEN := Vector2i(1600, 900)
const PIPS := preload("res://ui/level_pips.gd")
const OVERCLOCK := preload("res://ui/overclock_look.gd")
const BUILD := preload("res://ui/pause_build_screen.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const COLOURS := "res://tests/qa/test_qa_colors.gd"
const SOURCE := &"test_ui_wired50"
## The words the screens show (the scriptwriter's keys, task 50 «Имена»), laid in
## for the test so it does not wait on the table.
const WORDS := {
	&"OVERCLOCK_TAG_SHOT": "перепрошит: +10 психоза за выстрел",
	&"LEVEL_NEW": "новая",
	&"LEVEL_UP": "ур. %d → %d",
	&"LEVEL_LOCKED": "ур. %d откроется позже",
	&"LEVEL_SHORT": "ур. %d",
}
## The longest style's path a card may carry (the lead: «Любитель хрома», 14 signs).
const LONGEST_STYLE := "Любитель хрома 2/3"

var _size_was := Vector2i.ZERO
var _words: Translation
var _controller: DrumController


## The run's director for the build screen: what it has taken.
class DirectorStub extends Node:
	var run := RunState.new()

	func taken_upgrades() -> Dictionary[StringName, int]:
		var out: Dictionary[StringName, int] = {}
		out.merge(run.upgrades)
		return out


func pin() -> void:
	super.pin()
	_size_was = tree.root.size
	tree.root.size = SCREEN
	_words = Translation.new()
	_words.locale = TranslationServer.get_locale()
	for key: StringName in WORDS:
		_words.add_message(key, WORDS[key])
	TranslationServer.add_translation(_words)


func cleanup() -> void:
	Upgrades.clear()
	if _words != null:
		TranslationServer.remove_translation(_words)
		_words = null
	if _size_was != Vector2i.ZERO:
		tree.root.size = _size_was
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99
	super.cleanup()


func _signal(color: Color) -> StringName:
	return (load(COLOURS) as GDScript).call(&"signal_of", color)


## The loop's drum (the wave in chamber 1) of a hero in a fight; `rows` [id,
## overclocked] put into chambers 2, 3 ...
func _drum(rows: Array) -> DrumController:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	for row: Array in [[&"run/rewards", 1.0], [&"psychosis/bonus_max", 0.0], [&"psychosis/start_accumulated", 0.0]]:
		Tuning.add_modifier(SOURCE, row[0], Tuning.Op.SET, row[1])
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	_controller = Stage.add_drum(holder, player).drum
	var rng := RandomNumberGenerator.new()
	rng.seed = 50
	_controller.setup(rng)
	_controller.combat_active = true
	for i in rows.size():
		_controller.install(i + 1, rows[i][0], rows[i][1])
	return _controller


## Upgrade `id`'s card in a choice at `level`, held at `from`, under ceiling `cap` (task
## 67's keys, CardLevel); its rise's line «было → станет» on its first number (the critic's
## table: a level grows a number or two of a card, levels.html §1).
func _upgrade(id: StringName, level: int, from: int = 0, cap: int = 3) -> Dictionary:
	var card := Upgrades.card(id)
	card.erase("rarity")
	card["level"] = level
	card["level_from"] = from
	card["level_cap"] = cap
	if from > 0:
		card["line_from"] = RegEx.create_from_string("\\d+").sub(String(card["line"]), "88")
	return card


func _augment(id: StringName, overclocked: bool) -> Dictionary:
	var def := ModuleDb.get_def(id)
	return {"id": id, "kind": CardFrame.PASSIVE if def.passive else CardFrame.ACTIVE, "title": def.title,
		"line": ModuleDb.augment_line(id), "overclocked": overclocked}


## §8яу.6: a «перепрошитый» augmentation's card - a rim of static (task 57), the toothed ring
## round its frame, its price under it; a plain one none of it, nor a passive one
## (§8яу.4а, task 64.5: never overclocked, a card marked so all the same).
func test_an_overclocked_card_is_static_and_says_its_price() -> bool:
	var passive := add_node(CardChoiceScreen.card_view(_augment(&"kinetic", true), 2)) as Button
	check(passive.find_child("Overclock", true, false) == null, "§8яу.4а a passive card: no price")
	var passive_frame := passive.find_child("Frame", true, false) as CardFrame
	check(passive_frame != null and not passive_frame.overclocked, "§8яу.4а a passive card: no ring")
	for row: Array in [[&"chain", WORDS[&"OVERCLOCK_TAG_SHOT"]]]:
		var hot := add_node(CardChoiceScreen.card_view(_augment(row[0], true), 0)) as Button
		var rim := hot.get_theme_stylebox(&"normal") as StyleBoxFlat
		check(rim != null and rim.border_color == preload("res://art/static_look.gd").KEY and rim.border_width_left >= 2, "%s: the card rimmed with static" % row[0])
		check(preload("res://art/static_look.gd").wears(hot), "%s: its canvas turns the key into static" % row[0])
		var frame := hot.find_child("Frame", true, false) as CardFrame
		check(frame != null and frame.overclocked, "%s: the toothed ring round its frame" % row[0])
		var tag := hot.find_child("Overclock", true, false) as Label
		check(tag != null and tag.visible and tag.text == CardChoiceScreen.typeset(row[1]), "%s: «%s» under it: %s" % [row[0], row[1], tag.text if tag != null else "none"])
		if tag != null:
			check_eq(tag.get_theme_color(&"font_color"), Palette.GLITCH_PALE, "%s: its price in the static's cold white" % row[0])
		var plain := add_node(CardChoiceScreen.card_view(_augment(row[0], false), 1)) as Button
		check(plain.find_child("Overclock", true, false) == null, "%s plain: no price" % row[0])
		var frame_plain := plain.find_child("Frame", true, false) as CardFrame
		check(frame_plain != null and not frame_plain.overclocked, "%s plain: no ring" % row[0])
		var box := plain.get_theme_stylebox(&"normal") as StyleBoxFlat
		check(box == null or box.border_color != preload("res://art/static_look.gd").KEY, "%s plain: no rim of static" % row[0])
	return true


## Task 67: under a card's name its level - right under the poster, its marks and
## «новая» / «ур. 1 → 2»; «ур. 3 откроется позже» at the ceiling; a rise's numbers
## «было → станет»; none on a teacher's perk.
func test_the_level_under_a_card_s_name() -> bool:
	for row: Array in [[1, 0, 3, "●○○", "новая", ""], [2, 1, 3, "●●○", "ур. 1 → 2", ""], [2, 1, 2, "●●◌", "ур. 1 → 2", "ур. 3 откроется позже"], [1, 0, 1, "●◌◌", "новая", "ур. 2 откроется позже"]]:
		var card := add_node(CardChoiceScreen.card_view(_upgrade(&"karepin", int(row[0]), int(row[1]), int(row[2])), 0)) as Button
		var column := card.get_child(0) as VBoxContainer
		var level := column.get_node_or_null(^"Level") as Control
		check(level != null, "%s: the level's block" % row[3])
		if level == null:
			continue
		var holder := column.get_child(level.get_index() - 1)
		check(holder.find_child("Poster", true, false) != null, "%s: right under the poster (its name in its band)" % row[3])
		check_eq(PIPS.glyphs(level.find_child("Pips", true, false).call(&"marks")), String(row[3]), "its marks")
		check_eq((level.find_child("Word", true, false) as Label).text, String(row[4]), "its words")
		var locked := level.find_child("Locked", true, false) as Label
		check_eq(locked.text if locked.visible else "", String(row[5]), "%s: the ceiling's line" % row[3])
	var rise := add_node(CardChoiceScreen.card_view(_upgrade(&"karepin", 2, 1), 0)) as Button
	var line := (rise.find_child("Line", true, false) as Label).text
	check(line.contains("88") and line.contains("→"), "a rise's line: «было → станет»: %s" % line)
	var perk := add_node(CardChoiceScreen.card_view(Upgrades.card(TeacherTasks.PERKS.keys()[0]), 0)) as Button
	check(perk.find_child("Level", true, false) == null, "a teacher's perk: no level")
	var augment := _augment(&"chain", false)
	augment["level"] = 2
	augment["level_from"] = 1
	var module := add_node(CardChoiceScreen.card_view(augment, 0)) as Button
	var marks := module.find_child("Pips", true, false)
	check(marks != null and PIPS.glyphs(marks.call(&"marks")) == "●●○", "an augmentation's level the same way")
	return true


## The words of every card within its own box, at 1600 x 900: every upgrade at its
## highest rarity - one that has a rarity (§8яу.26: a rung, a crossing and the
## whole-thing cards have none; task 53: with its poster a rung's long line and a
## rarity's row it never wears do not fit together) - a style's card with the
## longest style's path, every
## augmentation «перепрошитый» with it (slice 2 marks augmentations too) - shown
## three at a time, as the choice
## shows them, an extra answer under them; the screen no taller than before task 50
## (its keys' line over the HUD's hints): no card over a poster's card's 600.
func test_every_card_keeps_its_marks_within_itself() -> bool:
	var screen := add_node(CardChoiceScreen.new()) as CardChoiceScreen
	var cards: Array[Dictionary] = []
	for id in Upgrades.ALL + StyleCards.all_ids():
		var levels := not (StyleCards.is_rung(id) or StyleCards.crossings().has(id) or TeacherTasks.is_perk(id))
		var card := _upgrade(id, 2, 1, 2) if levels else Upgrades.card(id)
		if Styles.style_of(id) != &"":
			card["style"] = LONGEST_STYLE
		cards.append(card)
	for id in ModuleDb.AUGMENT_ACTIVES + ModuleDb.passive_ids():
		var card := _augment(id, true)
		card["style"] = LONGEST_STYLE
		card["level"] = 2
		card["level_from"] = 1
		card["level_cap"] = 2
		cards.append(card)
	var worst := ""
	var worst_over := -INF
	for start in range(0, cards.size(), 3):
		var three: Array[Dictionary] = []
		three.assign(cards.slice(start, start + 3))
		# The fullest screen: an extra answer under the cards (a reroll, «В ЛОМ»).
		screen.open("—", three, "Перебросить (1)")
		await frames(3)
		check(screen.card_button(0).size.y <= 600.0, "a card no taller than a poster's card was: %.0f" % screen.card_button(0).size.y)
		var whole := screen.find_child("Column", true, false) as Control
		check(whole.get_global_rect().end.y <= float(SCREEN.y) - 4.0 and whole.get_global_rect().position.y >= 4.0, "the choice within the screen with its cards: %s" % whole.get_global_rect())
		for index in three.size():
			var button := screen.card_button(index)
			var column := button.get_child(0) as Control
			var bottom := 0.0
			for child in column.get_children():
				if (child as Control).visible:
					bottom = maxf(bottom, (child as Control).position.y + (child as Control).size.y)
			var over := bottom + column.position.y - (button.size.y - CardChoiceScreen.CARD_MARGIN_BOTTOM * 0.5)
			if over > worst_over:
				worst_over = over
				worst = String(three[index]["id"])
			var style := button.find_child("Style", true, false) as Label
			if three[index].has("style"):
				check(style != null and style.get_line_count() == 1, "%s: «%s» on one line" % [three[index]["id"], LONGEST_STYLE])
		screen.close()
	check(worst_over <= 0.0, "every card's words within it: the fullest %s, %.0f px over" % [worst, worst_over])
	return true


## §8яу.6 with R-90: a «перепрошитый» chamber's edge on the widget and over the hero
## when it is next; a plain one none, a passive one none (§8яу.4а, task 64.5: asked
## overclocked, it is installed plain).
func test_the_widget_and_the_mark_edge_an_overclocked_chamber() -> bool:
	var drum := _drum([[&"chain", true], [&"kinetic", true], [&"lunge", false]])
	var widget := DrumWidget.new()
	widget.dial_look = true
	widget.size = Vector2(164.0, 164.0)
	add_node(widget)
	widget.bind(drum)
	await frames(2)
	check(widget.is_overclocked(1), "the widget edges the overclocked chamber")
	check(not widget.is_overclocked(0) and not widget.is_overclocked(2) and not widget.is_overclocked(3), "not the plain ones, nor the passive one")
	var active := ChamberMark.of_chamber(drum, 1)
	check(bool(active["edge"]) and bool(active["overclocked"]) and not active["crossed"], "over the hero: an active one edged")
	var passive := ChamberMark.of_chamber(drum, 2)
	check(not bool(passive["edge"]) and passive["crossed"], "over the hero: a passive one a plain misfire, no edge (§8яу.4а)")
	check(not bool(ChamberMark.of_chamber(drum, 3)["edge"]), "a plain one: none")
	var mark := ChamberMark.attach(drum, _hero_of(drum))
	drum.drum.hammer = 1
	await frames(2)
	if mark != null:
		check(bool(mark.shown.get("edge", false)), "the mark over him shows it: %s" % [mark.shown])
		var ring := mark.get_node_or_null(^"Overclock") as Sprite3D
		check(ring != null and ring.visible and ring.material_override == preload("res://art/static_look.gd").picture_material(ring.texture), "its ring in the world's static")
		drum.drum.hammer = 3
		await frames(2)
		check(not bool(mark.shown.get("edge", true)) and not ring.visible, "a plain chamber next: no ring")
	return true


func _hero_of(_drum_of: DrumController) -> Node3D:
	for node in tree.root.get_children():
		if node is Player:
			return node as Node3D
	return null


## The pause's «Прокачка»: each card its level's marks on its art, the one in focus its
## marks and «ур. N» under its name; a «перепрошитый» chamber its
## edge of static; no chamber's name broken mid-word («Гиперболоид»). The styles'
## paths keep within the screen with the longest name.
func test_the_build_shows_rarity_and_the_overclock() -> bool:
	var drum := _drum([[&"chain", true], [&"rail", false]])
	var director := DirectorStub.new()
	director.run.upgrades = {&"karepin": 1, &"synapse": 2}
	add_node(director)
	var build := BUILD.new() as Control
	add_node(build)
	build.call(&"refresh", director, drum)
	build.call(&"open")
	await frames(2)
	var card := build.call(&"card_button", &"karepin") as Button
	var marked := card.find_child("Level", true, false) as Control if card != null else null
	check(marked != null and PIPS.glyphs(marked.find_child("Pips", true, false).call(&"marks")) == "●○○", "«Карепин» taken once: level 1, ●○○")
	if marked != null:
		check(Rect2(Vector2.ZERO, marked.get_parent_control().size).encloses(Rect2(marked.position, marked.size)), "its marks on its art")
	check(card != null and card.find_child("Times", true, false) == null, "no «×N»: the copies are levels now")
	var detail := build.find_child("Detail", true, false) as Control
	var under := detail.find_child("Level", true, false)
	var word := under.find_child("Word", true, false) as Label if under != null else null
	check(word != null and word.text == "ур. 1", "the card in focus: its marks and «ур. 1» under its name: %s" % (word.text if word != null else "none"))
	var edges := build.find_children("Overclock", "", true, false)
	check(edges.size() == 1, "the «перепрошитый» chamber's edge, one: %d" % edges.size())
	for cell in build.find_children("Chamber_*", "Button", true, false):
		var name_label := cell.find_child("Name", true, false) as Label
		var words := name_label.text.split(" ", false).size()
		check(name_label.get_line_count() <= maxi(words, 1), "«%s»: no word broken across lines" % name_label.text)
	# The styles' paths with the longest name (game-developer's slice 2 renames them).
	var styles := build.find_child("Styles", true, false) as HBoxContainer
	for child in styles.get_children():
		styles.remove_child(child)
		child.queue_free()
	for words: String in ["Тяжеловес 1/3", "Проныра 0/3", "Стрелок 1/3", LONGEST_STYLE + "  ·  Резонанс"]:
		var plate := PanelContainer.new()
		plate.add_theme_stylebox_override(&"panel", UiStyle.chip_box(PauseOverlay.PAPER_DIM))
		plate.add_child(PauseOverlay.ink_label(words, UiStyle.FONT_BODY, PauseOverlay.PAPER))
		styles.add_child(plate)
	styles.visible = true
	await frames(2)
	var head := styles.get_parent_control()
	var room := float(SCREEN.x) - BUILD.MARGIN.x * 2.0 - BUILD.PAD * 2.0
	check(head.get_combined_minimum_size().x <= room, "the styles' paths keep within the screen: %.0f of %.0f px" % [head.get_combined_minimum_size().x, room])
	return true


## Task 50 (the lead on p2_cards_overclock): the choice's keys' line sits where the
## HUD's controls hint is in rooms 1-2 - the hint goes while the cards are up and
## comes back as they go.
func test_the_controls_hint_steps_aside_for_the_choice() -> bool:
	var overlay := RunOverlay.new()
	add_node(overlay)
	await frames(1)
	overlay.set(&"_rooms_entered", 1)
	overlay.hud.set_controls_hint_visible(true)
	await frames(2)
	check(overlay.hud.is_controls_hint_visible(), "control: the hint in room 1")
	var three: Array[Dictionary] = [_upgrade(&"karepin", 1), _upgrade(&"synapse", 2, 1), _upgrade(&"reflex", 3, 2)]
	overlay.cards.open("—", three, "Перебросить (1)")
	await frames(2)
	check(not overlay.hud.is_controls_hint_visible(), "under the choice: no hint")
	overlay.cards.close()
	await frames(2)
	check(overlay.hud.is_controls_hint_visible(), "the choice gone: the hint back")
	return true


## §8яу.28 «Модернизация» on «Перемена»'s list: taken with the card, the director's
## refine_due opens it (once the choice has shut) with the cards it may raise, each
## with its level's marks (task 67); no way out but a pick; the pick raises the card a step.
func test_refine_opens_on_the_swap_list_with_levels() -> bool:
	var overlay := RunOverlay.new()
	add_node(overlay)
	var director := RunDirector.new()
	add_node(director)
	overlay.bind(director)
	director.run = RunState.new()
	director.run.upgrades = {&"karepin": 1, &"synapse": 1}
	director.run.refine_due = true
	Upgrades.apply(director.run.upgrades, director.run.rarities)
	director.refine_due.emit()
	await frames(2)
	var swap := overlay.swap_screen
	check(swap.is_refining(), "«Модернизация»: the list open in its mode")
	check_eq(swap.ids(), [&"karepin"] as Array[StringName], "only the cards it may raise (not «Синапс», §8яу.26)")
	var row := swap.row(&"karepin")
	var pips := row.find_child("Pips", true, false) if row != null else null
	check(pips != null and PIPS.glyphs(pips.call(&"marks")) == "●○○", "its row its level's marks: level 1")
	check(swap.find_child("Title", true, false).text == Upgrades.title_of(&"refine"), "the card's name over it")
	var keys := String((swap.get(&"_keys") as Label).text)
	check(keys == UiFocus.keys_for(&"MENU_KEYS", false) or keys == UiFocus.keys_for(&"MENU_KEYS", true), "its keys a pick's, no «отмена»: %s" % keys)
	var escape := InputEventAction.new()
	escape.action = &"ui_cancel"
	escape.pressed = true
	Input.parse_input_event(escape)
	await frames(2)
	check(swap.is_refining(), "no way out but a pick")
	check(swap.choose(&"karepin"), "picked")
	await frames(1)
	check_eq(Upgrades.rarity_of(&"karepin"), 1, "«Карепин» a step up: «отлаженная»")
	check(not director.run.refine_due and not swap.is_open(), "«Модернизация» spent, the list shut")
	check(not tree.paused, "the game goes on")
	return true
