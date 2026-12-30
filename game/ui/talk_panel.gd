## The basement talk's dialogue window (§8н.14-15): the ally's portrait left, the hero's right, the speaker bright,
## a name plate over the line typed as BasementTalk types it, then the choice (the ally's purchase, «Esc — уйти»).
## Shows what its BasementTalk holds each frame; open() keeps §8и.3's portrait-less panel for a talk with no dialogue.
class_name TalkPanel
extends Control

const GROUP := &"talk_panel"
## Long lore lines (~200 signs) fit whole: the text column 896 px wide (1360: 756).
const WIDTH := 1500.0
const BOTTOM := 24.0
const PADDING := 16
const PORTRAIT := 256.0
## This many of the hero's answers stand in one row, the window widening for them; more go on in the next row.
const ANSWERS_ROW := 5
## Between the answers, and between their rows.
const ANSWER_GAP := 24
const ANSWER_ROW_GAP := 0
## Before the answer E picks.
const MARK := "▸ "
const FRAME := 3
const NAME_COLOR := Palette.ALLY
const HERO_COLOR := Palette.HERO
const FRAME_ALLY := Color(0.42, 0.45, 0.5, 0.6)
const OFFER_OPEN_COLOR := UiStyle.COLOR_TEXT
const OFFER_SHUT_COLOR := UiStyle.COLOR_TEXT_DIM
## The one not speaking.
const DIMMED := Color(0.42, 0.42, 0.46, 1.0)
const LINE_FONT := 26

var _box: PanelContainer
var _ally_frame: PanelContainer
var _hero_frame: PanelContainer
var _ally_picture: TextureRect
var _hero_picture: TextureRect
var _plate: Label
var _name: Label
var _line: Label
var _offer: Label
var _keys: Label
## The hero's answers (BasementTalk.answers): a button each, the one E picks marked; a click or its digit picks any.
var _answers: HFlowContainer
var _answer_buttons: Array[Button] = []
var _talk: BasementTalk
var _ally: BasementAlly
var _offer_text: String = ""
var _offer_open: bool = false
## An entry line shown (show_bark), not a talk; its speaker.
var _bark: bool = false
var _bark_who: StringName = &""


