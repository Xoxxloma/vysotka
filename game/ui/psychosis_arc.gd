## Rules §8як.8 (task 27, hud_B4): the psychosis in the HUD's dial as the approved
## mock-up has it - an arc bottom right (HudDial.PSY_FROM..PSY_TO, its radius 104,
## 10 wide) on its dark track, filled from its top end by the share of 100 with
## static in a steady white contour (task 57, the author's variant D: the static's
## grain harsher as psychosis grows), its thresholds marked across it (white over
## a dark stroke), the floor's part dark (§8яа.1); on the plate «ПСИХОЗ» over its
## number (a steady cold white) and the ampoule - the mock-up's glass (a rounded
## white outline, static in its lower half) and «×N» after it, all grey when none
## may be pricked.
## Everything else is PsychosisBar's: what is shown, its numbers, the bonus line
## out of the loop, the events it listens to; its horizontal bar, marks and signs
## hidden here, and its readiness ring (the glass's colour says it).
class_name PsychosisArc
extends PsychosisBar

## The plate's sizes (the mock-up's values_row): the number 15 bold, the caption 7.
const NUMBER_FONT := 15
const SMALL_CAPTION_FONT := 7
## The ampoule (the mock-up's ampoule(x, y, s) with s 0.85): from the values' left
## 216, 9 over the baseline; its glass 8 x 16 (radius 4), the liquid 4.8 x 7.4
## (radius 2) at 1.6 in and 1 down from its anchor, «×N» 12 at 12 to the right.
const AMPOULE_X := 216.0
const AMPOULE_UP := 9.0
const AMPOULE_S := 0.85
const GLASS_LINE := 1.6
const PSY_X := 168.0
const CAPTION_UP := 13.0

var _small_caption: Label
## The ampoule's anchor in this control's space.
var _glass_at := Vector2.ZERO


func _init() -> void:
	super()
	custom_minimum_size = Vector2(HudDial.SIDE, HudDial.SIDE)


func _ready() -> void:
	super._ready()
	_small_caption = UiStyle.label(tr(CAPTION).to_upper(), SMALL_CAPTION_FONT, HudDial.COLOR_PSY_WORD)
	_small_caption.name = "SmallCaption"
	add_child(_small_caption)
	for label: Label in [_small_caption, _caption, _ampoule]:
		label.add_theme_constant_override(&"outline_size", 0)
	_small_caption.add_theme_font_override(&"font", HudDial.plate_font(false, true))
	_caption.add_theme_font_override(&"font", HudDial.plate_font(true, false))
	_caption.add_theme_font_size_override(&"font_size", NUMBER_FONT)
	_caption.add_theme_color_override(&"font_color", HudDial.COLOR_PSY_WORD)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ampoule.add_theme_font_size_override(&"font_size", roundi(12.0 * AMPOULE_S))
	_layout()


## A point of the mock-up's panel in this control's space (its origin the dial's).
static func _local(x: float, y: float) -> Vector2:
	return Vector2(x, y) - HudDial.DIAL_AT


func _layout() -> void:
	if _back == null:
		return
	for part: CanvasItem in [_backing, _back, _fill, _floor_fill, _mid_mark, _high_mark, _base_mark, _top_mark, _mid_label, _high_label, _base_label, _top_label]:
		part.visible = false
	_caption.text = VALUE_TEXT % roundi(drawn_total())
	var left := HudDial.VALUES_LEFT
	var base := HudDial.VALUES_BASELINE
	if _small_caption != null:
		HudDial.on_baseline(_small_caption, _local(left + PSY_X, base - CAPTION_UP))
	HudDial.on_baseline(_caption, _local(left + PSY_X, base))
	# The bonus line (out of the loop) over the dial's top right (the panel's foot
	# is the screen's).
	_bonus.reset_size()
	_bonus.position = Vector2(size.x * 0.5, -_bonus.get_minimum_size().y - 2.0)
	_bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_glass_at = _local(left + AMPOULE_X, base - AMPOULE_UP)
	if _ampoule.visible and is_instance_valid(_controller):
		_ampoule.text = "×%d" % _controller.ampoules_left()
	HudDial.on_baseline(_ampoule, _glass_at + Vector2(12.0, 7.0) * AMPOULE_S)
	_ring.position = _glass_at
	queue_redraw()


## The ampoule's ring (PsychosisBar's: full when one may be pricked) not in the
## panel: the capsule's sign and «×N» say it by their colour (grey when not).
func _process(delta: float) -> void:
	super._process(delta)
	if _ring != null and _ring.visible:
		_ring.visible = false


func _draw() -> void:
	var k := HudDial.unit(self)
	var center := size * 0.5
	var radius := HudDial.PSY_RADIUS * k
	var width := HudDial.PSY_WIDTH * k
	var span := HudDial.PSY_TO - HudDial.PSY_FROM
	HudDial.band(self, center, radius, width, HudDial.PSY_FROM, HudDial.PSY_TO, HudDial.COLOR_PSY_BACK)
	# §8яа.1: the floor's part dark.
	if _floor and _base > 0.0:
		HudDial.band(self, center, radius, width, HudDial.PSY_FROM, HudDial.PSY_FROM + span * clampf(_base / SCALE_MAX, 0.0, 1.0), COLOR_FLOOR_FILL)
	var lit := clampf(drawn_total() / SCALE_MAX, 0.0, 1.0)
	HudDial.band(self, center, radius, width, HudDial.PSY_FROM, HudDial.PSY_FROM + span * lit, fill_color())
	for value in [_threshold(&"psychosis/glitch_mid"), _threshold(&"psychosis/glitch_high")]:
		var angle := HudDial.PSY_FROM + span * clampf(value / SCALE_MAX, 0.0, 1.0)
		HudDial.tick(self, center, (HudDial.PSY_MARK_IN - 1.0) * k, (HudDial.PSY_MARK_OUT + 1.0) * k, angle, HudDial.COLOR_PSY_MARK_EDGE, 3.6)
		HudDial.tick(self, center, HudDial.PSY_MARK_IN * k, HudDial.PSY_MARK_OUT * k, angle, HudDial.COLOR_PSY_MARK, 1.6)
	if _ampoule.visible:
		_draw_ampoule()


## The mock-up's ampoule at its anchor: the glass's rounded outline (the static's
## cold white), the liquid in its lower half (static); grey (the count's grey)
## when none may be pricked.
func _draw_ampoule() -> void:
	var s := AMPOULE_S
	var off := _ampoule.get_theme_color(&"font_color") != COLOR_AMPOULE
	var glass := StyleBoxFlat.new()
	glass.draw_center = false
	glass.border_color = COLOR_AMPOULE_OFF if off else HudDial.COLOR_PSY_WORD
	glass.set_border_width_all(roundi(GLASS_LINE))
	glass.set_corner_radius_all(roundi(4.0 * s))
	glass.anti_aliasing = true
	draw_style_box(glass, Rect2(_glass_at + Vector2(0.0, -6.0 * s), Vector2(8.0, 16.0) * s))
	var liquid := StyleBoxFlat.new()
	liquid.bg_color = COLOR_AMPOULE_OFF if off else COLOR_FILL
	liquid.set_corner_radius_all(roundi(2.0 * s))
	liquid.anti_aliasing = true
	draw_style_box(liquid, Rect2(_glass_at + Vector2(1.6, 1.0) * s, Vector2(4.8, 7.4) * s))
