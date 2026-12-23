## The choice of cards (§8б.21): an upgrade after every second fighting room (§8б.13), an augmentation from an
## elite (§8б.7); each card its poster or kind's frame (CardFrame), name, effect line, level row and overclock marks
## (§8яу.6). Keys 1-N, X extra; Esc declines only when allowed (§10.7). The screen of the run's card offers
## (ui/screens.gd, CardOffer): a card, the extra answer and Esc answer the offer (its choose, close).
class_name CardChoiceScreen
extends OfferScreen

const NOTE_ACTIVE := &"CARD_ACTIVE"
const NOTE_PASSIVE := &"CARD_PASSIVE"
## §8л.12: an upgrade a task of the teacher's opened ("teacher": true).
const NOTE_TEACHER := &"CARD_TEACHER"
const TITLE_FORMAT := "«%s»"
const KEYS_TEXT := &"CARD_KEYS"
const KEYS_EXTRA_TEXT := "  ·  X — %s"
const KEYS_LEAVE_TEXT := &"CARD_KEYS_LEAVE"
## Tall enough for the longest card: five lines of effect («Рекуператор»), or two of effect and two of the
## kind under them («Встречный»), plus an overclocked card's price; no taller than a poster's card.
const CARD_SIZE := Vector2(330.0, 600.0)
## The gap between a card's lines (the level row and the price must fit).
const CARD_GAP := 8
## A card with no poster: its line in this many lines, its font down from
## FONT_BODY to FONT_SMALL less LINE_SHRINK («Гарпун»'s, «Пулемётная лента»'s).
const FRAME_LINES := 4
const CARD_MARGIN := 16.0
const CARD_MARGIN_BOTTOM := 28.0
const EMBLEM_SIZE := 200.0
## An augmentation's icon in its frame, a share of the frame.
const ICON_SHARE := 0.56
## The posters: their size on a card (2:3, small enough for the level row under it), their band's share (the
## tool's BAND), a poster card's size, the band's inks (a dark brown on the cream: no red) and type sizes;
## the name's size down to POSTER_NAME_MIN to fit.
const POSTER_SIZE := Vector2(240.0, 360.0)
const POSTER_BAND := 0.16
const CARD_SIZE_POSTER := Vector2(330.0, 600.0)
## The effect's line under a poster: in this many lines, its font down to FONT_SMALL less LINE_SHRINK; a
## line of POSTER_LINES_SHORT at FONT_SMALL plus one a pixel smaller when that is enough.
const POSTER_LINES := 5
const LINE_SHRINK := 3
const POSTER_LINES_SHORT := 3
## The overclock's note («сразу перепрошьёт «…»») a line, down to FONT_SMALL less this.
const NOTE_SHRINK := 4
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
## The overclock's marks (§8яу.6).
const OVERCLOCK := preload("res://ui/overclock_look.gd")
## §8яф.6: a trophy's icon in its card's gear - inside the gear's inner ring (0.7 of the frame), a share of
## the frame.
const TROPHY := preload("res://ui/trophy_slots.gd")
const TROPHY_ICON_SHARE := 0.46
## The level's marks and words (CardLevel's keys of the card), the gap between the marks and the words, the
## ceiling's line a little smaller.
const PIPS := preload("res://ui/level_pips.gd")
const LEVEL := preload("res://ui/card_level.gd")
const LEVEL_GAP := 6
const LOCKED_SHRINK := 4
const CARD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const CARD_PAD_KEYS: Array[Key] = [KEY_KP_1, KEY_KP_2, KEY_KP_3, KEY_KP_4, KEY_KP_5]
const EXTRA_KEY := KEY_X
const CARD_OFFER := preload("res://run/director/card_offer.gd")

var _cards: Array[Dictionary] = []
var _title: Label
var _row: HBoxContainer
var _extra: Button
var _keys: Label
## The offer shown (null while shut): its cards, its extra answer.
var _offer: CARD_OFFER


## §8э.3: the keys' line by the device of the last input.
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
	# §8э.1: the extra answer (В ЛОМ, a reroll) by the pad's X too.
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


## Shows a card offer: its cards, each {"id": StringName, "kind": CardKind.UPGRADE / ACTIVE / PASSIVE / ELITE,
## "title": the name without quotes, "line": one line of effect, "note": a line under it (optional; an active or a
## passive one has its own)}; its extra answer's button (X) when it has one; Esc declines where it may be left. Another
## kind is not this screen's.
func show_offer(offer: Offer) -> bool:
	var shown := offer as CARD_OFFER
	if shown == null:
		return false
	_offer = shown
	shown.closed.connect(_on_answered)
	shown.chosen.connect(_on_answered.unbind(1))
	_open(shown.title, shown.cards, shown.extra_text, shown.can_leave)
	return true


