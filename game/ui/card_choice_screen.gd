## The choice of cards (rules §8б.21, task 8): an upgrade after every second
## fighting room (§8б.13), an augmentation from an elite (§8б.7, game-developer2).
## The game stands still. Each card: the frame of its kind (CardFrame) with the
## name in «ёлочки» inside, one line of effect under it; an augmentation says
## «активная» or «пассивная — занимает камору, осечка»; a teacher's perk «перк
## учителя» in ochre (§8л.12). An extra answer under the cards when the owner
## gives one («В ЛОМ», §8л: «Перебросить (1)»).
## Task 30 (the author's tasks/30_perks.md; the lead's slice A): an
## augmentation with its icon (ChamberIcon, the drum's own) wears it in its
## frame - an active one's teal, a passive one's dim white - and its name under
## the frame; a trophy keeps its name inside. Slice B: an upgrade is its poster
## (tools/art/upgrade_posters.py: art/ui/posters/<id>.jpg, 2:3, a plain cream
## band POSTER_BAND of it at the bottom) with its name and its slogan (the
## scriptwriter's, UPGRADE_<ID>_SLOGAN in strings.csv) set in that band, its
## line of effect under the poster.
##
## Keys: 1-N a card, X the extra answer; Space and Esc do nothing (§10.7: the
## dash by reflex; the choice is to be made) - but Esc (a pad's B) declines when
## the owner lets it (open's `can_leave`: the storekeeper's exchange, §8ш.3,
## task 30.1). The mouse, and a gamepad by focus and confirm. The keys are read
## in _input, ahead of the pause menu and the GUI.
##
## It knows no director: the owner opens it with open() and hears chosen(),
## extra_chosen() or left(); the screen closes itself on each. close() closes it
## from outside (the owner's offer ended past it).
class_name CardChoiceScreen
extends Control

## A card was chosen: its index in the cards given to open() and its "id".
signal chosen(index: int, id: StringName)
## The extra answer was chosen.
signal extra_chosen
## Esc where the owner lets the choice be declined: nothing chosen.
signal left

const NOTE_ACTIVE := &"CARD_ACTIVE"
const NOTE_PASSIVE := &"CARD_PASSIVE"
## Rules §8л.12 (task 17): an upgrade a task of the teacher's opened ("teacher": true).
const NOTE_TEACHER := &"CARD_TEACHER"
const TITLE_FORMAT := "«%s»"
const KEYS_TEXT := &"CARD_KEYS"
const KEYS_EXTRA_TEXT := "  ·  X — %s"
const KEYS_LEAVE_TEXT := &"CARD_KEYS_LEAVE"
## Tall enough for the longest card: five lines of effect («Рекуператор»), or two
## of effect and two of the kind under them («Встречный»), and a margin below.
const CARD_SIZE := Vector2(330.0, 500.0)
const CARD_MARGIN := 16.0
const CARD_MARGIN_BOTTOM := 28.0
const EMBLEM_SIZE := 200.0
## Task 30: an augmentation's icon in its frame, a share of the frame.
const ICON_SHARE := 0.56
## Slice B: the posters, their size on a card (2:3), their band's share (the
## tool's BAND), a poster card's size (its line of effect under the poster), the
## band's inks (a dark brown on the cream: no red) and type sizes; the name's
## size down to POSTER_NAME_MIN to fit.
const POSTER_DIR := "res://art/ui/posters/"
const POSTER_SIZE := Vector2(256.0, 384.0)
const POSTER_BAND := 0.16
const CARD_SIZE_POSTER := Vector2(330.0, 600.0)
## The effect's line under a poster: in this many lines, its font down to FONT_SMALL
## less LINE_SHRINK (task 44: «Нанорем»'s room cap made it six at FONT_SMALL).
const POSTER_LINES := 5
const LINE_SHRINK := 3
const POSTER_INK := Color(0.17, 0.12, 0.08)
const POSTER_INK_SOFT := Color(0.33, 0.24, 0.15)
const POSTER_NAME_FONT := 21
const POSTER_NAME_MIN := 15
const POSTER_SLOGAN_FONT := 16
const POSTER_PAD := 10.0
const SLOGAN_KEY := "UPGRADE_%s_SLOGAN"
const NAME_WIDTH := 172.0
## A trophy's gear (§8щ.4): its name inside the inner ring (0.7 of the frame's
## half), no word wider; a long one's letters smaller, down to NAME_FONT_MIN.
const NAME_WIDTH_GEAR := 124.0
const NAME_FONT_MIN := 13
## The no-break space of the typesetting of a card's lines (typeset).
const NBSP := "\u00a0"
## A word this short at the end of a line keeps to the word before it («лечение на 10»).
const SHORT_LAST := 3
const CARD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const CARD_PAD_KEYS: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5]
const EXTRA_KEY := KEY_X

