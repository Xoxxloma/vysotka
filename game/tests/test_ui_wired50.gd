## Task 50, part 2 (rules §8яу.6, §8яу.29; the author's names, task 50 «Имена»): the
## interface's marks on the game's own screens. A «перепрошитый» (overclocked)
## augmentation: its card rimmed with static (task 57; was violet) with the overclock's toothed ring round its
## frame and «перепрошит: +10 психоза за выстрел» under it (task 64.5, §8яу.4а: a
## passive one is never overclocked - its card shows none of it); its chamber's edge
## of static on the drum widget, over the hero when it is next, on the pause's «Прокачка». An upgrade's rarity: under its name the
## OTK stamps (one, two, three) and the word («отлаженная», «эталонная»; the
## ordinary one none); none on a teacher's perk (§8яу.26) or an augmentation. Every
## card keeps within itself at 1600 x 900, the longest style's name on it.
extends TestCase

const SCREEN := Vector2i(1600, 900)
const STAMPS := preload("res://ui/rarity_stamps.gd")
const RARITY := preload("res://run/rarity.gd")
const OVERCLOCK := preload("res://ui/overclock_look.gd")
const BUILD := preload("res://ui/pause_build_screen.gd")
const PLAYER_SCENE := preload("res://player/player.tscn")
const COLOURS := "res://tests/qa/test_qa_colors.gd"
const SOURCE := &"test_ui_wired50"
## The words the screens show (the scriptwriter's keys, task 50 «Имена»), laid in
## for the test so it does not wait on the table.
const WORDS := {
	&"OVERCLOCK_TAG_SHOT": "перепрошит: +10 психоза за выстрел",
	&"RARITY_1": "отлаженная",
	&"RARITY_2": "эталонная",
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


func _upgrade(id: StringName, rarity: int) -> Dictionary:
	var card := Upgrades.card(id)
	card["rarity"] = rarity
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


## §8яу.29 (task 50 «Имена»): under an upgrade's name its stamps and its word - the
## ordinary one a stamp and no word; none on a teacher's perk or an augmentation.
func test_the_rarity_under_an_upgrade_s_name() -> bool:
	for row: Array in [[0, 1, ""], [1, 2, WORDS[&"RARITY_1"]], [2, 3, WORDS[&"RARITY_2"]]]:
		var card := add_node(CardChoiceScreen.card_view(_upgrade(&"karepin", int(row[0])), 0)) as Button
		var column := card.get_child(0) as VBoxContainer
		var rarity := column.get_node_or_null(^"Rarity") as Control
		check(rarity != null, "tier %d: the rarity's row" % row[0])
		if rarity == null:
			continue
		var holder := column.get_child(rarity.get_index() - 1)
		check(holder.find_child("Poster", true, false) != null, "tier %d: right under the poster (its name in its band)" % row[0])
		check_eq(int(rarity.get_node(^"Stamps").call(&"count")), int(row[1]), "tier %d: its stamps" % row[0])
		var word := rarity.get_node(^"Word") as Label
		check_eq(word.text if word.visible else "", row[2], "tier %d: its word" % row[0])
	# A common card (Upgrades.card: rarity 0; -1 is one with none, §8яу.26 - below).
	var given_none := Upgrades.card(&"karepin")
	var plain := add_node(CardChoiceScreen.card_view(given_none, 0)) as Button
	var stamps := plain.find_child("Stamps", true, false)
	check(stamps != null and int(stamps.call(&"count")) == 1, "a common card: the ordinary one's stamp")
	var without := add_node(CardChoiceScreen.card_view(Upgrades.card(&"synapse"), 0)) as Button
	check(without.find_child("Rarity", true, false) == null, "«Синапс», a card with no rarity (§8яу.26): no row")
	var perk := add_node(CardChoiceScreen.card_view(Upgrades.card(TeacherTasks.PERKS.keys()[0]), 0)) as Button
	check(perk.find_child("Rarity", true, false) == null, "a teacher's perk: no rarity (§8яу.26)")
	var none := _upgrade(&"synapse", STAMPS.NONE)
	check(add_node(CardChoiceScreen.card_view(none, 0)).find_child("Rarity", true, false) == null, "NONE: no row")
	check(add_node(CardChoiceScreen.card_view(_augment(&"chain", false), 0)).find_child("Rarity", true, false) == null, "an augmentation: no rarity")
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
		var card := _upgrade(id, STAMPS.SPECIAL if RARITY.has_rarity(id) else STAMPS.NONE)
		if Styles.style_of(id) != &"":
			card["style"] = LONGEST_STYLE
		cards.append(card)
	for id in ModuleDb.AUGMENT_ACTIVES + ModuleDb.passive_ids():
		var card := _augment(id, true)
		card["style"] = LONGEST_STYLE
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


## The pause's «Прокачка»: each card its stamps (a card without rarity none,
## §8яу.26), the one in focus its row under its name; a «перепрошитый» chamber its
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
	var stamped := card.find_child("Rarity", true, false) as Control if card != null else null
	check(stamped != null and int(stamped.find_child("Stamps", true, false).call(&"count")) == 1, "«Карепин» taken common: the ordinary one's stamp")
	if stamped != null:
		check(Rect2(Vector2.ZERO, stamped.get_parent_control().size).encloses(Rect2(stamped.position, stamped.size)), "its stamps on its art")
	var synapse := build.call(&"card_button", &"synapse") as Button
	check(synapse != null and synapse.find_child("Rarity", true, false) == null, "«Синапс» (§8яу.26): no stamps")
	var detail := build.find_child("Detail", true, false) as Control
	check(detail.find_child("Rarity", true, false) != null, "the card in focus: its stamps under its name")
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
	var three: Array[Dictionary] = [_upgrade(&"karepin", 0), _upgrade(&"synapse", 1), _upgrade(&"reflex", 2)]
	overlay.cards.open("—", three, "Перебросить (1)")
	await frames(2)
	check(not overlay.hud.is_controls_hint_visible(), "under the choice: no hint")
	overlay.cards.close()
	await frames(2)
	check(overlay.hud.is_controls_hint_visible(), "the choice gone: the hint back")
	return true


## §8яу.28 «Модернизация» on «Перемена»'s list: taken with the card, the director's
## refine_due opens it (once the choice has shut) with the cards it may raise, each
## with its stamps; no way out but a pick; the pick raises the card a rarity step.
func test_refine_opens_on_the_swap_list_with_stamps() -> bool:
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
	var stamps := row.find_child("Stamps", true, false) if row != null else null
	check(stamps != null and int(stamps.call(&"count")) == 1, "its row the common card's stamp")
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
