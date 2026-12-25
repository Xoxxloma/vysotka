## Task 47.3 (the author, 11 Dec: «показывать текущую прокачку, какие карточки уже
## есть в наличии… оформить карточки красиво (благо у нас уже почти все
## отрисованы)»; design.md §8б.22, §8н.3): the pause's «Прокачка».
## - On top the styles' paths (Styles: the cards of each taken, «Стрелок 2/3»,
##   the leading one lit; its rung's name once the rung is taken).
## - The run's upgrades as cards in the catalog's order (Upgrades.list_text's):
##   an upgrade's poster (its art over the band, CardChoiceScreen's posters), a
##   card with none its frame with its name's first letter; «×N» on one taken
##   again; its name under it.
## - The drum: its chambers in order, each its module's icon as on the HUD's dial
##   (ChamberIcon: an active one the hero's teal); a «перепрошитый» one the
##   overclock's toothed edge of static (§8яу.6), its large view the card's.
## - Task 67 (the cards' levels, in place of the copies' «×N» and the rarity's
##   stamps): each card's level - its marks ●●○ on a dark plate at its small card's
##   foot (LevelPips; a level over this run's ceiling a barred square), the marks and
##   «ур. N» under its name in the large view (CardLevel: Upgrades.card's "level", the
##   old cards' copies and rarity till the core lands); a chamber's module its own
##   marks under its icon (CardLevel.chamber_level).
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
const SLOT_WIDTH := 84.0
const SLOT_FONT_MIN := 11
const SLOTS_GAP := 16
const OVERCLOCK := preload("res://ui/overclock_look.gd")
const MUTE := preload("res://ui/mute_look.gd")
## Task 67: the level's marks; a small card's (their radius, their plate's inset), a
## chamber's under its icon.
const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
## An augment's card line by its level and in the wheel's mode.
const LINES := preload("res://drum/module_lines.gd")
const SMALL_PIP := 4.5
const PIPS_INSET := 4.0
## Task 58: the ladder's table (its words the ladder's: drum/psychosis_ladder.gd).
const LADDER := preload("res://drum/psychosis_ladder.gd")
const STEP_COLUMNS := 2
const STEP_FONT := UiStyle.FONT_SMALL - 3
const STEPS_GRID_ROWS := 1
const TIMES := "×%d"
const MARGIN := Vector2(40.0, 30.0)
const PAD := 24
## A small card: its art's box (a poster's top over its band: 2:3 less the band),
## its frame's size, its name's lines.
const ART_SIZE := Vector2(110.0, 138.0)
const FRAME_SIZE := 96.0
const NAME_LINES := 2
## Task 53: no word of a small card's name wider than its box less this - a wider
## one's letters smaller («Техника безопасности»: 112 px of 110 at the name's size
## was broken in the middle and its end cut by NAME_LINES); the names that fitted
## keep their size.
const NAME_SLACK := 1.0
const CARD_GAP := 12
const GRID_ROWS := 2
const CARD_COLUMNS := 8
## A drum's chamber: its icon, its cell's width.
const CHAMBER_ICON := 56.0
const CHAMBER_WIDTH := 100.0
## A chamber's and a slot's cell: its icon, the gap and a name of two lines clear of the
## focus's rim (the final pass of task 55: «привод» stood on the rim at 52).
const CELL_HEIGHT := CHAMBER_ICON + 60.0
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
## "times" (upgrades), "kind" (ChamberIcon's, chambers), "card" (CardChoiceScreen's
## dictionary: an upgrade's "rarity", a chamber's "overclocked"), "poster" (a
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
var _drum_title: Label
var _drum: HBoxContainer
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
		for chamber in drum.drum.chamber_count():
			var kind := chamber_kind(drum.drum, chamber)
			var id := drum.drum.module_at(chamber)
			var level := LEVEL.chamber_level(drum.drum, chamber)
			var card := _module_card(id, kind, level)
			card["overclocked"] = drum.drum.is_overclocked_chamber(chamber)
			if MUTE.is_mute(drum.drum, chamber):
				card["muted"] = true
			if level > 0:
				card["level"] = level
			_items.append({"what": &"chamber", "id": id, "kind": kind, "card": card, "poster": null})
			var def := ModuleDb.get_def(id)
			if drum.rewards() and def != null:
				_augments.append("«%s»%s" % [def.title, Strings.of(&"RUN_TAKEN_PASSIVE") if def.passive else ""])
	var shows_slots := shows_drum and drum.rewards()
	if shows_slots:
		for index in drum.trophy_slots().size():
			_items.append(_slot_item(drum.trophy_slot(index), index))
			var trophy := ModuleDb.get_def(_items[-1]["id"])
			if trophy != null:
				_trophies.append("«%s»" % trophy.title)
	_fill_styles(run)
	_fill_cards()
	_drum_title.visible = shows_drum
	_drum.visible = shows_drum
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
			names.append("«%s»%s" % [item["card"]["title"], " " + TIMES % times if times > 1 else ""])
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