func _ready() -> void:
	name = "TalkPanel"
	add_to_group(GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	visible = false


func _process(_delta: float) -> void:
	if visible and _talk != null:
		_show_talk()


## Shows the talk `talk` holds with `ally`: its lines, then `offer` (its key in
## it; `offer_open`: E takes it now). Called again (a purchase) it keeps the line.
func open_talk(talk: BasementTalk, ally: BasementAlly, offer: String, offer_open: bool) -> void:
	_bark = false
	_talk = talk
	_ally = ally
	_offer_text = offer
	_offer_open = offer_open
	visible = true
	_ally_frame.visible = true
	_hero_frame.visible = true
	_show_talk()


## §8и.3's panel: a name, a line and a purchase, no portraits.
func open(title: String, line: String, offer: String, offer_open: bool) -> void:
	_talk = null
	_ally = null
	_ally_frame.visible = false
	_hero_frame.visible = false
	_name.text = title
	_plate.visible = true
	_line.text = line
	_line.visible_characters = -1
	_set_offer(offer, offer_open)
	_keys.text = ""
	visible = true


## §8о.4: a speaker of no talk (the Trio's entrance) - `who`'s portrait left, bright, `title` on its plate in
## `title_color`; the hero calm and dimmed on the right; `text` typed to `shown` signs (-1 all; "" the portrait
## alone). §8у.7: a speaker with no picture - a frameless plate across the window's whole width and no hero's
## frame, because a dimmed hero alone reads as the speaker.
func show_speaker(who: StringName, title: String, text: String, shown: int, keys: String, title_color: Color = NAME_COLOR) -> void:
	_bark = false
	_answers.visible = false
	_talk = null
	_ally = null
	visible = true
	_name.text = title
	_name.add_theme_color_override(&"font_color", title_color)
	_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var typing := shown >= 0 and shown < text.length()
	_ally_picture.texture = Dialogues.portrait(who, Dialogues.TALK if typing else Dialogues.CALM)
	_ally_frame.visible = _ally_picture.texture != null
	_hero_frame.visible = _ally_frame.visible
	_hero_picture.texture = Dialogues.portrait(Dialogues.HERO, Dialogues.CALM)
	_ally_frame.modulate = Color.WHITE
	_hero_frame.modulate = DIMMED
	if _line.text != text:
		_line.text = text
	_line.visible_characters = shown
	_offer.visible = false
	_keys.text = keys


## The neighbours' talk (ResidentTalk): `speaker_who`'s line - his portrait left, bright, the hero calm and dimmed
## right; the hero's (`hero_speaks`) - he bright on the right, `listener` dimmed left, the plate on his side. A
## neighbour with no portrait: as show_speaker - the plate alone, the window's whole width.
func show_voice(listener: StringName, speaker_who: StringName, hero_speaks: bool, title: String, text: String, shown: int, title_color: Color) -> void:
	show_speaker(listener if hero_speaks else speaker_who, title, text, shown, "", title_color)
	if not hero_speaks or _ally_picture.texture == null:
		return
	var typing := shown >= 0 and shown < text.length()
	_ally_picture.texture = Dialogues.portrait(listener, Dialogues.CALM)
	_hero_picture.texture = Dialogues.portrait(Dialogues.HERO, Dialogues.TALK if typing else Dialogues.CALM)
	_ally_frame.modulate = DIMMED
	_hero_frame.modulate = Color.WHITE
	_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func close() -> void:
	visible = false
	_answers.visible = false
	_bark = false
	_talk = null
	_ally = null


## An entry line of `who` (BasementTalk.bark_line) as a subtitle with his portrait: his name, the line whole; no
## hero, no keys.
func show_bark(who: StringName, title: String, text: String) -> void:
	show_speaker(who, title, text, -1, "")
	_hero_frame.visible = false
	_bark = true
	_bark_who = who


## True while an entry line shows (no talk).
func is_bark() -> bool:
	return visible and _bark


func is_shown() -> bool:
	return visible


## The speaker's name on the plate.
func name_text() -> String:
	return _name.text


## The line shown (whole, though it may still be typing); "" at the choice.
func line_text() -> String:
	return _line.text


## The signs of the line shown so far (-1: all).
func shown_characters() -> int:
	return _line.visible_characters


## The purchase's line at the choice; "" in the lines.
func offer_text() -> String:
	return _offer.text if _offer.visible else ""


## The keys' line under the text.
func keys_text() -> String:
	return _keys.text


## Who speaks: &"hero" or the ally's; &"" at the choice.
func speaker() -> StringName:
	if _bark:
		return _bark_who
	if _talk == null or _talk.line().is_empty():
		return &""
	return StringName(_talk.line().get("who", &""))


## The pictures shown now: {"ally": path, "hero": path} and which is bright.
func portraits() -> Dictionary:
	return {
		"ally": _ally_picture.texture.resource_path if _ally_picture.texture != null else "",
		"hero": _hero_picture.texture.resource_path if _hero_picture.texture != null else "",
		"ally_bright": _ally_frame.modulate == Color.WHITE,
		"hero_bright": _hero_frame.modulate == Color.WHITE,
	}


## The window's box on the screen (the checks of its place).
func box_rect() -> Rect2:
	return _box.get_global_rect()


func _show_talk() -> void:
	if _talk == null or not is_instance_valid(_talk) or _ally == null or not is_instance_valid(_ally):
		return
	var line := _talk.line()
	var who := _ally.who
	if line.is_empty():
		# The choice: the ally listening, the purchase and the way away.
		_set_speaker(who, false, Dialogues.CALM)
		_line.text = ""
		_set_offer(_offer_text, _offer_open)
		_keys.text = UiFocus.keys(&"DLG_LEAVE")
		_answers.visible = false
		return
	var speaker_who := StringName(line.get("who", who))
	var hero_speaks := speaker_who == Dialogues.HERO
	_set_speaker(speaker_who, hero_speaks, Dialogues.expression_of(line, _talk.is_typing()))
	var text := _talk.line_text()
	if _line.text != text:
		_line.text = text
	_line.visible_characters = _talk.typed() if _talk.is_typing() else -1
	_offer.visible = false
	_keys.text = UiFocus.keys(&"DLG_NEXT") + "   ·   " + UiFocus.keys(&"DLG_LEAVE")
	_show_answers()


## The hero's answers while the line waits for one.
func _show_answers() -> void:
	var given: Array = _talk.answers() if _talk != null and is_instance_valid(_talk) else []
	_answers.visible = not given.is_empty()
	while _answer_buttons.size() < given.size():
		_add_answer()
	for index in _answer_buttons.size():
		var button := _answer_buttons[index]
		button.visible = index < given.size()
		if not button.visible:
			continue
		var focused := index == _talk.answer_focus
		var words := tr(StringName((given[index] as Dictionary).get("text", &"")))
		button.text = (MARK if focused else "   ") + words
		button.add_theme_color_override(&"font_color", HERO_COLOR if focused else UiStyle.COLOR_TEXT_DIM)
	_answers.custom_minimum_size.x = _row_width(given.size()) if given.size() <= ANSWERS_ROW else 0.0
	if not given.is_empty():
		_keys.text = UiFocus.keys(&"DLG_ANSWER") + "   ·   " + UiFocus.keys(&"DLG_LEAVE")


## The answers shown now (their words), the one E picks (the tests).
func answer_texts() -> Array[String]:
	var out: Array[String] = []
	for button in _answer_buttons:
		if _answers.visible and button.visible:
			out.append(button.text.trim_prefix(MARK).strip_edges())
	return out


## A click on the answer `index` (the mouse's way; the tests').
func click_answer(index: int) -> void:
	if _talk != null and is_instance_valid(_talk):
		_talk.answer(index)


## An answer by its digit, as the choice screens' cards.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or not (visible and _answers.visible):
		return
	var index := _digit(key.physical_keycode) - 1
	if index >= 0 and index < _answer_buttons.size() and _answer_buttons[index].visible:
		get_viewport().set_input_as_handled()
		click_answer(index)


## The digit 1..9 of a key, the number pad's too; 0 for another.
static func _digit(code: Key) -> int:
	for first: Key in [KEY_1, KEY_KP_1]:
		if code >= first and code < first + 9:
			return code - first + 1
	return 0


## The plate and the pictures: `speaker_who` bright with `expression`, the other
## dimmed and calm.
func _set_speaker(speaker_who: StringName, hero_speaks: bool, expression: StringName) -> void:
	var ally_who := _ally.who
	_name.text = tr(&"NAME_HERO") if hero_speaks else _ally.title()
	_name.add_theme_color_override(&"font_color", HERO_COLOR if hero_speaks else NAME_COLOR)
	_plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if hero_speaks else HORIZONTAL_ALIGNMENT_LEFT
	_name.horizontal_alignment = _plate.horizontal_alignment
	_ally_picture.texture = Dialogues.portrait(ally_who, Dialogues.CALM if hero_speaks else expression)
	_hero_picture.texture = Dialogues.portrait(Dialogues.HERO, expression if hero_speaks else Dialogues.CALM)
	_ally_frame.modulate = DIMMED if hero_speaks else Color.WHITE
	_hero_frame.modulate = Color.WHITE if hero_speaks else DIMMED
	if speaker_who != Dialogues.HERO and speaker_who != ally_who:
		# A third voice the data may bring later: on the ally's side.
		_ally_picture.texture = Dialogues.portrait(speaker_who, expression)


func _set_offer(offer: String, offer_open: bool) -> void:
	_offer.text = offer
	_offer.visible = not offer.is_empty()
	_offer.add_theme_color_override(&"font_color", OFFER_OPEN_COLOR if offer_open else OFFER_SHUT_COLOR)


func _build() -> void:
	_box = PanelContainer.new()
	_box.name = "Box"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override(&"panel", UiStyle.panel_box(Color(UiStyle.COLOR_ACCENT, 0.35)))
	_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.offset_left = -WIDTH * 0.5
	_box.offset_right = WIDTH * 0.5
	_box.offset_bottom = -BOTTOM
	_box.offset_top = -BOTTOM - PORTRAIT - PADDING * 2.0 - FRAME * 2.0
	add_child(_box)
	var margin := UiStyle.margin(PADDING)
	_box.add_child(margin)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 24)
	margin.add_child(row)
	_ally_frame = _frame("AllyFrame", FRAME_ALLY)
	_ally_picture = _ally_frame.get_child(0) as TextureRect
	row.add_child(_ally_frame)
	var column := VBoxContainer.new()
	column.name = "Text"
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 10)
	row.add_child(column)
	_hero_frame = _frame("HeroFrame", HERO_COLOR)
	_hero_picture = _hero_frame.get_child(0) as TextureRect
	row.add_child(_hero_frame)
	_build_lines(column)
	_build_answers(column)


