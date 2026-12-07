## Rules §8як.8 (task 27, the author's pick hud_B4): the HUD's panel - one dial
## in the bottom-left corner with a plate of numbers under it. In the dial: the
## drum in the middle (DrumWidget, its recharge ring pale #D3F4EF), the health
## an arc on the left in steps of 10 % (the hero's teal), the armour steel plates
## outside the health arc's start, the dashes three short arcs top right (cold
## blue #7FA9FF, the charging one filling), the psychosis an arc bottom right
## with its thresholds marked (violet; PsychosisArc). No red but low health's.
##
## This control is the dial's disc and its edge; its parts are their own
## controls laid over it, each the dial's square: HealthArc and ArmorArc
## (ProgressBars - value, maximum, the colours in their "fill" style, which they
## do not draw as a bar), DashArcs, PsychosisArc. Angles are Godot's draw_arc's:
## degrees from 3 o'clock, clockwise on the screen (90 down, 270 up).
class_name HudDial
extends Control

## The dial's side (the UI's 1600 x 900), the plate under it.
const SIDE := 270.0
const PLATE_GAP := 8.0
const PLATE_HEIGHT := 58.0
const PLATE_WIDTH := 300.0
## The drum in the middle: this share of the dial's side.
const DRUM_SHARE := 0.68

const COLOR_DISC := Color(0.025, 0.035, 0.055, 0.9)
const COLOR_EDGE := Color(0.62, 0.7, 0.8, 0.35)
const COLOR_HEALTH := Palette.HERO
const COLOR_HEALTH_BACK := Color(0.06, 0.2, 0.21, 0.9)
## Steel (§8м.2's grey, the rules' «сталь»).
const COLOR_ARMOR := Palette.GREY
const COLOR_ARMOR_BACK := Color(0.3, 0.32, 0.36, 0.45)
const COLOR_DASH := Color("#7fa9ff")
const COLOR_DASH_BACK := Color(0.16, 0.21, 0.32, 0.9)
const COLOR_PSY_BACK := Color(0.16, 0.07, 0.28, 0.9)
## The drum's recharge ring (DrumWidget.COLOR_RING).
const COLOR_RING := Color("#d3f4ef")

const HEALTH_FROM := 125.0
const HEALTH_TO := 268.0
const HEALTH_STEPS := 10
const ARMOR_FROM := 97.0
const ARMOR_TO := 123.0
const ARMOR_PLATES := 5
const DASH_FROM := -82.0
const DASH_TO := -36.0
const DASH_GAP := 4.0
const PSY_FROM := -28.0
const PSY_TO := 86.0
## The gap between two steps of an arc, degrees.
const STEP_GAP := 1.8

## Radii and widths as shares of the dial's half side.
const HEALTH_RADIUS := 0.835
const HEALTH_WIDTH := 0.13
const ARMOR_RADIUS := 0.965
const ARMOR_WIDTH := 0.055
const DASH_RADIUS := 0.86
const DASH_WIDTH := 0.1
const PSY_RADIUS := 0.85
const PSY_WIDTH := 0.1
const EDGE_RADIUS := 0.99


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(SIDE, SIDE)
	resized.connect(queue_redraw)


func _draw() -> void:
	var half := minf(size.x, size.y) * 0.5
	var center := size * 0.5
	draw_circle(center, half * EDGE_RADIUS, COLOR_DISC)
	draw_arc(center, half * EDGE_RADIUS, 0.0, TAU, 128, COLOR_EDGE, 1.5, true)


## An arc of `width` round `radius` from `from` to `to` degrees.
static func band(item: CanvasItem, center: Vector2, radius: float, width: float, from: float, to: float, color: Color) -> void:
	if to - from < 0.05 or color.a <= 0.0:
		return
	var points := maxi(4, ceili((to - from) / 2.5))
	item.draw_arc(center, radius, deg_to_rad(from), deg_to_rad(to), points, color, width, true)


## The point at `angle` degrees, `radius` from `center`.
static func at(center: Vector2, radius: float, angle: float) -> Vector2:
	return center + Vector2.from_angle(deg_to_rad(angle)) * radius


## A line across an arc at `angle`: from `inner` to `outer` radius.
static func tick(item: CanvasItem, center: Vector2, inner: float, outer: float, angle: float, color: Color, width: float) -> void:
	item.draw_line(at(center, inner, angle), at(center, outer, angle), color, width, true)