## The drum's chambers shown: [kind, module id] each, in order.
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


## A chamber's card for the large view: its module's (as the augments' choice
## shows it) or the chamber's own words. No chamber holds a trophy (§8яф.2: its
## card is its slot's, _slot_item). Task 67: its line at the module's `level` (0 none).
static func _module_card(id: StringName, kind: StringName, level: int = 0) -> Dictionary:
	var def := ModuleDb.get_def(id)
	if def == null:
		return {"id": id, "kind": CardKind.UPGRADE, "title": Strings.of(EMPTY_KEY), "line": "", "note": ""}
	var frame_kind := CardKind.PASSIVE if def.passive else CardKind.ACTIVE
	return {"id": id, "kind": frame_kind, "title": def.title, "line": LINES.augment_line(id, level)}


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
	for container: Container in [_grid, _drum, _slots]:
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
				button = _small_card(item)
			&"slot":
				button = _slot_cell(item)
				holder = _slots
			_:
				button = _chamber_cell(item)
				holder = _drum
		button.focus_entered.connect(_show_detail.bind(index))
		UiFocus.hover(button)
		holder.add_child(button)
		_buttons.append(button)
	_none.visible = card_ids().is_empty()
	_scroll.visible = not _none.visible


## A small card: its art (a poster's top, or a frame with its name's first
## letter), «×N», its name under it.
func _small_card(item: Dictionary) -> Button:
	var button := _card_button("Card_%s" % item["id"], Vector2(ART_SIZE.x, ART_SIZE.y + 50.0))
	var column := button.get_child(0) as VBoxContainer
	var art_box := Control.new()
	art_box.custom_minimum_size = ART_SIZE
	art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(art_box)
	var poster: Texture2D = item["poster"]
	if poster != null:
		var top := AtlasTexture.new()
		top.atlas = poster
		top.region = Rect2(0.0, 0.0, poster.get_width(), poster.get_height() * (1.0 - CARD_POSTER.BAND))
		var art := TextureRect.new()
		art.name = "Art"
		art.texture = top
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art_box.add_child(art)
	else:
		var title := String(item["card"]["title"])
		art_box.add_child(_frame(item["card"]["kind"], FRAME_SIZE, ART_SIZE, title.left(1).to_upper()))
	_small_level(art_box, LEVEL.info(item["card"], int(item["times"])))
	var name_label := KIT.ink_label(String(item["card"]["title"]), UiStyle.FONT_SMALL - 2, KIT.PAPER)
	name_label.name = "Name"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = NAME_LINES
	name_label.custom_minimum_size.x = ART_SIZE.x
	CardChoiceScreen.fit_words(name_label, ART_SIZE.x - NAME_SLACK)
	column.add_child(name_label)
	return button


## Task 67: the level's marks of `level_info` on a small card's art, at its foot on a
## dark plate (the poster's light under them); none for a card with no level.
func _small_level(art_box: Control, level_info: Dictionary) -> void:
	if level_info.is_empty():
		return
	var plate := PanelContainer.new()
	plate.name = "Level"
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiStyle.chip_box(KIT.PAPER_DIM)
	box.bg_color = Color(UiStyle.COLOR_PANEL, 0.88)
	box.set_content_margin_all(3.0)
	plate.add_theme_stylebox_override(&"panel", box)
	plate.add_child(_pips(level_info, SMALL_PIP))
	art_box.add_child(plate)
	# Its size by the marks' own (a container's minimum settles a frame later).
	var inner := Vector2(PIPS.width_of(int(level_info["top"]), SMALL_PIP) + 2.0, SMALL_PIP * 2.0 + 2.0)
	plate.size = inner + Vector2.ONE * 6.0
	plate.position = Vector2(PIPS_INSET, ART_SIZE.y - plate.size.y - PIPS_INSET)


## The marks of `level_info`, `radius` each, the held ones in the paper's cream.
static func _pips(level_info: Dictionary, radius: float) -> Control:
	var pips: PIPS = PIPS.new()
	pips.name = "Pips"
	pips.radius = radius
	pips.top = int(level_info["top"])
	pips.held = int(level_info["from"])
	pips.level = int(level_info["level"])
	pips.cap = int(level_info["cap"])
	pips.ink = KIT.PAPER
	return pips