## The cards hide nothing under them (the HUD stays seen); the world's words are hidden for their choice; their keys'
## line stands where the controls hint is.
func covers() -> bool:
	return false


func mutes_world() -> bool:
	return true


func over_hint() -> bool:
	return true


## Its offer answered by someone else, or withdrawn by the run (the choice over by a call, the room gone): shut.
func _on_answered() -> void:
	if _offer != null and _offer.answered() and visible:
		close()


func _open(title: String, cards: Array[Dictionary], extra_text: String, can_leave: bool) -> void:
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


## Shuts the screen; its offer stays as it is (unanswered: the choice is still to be made).
func close() -> void:
	if visible:
		_shut_hold()
	visible = false
	_cards.clear()
	_can_leave = false
	_offer = null


## Declines the choice: the screen closes, its offer closed with no card. False when it is closed or the offer may not
## be left.
func leave() -> bool:
	if not visible or not _can_leave:
		return false
	var offer := _offer
	close()
	if offer != null:
		offer.close()
	return true


## True while Esc declines the cards shown.
func can_leave() -> bool:
	return visible and _can_leave


## The cards shown, as their offer gave them.
func cards() -> Array[Dictionary]:
	return _cards.duplicate(true)


## Chooses the card `index`: the screen closes, its offer answered with the card's id. False when it is closed or
## there is no such card.
func choose(index: int) -> bool:
	if not visible or index < 0 or index >= _cards.size():
		return false
	Events.sfx.emit(&"card_pick", Vector3.INF)
	var id: StringName = _cards[index].get("id", &"")
	var offer := _offer
	close()
	if offer != null:
		offer.choose(id)
	return true


## The extra answer: the screen closes, its offer answered with the extra's id. False without one.
func choose_extra() -> bool:
	if not visible or not _extra.visible:
		return false
	var offer := _offer
	close()
	if offer != null:
		offer.choose(offer.extra)
	return true


func card_button(index: int) -> Button:
	return _row.get_child(index) as Button if index >= 0 and index < _row.get_child_count() else null


func extra_button() -> Button:
	return _extra


## The `index`-th card's icon (an augmentation's); null for none.
func card_icon(index: int) -> ChamberIcon:
	var button := card_button(index)
	return button.find_child("Icon", true, false) as ChamberIcon if button != null else null


## The poster of upgrade `id`; null for none.
static func poster_of(id: StringName) -> Texture2D:
	var path := CardKind.poster_path(id)
	return load(path) as Texture2D if id != &"" and ResourceLoader.exists(path) else null


## The slogan of upgrade `id` (strings.csv); "" for none.
static func slogan_of(id: StringName) -> String:
	var key := StringName(SLOGAN_KEY % String(id).to_upper())
	var text := Strings.of(key)
	return "" if text == String(key) else text


## The `index`-th card's poster; null for none.
func card_poster(index: int) -> TextureRect:
	var button := card_button(index)
	return button.find_child("Poster", true, false) as TextureRect if button != null else null


## A poster with `title` and `slogan` set in its cream band.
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


## Under a poster (its name on it) the line smaller, in POSTER_LINES lines, so the keys' line stays over the
## HUD's hints; in POSTER_LINES_SHORT a pixel smaller when that is enough; `noted` (the overclock's note under
## it, a line of its own) a line fewer.
static func _fit_poster_line(line: Label, noted: bool, extra: int = 0) -> void:
	var font := line.get_theme_font(&"font")
	var wide := CARD_SIZE.x - 40.0
	if extra > 0 and not noted:
		# The level's block over it (a rise's «было → станет» longer) - `extra` lines fewer.
		# Its room: POSTER_LINES - `extra` lines of the smallest poster line's height.
		var least := UiStyle.FONT_SMALL - LINE_SHRINK - extra
		var room := font.get_height(UiStyle.FONT_SMALL - LINE_SHRINK) * (POSTER_LINES - extra) + 0.5 if font != null else INF
		var px := UiStyle.FONT_SMALL
		while px > least and font != null and font.get_multiline_string_size(line.text, HORIZONTAL_ALIGNMENT_CENTER, wide, px).y > room:
			px -= 1
		line.add_theme_font_size_override(&"font_size", px)
		return
	if noted:
		_fit_lines(line, wide, POSTER_LINES_SHORT - 1, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - LINE_SHRINK)
		return
	var short := _fits_in(line.text, font, wide, UiStyle.FONT_SMALL - 1, POSTER_LINES_SHORT + 1) and not _fits_in(line.text, font, wide, UiStyle.FONT_SMALL, POSTER_LINES_SHORT + 1)
	_fit_lines(line, wide, POSTER_LINES_SHORT if short else POSTER_LINES, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - (1 if short else LINE_SHRINK))