var _cards: Array[Dictionary] = []
var _title: Label
var _row: HBoxContainer
var _extra: Button
var _keys: Label


## Rules §8э.3 (task 21): the keys' line by the device of the last input.
var _extra_text: String = ""
var _can_leave: bool = false


func _redraw_keys() -> void:
	if _keys != null:
		_keys.text = UiFocus.with_count(UiFocus.keys(KEYS_TEXT), _cards.size()) + (KEYS_EXTRA_TEXT % _extra_text if _extra != null and _extra.visible else "") \
			+ (UiFocus.keys(KEYS_LEAVE_TEXT) if _can_leave else "")


func _ready() -> void:
	Settings.device_changed.connect(func(_gamepad: bool) -> void: _redraw_keys())
	if name.is_empty() or name.begins_with("@"):
		name = "CardChoiceScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if _can_leave and (event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel")):
		get_viewport().set_input_as_handled()
		leave()
		return
	if event.is_action_pressed(&"pause"):
		# Esc: the choice is to be made, the screen stays.
		get_viewport().set_input_as_handled()
		return
	# Rules §8э.1 (task 21): the extra answer (В ЛОМ, a reroll) by the pad's X too.
	if event.is_action_pressed(&"ui_scrap") and _extra.visible:
		get_viewport().set_input_as_handled()
		choose_extra()
		return
	var key := event as InputEventKey
	if key == null:
		return
	var code := key.physical_keycode
	if code == KEY_SPACE:
		# Space is the dash, pressed by reflex, and Godot's ui_accept: it must not
		# choose the focused card. Enter and the pad's confirm do.
		get_viewport().set_input_as_handled()
		return
	if not key.pressed or key.echo:
		return
	var index := CARD_KEYS.find(code)
	if index < 0:
		index = CARD_PAD_KEYS.find(code)
	if index >= 0:
		get_viewport().set_input_as_handled()
		choose(index)
	elif code == EXTRA_KEY and _extra.visible:
		get_viewport().set_input_as_handled()
		choose_extra()


## Shows the cards: each {"id": StringName, "kind": CardFrame.UPGRADE / ACTIVE /
## PASSIVE / ELITE, "title": the name without quotes, "line": one line of effect,
## "note": a line under it (optional; an active or a passive one has its own)}.
## `extra_text`: the extra answer's button (X), none when empty. `can_leave`:
## Esc declines (left()).
func open(title: String, cards: Array[Dictionary], extra_text: String = "", can_leave: bool = false) -> void:
	_cards = cards.duplicate(true)
	_can_leave = can_leave
	_title.text = title
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for index in _cards.size():
		_row.add_child(_with_style(_card(index, _cards[index]), _cards[index]))
	_extra.text = extra_text
	_extra.visible = not extra_text.is_empty()
	_extra_text = extra_text
	_redraw_keys()
	visible = true
	if not _cards.is_empty():
		card_button(0).grab_focus()


func close() -> void:
	visible = false
	_cards.clear()
	_can_leave = false


## Declines the choice: left() and the screen closes. False when it is closed or
## the owner did not let it.
func leave() -> bool:
	if not visible or not _can_leave:
		return false
	close()
	left.emit()
	return true


## True while Esc declines the cards shown.
func can_leave() -> bool:
	return visible and _can_leave


func is_open() -> bool:
	return visible


## The cards shown, as open() got them.
func cards() -> Array[Dictionary]:
	return _cards.duplicate(true)


## Chooses the card `index`: chosen() and the screen closes. False when it is closed or there is no such card.
func choose(index: int) -> bool:
	if not visible or index < 0 or index >= _cards.size():
		return false
	Events.sfx.emit(&"card_pick", Vector3.INF)  # Task 47.7b, No. 76.
	var id: StringName = _cards[index].get("id", &"")
	close()
	chosen.emit(index, id)
	return true