## A chamber of the drum: its icon as the dial draws it, its module's name.
func _chamber_cell(item: Dictionary) -> Button:
	var button := _card_button("Chamber_%d" % _drum.get_child_count(), Vector2(CHAMBER_WIDTH, CELL_HEIGHT))
	var column := button.get_child(0) as VBoxContainer
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(CHAMBER_WIDTH, CHAMBER_ICON + 6.0)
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
	if (item["card"] as Dictionary).has("muted"):
		MUTE.cover(icon)
	# Task 67: its module's level - the marks at the icon's foot, on the chamber's own dark.
	var level_info := LEVEL.info(item["card"])
	if not level_info.is_empty():
		var pips := _pips(level_info, SMALL_PIP)
		icon.add_child(pips)
		pips.size = pips.get_combined_minimum_size()
		pips.position = Vector2((CHAMBER_ICON - pips.size.x) * 0.5, CHAMBER_ICON - pips.size.y * 0.5)
	var def := ModuleDb.get_def(item["id"])
	var words := KIT.ink_label(def.title if def != null else "", UiStyle.FONT_SMALL - 3, KIT.PAPER)
	words.name = "Name"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.max_lines_visible = NAME_LINES
	words.custom_minimum_size.x = CHAMBER_WIDTH - 8.0
	# No word broken (task 50: «Гиперболоид» was «Гиперболои / д»): its letters smaller.
	CardChoiceScreen.fit_words(words, CHAMBER_WIDTH - 12.0)
	column.add_child(words)
	return button


## Task 55: a trophy's slot - its socket as the HUD's drum draws it, its trophy's
## name under it (an empty or a closed one's word, dim).
func _slot_cell(item: Dictionary) -> Button:
	var button := _card_button("Slot_%d" % int(item["slot"]), Vector2(SLOT_WIDTH, CELL_HEIGHT))
	var column := button.get_child(0) as VBoxContainer
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(SLOT_WIDTH, CHAMBER_ICON + 6.0)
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
	words.max_lines_visible = NAME_LINES
	words.custom_minimum_size.x = SLOT_WIDTH - 4.0
	fit_slot_name(words, SLOT_WIDTH - 8.0)
	column.add_child(words)
	return button


## No word of a slot's name wider than `width`: its letters smaller, down to
## SLOT_FONT_MIN («Термоконтур» in a slot's narrow cell).
static func fit_slot_name(label: Label, width: float) -> void:
	var font := label.get_theme_font(&"font")
	var size := label.get_theme_font_size(&"font_size")
	for word in label.text.replace("-", "- ").split(" ", false):
		while size > SLOT_FONT_MIN and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			size -= 1
	label.add_theme_font_size_override(&"font_size", size)


## Task 55: a slot large - a held one its trophy's card (the gear, its icon in it,
## its name, its line, its note); an empty or a closed one its socket, its tier,
## what it waits for.
func _show_slot(item: Dictionary) -> void:
	var card: Dictionary = item["card"]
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
	_detail.add_child(_words(CardChoiceScreen.TITLE_FORMAT % card["title"] if held else String(card["title"]), UiStyle.FONT_HEADING - 4, KIT.INK_HEAD))
	_detail_line(card)
	_detail.add_child(_words(str(card.get("note", "")), UiStyle.FONT_SMALL, KIT.PAPER_DIM))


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
	var frame := _frame(kind, DETAIL_FRAME, box.custom_minimum_size, "")
	box.add_child(frame)
	return frame


## The card's line in the large view.
func _detail_line(card: Dictionary) -> void:
	var line := _words(CardChoiceScreen.typeset(str(card.get("line", ""))), UiStyle.FONT_SMALL, KIT.PAPER)
	line.name = "Line"
	CARD_POSTER.fit_lines(line, DETAIL_WIDTH, DETAIL_LINES, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - 4)
	_detail.add_child(line)


