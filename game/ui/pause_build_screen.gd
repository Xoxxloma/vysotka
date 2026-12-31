## Task 47.3 (the author, 11 Dec: «показывать текущую прокачку, какие карточки уже
## есть в наличии… оформить карточки красиво (благо у нас уже почти все
## отрисованы)»; design.md §8б.22, §8н.3): the pause's «Прокачка».
## - On top the styles' paths (Styles: the cards of each taken, «Стрелок 2/3»,
##   the leading one lit; its rung's name once the rung is taken).
## - The run's upgrades as cards in the catalog's order (Upgrades.list_text's):
##   an upgrade's poster (its art over the band, CardChoiceScreen's posters), a
##   card with none its frame with its name's first letter; «×N» on one taken
##   again; its name under it.
## - The run's own chamber in a group of its own, then the drum: the places for its passives in order (rules §8яяг),
##   each its module's icon as on the HUD's dial (ChamberIcon: an active one the hero's teal); a «перепрошитый» one
##   the overclock's toothed edge of static (§8яу.6), its large view the card's.
## - Task 67 (the cards' levels, in place of the copies' «×N» and the rarity's
##   stamps): each card's level - its marks ●●○ on a dark plate at its small card's
##   foot (LevelPips; a level over this run's ceiling a barred square), the marks and
##   «ур. N» under its name in the large view (CardLevel: Upgrades.card's "level", the
##   old cards' copies and rarity till the core lands); a chamber's module its own
##   marks between its icon and its name (CardLevel.chamber_level).
## - Task 55 (§8яф.2, 6): the bosses' trophies beside the drum, a group of their
##   own - the four slots (TrophySlots: its trophy's icon, an empty socket, a closed
##   plate), never among the chambers; a held one's large view its card's gear.
## - The teacher's tasks under way (§8л.12), in our ochre.
## - Task 58 (§8яу.44): the psychosis ladder's steps under the drum - its title, the
##   four steps two a row (PsychosisLadder.table_lines(): each with its threshold,
##   «Порог»'s shift in it) and its note; the steps acting now in the paper's cream,
##   the ones ahead dim. Only with the ladder on and psychosis on the HUD; with it
##   the cards' grid shows STEPS_GRID_ROWS row (the rest by its scroll, as the
##   focus goes): the screen keeps to 1600 x 900.
## - Each thing's words, «Берёт» and «Даёт», under its large view, on a plate when the build has the pair (run/run_build.gd).
## The card or chamber in focus is shown large on the right as the choice of cards
## shows it - its poster with its name and slogan, or its frame - with its line of
## effect. Cream and ochre, no white (the author: «без белого шрифта»). Esc or B
## back to the pause; the mouse and the stick by focus. taken_text() is the
## screen's words for the tests, as the pause's list was (§8б.22).
extends Control

## Closed: back to the pause's menu.
signal closed

