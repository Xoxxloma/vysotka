## Rules §8ям.3 (task 31): the decree on the screen. As it begins, a plate at
## the top for PLATE_SEC - its sign, its name (DECREE_<ID>_NAME) and its rule in
## one line (DECREE_<ID>_RULE); while the fight lasts, its sign and name by the
## wave counter (under the room's line). The Housekeeper's amber (Decree.AMBER),
## no red. RunOverlay puts it on the HUD and tells it (begin, end, fighting).
extends Control

const PLATE_SEC := 3.0
const FADE_SEC := 0.4
## Under the room's line (GameHud: the line at 14 px, the house's plate at 58).
const TOP := 58.0
const ICON := 64.0
const NAME_FONT := UiStyle.FONT_HEADING
const RULE_FONT := UiStyle.FONT_BODY + 2
const MARK_ICON := 30.0
const MARK_FONT := UiStyle.FONT_BODY

## The decree shown, &"" none.
var id: StringName = &""

var _plate: PanelContainer
var _plate_icon: TextureRect
var _name: Label
var _rule: Label
var _mark: HBoxContainer
var _mark_icon: TextureRect
var _mark_name: Label
var _left: float = 0.0
var _fighting: bool = false


func _ready() -> void:
	name = "DecreeHud"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_refresh()


## `decree` began in the room: its plate for PLATE_SEC, then its mark while the fight lasts.
func begin(decree: StringName) -> void:
	id = decree
	_plate_icon.texture = Decree.icon(id)
	_mark_icon.texture = Decree.icon(id, true)
	_name.text = Decree.name_of(id)
	_rule.text = Decree.rule_of(id)
	_mark_name.text = Decree.name_of(id)
	_left = PLATE_SEC
	_fighting = true
	_refresh()


## The room's decree ended (the room left, another one forced).
func end() -> void:
	id = &""
	_left = 0.0
	_refresh()


## The fight on (the mark shows) or over (it goes; the plate runs its time).
func set_fighting(on: bool) -> void:
	_fighting = on
	_refresh()


## The plate's words now ("" hidden): name and rule, a line each.
func plate_text() -> String:
	return "%s\n%s" % [_name.text, _rule.text] if _plate.visible else ""


## The mark's words by the wave counter now ("" hidden).
func mark_text() -> String:
	return _mark_name.text if _mark.visible else ""


func plate() -> Control:
	return _plate


func mark() -> Control:
	return _mark


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	_plate.modulate.a = clampf(_left / FADE_SEC, 0.0, 1.0)
	if _left <= 0.0:
		_refresh()


func _refresh() -> void:
	_plate.visible = id != &"" and _left > 0.0
	if _plate.visible:
		_plate.modulate.a = clampf(_left / FADE_SEC, 0.0, 1.0)
		_place(_plate)
	_mark.visible = id != &"" and _fighting and not _plate.visible
	if _mark.visible:
		_place(_mark)


## Centred at the top under the room's line; a label never shrinks below its
## old text - sized and placed again.
func _place(node: Control) -> void:
	node.reset_size()
	node.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH
	node.offset_top += TOP
	node.offset_bottom += TOP


func _build() -> void:
	_plate = PanelContainer.new()
	_plate.name = "Plate"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var band := StyleBoxFlat.new()
	band.bg_color = UiStyle.COLOR_DIM
	band.border_color = Decree.AMBER
	band.set_border_width_all(2)
	band.content_margin_left = 20.0
	band.content_margin_right = 24.0
	band.content_margin_top = 8.0
	band.content_margin_bottom = 8.0
	_plate.add_theme_stylebox_override(&"panel", band)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(row)
	_plate_icon = _icon(ICON)
	row.add_child(_plate_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	_name = UiStyle.label("", NAME_FONT, Decree.AMBER)
	_name.name = "Name"
	words.add_child(_name)
	_rule = UiStyle.label("", RULE_FONT, Decree.AMBER)
	_rule.name = "Rule"
	words.add_child(_rule)
	add_child(_plate)

	_mark = HBoxContainer.new()
	_mark.name = "Mark"
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.add_theme_constant_override(&"separation", 8)
	_mark_icon = _icon(MARK_ICON)
	_mark.add_child(_mark_icon)
	_mark_name = UiStyle.label("", MARK_FONT, Decree.AMBER)
	_mark_name.name = "Name"
	_mark_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mark.add_child(_mark_name)
	add_child(_mark)


func _icon(size: float) -> TextureRect:
	var rect := TextureRect.new()
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.modulate = Decree.AMBER
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect
