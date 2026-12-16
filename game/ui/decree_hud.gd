## Rules §8ям.3 (task 31): the decree on the screen. As it begins, a plate at
## the top for PLATE_SEC - its sign, its name (DECREE_<ID>_NAME) and its rule in
## one line (DECREE_<ID>_RULE); while the fight lasts, its sign and name by the
## wave counter (under the room's line). The Housekeeper's amber (Decree.AMBER),
## no red. RunOverlay puts it on the HUD and tells it (begin, end, fighting).
## Rules §8ян.5, task 33.9 (the author on build task-31d: «а это была рулетка — я не
## увидел»): the plate 5 s (was 3), larger (was a 64 px sign, the heading's
## and the body's fonts), still at the top's middle; the mark's sign by the
## wave counter pulses its first MARK_PULSE_SEC.
extends Control

const PLATE_SEC := 5.0
const FADE_SEC := 0.4
## Under the room's line (GameHud: the line at 14 px, the house's plate at 58).
const TOP := 58.0
const ICON := 96.0
const NAME_FONT := UiStyle.FONT_TITLE
const RULE_FONT := UiStyle.FONT_HEADING
const BORDER := 3
const MARK_ICON := 30.0
const MARK_FONT := UiStyle.FONT_BODY
## 33.9: the mark's sign pulses this long as it first shows - MARK_PULSES
## times, up to MARK_PULSE_SCALE its size.
const MARK_PULSE_SEC := 2.0
const MARK_PULSES := 3
const MARK_PULSE_SCALE := 0.45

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
## 33.9: the mark's pulse left, and whether this decree's mark has had it.
var _pulse_left: float = 0.0
var _pulsed: bool = false


func _ready() -> void:
	name = "DecreeHud"
	add_to_group(Decree.HUD_GROUP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_refresh()


## §8яэ (task 71): a decree's live count by its mark («НАРУШЕНИЙ 2 ИЗ 3»), till the next.
func set_count(text: String) -> void:
	if id != &"":
		_mark_name.text = Decree.name_of(id) + (" · " + text if text != "" else "")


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
	_pulsed = false
	_pulse_left = 0.0
	_refresh()


## The room's decree ended (the room left, another one forced).
func end() -> void:
	id = &""
	_left = 0.0
	_pulse_left = 0.0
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


## 33.9: the mark's sign pulsing now (its first MARK_PULSE_SEC).
func mark_pulsing() -> bool:
	return _mark.visible and _pulse_left > 0.0


func _process(delta: float) -> void:
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
		_plate.modulate.a = clampf(_left / FADE_SEC, 0.0, 1.0)
		if _left <= 0.0:
			_refresh()
	if _pulse_left > 0.0:
		_pulse_left = maxf(_pulse_left - delta, 0.0)
		_pulse()


## The mark's sign: MARK_PULSES swells over MARK_PULSE_SEC, its own size after.
func _pulse() -> void:
	var done := 1.0 - _pulse_left / MARK_PULSE_SEC
	var swell := pow(sin(PI * float(MARK_PULSES) * done), 2.0) if _pulse_left > 0.0 else 0.0
	_mark_icon.pivot_offset = _mark_icon.size * 0.5
	_mark_icon.scale = Vector2.ONE * (1.0 + MARK_PULSE_SCALE * swell)


func _refresh() -> void:
	_plate.visible = id != &"" and _left > 0.0
	if _plate.visible:
		_plate.modulate.a = clampf(_left / FADE_SEC, 0.0, 1.0)
		_place(_plate)
	_mark.visible = id != &"" and _fighting and not _plate.visible
	if _mark.visible:
		_place(_mark)
		if not _pulsed:
			_pulsed = true
			_pulse_left = MARK_PULSE_SEC
	_pulse()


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
	band.set_border_width_all(BORDER)
	band.content_margin_left = 24.0
	band.content_margin_right = 30.0
	band.content_margin_top = 12.0
	band.content_margin_bottom = 12.0
	_plate.add_theme_stylebox_override(&"panel", band)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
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