const TITLE_KEY := &"BUILD_TITLE"
const UPGRADES_KEY := &"BUILD_UPGRADES"
const OWN_KEY := &"BUILD_OWN"
const DRUM_KEY := &"BUILD_DRUM"
const NONE_KEY := &"BUILD_NONE"
const RUNG_KEY := &"BUILD_RUNG"
const KEYS_KEY := &"BUILD_KEYS"
const TASKS_KEY := &"PAUSE_TASKS_TITLE"
const EMPTY_KEY := &"BUILD_CHAMBER_EMPTY"
## §8ш.9: under a silent chamber's card, till when it is silent.
const MUTED_KEY := &"BUILD_CHAMBER_MUTED"
## Task 55: the trophies' slots - their heading («Трофеи», TrophySlots.heading),
## an empty and a closed one's word under its socket («пусто», «закрыто»), their
## large view's title («Отсек яруса %d») and line; a trophy's note. The
## scriptwriter's keys of the strings' table.
const SLOT_EMPTY_KEY := &"BUILD_SLOT_EMPTY"
const SLOT_LOCKED_KEY := &"BUILD_SLOT_LOCKED"
const SLOT_TITLE_KEY := &"BUILD_SLOT_TITLE"
const SLOT_EMPTY_LINE_KEY := &"BUILD_SLOT_EMPTY_LINE"
const SLOT_LOCKED_LINE_KEY := &"BUILD_SLOT_LOCKED_LINE"
const TROPHY_NOTE_KEY := &"CARD_TROPHY_PASSIVE"
const TROPHY := preload("res://ui/trophy_slots.gd")
## An upgrade's poster and the fitting of a card's lines (shared with the choice of cards).
const CARD_POSTER := preload("res://ui/card_poster.gd")
## A slot: its socket, its cell's width, its name's smallest letters; the gap
## between the drum and the slots.
const SLOT_ICON := 48.0
const SLOT_WIDTH := 80.0
const SLOT_FONT_MIN := 11
const SLOTS_GAP := 12
const OVERCLOCK := preload("res://ui/overclock_look.gd")
const MUTE := preload("res://ui/mute_look.gd")
## An upgrade taken as a small card (its art, its level's marks, its name); its bare button and its frame.
const SMALL_CARD := preload("res://ui/small_card.gd")
const LEVEL := preload("res://ui/card_level.gd")
const WORDS := preload("res://ui/card_words.gd")
const BUILD := preload("res://run/run_build.gd")
## An augment's card line by its level and in the wheel's mode.
const LINES := preload("res://drum/module_lines.gd")
## Task 58: the ladder's table (its words the ladder's: drum/psychosis_ladder.gd).
const LADDER := preload("res://drum/psychosis_ladder.gd")
const STEP_COLUMNS := 2
const STEP_FONT := UiStyle.FONT_SMALL - 3
const STEPS_GRID_ROWS := 1
const MARGIN := Vector2(40.0, 30.0)
const PAD := 24
## A small card's art, px across.
const ART_WIDTH := 110.0
const CARD_GAP := 12
const GRID_ROWS := 2
const CARD_COLUMNS := 8
## A drum's chamber: its icon, its cell's width, the gap between two.
const CHAMBER_ICON := 56.0
const CHAMBER_WIDTH := 94.0
const CELLS_GAP := 2
## Between a group's heading and what stands on its line.
const HEADING_GAP := 14
## A chamber's and a slot's cell: its icon, the row of its level's marks, a name of two lines clear of the
## focus's rim (the final pass of task 55: «привод» stood on the rim at 52).
const PIPS_ROW := 17.0
const CELL_HEIGHT := CHAMBER_ICON + PIPS_ROW + 54.0
## The card in focus: its column's width, a frame's size, its line's most lines.
const DETAIL_WIDTH := 330.0
const DETAIL_FRAME := 190.0
const DETAIL_LINES := 6
## The pause's inks and plates.
const KIT := preload("res://ui/pause_kit.gd")
## A teacher's task's words (the shelter's kit writes them as his screen does).
const SHOP_KIT := preload("res://ui/perk_shop_kit.gd")
## The live run whose cards the screen shows.
const RunLive := preload("res://run/run_live.gd")
## §8л.12: a teacher's task under way, a line of the list.
const TASK_LINE := "• %s"

## What is shown, in order: each {"what": "upgrade" | "chamber" | "slot", "id",
## "times" (upgrades), "kind" (ChamberIcon's, chambers), "number" (chambers: the place's, 0 the run's own), "card" (CardChoiceScreen's
## dictionary: an upgrade's "rarity", a chamber's "overclocked"), "flashed" (chambers: how many times
## it was taken flashed), "poster" (a
## texture or null), "info" and "slot" (slots: DrumController.trophy_slot's
## dictionary, its number from 0)}.
var _items: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _augments: Array[String] = []
var _trophies: Array[String] = []
var _shown := -1
var _styles: HBoxContainer
var _grid: GridContainer
var _scroll: ScrollContainer
var _none: Label
var _own_box: VBoxContainer
var _own: HBoxContainer
var _drum_box: VBoxContainer
var _drum: HBoxContainer
## What a shot of the drum costs in psychosis, by its heading.
var _shot_price: Label
var _slots_box: VBoxContainer
var _slots: HBoxContainer
var _tasks: Label
var _detail: VBoxContainer
var _keys: Label
var _back: Button
var _steps_box: VBoxContainer
var _steps_title: Label
var _steps: GridContainer
var _steps_note: Label


func _ready() -> void:
	name = "BuildScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _keys.text = UiFocus.keys(KEYS_KEY))


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		close()


