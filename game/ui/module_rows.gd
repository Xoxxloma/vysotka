## The drum's modules in words beside its circle (the choice of a place, «Перестановка»): first the run's own chamber,
## with no number and always pale - it is not for choosing -, then a row a place (Drum.slots), in their order - its number,
## its module's name and level, its line of effect with that level's numbers (module_lines.gd, the card's own); a row
## stands lit by the circle's cursor. The mouse on a place's row points at it, a click picks it. A row of a card that
## comes "flashed" wears its marks: the static's rim, the price's line.
## No class_name: preload("res://ui/module_rows.gd").
extends VBoxContainer

## The mouse came over a place's row; it was clicked there.
signal pointed(chamber: int)
signal picked(chamber: int)

const LINES := preload("res://drum/module_lines.gd")
const LEVEL := preload("res://ui/card_level.gd")
const PIPS := preload("res://ui/level_pips.gd")
const POSTER := preload("res://ui/card_poster.gd")
const OVERCLOCK := preload("res://ui/overclock_look.gd")
const STATIC := preload("res://art/static_look.gd")
const EMPTY := &"CHAMBER_EMPTY"
const WIDTH := 770.0
const NUMBER_WIDTH := 26.0
const PAD := Vector2(14.0, 5.0)
const GAP := 6
## Between an effect's two lines: closer than the font's own, for a drum full of long ones to stand on the screen.
const LINE_GAP := -5
## A row's ground, close to solid: the room under it does not come through its words; lit; a shut chamber's words.
const GROUND := UiStyle.COLOR_PANEL
const GROUND_LIT := Color(0.11, 0.13, 0.18, 0.97)
const PALE := 0.45
## A line of effect in this many lines, its letters down by LINE_SHRINK for it.
const LINE_ROWS := 2
const LINE_SHRINK := 2
## A flashed one's price beside a long name: its letters down by this for it.
const PRICE_SHRINK := 3