## The speaker's name, the line and the offer.
func _build_lines(column: VBoxContainer) -> void:
	_name = UiStyle.label("", UiStyle.FONT_HEADING, NAME_COLOR)
	_name.name = "Name"
	_plate = _name
	column.add_child(_name)
	_line = UiStyle.label("", LINE_FONT)
	_line.name = "Line"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_line.custom_minimum_size = Vector2(200.0, 0.0)
	column.add_child(_line)
	_offer = UiStyle.label("", UiStyle.FONT_HEADING, OFFER_OPEN_COLOR)
	_offer.name = "Offer"
	_offer.visible = false
	column.add_child(_offer)


## The hero's answers in rows, as many as they need; the keys under them.
func _build_answers(column: VBoxContainer) -> void:
	_answers = HFlowContainer.new()
	_answers.name = "Answers"
	_answers.add_theme_constant_override(&"h_separation", ANSWER_GAP)
	_answers.add_theme_constant_override(&"v_separation", ANSWER_ROW_GAP)
	_answers.visible = false
	column.add_child(_answers)
	_keys = UiStyle.label("", UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
	_keys.name = "Keys"
	column.add_child(_keys)


## The first `count` answers side by side.
func _row_width(count: int) -> float:
	var width := float(ANSWER_GAP * maxi(count - 1, 0))
	for index in count:
		width += _answer_buttons[index].get_combined_minimum_size().x
	return width


func _add_answer() -> void:
	var index := _answer_buttons.size()
	var button := Button.new()
	button.name = "Answer%d" % (index + 1)
	button.flat = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", LINE_FONT)
	button.pressed.connect(click_answer.bind(index))
	_answers.add_child(button)
	# The mark's glyph is taller than the letters: each answer as high as with it, no row moves as it goes.
	button.text = MARK
	button.custom_minimum_size.y = button.get_combined_minimum_size().y
	_answer_buttons.append(button)


func _frame(node_name: String, border: Color) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.name = node_name
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := UiStyle.panel_box(border, Color(0.02, 0.02, 0.03, 1.0), FRAME)
	box.set_content_margin_all(float(FRAME))
	frame.add_theme_stylebox_override(&"panel", box)
	var picture := TextureRect.new()
	picture.name = "Picture"
	picture.custom_minimum_size = Vector2(PORTRAIT, PORTRAIT)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(picture)
	return frame