## Fills the screen from the `live` run (its run and taken_upgrades; null: nothing
## taken) and its `drum` (null: no drum shown).
func refresh(live: RunLive, drum: DrumController) -> void:
	_items.clear()
	_augments.clear()
	_trophies.clear()
	_shown = -1
	var run: RunState = null
	var taken: Dictionary = {}
	if live != null:
		run = live.run
		taken = live.taken_upgrades()
	for id in _upgrade_order(taken):
		var card := Upgrades.held_card(id, int(taken[id]))  # Task 67 (game-developer): the taken map's level.
		_items.append({"what": &"upgrade", "id": id, "times": int(taken[id]), "card": card, "poster": CardChoiceScreen.poster_of(id)})
	var shows_drum := drum != null and drum.is_enabled()
	if shows_drum:
		if drum.drum.own_chamber() != ModuleDb.NONE:
			_items.append(_chamber_item(drum.drum, Drum.OWN, 0))
		var places := drum.drum.slots()
		for index in places.size():
			_items.append(_chamber_item(drum.drum, places[index].place, index + 1))
		if drum.rewards():
			for id in drum.drum.module_ids():
				_augments.append(Strings.quoted(ModuleDb.get_def(id).title))
	var shows_slots := shows_drum and drum.rewards()
	if shows_slots:
		for index in drum.trophy_slots().size():
			_items.append(_slot_item(drum.trophy_slot(index), index))
			var trophy := ModuleDb.get_def(_items[-1]["id"])
			if trophy != null:
				_trophies.append(Strings.quoted(trophy.title))
	for item in _items:
		var card: Dictionary = item["card"]
		BUILD.mark(card, run, drum.drum if shows_drum else null)
	_fill_styles(run)
	_fill_cards()
	_own_box.visible = _own.get_child_count() > 0
	_drum_box.visible = shows_drum
	var price := drum.flash_price() if shows_drum else 0.0
	_shot_price.text = OVERCLOCK.flash_note(price)
	_shot_price.visible = price > 0.0
	_slots_box.visible = shows_slots
	_tasks.text = tasks_text(TeacherTasks.active())
	_tasks.visible = not _tasks.text.is_empty()
	_fill_steps(drum)
	_show_detail(-1)


func open() -> void:
	_keys.text = UiFocus.keys(KEYS_KEY)
	visible = true
	var first := _buttons[0] if not _buttons.is_empty() else _back
	first.grab_focus()
	if not _buttons.is_empty():
		_show_detail(0)


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func is_open() -> bool:
	return visible


## The screen's words as the pause's list said them (§8б.22): «Улучшения: «Карепин»
## ×2 · «Синапс»», «Аугментации: …» (the rewards' drum's modules); "" for none.
func taken_text() -> String:
	var names := PackedStringArray()
	for item in _items:
		if item["what"] == &"upgrade":
			var times := int(item["times"])
			names.append(Strings.fill(&"LIST_TIMES", {"card": item["card"]["title"], "times": times}))
	var lines := PackedStringArray()
	if not names.is_empty():
		lines.append(Strings.of(&"RUN_TAKEN_UPGRADES") % " · ".join(names))
	if not _augments.is_empty():
		lines.append(Strings.of(&"RUN_TAKEN_AUGMENTS") % " · ".join(_augments))
	if not _trophies.is_empty():
		lines.append("%s: %s" % [TROPHY.heading(), " · ".join(_trophies)])
	return "\n".join(lines)


## The upgrades shown as cards, in order.
func card_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for item in _items:
		if item["what"] == &"upgrade":
			out.append(item["id"])
	return out


## The card of upgrade `id` (null: none shown).
func card_button(id: StringName) -> Button:
	for index in _items.size():
		if _items[index]["what"] == &"upgrade" and _items[index]["id"] == id:
			return _buttons[index]
	return null


## The poster texture card `id` shows (null: its frame).
func card_poster(id: StringName) -> Texture2D:
	var button := card_button(id)
	var art := button.find_child("Art", true, false) as TextureRect if button != null else null
	return (art.texture as AtlasTexture).atlas if art != null and art.texture is AtlasTexture else null


## The chambers shown: [kind, module id] each, the run's own first, then the drum's places in order.
func chambers() -> Array[Array]:
	var out: Array[Array] = []
	for item in _items:
		if item["what"] == &"chamber":
			out.append([item["kind"], item["id"]])
	return out


## Task 55: the trophies' slots shown: [TrophySlots' state, trophy id] each, tier
## 1's boss's first.
func slots() -> Array[Array]:
	var out: Array[Array] = []
	for item in _items:
		if item["what"] == &"slot":
			out.append([TROPHY.state_of(item["info"]), item["id"]])
	return out


## The item shown large ("" none): its id.
func shown_id() -> StringName:
	return _items[_shown]["id"] if _shown >= 0 else &""


## All the words on the screen (for tests).
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		if (node as Label).is_visible_in_tree():
			parts.append((node as Label).text)
	return "\n".join(parts)


## §8л.12: the teacher's tasks under way as the screen lists them, under their title; "" with none.
static func tasks_text(active: Array) -> String:
	if active.is_empty():
		return ""
	var lines := PackedStringArray([Strings.of(TASKS_KEY)])
	for task: Dictionary in active:
		lines.append(TASK_LINE % SHOP_KIT.task_line(task))
	return "\n".join(lines)