## Rules §8як.8: the health - an arc on the left in HEALTH_STEPS steps, filled
## from its bottom; its colours its styles' (the "fill" teal, red when low; the
## "background"'s border red with the inspector's mark, §8яв.3а).
class HealthArc:
	extends ProgressBar

	var fill_box := StyleBoxFlat.new()
	var back_box := StyleBoxFlat.new()

	func _init() -> void:
		show_percentage = false
		step = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(SIDE, SIDE)
		# The styles hold the colours; the bar itself is not drawn as one.
		fill_box.draw_center = false
		fill_box.bg_color = COLOR_HEALTH
		back_box.draw_center = false
		back_box.bg_color = COLOR_HEALTH_BACK
		back_box.border_color = Color(0.0, 0.0, 0.0, 0.0)
		add_theme_stylebox_override(&"fill", fill_box)
		add_theme_stylebox_override(&"background", back_box)
		value_changed.connect(func(_value: float) -> void: queue_redraw())
		changed.connect(queue_redraw)
		resized.connect(queue_redraw)

	func lit_share() -> float:
		return clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0

	func _draw() -> void:
		var half := minf(size.x, size.y) * 0.5
		var center := size * 0.5
		var radius := half * HEALTH_RADIUS
		var width := half * HEALTH_WIDTH
		var span := HEALTH_TO - HEALTH_FROM
		var lit_to := HEALTH_FROM + span * lit_share()
		var piece := span / HEALTH_STEPS
		for i in HEALTH_STEPS:
			var from := HEALTH_FROM + piece * i + STEP_GAP * 0.5
			var to := HEALTH_FROM + piece * (i + 1) - STEP_GAP * 0.5
			HudDial.band(self, center, radius, width, from, to, back_box.bg_color)
			if lit_to > from:
				HudDial.band(self, center, radius, width, from, minf(to, lit_to), fill_box.bg_color)
		# §8яв.3а: the inspector's mark - the arc edged red.
		if back_box.border_width_top > 2 and back_box.border_color.a > 0.0:
			for edge in [radius - width * 0.5 - 1.5, radius + width * 0.5 + 1.5]:
				HudDial.band(self, center, edge, 2.0, HEALTH_FROM, HEALTH_TO, back_box.border_color)


## Rules §8як.8: the armour - steel plates outside the health arc's start, lit
## from its bottom by the share left; its colour its "fill" style's (§8м.2 grey).
class ArmorArc:
	extends ProgressBar

	var fill_box := StyleBoxFlat.new()
	var back_box := StyleBoxFlat.new()

	func _init() -> void:
		show_percentage = false
		step = 0.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(SIDE, SIDE)
		fill_box.draw_center = false
		fill_box.bg_color = COLOR_ARMOR
		back_box.draw_center = false
		back_box.bg_color = COLOR_ARMOR_BACK
		add_theme_stylebox_override(&"fill", fill_box)
		add_theme_stylebox_override(&"background", back_box)
		value_changed.connect(func(_value: float) -> void: queue_redraw())
		changed.connect(queue_redraw)
		resized.connect(queue_redraw)

	func _draw() -> void:
		var half := minf(size.x, size.y) * 0.5
		var center := size * 0.5
		var radius := half * ARMOR_RADIUS
		var width := half * ARMOR_WIDTH
		var span := ARMOR_TO - ARMOR_FROM
		# Lit from the health arc's start downwards: the plates nearest it go last.
		var share := clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0
		var lit_from := ARMOR_TO - span * share
		var piece := span / ARMOR_PLATES
		for i in ARMOR_PLATES:
			var from := ARMOR_FROM + piece * i + STEP_GAP
			var to := ARMOR_FROM + piece * (i + 1) - STEP_GAP
			HudDial.band(self, center, radius, width, from, to, back_box.bg_color)
			if to > lit_from:
				HudDial.band(self, center, radius, width, maxf(from, lit_from), to, fill_box.bg_color)


## Rules §8як.8: the dashes - a short arc each top right, the ready ones whole,
## the one charging filling as it charges (its share), the others dark.
class DashArcs:
	extends Control

	var ready_count: int = 0
	var maximum: int = 0
	var charging: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(SIDE, SIDE)
		resized.connect(queue_redraw)

	func show_charges(current: int, most: int, share: float) -> void:
		if current == ready_count and most == maximum and is_equal_approx(share, charging):
			return
		ready_count = current
		maximum = most
		charging = clampf(share, 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		if maximum <= 0:
			return
		var half := minf(size.x, size.y) * 0.5
		var center := size * 0.5
		var radius := half * DASH_RADIUS
		var width := half * DASH_WIDTH
		var piece := (DASH_TO - DASH_FROM - DASH_GAP * (maximum - 1)) / maximum
		for i in maximum:
			var from := DASH_FROM + i * (piece + DASH_GAP)
			var to := from + piece
			HudDial.band(self, center, radius, width, from, to, COLOR_DASH_BACK)
			if i < ready_count:
				HudDial.band(self, center, radius, width, from, to, COLOR_DASH)
			elif i == ready_count and charging > 0.0:
				HudDial.band(self, center, radius, width, from, from + piece * charging, Color(COLOR_DASH, 0.55))