## The extra answer: extra_chosen() and the screen closes. False without one.
func choose_extra() -> bool:
	if not visible or not _extra.visible:
		return false
	close()
	extra_chosen.emit()
	return true


func card_button(index: int) -> Button:
	return _row.get_child(index) as Button if index >= 0 and index < _row.get_child_count() else null


func extra_button() -> Button:
	return _extra


## The `index`-th card's icon (task 30: an augmentation's); null for none.
func card_icon(index: int) -> ChamberIcon:
	var button := card_button(index)
	return button.find_child("Icon", true, false) as ChamberIcon if button != null else null


## Slice B: the poster of upgrade `id`; null for none.
static func poster_of(id: StringName) -> Texture2D:
	var path := POSTER_DIR + String(id) + ".jpg"
	return load(path) as Texture2D if id != &"" and ResourceLoader.exists(path) else null


## Slice B: the slogan of upgrade `id` (strings.csv); "" for none.
static func slogan_of(id: StringName) -> String:
	var key := StringName(SLOGAN_KEY % String(id).to_upper())
	var text := Strings.of(key)
	return "" if text == String(key) else text


## The `index`-th card's poster (slice B); null for none.
func card_poster(index: int) -> TextureRect:
	var button := card_button(index)
	return button.find_child("Poster", true, false) as TextureRect if button != null else null


## Slice B: a poster with `title` and `slogan` set in its cream band.
static func _poster(texture: Texture2D, title_text: String, slogan_text: String) -> TextureRect:
	var art := TextureRect.new()
	art.name = "Poster"
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.custom_minimum_size = POSTER_SIZE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := VBoxContainer.new()
	band.name = "Band"
	band.anchor_left = 0.0
	band.anchor_right = 1.0
	band.anchor_top = 1.0 - POSTER_BAND
	band.anchor_bottom = 1.0
	band.offset_left = POSTER_PAD
	band.offset_right = -POSTER_PAD
	band.alignment = BoxContainer.ALIGNMENT_CENTER
	band.add_theme_constant_override(&"separation", 0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.add_child(band)
	var title := UiStyle.label(title_text, POSTER_NAME_FONT, POSTER_INK)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override(&"font", HudDial.plate_font(true, false))
	title.add_theme_constant_override(&"outline_size", 0)
	_fit_line(title, POSTER_SIZE.x - POSTER_PAD * 2.0, POSTER_NAME_FONT, POSTER_NAME_MIN)
	band.add_child(title)
	var slogan := UiStyle.label(slogan_text, POSTER_SLOGAN_FONT, POSTER_INK_SOFT)
	slogan.name = "Slogan"
	slogan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slogan.add_theme_constant_override(&"outline_size", 0)
	slogan.visible = not slogan_text.is_empty()
	_fit_line(slogan, POSTER_SIZE.x - POSTER_PAD * 2.0, POSTER_SLOGAN_FONT, POSTER_NAME_MIN - 2)
	band.add_child(slogan)
	return art


## One line in `width`: its font smaller down to `least` while it is wider.
static func _fit_line(label: Label, width: float, most: int, least: int) -> void:
	var font := label.get_theme_font(&"font")
	var px := most
	while px > least and font != null and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	label.add_theme_font_size_override(&"font_size", px)


## Wrapped in `width`: its font smaller down to `least` while it takes more than `lines` lines.
static func _fit_lines(label: Label, width: float, lines: int, most: int, least: int) -> void:
	var font := label.get_theme_font(&"font")
	var px := most
	while px > least and font != null and font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, width, px).y > font.get_height(px) * lines + 0.5:
		px -= 1
	label.add_theme_font_size_override(&"font_size", px)


## The frame of the card `index`.
func card_frame(index: int) -> CardFrame:
	var button := card_button(index)
	return button.find_child("Frame", true, false) as CardFrame if button != null else null


## The note an augmentation's card shows by its kind; empty for an upgrade.
static func note_of(card: Dictionary) -> String:
	if card.has("note"):
		return str(card["note"])
	if card.get("teacher", false):
		return Strings.of(NOTE_TEACHER)
	match card.get("kind", CardFrame.UPGRADE):
		CardFrame.ACTIVE:
			return Strings.of(NOTE_ACTIVE)
		CardFrame.PASSIVE:
			return Strings.of(NOTE_PASSIVE)
	return ""


