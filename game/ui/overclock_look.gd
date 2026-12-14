## Rules §8яу.6 (task 50): a «перепрошитый» augmentation (the author's name for an
## overclocked one, task 50 «Имена») in the interface - the glitch's and
## psychosis' look (art bible §2; task 57, the author's variant D: static in a
## steady thin white contour, was violet), and a shape of its own as well (art
## bible §2.6: never by colour alone): a toothed edge, a part run past its rating.
## Whatever it draws in COLOR (the static's key) its canvas turns into static,
## the edge of it the white line (art/static_look.gd: the canvas wears it here).
##  - draw_edge(): its chamber's edge on the drum widget's dial (a chamber of
##    DIAL_RADIUS and its scale) - a static rim over the chamber's own and teeth out;
##  - draw_frame_edge(): the same toothed ring round its card's frame (CardFrame);
##  - card_box() / style_card(): the choice's card itself rimmed with static;
##  - note(): the line «перепрошит: +10 психоза за выстрел» (a passive one's «… за
##    осечку») under its card, in NOTE_COLOR;
##  - EDGE_PICTURE: the same toothed ring as a picture, for the mark over the hero.
## No class_name: preload("res://ui/overclock_look.gd").
extends RefCounted

const STATIC := preload("res://art/static_look.gd")
## The static (its canvas's material turns it so); a thin line of it is all edge -
## the static's white line.
const COLOR := STATIC.KEY
const COLOR_PALE := Palette.GLITCH_PALE
## Under the frame's ring: the static's black, a soft dark round it.
const COLOR_DEEP := Palette.GLITCH_DEEP
## The card's line under its frame: the static's cold white (a text, not a rim);
## its words by the chamber's type (the scriptwriter's keys).
const NOTE_COLOR := Palette.GLITCH_PALE
const NOTE_SHOT_KEY := &"OVERCLOCK_TAG_SHOT"
const NOTE_MISFIRE_KEY := &"OVERCLOCK_TAG_MISFIRE"
## The toothed ring as a white picture (its shape for the world's static:
## STATIC.picture_material), the dial's edge drawn big: the mark over the hero
## (ChamberMark); the share of its side the chamber inside it takes.
const EDGE_PICTURE := "res://art/ui/overclock_edge.png"
const EDGE_PICTURE_INNER := 0.72
## The dial's chamber the edge is measured on (DialChamber.DIAL_RADIUS: hud_B4's 15 px).
const DIAL_RADIUS := 15.0
## The dial's edge: its rim's width, its teeth (how many, from the chamber's rim
## out how far), their line's width - all at DIAL_RADIUS, scaled with it. Task 57:
## the rim 3 (was 2): a grain between its two white lines.
const EDGE_RIM := 3.0
const EDGE_TEETH := 10
const EDGE_IN := 1.0
const EDGE_OUT := 4.0
const EDGE_LINE := 1.5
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
## The card's own box: its border, static (task 57: 4 and 5, were 3 and 4 - a
## grain between the border's two white lines).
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


## The line under a «перепрошитый» augmentation's card: its shot's psychosis, or
## a passive one's misfire's; "" while the table has no words for it.
static func note(passive: bool) -> String:
	var key := NOTE_MISFIRE_KEY if passive else NOTE_SHOT_KEY
	var text := Strings.of(key)
	return "" if text == String(key) else text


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
		var look := load("res://ui/overclock_look.gd") as GDScript
		var r := minf(size.x, size.y) * 0.5
		if frame:
			look.call(&"draw_frame_edge", self, size * 0.5, r - 2.0)
		else:
			look.call(&"draw_edge", self, size * 0.5, r)