## What a chamber of `drum` is drawn as (DrumWidget.dial_kind's way).
static func chamber_kind(drum: Drum, chamber: int) -> StringName:
	if drum.module_at(chamber) == ModuleDb.NONE:
		return ChamberIcon.EMPTY
	return ChamberIcon.PASSIVE if drum.is_passive_chamber(chamber) else ChamberIcon.ACTIVE


## The ids of `taken` (times > 0) in the catalog's order, the teacher's perks last
## (Upgrades.list_text's).
static func _upgrade_order(taken: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in StyleCards.all_ids() + TeacherTasks.PERKS:
		if int(taken.get(id, 0)) > 0 and not out.has(id):
			out.append(id)
	return out


## `chamber` of `drum` as an item, its `number` among the places (0: the run's own).
static func _chamber_item(drum: Drum, chamber: int, number: int) -> Dictionary:
	var kind := chamber_kind(drum, chamber)
	var id := drum.module_at(chamber)
	var level := LEVEL.chamber_level(drum, chamber)
	var card := _module_card(id, kind, level, drum)
	card["overclocked"] = drum.is_overclocked_chamber(chamber)
	if MUTE.is_mute(drum, chamber):
		card["muted"] = true
	if level > 0:
		card["level"] = level
	return {"what": &"chamber", "id": id, "kind": kind, "number": number, "card": card, "poster": null,
		"flashed": drum.flashed_of(id)}


## A chamber's card for the large view: its module's (as the augments' choice
## shows it) or the chamber's own words. No chamber holds a trophy (§8яф.2: its
## card is its slot's, _slot_item). Task 67: its line at the module's `level` (0 none) in `drum`.
static func _module_card(id: StringName, kind: StringName, level: int = 0, drum: Drum = null) -> Dictionary:
	var def := ModuleDb.get_def(id)
	if def == null:
		return {"id": id, "kind": CardKind.UPGRADE, "title": Strings.of(EMPTY_KEY), "line": "", "note": ""}
	var frame_kind := CardKind.PASSIVE if def.passive else CardKind.ACTIVE
	return {"id": id, "kind": frame_kind, "title": def.title, "line": LINES.augment_line(id, level, drum)}


func _fill_styles(run: RunState) -> void:
	for child in _styles.get_children():
		_styles.remove_child(child)
		child.queue_free()
	_styles.visible = run != null and Styles.on()
	if not _styles.visible:
		return
	var counts := Styles.count(run.cards_taken)
	var lead := Styles.leading(run)
	for style in Styles.ORDER:
		var taken := int(counts.get(style, 0))
		var text := "%s %d" % [Styles.name_of(style), taken] if taken >= Styles.STEP else "%s %d/%d" % [Styles.name_of(style), taken, Styles.STEP]
		var rung := StyleCards.rung_of(style) if CardMarks.step() >= 2 else &""
		if rung != &"" and int(run.upgrades.get(rung, 0)) > 0:
			text += "  ·  " + Strings.of(RUNG_KEY) % Upgrades.title_of(rung)
		var lit := style == lead
		var plate := PanelContainer.new()
		plate.name = "Style_%s" % style
		plate.add_theme_stylebox_override(&"panel", UiStyle.chip_box(KIT.INK_HEAD if lit else KIT.PAPER_DIM))
		plate.add_child(KIT.ink_label(text, UiStyle.FONT_BODY, KIT.PAPER if lit else KIT.PAPER_DIM))
		_styles.add_child(plate)


## Task 55: slot `index` as an item - at rest (the pause stands the game still: no
## pause's filling), a held one's card its trophy's.
static func _slot_item(info: Dictionary, index: int) -> Dictionary:
	var shown := info.duplicate()
	shown["ready"] = 1.0
	var id := StringName(shown.get("id", &""))
	var def := ModuleDb.get_def(id)
	var title := RunStatsView.word_of(SLOT_TITLE_KEY)
	var card := {"id": id, "kind": CardKind.ELITE, "title": title % (index + 1) if title.contains("%d") else title, "line": "", "note": ""}
	if def != null:
		card["title"] = def.title
		card["line"] = LINES.augment_line(id)
		card["note"] = Strings.of(TROPHY_NOTE_KEY)
	else:
		card["line"] = RunStatsView.word_of(SLOT_LOCKED_LINE_KEY if bool(shown.get("locked", true)) else SLOT_EMPTY_LINE_KEY)
	return {"what": &"slot", "id": id, "slot": index, "info": shown, "card": card, "poster": null}


func _fill_cards() -> void:
	for container: Container in [_grid, _own, _drum, _slots]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()
	_buttons.clear()
	for index in _items.size():
		var item := _items[index]
		var button: Button
		var holder: Container = _grid
		match item["what"]:
			&"upgrade":
				button = SMALL_CARD.build("Card_%s" % item["id"], item["card"], int(item["times"]), ART_WIDTH)
			&"slot":
				button = _slot_cell(item)
				holder = _slots
			_:
				button = _chamber_cell(item)
				holder = _own if item["number"] == 0 else _drum
		button.focus_entered.connect(_show_detail.bind(index))
		UiFocus.hover(button)
		holder.add_child(button)
		_buttons.append(button)
	_none.visible = card_ids().is_empty()
	_scroll.visible = not _none.visible


## A chamber: its icon as the dial draws it, its module's name.
func _chamber_cell(item: Dictionary) -> Button:
	var button := SMALL_CARD.bare("Chamber_%d" % item["number"], Vector2(CHAMBER_WIDTH, CELL_HEIGHT))
	var column := button.get_child(0) as VBoxContainer
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(CHAMBER_WIDTH, CHAMBER_ICON)
	column.add_child(holder)
	var icon := ChamberIcon.new()
	icon.name = "Icon"
	icon.kind = item["kind"]
	icon.id = ChamberIcon.icon_of(item["kind"], item["id"])
	icon.small = true
	icon.glow = 0.4
	icon.custom_minimum_size = Vector2.ONE * CHAMBER_ICON
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(icon)
	if bool(item["card"].get("overclocked", false)):
		# §8яу.6: a «перепрошитый» one's toothed edge of static round its icon.
		var edge := OVERCLOCK.Edge.new()
		edge.name = "Overclock"
		edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.add_child(edge)
	if item["flashed"] > 0:
		# Its whole cell in static, as its card in the choice: the letters of its icon and its level stay clear.
		OVERCLOCK.style_card(button)
	if (item["card"] as Dictionary).has("muted"):
		MUTE.cover(icon)
	# Its module's level - the marks under the icon, clear of a passive one's letters.
	var level_info := LEVEL.info(item["card"])
	if not level_info.is_empty():
		var pips := SMALL_CARD.pips(level_info)
		pips.custom_minimum_size.y = PIPS_ROW
		column.add_child(pips)
	var def := ModuleDb.get_def(item["id"])
	var words := KIT.ink_label(def.title if def != null else "", UiStyle.FONT_SMALL - 3, KIT.PAPER)
	words.name = "Name"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = SMALL_CARD.NAME_LINES
	words.add_theme_constant_override(&"line_spacing", SMALL_CARD.NAME_LINE_GAP)
	words.custom_minimum_size.x = CHAMBER_WIDTH - 8.0
	# No word broken (task 50: «Гиперболоид» was «Гиперболои / д»): its letters smaller.
	UiStyle.fit_words(words, CHAMBER_WIDTH - 12.0, CardChoiceScreen.NAME_FONT_MIN)
	column.add_child(words)
	return button


## Task 55: a trophy's slot - its socket as the HUD's drum draws it, its trophy's
## name under it (an empty or a closed one's word, dim).
func _slot_cell(item: Dictionary) -> Button:
	var button := SMALL_CARD.bare("Slot_%d" % int(item["slot"]), Vector2(SLOT_WIDTH, CELL_HEIGHT))
	var column := button.get_child(0) as VBoxContainer
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(SLOT_WIDTH, CHAMBER_ICON)
	column.add_child(holder)
	var view := TROPHY.View.new()
	view.name = "Socket"
	view.info = item["info"]
	view.custom_minimum_size = Vector2.ONE * SLOT_ICON
	holder.add_child(view)
	var def := ModuleDb.get_def(item["id"])
	var text := def.title if def != null else RunStatsView.word_of(SLOT_LOCKED_KEY if TROPHY.state_of(item["info"]) == TROPHY.LOCKED else SLOT_EMPTY_KEY)
	var words := KIT.ink_label(text, UiStyle.FONT_SMALL - 3, KIT.PAPER if def != null else KIT.PAPER_DIM)
	words.name = "Name"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = SMALL_CARD.NAME_LINES
	words.custom_minimum_size.x = SLOT_WIDTH - 4.0
	UiStyle.fit_words(words, SLOT_WIDTH - 8.0, SLOT_FONT_MIN, true)
	column.add_child(words)
	return button


## Task 55: a slot large - a held one its trophy's card (the gear, its icon in it,
## its name, its line, its note); an empty or a closed one its socket, its tier,
## what it waits for.
func _show_slot(item: Dictionary) -> void:
	var card: Dictionary = item["card"]
	var title: String = card["title"]
	var holder := _detail_holder()
	var art := TROPHY.texture_of(item["id"], "")
	var held := ModuleDb.get_def(item["id"]) != null
	if held:
		var frame := _detail_frame(holder, CardKind.ELITE)
		if art != null:
			frame.add_child(CardChoiceScreen.trophy_icon(art, DETAIL_FRAME))
	else:
		var view := TROPHY.View.new()
		view.info = item["info"]
		view.custom_minimum_size = Vector2.ONE * DETAIL_FRAME * 0.6
		holder.add_child(view)
	_detail.add_child(_words(Strings.quoted(title) if held else title, UiStyle.FONT_HEADING - 4, KIT.INK_HEAD))
	_detail_line(card)
	_detail.add_child(_words(str(card.get("note", "")), UiStyle.FONT_SMALL, KIT.PAPER_DIM))
	_detail_words(card)


## The centre of the large view's art, added to it.
func _detail_holder() -> CenterContainer:
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.add_child(holder)
	return holder


## A large frame of `kind` in its own box, centred in `holder`.
func _detail_frame(holder: CenterContainer, kind: StringName) -> CardFrame:
	var box := Control.new()
	box.custom_minimum_size = Vector2.ONE * DETAIL_FRAME
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)
	var frame := SMALL_CARD.frame(kind, DETAIL_FRAME, box.custom_minimum_size, "")
	box.add_child(frame)
	return frame