## True when `text` in `font` at `px` wraps in `width` to fewer than `lines` lines.
static func _fits_in(text: String, font: Font, width: float, px: int, lines: int) -> bool:
	return font != null and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, width, px).y < font.get_height(px) * lines - 0.5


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
	match card.get("kind", CardKind.UPGRADE):
		CardKind.ACTIVE:
			return Strings.of(NOTE_ACTIVE)
		CardKind.PASSIVE:
			return Strings.of(NOTE_PASSIVE)
	return ""


## No word of `label` wider than `width` - its letters smaller till each fits (NAME_FONT_MIN at least); the
## words wrap between them.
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
	button.focus_entered.connect(func() -> void: Events.sfx.emit(&"card_hover", Vector3.INF))
	return button


## Card `card` as a choice shows it (its poster or frame, its name, its line, its notes) - the choice's own
## (`index` its key's number) or another screen's (-1: no key; EventChoiceScreen's card a deal gave).
static func card_view(card: Dictionary, index: int = -1) -> Button:
	var kind: StringName = card.get("kind", CardKind.UPGRADE)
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
	column.add_theme_constant_override(&"separation", CARD_GAP)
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
	var poster := poster_of(id) if kind == CardKind.UPGRADE else null
	_card_art(button, column, holder, card, kind, id, poster)
	_card_line(column, card, poster != null)
	_card_note(column, card, kind)
	if bool(card.get("overclocked", false)) and kind == CardKind.ACTIVE:
		_overclocked(button, column)
	# §8ц.8: the house's guard against the card's module - grey.
	var guard := str(card.get("guard", ""))
	if not guard.is_empty():
		column.add_child(_card_label("HouseGuard", guard, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM))
	return button


## The card's level under its name (the poster's band, the frame's inside) and its line.
static func _card_line(column: VBoxContainer, card: Dictionary, has_poster: bool) -> void:
	var level_info := LEVEL.info(card)
	var level_lines := 0
	if not level_info.is_empty():
		var block := level_block(level_info)
		column.add_child(block)
		# The block a row (4 lines of effect under it), with its ceiling's own line 3.
		level_lines = 2 if level_takes_a_line(block) else 1
	var line := _card_label("Line", LEVEL.line_of(card), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT)
	if has_poster:
		_fit_poster_line(line, bool(card.get("note_overclock", false)), level_lines)
	else:
		_fit_lines(line, CARD_SIZE.x - 40.0, FRAME_LINES, UiStyle.FONT_BODY, UiStyle.FONT_SMALL - LINE_SHRINK)
	column.add_child(line)


## The card's note under its line, in its kind's colour.
static func _card_note(column: VBoxContainer, card: Dictionary, kind: StringName) -> void:
	var note_text := note_of(card)
	# The kind's colour, lit: the muted teal of a passive one is a frame's, not a text's.
	# A teacher's perk (§8л.12): the ochre of our own.
	var note_color := CardFrame.color_of(kind).lightened(0.3) if kind != CardKind.UPGRADE else UiStyle.COLOR_TEXT_DIM
	if card.get("teacher", false):
		note_color = Palette.ALLY
	elif card.get("note_overclock", false):
		note_color = OVERCLOCK.NOTE_COLOR  # The overclock the card makes: the static's cold white.
	var note := _card_label("Note", note_text, UiStyle.FONT_SMALL, note_color)
	note.visible = not note_text.is_empty()
	if card.get("note_overclock", false):
		_fit_lines(note, CARD_SIZE.x - 40.0, 1, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - NOTE_SHRINK)
	column.add_child(note)