func _card_button(node_name: String, size_px: Vector2) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size = size_px + Vector2(8.0, 8.0)
	button.focus_mode = Control.FOCUS_ALL
	var plain := UiStyle.panel_box(Color(0.0, 0.0, 0.0, 0.0), Color(1.0, 1.0, 1.0, 0.0), 0)
	var lit := UiStyle.panel_box(KIT.INK_HEAD, Color(KIT.INK_HEAD, 0.12), 2)
	for state: StringName in [&"normal", &"hover", &"disabled"]:
		button.add_theme_stylebox_override(state, plain)
	for state: StringName in [&"focus", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, lit)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 4.0
	column.offset_top = 4.0
	column.offset_right = -4.0
	column.offset_bottom = -4.0
	column.add_theme_constant_override(&"separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	return button


## A card's frame (CardFrame) of `kind`, `side` px, centred in `box`, `letters` in it.
func _frame(kind: StringName, side: float, box: Vector2, letters: String) -> CardFrame:
	var frame := CardFrame.new()
	frame.name = "Frame"
	frame.kind = kind
	frame.size = Vector2.ONE * side
	frame.position = (box - frame.size) * 0.5
	if not letters.is_empty():
		var mark := KIT.ink_label(letters, roundi(side * 0.42), KIT.PAPER, true)
		mark.name = "Mark"
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.size = frame.size
		frame.add_child(mark)
	return frame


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
	var holder := _detail_holder()
	var poster: Texture2D = item["poster"]
	if poster != null:
		holder.add_child(CARD_POSTER.poster(poster, CardChoiceScreen.TITLE_FORMAT % card["title"], CardChoiceScreen.slogan_of(item["id"])))
	else:
		var frame := _detail_frame(holder, card["kind"])
		frame.overclocked = bool(card.get("overclocked", false))
		if item["what"] == &"upgrade":
			_detail_title(frame, card)
		else:
			_detail_chamber(frame, item)
	_detail_level(item)
	_detail_line(card)
	_detail_notes(item)


## As the choice of cards: an upgrade with no poster its name in its frame.
func _detail_title(frame: CardFrame, card: Dictionary) -> void:
	var inside := KIT.ink_label(CardChoiceScreen.TITLE_FORMAT % card["title"], UiStyle.FONT_BODY, KIT.PAPER)
	inside.name = "Title"
	inside.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inside.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inside.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	CardChoiceScreen.fit_words(inside, CardChoiceScreen.NAME_WIDTH)
	inside.size = Vector2(CardChoiceScreen.NAME_WIDTH, DETAIL_FRAME * 0.6)
	inside.position = (frame.size - inside.size) * 0.5
	frame.add_child(inside)


## A chamber: its icon in the frame; a module's name under it in «», an empty one's words plain.
func _detail_chamber(frame: CardFrame, item: Dictionary) -> void:
	var card: Dictionary = item["card"]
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
	_detail.add_child(_words(CardChoiceScreen.TITLE_FORMAT % card["title"] if named else String(card["title"]), UiStyle.FONT_HEADING - 4, KIT.INK_HEAD))


## Under the line: «перепрошит», the note (a chamber's, a teacher's perk's) and the style.
func _detail_notes(item: Dictionary) -> void:
	var card: Dictionary = item["card"]
	var note := CardChoiceScreen.note_of(card) if item["what"] == &"chamber" or card.get("teacher", false) else ""
	if bool(card.get("overclocked", false)):
		# §8яу.6: «перепрошит: …» under it, as on the card it came on.
		var tag := _words(CardChoiceScreen.typeset(OVERCLOCK.note()), UiStyle.FONT_SMALL, OVERCLOCK.NOTE_COLOR)
		tag.name = "Overclock"
		_detail.add_child(tag)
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
	_scroll.custom_minimum_size.y = GRID_ROWS * (ART_SIZE.y + 58.0) + CARD_GAP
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


## The drum's chambers and, beside them, a group of their own, the trophies' slots (task 55).
func _drum_band() -> HBoxContainer:
	var band := HBoxContainer.new()
	band.name = "DrumBand"
	band.add_theme_constant_override(&"separation", SLOTS_GAP)
	var drum_box := VBoxContainer.new()
	drum_box.add_theme_constant_override(&"separation", 10)
	band.add_child(drum_box)
	_drum_title = _heading(DRUM_KEY)
	drum_box.add_child(_drum_title)
	_drum = HBoxContainer.new()
	_drum.name = "Drum"
	_drum.add_theme_constant_override(&"separation", 10)
	drum_box.add_child(_drum)
	_slots_box = VBoxContainer.new()
	_slots_box.name = "Trophies"
	_slots_box.add_theme_constant_override(&"separation", 10)
	band.add_child(_slots_box)
	_slots_box.add_child(KIT.ink_label(TROPHY.heading(), UiStyle.FONT_BODY + 2, KIT.INK_HEAD))
	_slots = HBoxContainer.new()
	_slots.name = "Slots"
	_slots.add_theme_constant_override(&"separation", 6)
	_slots_box.add_child(_slots)
	return band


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
	_scroll.custom_minimum_size.y = (STEPS_GRID_ROWS if shown else GRID_ROWS) * (ART_SIZE.y + 58.0) + CARD_GAP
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