## The card's line in the large view.
func _detail_line(card: Dictionary) -> void:
	var line := _words(CardChoiceScreen.typeset(str(card.get("line", ""))), UiStyle.FONT_SMALL, KIT.PAPER)
	line.name = "Line"
	CARD_POSTER.fit_lines(line, DETAIL_WIDTH, DETAIL_LINES, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - 4)
	_detail.add_child(line)


## The card's words at the foot of the large view.
func _detail_words(card: Dictionary) -> void:
	if card.has("words"):
		var said: Dictionary = card["words"]
		_detail.add_child(WORDS.row(said, KIT.PAPER))


## The item `index` large on the right (-1: none).
func _show_detail(index: int) -> void:
	_shown = index
	for child in _detail.get_children():
		_detail.remove_child(child)
		child.queue_free()
	if index < 0 or index >= _items.size():
		return
	var item := _items[index]
	if item["what"] == &"slot":
		_show_slot(item)
		return
	var card: Dictionary = item["card"]
	var title: String = card["title"]
	var holder := _detail_holder()
	var poster: Texture2D = item["poster"]
	if poster != null:
		holder.add_child(CARD_POSTER.poster(poster, Strings.quoted(title), CardChoiceScreen.slogan_of(item["id"])))
	else:
		var frame := _detail_frame(holder, card["kind"])
		frame.overclocked = bool(card.get("overclocked", false)) or item.get("flashed", 0) > 0
		if item["what"] == &"upgrade":
			_detail_title(frame, card)
		else:
			_detail_chamber(frame, item)
	_detail_level(item)
	_detail_line(card)
	_detail_notes(item)
	_detail_words(card)