## A card's words: centred, wrapped to the card's width, typeset.
static func _card_label(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var label := UiStyle.label(typeset(text), font_size, color)
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = CARD_SIZE.x - 40.0
	return label


## §8яу.6: a «перепрошитый» augmentation's card - rimmed with static, its frame's toothed ring, its price's
## line in cold white.
static func _overclocked(button: Button, column: VBoxContainer) -> void:
	OVERCLOCK.style_card(button)
	var frame := button.find_child("Frame", true, false) as CardFrame
	if frame != null:
		frame.overclocked = true
	var text := OVERCLOCK.note()
	var tag := UiStyle.label(typeset(text), UiStyle.FONT_SMALL, OVERCLOCK.NOTE_COLOR)
	tag.name = "Overclock"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size.x = CARD_SIZE.x - CARD_MARGIN * 2.0
	tag.visible = not text.is_empty()
	column.add_child(tag)


## The level's block of `level_info` (CardLevel.info) - the marks and the
## words in a row, the ceiling's words a little smaller at the row's end, or on a line
## of their own under it when the row has no room for them (`width`); `ink` the held
## marks' and `word_color` the words' (the pause's paper gives its own).
static func level_block(level_info: Dictionary, ink: Color = PIPS.STEEL, word_color: Color = UiStyle.COLOR_TEXT_DIM, font_size: int = UiStyle.FONT_SMALL, width: float = CARD_SIZE.x - CARD_MARGIN * 2.0) -> VBoxContainer:
	var block := VBoxContainer.new()
	block.name = "Level"
	block.add_theme_constant_override(&"separation", 0)
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.name = "Row"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", LEVEL_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(row)
	var pips := PIPS.new() as Control
	pips.name = "Pips"
	pips.set(&"top", int(level_info["top"]))
	pips.set(&"held", int(level_info["from"]))
	pips.set(&"level", int(level_info["level"]))
	pips.set(&"cap", int(level_info["cap"]))
	pips.set(&"ink", ink)
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pips)
	var word := UiStyle.label(LEVEL.caption(level_info), font_size, word_color)
	word.name = "Word"
	word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(word)
	var locked := UiStyle.label(LEVEL.locked_caption(level_info), font_size - LOCKED_SHRINK, word_color)
	locked.name = "Locked"
	locked.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	locked.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	locked.visible = not locked.text.is_empty()
	var font := word.get_theme_font(&"font")
	var whole := PIPS.width_of(int(level_info["top"]), PIPS.RADIUS) + 2.0 + LEVEL_GAP * 2.0
	if font != null:
		whole += font.get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + font.get_string_size(locked.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - LOCKED_SHRINK).x
	(row if whole <= width else block).add_child(locked)
	return block


## True when `block`'s ceiling words stand on a line of their own (a line
## more under the name).
static func level_takes_a_line(block: Control) -> bool:
	var locked := block.find_child("Locked", true, false) as Label
	return locked != null and locked.visible and locked.get_parent() == block


## card_view's picture: an upgrade's poster (its name and slogan on it), or the
## kind's frame with the name in it (an augmentation's icon, its name under).
static func _card_art(button: Button, column: VBoxContainer, holder: CenterContainer, card: Dictionary, kind: StringName, id: StringName, poster: Texture2D) -> void:
	if poster != null:
		# The upgrade's poster, its name and its slogan in its cream band; its line of effect under it.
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
		var trophy_art := TROPHY.texture_of(id, "") if kind == CardKind.ELITE else null
		var name_width := NAME_WIDTH_GEAR if kind == CardKind.ELITE and trophy_art == null else NAME_WIDTH
		fit_words(title, name_width)
		title.custom_minimum_size.x = name_width
		var augment := kind == CardKind.ACTIVE or kind == CardKind.PASSIVE
		if trophy_art != null:
			# The trophy's icon in its gear, cold white - the one its drum slot will wear; its name under the gear.
			frame.add_child(trophy_icon(trophy_art, EMBLEM_SIZE))
			title.custom_minimum_size.x = CARD_SIZE.x - 40.0
			column.add_child(title)
		elif augment and ChamberIcon.has_icon(id):
			# Its icon in the frame, its name under it.
			var icon := ChamberIcon.new()
			icon.name = "Icon"
			icon.id = id
			icon.kind = ChamberIcon.ACTIVE if kind == CardKind.ACTIVE else ChamberIcon.PASSIVE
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


## A trophy's picture `art` for a gear `frame_side` across, centred in it,
## in the trophies' cold white (the pause's «Прокачка» shows it the same).
static func trophy_icon(art: Texture2D, frame_side: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.name = "TrophyIcon"
	icon.texture = art
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.modulate = CardFrame.ELITE_COLOR
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2.ONE * frame_side * TROPHY_ICON_SHARE
	icon.position = (Vector2.ONE * frame_side - icon.size) * 0.5
	return icon


## §8яс.2: the card's style and the path to it («Стрелок 2/3», Styles.marked: upgrade/styles 1) under its
## emblem - pale, of no signal colour, since a style is no danger and not the hero's; none without one (a
## neutral card, a psychosis one, the knob 0).
func _with_style(button: Button, card: Dictionary) -> Button:
	var text := str(card.get("style", ""))
	var column := button.get_child(0) as VBoxContainer
	if text.is_empty() or column == null:
		return button
	var style := UiStyle.label(text, UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	style.name = "Style"
	style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(style)
	# Under the emblem (the key, its holder; a frame's title under them when it has an icon; the level's block
	# under the name first).
	var above := column.get_node_or_null(^"Level")
	if above == null:
		above = column.get_node_or_null(^"Title")
	column.move_child(style, above.get_index() + 1 if above != null else 2)
	return button


func _build_ui() -> void:
	var centre := UiStyle.modal_centre(self)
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