## One row. `card` {}: an empty place's; `number` 0: none before it.
class Row:
	extends PanelContainer

	var chamber: int = -1
	var tag: Label
	var _line: HBoxContainer
	var _words: Label
	var _flashed: bool

	func _init(card: Dictionary, p_chamber: int, number: int, wide: float) -> void:
		chamber = p_chamber
		custom_minimum_size.x = wide
		_line = HBoxContainer.new()
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_line.add_theme_constant_override(&"separation", 10)
		add_child(_line)
		var room := wide - PAD.x * 2.0
		if chamber >= 0:
			var count := UiStyle.label(str(number) if number > 0 else "", UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM)
			count.custom_minimum_size.x = NUMBER_WIDTH
			_line.add_child(count)
			room -= NUMBER_WIDTH + 10.0
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override(&"separation", 0)
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_line.add_child(column)
		column.add_child(_head(card))
		if not card.is_empty():
			_words = UiStyle.label(str(card.get("line", "")), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
			_words.name = "Line"
			_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_words.custom_minimum_size.x = room
			_words.add_theme_constant_override(&"line_spacing", LINE_GAP)
			POSTER.fit_lines(_words, room, LINE_ROWS, UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - LINE_SHRINK)
			column.add_child(_words)
		light(false, false)

	## Its name, its level's marks and words, its tag at the end.
	func _head(card: Dictionary) -> HBoxContainer:
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override(&"separation", 10)
		var title := UiStyle.label(Strings.of(EMPTY) if card.is_empty() else str(card["title"]), UiStyle.FONT_BODY, UiStyle.COLOR_TEXT_DIM if card.is_empty() else UiStyle.COLOR_TEXT)
		title.name = "Title"
		head.add_child(title)
		var level_info: Dictionary[String, int] = {}
		if card.has("level"):
			level_info.assign(LEVEL.info(card))
		if not level_info.is_empty():
			var pips: PIPS = PIPS.new()
			pips.top = level_info["top"]
			pips.held = level_info["from"]
			pips.level = level_info["level"]
			pips.cap = level_info["cap"]
			pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			head.add_child(pips)
			var word := UiStyle.label(LEVEL.caption(level_info), UiStyle.FONT_SMALL, UiStyle.COLOR_TEXT_DIM)
			word.name = "Level"
			head.add_child(word)
		tag = UiStyle.label("", UiStyle.FONT_SMALL, Palette.UI_HEAD)
		tag.name = "Tag"
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		head.add_child(tag)
		return head

	## Under the cursor (its frame white, as its chamber's ring), marked first (the interface's ochre).
	func light(under: bool, marked: bool) -> void:
		var rim := Palette.UI_HEAD if marked else (Color.WHITE if under else Color.TRANSPARENT)
		var box := UiStyle.panel_box(rim, GROUND_LIT if under or marked else GROUND)
		if _flashed:
			box = OVERCLOCK.card_box(box)
		box.content_margin_left = PAD.x
		box.content_margin_right = PAD.x
		box.content_margin_top = PAD.y
		box.content_margin_bottom = PAD.y
		add_theme_stylebox_override(&"panel", box)
		if _words != null:
			_words.add_theme_color_override(&"font_color", UiStyle.COLOR_TEXT if under or marked else UiStyle.COLOR_TEXT_DIM)

	## The marks of a card that comes flashed: the static's rim, its price after its level - a full drum leaves the screen
	## no room for a line more.
	func flash() -> void:
		_flashed = true
		STATIC.wear(self)
		var price := UiStyle.label(OVERCLOCK.flash_note(OVERCLOCK.flash_price(1)), UiStyle.FONT_SMALL, OVERCLOCK.NOTE_COLOR)
		price.name = "Flashed"
		var head := tag.get_parent() as HBoxContainer
		head.add_child(price)
		head.move_child(price, tag.get_index())
		ready.connect(_fit_price.bind(price))
		light(false, false)

	## Beside a long name the price's letters smaller: measured in the tree, with the screen's own font.
	func _fit_price(price: Label) -> void:
		var over := (price.get_parent() as Control).get_combined_minimum_size().x - custom_minimum_size.x + PAD.x * 2.0
		UiStyle.fit_line(price, price.get_minimum_size().x - maxf(over, 0.0), UiStyle.FONT_SMALL, UiStyle.FONT_SMALL - PRICE_SHRINK)

	## Its words pale: nothing to choose here.
	func pale(is_pale: bool) -> void:
		_line.modulate.a = PALE if is_pale else 1.0

	## All it says, a line a label.
	func said() -> String:
		var parts := PackedStringArray()
		for node in find_children("*", "Label", true, false):
			if not (node as Label).text.is_empty():
				parts.append((node as Label).text)
		return "\n".join(parts)


var _rows: Array[Row] = []


func _init() -> void:
	custom_minimum_size.x = WIDTH
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", GAP)


## A row for `drum`'s own chamber and for each of its places as they hold now.
func show_drum(drum: Drum) -> void:
	for row in _rows:
		remove_child(row)
		row.queue_free()
	_rows.clear()
	if drum.own_chamber() != ModuleDb.NONE:
		_add_row(drum, drum.own_chamber(), Drum.OWN, 0).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var places := drum.slots()
	for index in places.size():
		var place := places[index].place
		var row := _add_row(drum, places[index].module, place, index + 1)
		row.mouse_entered.connect(pointed.emit.bind(place))
		row.gui_input.connect(_on_row_input.bind(place))


func _add_row(drum: Drum, id: StringName, chamber: int, number: int) -> Row:
	var card := {}
	if id != ModuleDb.NONE:
		LINES.held_card(card, drum, id)
	var row := Row.new(card, chamber, number, WIDTH)
	add_child(row)
	_rows.append(row)
	return row


## The row of `cursor` lit with `tag` at its end, `marked`'s in the ochre (-1 none of them); the rows out of `open`
## pale (all of them open with none given).
func light(cursor: int, marked: int = -1, tag: String = "", open: Array[int] = []) -> void:
	for row in _rows:
		row.light(row.chamber == cursor, row.chamber == marked)
		row.tag.text = tag if row.chamber == cursor else ""
		row.pale(row.chamber == Drum.OWN or not open.is_empty() and not open.has(row.chamber))


## All the rows say, a line a label.
func said() -> String:
	var parts := PackedStringArray()
	for row in _rows:
		parts.append(row.said())
	return "\n".join(parts)


## A row of `card` by itself, with `tag` at its end: the module being put in.
static func alone(card: Dictionary, tag: String) -> Row:
	var row := Row.new(card, -1, 0, WIDTH)
	row.tag.text = tag
	if card.get("flashed", false):
		row.flash()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _on_row_input(event: InputEvent, chamber: int) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(chamber)