## As the choice of cards: an upgrade with no poster its name in its frame.
func _detail_title(frame: CardFrame, card: Dictionary) -> void:
	var title: String = card["title"]
	var inside := KIT.ink_label(Strings.quoted(title), UiStyle.FONT_BODY, KIT.PAPER)
	inside.name = "Title"
	inside.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inside.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiStyle.fit_words(inside, CardChoiceScreen.NAME_WIDTH, CardChoiceScreen.NAME_FONT_MIN)
	inside.size = Vector2(CardChoiceScreen.NAME_WIDTH, DETAIL_FRAME * 0.6)
	inside.position = (frame.size - inside.size) * 0.5
	frame.add_child(inside)


## A chamber: its icon in the frame; a module's name under it in «», an empty one's words plain.
func _detail_chamber(frame: CardFrame, item: Dictionary) -> void:
	var card: Dictionary = item["card"]
	var title: String = card["title"]
	var kind: StringName = item["kind"]
	var icon_id := ChamberIcon.icon_of(kind, item["id"])
	if icon_id != &"":
		var icon := ChamberIcon.new()
		icon.kind = kind
		icon.id = icon_id
		icon.glow = 0.5
		icon.size = Vector2.ONE * DETAIL_FRAME * CardChoiceScreen.ICON_SHARE
		icon.position = (frame.size - icon.size) * 0.5
		frame.add_child(icon)
		if card.has("muted"):
			MUTE.cover(icon)
	var named := ModuleDb.get_def(item["id"]) != null
	_detail.add_child(_words(Strings.quoted(title) if named else title, UiStyle.FONT_HEADING - 4, KIT.INK_HEAD))