## The lead (И11's cards): no word of `label` wider than `width` - its letters
## smaller till each fits (NAME_FONT_MIN at least); the words wrap between them.
static func fit_words(label: Label, width: float) -> void:
	var font := label.get_theme_font(&"font")
	if font == null:
		font = ThemeDB.fallback_font
	var size := label.get_theme_font_size(&"font_size")
	for word in label.text.split(" ", false):
		while size > NAME_FONT_MIN and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
			size -= 1
	label.add_theme_font_size_override(&"font_size", size)


## A card's line as it is printed: a dash keeps to the word before it, a number
## to its unit («0,3 с», «2,8 м»), a short last word to the one before it - no
## «—», «с» or «10» alone on a line. The words stay the catalog's.
static func typeset(text: String) -> String:
	var out := text.replace(" — ", NBSP + "— ")
	var units := RegEx.create_from_string("(\\d) ([см])(?=[\\s),.]|$)")
	out = units.sub(out, "$1" + NBSP + "$2", true)
	var last := out.rfind(" ")
	if last > 0 and out.length() - last - 1 <= SHORT_LAST:
		out = out.substr(0, last) + NBSP + out.substr(last + 1)
	return out


## All the text on the screen (for tests).
func get_text() -> String:
	var parts := PackedStringArray()
	for node in find_children("*", "Label", true, false):
		if (node as Label).visible:
			parts.append((node as Label).text)
	if _extra.visible:
		parts.append(_extra.text)
	return "\n".join(parts)


func _card(index: int, card: Dictionary) -> Button:
	var button := card_view(card, index)
	button.pressed.connect(choose.bind(index))
	button.focus_entered.connect(func() -> void: Events.sfx.emit(&"card_hover", Vector3.INF))  # Task 47.7b, No. 75.
	return button


