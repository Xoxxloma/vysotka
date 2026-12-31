## What gives psychosis with a shot, in the interface - an overclocked («перепрошитый») chamber (§8яу.6), a flashed
## («прошитая») card of the drum: static in a thin white contour plus a toothed edge, never by colour alone
## (art-bible §2.6). Whatever it draws in COLOR its canvas turns into static (art/static_look.gd). No class_name: preload("res://ui/overclock_look.gd").
extends RefCounted

const SELF := preload("res://ui/overclock_look.gd")
const STATIC := preload("res://art/static_look.gd")
## The static (its canvas's material turns it so); a thin line of it is all edge -
## the static's white line.
const COLOR := STATIC.KEY
const COLOR_PALE := Palette.GLITCH_PALE
## Under the frame's ring: the static's black, a soft dark round it.
const COLOR_DEEP := Palette.GLITCH_DEEP
## The card's line under its frame: the static's cold white (a text, not a rim).
const NOTE_COLOR := Palette.GLITCH_PALE
const NOTE_SHOT_KEY := &"OVERCLOCK_TAG_SHOT"
const FLASH_SHOT_KEY := &"FLASH_TAG_SHOT"
const FLASH_KNOB := &"psychosis/flash_shot"
## The toothed ring as a white picture (its shape for the world's static:
## STATIC.picture_material), the dial's edge drawn big: the mark over the hero
## (ChamberMark); the share of its side the chamber inside it takes.
const EDGE_PICTURE := "res://art/ui/overclock_edge.png"
const EDGE_PICTURE_INNER := 0.72
## The dial's chamber the edge is measured on (DialChamber.DIAL_RADIUS).
const DIAL_RADIUS := 15.0
## The dial's edge: its rim's width, its teeth (how many, how far out), their line's width - at DIAL_RADIUS,
## scaled with it. The rim wide enough to show a grain between its two white lines.
const EDGE_RIM := 3.0
const EDGE_TEETH := 10
const EDGE_IN := 1.0
const EDGE_OUT := 4.0
const EDGE_LINE := 1.5
## The band along a passive's hexagon, outside it (its level's notches and its letters stay clear), at DIAL_RADIUS: its
## width, a grain between its two white lines, and its middle off the hexagon.
const BAND := 4.0
const BAND_OUT := 2.4
## The frame's ring: its teeth, from the frame's edge out how far (a share of its
## half), its line's width (a share too, at least FRAME_LINE_MIN px); a soft dark
## under it (it reads over a light card).
const FRAME_TEETH := 28
const FRAME_IN := 0.02
const FRAME_OUT := 0.085
const FRAME_LINE := 0.022
const FRAME_LINE_MIN := 2.0
const FRAME_GLOW := 0.06
const FRAME_GLOW_ALPHA := 0.5
## The card's own box: its static border, wide enough for a grain between its two white lines.
const CARD_BORDER := 4
const CARD_BORDER_FOCUS := 5