## Under the line: «перепрошит», the note (a chamber's, a teacher's perk's) and the style.
func _detail_notes(item: Dictionary) -> void:
	var card: Dictionary = item["card"]
	var note := CardChoiceScreen.note_of(card) if item["what"] == &"chamber" or card.get("teacher", false) else ""
	if bool(card.get("overclocked", false)):
		# §8яу.6: «перепрошит: …» under it, as on the card it came on.
		var tag := _words(CardChoiceScreen.typeset(OVERCLOCK.note(DrumController.overclock_price())), UiStyle.FONT_SMALL, OVERCLOCK.NOTE_COLOR)
		tag.name = "Overclock"
		_detail.add_child(tag)
	var flashed: int = item.get("flashed", 0)
	if flashed > 0:
		var flash_tag := _words(CardChoiceScreen.typeset(OVERCLOCK.flash_note(OVERCLOCK.flash_price(flashed))), UiStyle.FONT_SMALL, OVERCLOCK.NOTE_COLOR)
		flash_tag.name = "Flashed"
		_detail.add_child(flash_tag)
	if card.has("muted"):
		_detail.add_child(_words(Strings.of(MUTED_KEY), UiStyle.FONT_SMALL, KIT.PAPER))
	var style := Styles.style_of(item["id"])
	var under := PackedStringArray()
	if not note.is_empty():
		under.append(note)
	if Styles.on() and style != &"":
		under.append(Styles.name_of(style))
	if not under.is_empty():
		_detail.add_child(_words("  ·  ".join(under), UiStyle.FONT_SMALL, Palette.ALLY if card.get("teacher", false) else KIT.PAPER_DIM))


## Task 67: under a card's name in the large view, its level's marks and «ур. N».
func _detail_level(item: Dictionary) -> void:
	var level_info := LEVEL.info(item["card"], int(item.get("times", 0)))
	if not level_info.is_empty():
		_detail.add_child(CardChoiceScreen.level_block(level_info, KIT.PAPER, KIT.PAPER_DIM))


func _words(text: String, font_size: int, color: Color) -> Label:
	var label := KIT.ink_label(text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = DETAIL_WIDTH
	label.visible = not text.is_empty()
	return label


func _heading(key: StringName) -> Label:
	return KIT.ink_label(Strings.of(key), UiStyle.FONT_BODY + 2, KIT.INK_HEAD)


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = MARGIN.x
	panel.offset_top = MARGIN.y
	panel.offset_right = -MARGIN.x
	panel.offset_bottom = -MARGIN.y
	panel.add_theme_stylebox_override(&"panel", KIT.panel_box())
	add_child(panel)
	var margin := UiStyle.margin(PAD)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	margin.add_child(column)
	_build_head(column)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 30)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	_build_cards_side(body)
	_build_detail_side(body)
	var bottom := KIT.back_row(column, close)
	_back = bottom.get_node(^"Back") as Button
	_keys = bottom.get_node(^"Keys") as Label


## The title and the run's styles beside it.
func _build_head(column: VBoxContainer) -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 28)
	column.add_child(head)
	head.add_child(KIT.ink_label(Strings.of(TITLE_KEY), UiStyle.FONT_HEADING + 8, KIT.INK_HEAD, true))
	_styles = HBoxContainer.new()
	_styles.name = "Styles"
	_styles.add_theme_constant_override(&"separation", 12)
	_styles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_styles)


