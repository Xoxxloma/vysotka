## Rules §8як.8 (task 27, hud_B4): the psychosis in the HUD's dial - an arc bottom
## right (HudDial.PSY_FROM..PSY_TO), filled from its top end by the share of 100,
## its colour PsychosisBar's (by the glitch's tier), the thresholds crossing it,
## the base's (or the floor's) mark longer and paler, the loop's 100 marked; the
## floor's part dark. Its number and the ampoules (×N, grey when none may be
## pricked; the hold's ring by them) in their cells of the plate under the dial
## (set_cells). Everything else is PsychosisBar's: what is shown, its numbers, the
## bonus line out of the loop, the events it listens to; its horizontal bar, its
## marks and their signs hidden here.
class_name PsychosisArc
extends PsychosisBar

## The plate's sizes (GameHud.PLATE_VALUE_FONT, PLATE_CAPTION_FONT): one size of value.
const NUMBER_FONT := 19
const SMALL_CAPTION_FONT := 10
const AMPOULE_FONT := 15
## The capsule's sign before the ampoules' count, and the gap after it.
const ICON_SIZE := Vector2(8.0, 16.0)
const ICON_GAP := 8.0
const COLOR_NUMBER := Palette.GLITCH_PALE
const COLOR_CAPTION := Palette.GLITCH
const TICK_WIDTH := 2.0

## The plate's cells in this control's space (set by GameHud).
var _psy_cell := Rect2()
var _amp_cell := Rect2()
## The plate's caption line's top and its value line (GameHud, from the dashes' cell).
var _caption_y: float = -1.0
var _value_row := Rect2()
var _icon := Rect2()
var _small_caption: Label


func _init() -> void:
	super()
	custom_minimum_size = Vector2(HudDial.SIDE, HudDial.SIDE)


func _ready() -> void:
	super._ready()
	_small_caption = UiStyle.label(tr(CAPTION).to_upper(), SMALL_CAPTION_FONT, COLOR_CAPTION)
	_small_caption.name = "SmallCaption"
	add_child(_small_caption)
	_caption.add_theme_font_size_override(&"font_size", NUMBER_FONT)
	_caption.add_theme_color_override(&"font_color", COLOR_NUMBER)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_layout()


## Where the plate's psychosis and ampoule cells are, in this control's space.
func set_cells(psy_cell: Rect2, amp_cell: Rect2, caption_y: float = -1.0, value_row: Rect2 = Rect2()) -> void:
	_psy_cell = psy_cell
	_amp_cell = amp_cell
	_caption_y = caption_y
	_value_row = value_row
	_layout()


func _layout() -> void:
	if _back == null:
		return
	for part: CanvasItem in [_backing, _back, _fill, _floor_fill, _mid_mark, _high_mark, _base_mark, _top_mark, _mid_label, _high_label, _base_label, _top_label]:
		part.visible = false
	var cell := _psy_cell if _psy_cell.has_area() else Rect2(size.x * 0.52, size.y + HudDial.PLATE_GAP, 70.0, HudDial.PLATE_HEIGHT)
	_caption.text = VALUE_TEXT % roundi(drawn_total())
	# The caption's and the value's lines the plate's others' (the dashes' cell's).
	var caption_top := _caption_y if _caption_y >= 0.0 else cell.position.y + 6.0
	if _small_caption != null:
		_small_caption.reset_size()
		_small_caption.position = Vector2(cell.position.x, caption_top)
	_caption.reset_size()
	var row := _value_row if _value_row.has_area() else Rect2(cell.position.x, caption_top + 12.0, 40.0, _caption.get_minimum_size().y)
	_caption.position = Vector2(cell.position.x, row.end.y - _caption.get_minimum_size().y)
	# The bonus line (out of the loop) under the number's cell.
	_bonus.reset_size()
	_bonus.position = Vector2(cell.position.x, cell.end.y + 2.0)
	_bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# The ampoules: the capsule's sign on the value line, «×N» after it with a gap.
	var amp := _amp_cell if _amp_cell.has_area() else Rect2(cell.end.x + 8.0, cell.position.y, 50.0, cell.size.y)
	if _ampoule.visible and is_instance_valid(_controller):
		_ampoule.text = "×%d" % _controller.ampoules_left()
	_ampoule.add_theme_font_size_override(&"font_size", AMPOULE_FONT)
	_ampoule.reset_size()
	var count := _ampoule.get_minimum_size()
	var middle := row.get_center().y
	_icon = Rect2(Vector2(amp.position.x + 2.0, middle - ICON_SIZE.y * 0.5), ICON_SIZE)
	_ampoule.position = Vector2(_icon.end.x + ICON_GAP, middle - count.y * 0.5)
	_ring.position = _icon.get_center() - Vector2.ONE * RING_SIZE * 0.5
	queue_redraw()


## The ampoule's ring (PsychosisBar's: full when one may be pricked) not in the
## panel: the capsule's sign and «×N» say it by their colour (grey when not).
func _process(delta: float) -> void:
	super._process(delta)
	if _ring != null and _ring.visible:
		_ring.visible = false


func _draw() -> void:
	var half := minf(size.x, size.y) * 0.5
	var center := Vector2(half, half)
	var radius := half * HudDial.PSY_RADIUS
	var width := half * HudDial.PSY_WIDTH
	var span := HudDial.PSY_TO - HudDial.PSY_FROM
	HudDial.band(self, center, radius, width, HudDial.PSY_FROM, HudDial.PSY_TO, HudDial.COLOR_PSY_BACK)
	# §8яа.1: the floor's part dark.
	if _floor and _base > 0.0:
		HudDial.band(self, center, radius, width, HudDial.PSY_FROM, HudDial.PSY_FROM + span * clampf(_base / SCALE_MAX, 0.0, 1.0), COLOR_FLOOR_FILL)
	var lit := clampf(drawn_total() / SCALE_MAX, 0.0, 1.0)
	HudDial.band(self, center, radius, width, HudDial.PSY_FROM, HudDial.PSY_FROM + span * lit, fill_color())
	var inner := radius - width * 0.5 - 2.0
	var outer := radius + width * 0.5 + 2.0
	for value in [_threshold(&"psychosis/glitch_mid"), _threshold(&"psychosis/glitch_high")]:
		HudDial.tick(self, center, inner, outer, HudDial.PSY_FROM + span * clampf(value / SCALE_MAX, 0.0, 1.0), COLOR_THRESHOLD, TICK_WIDTH)
	if _base > 0.0:
		HudDial.tick(self, center, inner - 3.0, outer + 3.0, HudDial.PSY_FROM + span * clampf(_base / SCALE_MAX, 0.0, 1.0), COLOR_BASE, TICK_WIDTH)
	if _loop:
		HudDial.tick(self, center, inner, outer, HudDial.PSY_TO, COLOR_THRESHOLD, TICK_WIDTH)
	# The ampoule's sign before its count: a small capsule, pale violet (grey when it may not be pricked).
	if _ampoule.visible:
		var color := _ampoule.get_theme_color(&"font_color")
		var capsule := StyleBoxFlat.new()
		capsule.draw_center = false
		capsule.border_color = color
		capsule.set_border_width_all(2)
		capsule.set_corner_radius_all(int(ICON_SIZE.x * 0.5))
		draw_style_box(capsule, _icon)