## Card `card` as a choice shows it (its poster or frame, its name, its line, its
## notes) - the choice's own (`index` its key's number) or another screen's (-1:
## no key; task 47.2, the card a deal gave shown after it, EventChoiceScreen).
static func card_view(card: Dictionary, index: int = -1) -> Button:
	var kind: StringName = card.get("kind", CardFrame.UPGRADE)
	var button := Button.new()
	button.name = "Card%d" % (index + 1) if index >= 0 else "Card"
	button.custom_minimum_size = CARD_SIZE
	button.focus_mode = Control.FOCUS_ALL
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = CARD_MARGIN
	column.offset_right = -CARD_MARGIN
	column.offset_top = CARD_MARGIN
	column.offset_bottom = -CARD_MARGIN_BOTTOM
	column.add_theme_constant_override(&"separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(column)
	var key := UiStyle.label(str(index + 1), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	key.name = "Key"
	key.visible = index >= 0
	column.add_child(key)
	var holder := CenterContainer.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(holder)
	var id := StringName(card.get("id", &""))
	var poster := poster_of(id) if kind == CardFrame.UPGRADE else null
	_card_art(button, column, holder, card, kind, id, poster)
	var line := UiStyle.label(typeset(str(card.get("line", ""))), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT)
	line.name = "Line"
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = CARD_SIZE.x - 40.0
	if poster != null:
		# Slice B: under a poster (its name on it) the line smaller, in POSTER_LINES
		# lines (task 44: «Нанорем»'s room cap); the keys' line over the HUD's hints.
		_fit_lines(line, CARD_SIZE.x - 40.0, POSTER_LINES, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - LINE_SHRINK)
	column.add_child(line)
	var note_text := note_of(card)
	# The kind's colour, lit: the muted teal of a passive one is a frame's, not a text's.
	# A teacher's perk (§8л.12): the ochre of our own.
	var note_color := CardFrame.color_of(kind).lightened(0.3) if kind != CardFrame.UPGRADE else UiStyle.COLOR_TEXT_DIM
	if card.get("teacher", false):
		note_color = Palette.ALLY
	var note := UiStyle.label(typeset(note_text), UiStyle.FONT_SMALL, note_color)
	note.name = "Note"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = CARD_SIZE.x - 40.0
	note.visible = not note_text.is_empty()
	column.add_child(note)
	# Rules §8ц.8 (task 21): the house's guard against the card's module - grey.
	var guard := str(card.get("guard", ""))
	if not guard.is_empty():
		var grey := UiStyle.label(typeset(guard), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
		grey.name = "HouseGuard"
		grey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grey.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		grey.custom_minimum_size.x = CARD_SIZE.x - 40.0
		column.add_child(grey)
	return button

## card_view's picture: an upgrade's poster (its name and slogan on it), or the
## kind's frame with the name in it (an augmentation's icon, its name under).
static func _card_art(button: Button, column: VBoxContainer, holder: CenterContainer, card: Dictionary, kind: StringName, id: StringName, poster: Texture2D) -> void:
	if poster != null:
		# Task 30, slice B: the upgrade's poster, its name and its slogan in its
		# cream band; its line of effect under it as ever.
		button.custom_minimum_size = CARD_SIZE_POSTER
		holder.add_child(_poster(poster, TITLE_FORMAT % str(card.get("title", "")), slogan_of(id)))
	else:
		var frame := CardFrame.new()
		frame.name = "Frame"
		frame.kind = kind
		frame.custom_minimum_size = Vector2(EMBLEM_SIZE, EMBLEM_SIZE)
		holder.add_child(frame)
		var title := UiStyle.label(TITLE_FORMAT % str(card.get("title", "")), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT)
		title.name = "Title"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var name_width := NAME_WIDTH_GEAR if kind == CardFrame.ELITE else NAME_WIDTH
		fit_words(title, name_width)
		title.custom_minimum_size.x = name_width
		var augment := kind == CardFrame.ACTIVE or kind == CardFrame.PASSIVE
		if augment and ChamberIcon.has_icon(id):
			# Task 30: its icon in the frame, its name under it.
			var icon := ChamberIcon.new()
			icon.name = "Icon"
			icon.id = id
			icon.kind = ChamberIcon.ACTIVE if kind == CardFrame.ACTIVE else ChamberIcon.PASSIVE
			icon.glow = 0.5
			icon.size = Vector2.ONE * EMBLEM_SIZE * ICON_SHARE
			icon.position = (Vector2(EMBLEM_SIZE, EMBLEM_SIZE) - icon.size) * 0.5
			frame.add_child(icon)
			title.custom_minimum_size.x = CARD_SIZE.x - 40.0
			column.add_child(title)
		else:
			title.size = Vector2(name_width, EMBLEM_SIZE * 0.6)
			title.position = (Vector2(EMBLEM_SIZE, EMBLEM_SIZE) - title.size) * 0.5
			frame.add_child(title)


## Rules §8яс.2 (task 44.5): the card's style and the path to it («Стрелок 2/3»,
## Styles.marked: upgrade/styles 1) under its emblem - pale, of no signal colour (no
## red, teal, violet or amber: a style is no danger, no hero's, no glitch's); none
## without one (a neutral card, a psychosis one, the knob 0).
func _with_style(button: Button, card: Dictionary) -> Button:
	var text := str(card.get("style", ""))
	var column := button.get_child(0) as VBoxContainer
	if text.is_empty() or column == null:
		return button
	var style := UiStyle.label(text, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	style.name = "Style"
	style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(style)
	# Under the emblem (the key, its holder; a frame's title under them when it has an icon).
	var title := column.get_node_or_null(^"Title")
	column.move_child(style, title.get_index() + 1 if title != null else 2)
	return button


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = UiStyle.COLOR_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override(&"separation", 22)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.add_child(column)
	_title = UiStyle.label("", UiStyle.FONT_TITLE)
	_title.name = "Heading"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_title)
	_row = HBoxContainer.new()
	_row.name = "Cards"
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override(&"separation", 24)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_row)
	_extra = Button.new()
	_extra.name = "Extra"
	_extra.custom_minimum_size = Vector2(340.0, 56.0)
	_extra.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_extra.focus_mode = Control.FOCUS_ALL
	_extra.add_theme_font_size_override(&"font_size", UiStyle.FONT_BODY)
	_extra.visible = false
	_extra.pressed.connect(choose_extra)
	column.add_child(_extra)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	_keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_keys)