## The left side: the upgrades taken, the drum and the steps.
func _build_cards_side(body: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.add_theme_constant_override(&"separation", 10)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(left)
	left.add_child(_heading(UPGRADES_KEY))
	_none = KIT.ink_label(Strings.of(NONE_KEY), UiStyle.FONT_BODY, KIT.PAPER_DIM)
	_none.name = "None"
	left.add_child(_none)
	_scroll = ScrollContainer.new()
	_scroll.name = "Cards"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	_scroll.custom_minimum_size.y = GRID_ROWS * SMALL_CARD.size_of(ART_WIDTH).y + CARD_GAP
	left.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.name = "Grid"
	_grid.columns = CARD_COLUMNS
	_grid.add_theme_constant_override(&"h_separation", CARD_GAP)
	_grid.add_theme_constant_override(&"v_separation", CARD_GAP)
	_scroll.add_child(_grid)
	left.add_child(_drum_band())
	left.add_child(_steps_band())


## The right side: the item shown large and the teacher's tasks.
func _build_detail_side(body: HBoxContainer) -> void:
	var right := VBoxContainer.new()
	right.add_theme_constant_override(&"separation", 18)
	right.custom_minimum_size.x = DETAIL_WIDTH
	body.add_child(right)
	_detail = VBoxContainer.new()
	_detail.name = "Detail"
	_detail.add_theme_constant_override(&"separation", 10)
	right.add_child(_detail)
	_tasks = KIT.ink_label("", UiStyle.FONT_SMALL, Palette.ALLY)
	_tasks.name = "Tasks"
	_tasks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tasks.custom_minimum_size.x = DETAIL_WIDTH
	right.add_child(_tasks)


## The run's own chamber, the drum's places and the trophies' slots (task 55), a group each.
func _drum_band() -> HBoxContainer:
	var band := HBoxContainer.new()
	band.name = "DrumBand"
	band.add_theme_constant_override(&"separation", SLOTS_GAP)
	_own = _group("Own")
	_own_box = _boxed(band, Strings.of(OWN_KEY), _own)
	_drum = _group("Drum")
	_drum_box = _boxed(band, Strings.of(DRUM_KEY), _drum)
	_shot_price = KIT.ink_label("", UiStyle.FONT_SMALL, OVERCLOCK.NOTE_COLOR)
	_shot_price.name = "ShotPrice"
	_drum_box.get_child(0).add_child(_shot_price)
	_slots = _group("Slots")
	_slots_box = _boxed(band, TROPHY.heading(), _slots)
	_slots_box.name = "Trophies"
	return band


## A row of cells.
static func _group(node_name: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = node_name
	row.add_theme_constant_override(&"separation", CELLS_GAP)
	return row


## `row` under a line with its `heading`, put into `band`.
static func _boxed(band: HBoxContainer, heading: String, row: HBoxContainer) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 10)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", HEADING_GAP)
	line.add_child(KIT.ink_label(heading, UiStyle.FONT_BODY + 2, KIT.INK_HEAD))
	box.add_child(line)
	box.add_child(row)
	band.add_child(box)
	return box


## Task 58: the ladder's steps - their title, a grid of the four, the note.
func _steps_band() -> VBoxContainer:
	_steps_box = VBoxContainer.new()
	_steps_box.name = "Steps"
	_steps_box.add_theme_constant_override(&"separation", 6)
	_steps_box.visible = false
	_steps_title = KIT.ink_label("", UiStyle.FONT_BODY + 2, KIT.INK_HEAD)
	_steps_box.add_child(_steps_title)
	_steps = GridContainer.new()
	_steps.columns = STEP_COLUMNS
	_steps.add_theme_constant_override(&"h_separation", 24)
	_steps.add_theme_constant_override(&"v_separation", 6)
	_steps_box.add_child(_steps)
	_steps_note = KIT.ink_label("", STEP_FONT, KIT.PAPER_DIM)
	_steps_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_steps_box.add_child(_steps_note)
	return _steps_box


## The table's lines now, title first, note last ([]: no ladder, or psychosis not shown).
func step_lines() -> Array[String]:
	var out: Array[String] = []
	if _steps_box == null or not _steps_box.visible:
		return out
	out.append(_steps_title.text)
	for row in _steps.get_children():
		out.append((row as Label).text)
	out.append(_steps_note.text)
	return out


## The table filled: the ladder's lines, the steps acting now bright.
func _fill_steps(drum: DrumController) -> void:
	for row in _steps.get_children():
		_steps.remove_child(row)
		row.queue_free()
	var ladder := PsychosisBar.ladder_of(get_tree()) if is_inside_tree() else null
	var shown := drum != null and drum.is_enabled() and drum.psychosis_shown() and PsychosisBar.ladder_on(ladder)
	_steps_box.visible = shown
	_scroll.custom_minimum_size.y = (STEPS_GRID_ROWS if shown else GRID_ROWS) * SMALL_CARD.size_of(ART_WIDTH).y + CARD_GAP
	if not shown:
		return
	var lines: Array[String] = LADDER.table_lines()
	var acting := PsychosisBar.step_of(ladder)
	_steps_title.text = lines[0]
	_steps_note.text = lines[-1] if lines.size() > 2 else ""
	for i in range(1, lines.size() - 1):
		var row := KIT.ink_label(lines[i], STEP_FONT, KIT.PAPER if i <= acting else KIT.PAPER_DIM)
		row.name = "Step%d" % i
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.custom_minimum_size.x = 200.0
		_steps.add_child(row)