## A closed toothed ring round `centre`: `teeth` points out to `outer`, the notches
## between them on `inner`; turned by `turn` (radians).
static func teeth_points(centre: Vector2, inner: float, outer: float, teeth: int, turn: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var n := maxi(teeth, 3)
	for index in n * 2:
		var radius := outer if index % 2 == 0 else inner
		points.append(centre + Vector2.from_angle(turn + PI * float(index) / float(n)) * radius)
	points.append(points[0])
	return points


## The overclock's edge on a dial's chamber at `centre`, `r` its radius (the
## dial's: DIAL_RADIUS at its base size): a static rim over the chamber's own and
## a toothed ring out of it (thin: the static's white line).
static func draw_edge(canvas: CanvasItem, centre: Vector2, r: float) -> void:
	STATIC.wear(canvas)
	var s := r / DIAL_RADIUS
	canvas.draw_arc(centre, r - EDGE_RIM * 0.5 * s, 0.0, TAU, 40, COLOR, EDGE_RIM * s, true)
	canvas.draw_polyline(teeth_points(centre, r + EDGE_IN * s, r + EDGE_OUT * s, EDGE_TEETH, -PI * 0.5), COLOR, EDGE_LINE * s, true)


## The static along a hexagon at `centre`, `r` its half across the points, the first of them at `turn` (radians):
## a flashed passive's edge.
static func draw_band(canvas: CanvasItem, centre: Vector2, r: float, turn: float) -> void:
	STATIC.wear(canvas)
	var s := r / DIAL_RADIUS
	var points := PackedVector2Array()
	for index in 6:
		points.append(centre + Vector2.from_angle(turn + TAU * float(index) / 6.0) * (r + BAND_OUT * s / cos(PI / 6.0)))
	# It closes in the middle of a side, where the two ends make no notch.
	var middle := (points[0] + points[5]) * 0.5
	points.insert(0, middle)
	points.append(middle)
	canvas.draw_polyline(points, COLOR, BAND * s, true)


## The overclock's ring round a card's frame at `centre`, `radius` its half (as
## CardFrame.draw_frame takes them): a soft dark under a toothed line of static.
static func draw_frame_edge(canvas: CanvasItem, centre: Vector2, radius: float) -> void:
	if radius <= 2.0:
		return
	STATIC.wear(canvas)
	var line := maxf(radius * FRAME_LINE, FRAME_LINE_MIN)
	canvas.draw_arc(centre, radius * (1.0 + (FRAME_IN + FRAME_OUT) * 0.5), 0.0, TAU, 96, Color(COLOR_DEEP, FRAME_GLOW_ALPHA), radius * FRAME_GLOW, true)
	canvas.draw_polyline(teeth_points(centre, radius * (1.0 + FRAME_IN), radius * (1.0 + FRAME_OUT), FRAME_TEETH, -PI * 0.5), COLOR, line, true)


## The overclocked card's box: `base` (a button's own, its theme's) with a border
## of static `width` px (its canvas must wear the static: style_card); a plain
## dark box when `base` is no flat box.
static func card_box(base: StyleBox = null, width: int = CARD_BORDER) -> StyleBoxFlat:
	var box: StyleBoxFlat
	if base is StyleBoxFlat:
		box = (base as StyleBoxFlat).duplicate() as StyleBoxFlat
	else:
		box = StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.1, 0.12, 0.6)
		box.set_corner_radius_all(3)
	box.border_color = COLOR
	box.set_border_width_all(width)
	box.anti_aliasing = true
	box.anti_aliasing_size = 1.0
	return box


## Rims `button` with static in every state but its focus's (its own bright
## outline stays on top of it).
static func style_card(button: Button) -> void:
	STATIC.wear(button)
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		button.add_theme_stylebox_override(state, card_box(button.get_theme_stylebox(state), CARD_BORDER_FOCUS if state == &"hover" else CARD_BORDER))


## The line under an overclocked card: its shot's psychosis, `price` (a passive one is never overclocked, §8яу.4а).
static func note(price: float) -> String:
	return Strings.fill(NOTE_SHOT_KEY, {"price": roundi(price)})


## What `takings` flashed ones of an augment add to a shot's psychosis.
static func flash_price(takings: int) -> float:
	return PsychosisLoop.tuned(FLASH_KNOB) * takings


## The line of what flashed cards add to every shot's psychosis, `price` - one card's or the whole drum's.
static func flash_note(price: float) -> String:
	return Strings.fill(FLASH_SHOT_KEY, {"price": price})


## What `chamber` of `drum` holds wears the edge: it is overclocked, or was taken flashed at least once.
static func marks(drum: Drum, chamber: int) -> bool:
	return drum.is_overclocked_chamber(chamber) or drum.flashed_of(drum.module_at(chamber)) > 0


## A Control that draws the overclock's edge round its own box: a dial chamber's
## (draw_edge; `frame` false) or a card frame's (draw_frame_edge) - for a screen
## that lays the chamber out in containers (the pause's «Прокачка»).
class Edge:
	extends Control

	var frame: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.5
		if frame:
			SELF.draw_frame_edge(self, size * 0.5, r - 2.0)
		else:
			SELF.draw_edge(self, size * 0.5, r)
