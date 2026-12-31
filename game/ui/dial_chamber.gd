## A drum chamber's look (§8як.8): on the HUD's dial (DrumWidget) and on the screens that show the drum large, chamber
## choice and reorder. Category from its card; rims and halo scaled from DIAL_RADIUS; an overclocked one and a flashed one wear the
## static edge (§8яу.6), a silent one its felt (§8ш.9), in a jam (§8т.8) all of it is grey. No class_name: preload("res://ui/dial_chamber.gd").
extends RefCounted

const OVERCLOCK := preload("res://ui/overclock_look.gd")
const MUTE := preload("res://ui/mute_look.gd")
const PIPS := preload("res://ui/level_pips.gd")
## The dial chamber's radius the rims and halo are measured on.
const DIAL_RADIUS := 15.0
## The ring's share of the dial's pale (the screens' chambers' names cross it).
const RING_ALPHA := 0.45
const DIAL_TEAL := Color("#52c7c2")
const DIAL_ACTIVE := Color("#2e7875")
const DIAL_PASSIVE := Color("#173638")
const DIAL_PASSIVE_RIM := Color("#3e8c88")
const DIAL_EMPTY := Color("#252b33")
const DIAL_EMPTY_RIM := Color("#6b7380")
## §8т.8: a chamber of a drum jammed in a fixer's field.
const COLOR_JAMMED := Color(0.42, 0.43, 0.46)
const COLOR_JAMMED_RIM := Color(0.6, 0.61, 0.64)
## An icon's size, a share of its chamber's diameter (the empty one's dashed circle a little larger: the chamber is its
## own); its glow under the hammer and elsewhere.
const ICON_SHARE := 0.66
const ICON_SHARE_SPECIAL := 0.78
const ICON_GLOW_HAMMER := 1.0
const ICON_GLOW := 0.45
## A chamber's level notches on the top of its rim: each this long round it (degrees), the gap between two; a held one's
## width and a dim one's at DIAL_RADIUS.
const NOTCH_DEG := 26.0
const NOTCH_GAP_DEG := 9.0
const NOTCH_HELD := 3.8
const NOTCH_THIN := 1.6
## The held notches: the dial's light grey-white, not the hero's teal, because a level is no signal; the open
## ones dim; the locked ones dimmer, dotted.
const LEVEL_INK := Color(0.9, 0.92, 0.96)
const OPEN_INK := Color(0.62, 0.68, 0.76, 0.8)
const LOCKED_INK := Color(0.5, 0.54, 0.6, 0.7)
## An empty chamber is smaller than a loaded one.
const EMPTY_SHARE := 0.86


## What `chamber` of `drum` is drawn as: &"active", &"passive" or &"empty".
static func kind_of(drum: Drum, chamber: int) -> StringName:
	if drum.module_at(chamber) == ModuleDb.NONE:
		return &"empty"
	if drum.is_passive_chamber(chamber):
		return &"passive"
	return &"active"


## The dial's ring at rest (recharge done, whole) round `middle`, `radius` - the screen's own place and width,
## RING_ALPHA of it so the chambers' names stay readable.
static func draw_ring(canvas: CanvasItem, middle: Vector2, radius: float, width: float = 4.0) -> void:
	canvas.draw_arc(middle, radius, 0.0, TAU, 96, Color(HudDial.COLOR_RING, RING_ALPHA), width, true)


## Draws `chamber` of `drum` on `canvas` at `centre`, `r` its radius; `hammer`: the one under the hammer (its halo, its
## icon's glow up); `jammed`: the drum in a fixer's field.
static func draw(canvas: CanvasItem, drum: Drum, chamber: int, centre: Vector2, r: float, hammer: bool, jammed: bool = false) -> void:
	var s := r / DIAL_RADIUS
	var kind := kind_of(drum, chamber)
	if hammer:
		canvas.draw_arc(centre, r + 5.0 * s, 0.0, TAU, 48, Color(DIAL_TEAL, 0.45), 2.0 * s, true)
	match kind:
		&"active":
			disc(canvas, centre, r, COLOR_JAMMED if jammed else DIAL_ACTIVE, COLOR_JAMMED_RIM if jammed else DIAL_TEAL, 2.0 * s)
		&"empty":
			draw_empty(canvas, centre, r)
		_:
			var points := PackedVector2Array()
			for i in 6:
				var angle := deg_to_rad(60.0 * i + 30.0)
				points.append(centre + Vector2(cos(angle), sin(angle)) * r)
			canvas.draw_colored_polygon(points, COLOR_JAMMED if jammed else DIAL_PASSIVE)
			points.append(points[0])
			canvas.draw_polyline(points, COLOR_JAMMED_RIM if jammed else DIAL_PASSIVE_RIM, 1.6 * s, true)
	if OVERCLOCK.marks(drum, chamber) and not jammed:
		if kind == &"passive":
			OVERCLOCK.draw_band(canvas, centre, r, PI / 6.0)
		else:
			OVERCLOCK.draw_edge(canvas, centre, r)
	var module := drum.module_at(chamber)
	if MUTE.is_mute(drum, chamber):
		MUTE.draw(canvas, module, centre, r)
		return
	var size := 2.0 * r * (ICON_SHARE_SPECIAL if kind == &"empty" else ICON_SHARE)
	if jammed:
		ChamberIcon.draw_icon(canvas, ChamberIcon.texture_of(ChamberIcon.icon_of(kind, module)), centre, size, COLOR_JAMMED_RIM)
		return
	ChamberIcon.draw_chamber(canvas, kind, module, centre, size, ICON_GLOW_HAMMER if hammer else ICON_GLOW, kind == &"active")


## An empty chamber's dark disc, its rim a hair line: a style box keeps it as thin as that, two soft circles do not.
static func draw_empty(canvas: CanvasItem, centre: Vector2, r: float) -> void:
	var half := r * EMPTY_SHARE
	var box := StyleBoxFlat.new()
	box.bg_color = DIAL_EMPTY
	box.border_color = DIAL_EMPTY_RIM
	box.corner_detail = 16
	box.set_border_width_all(maxi(roundi(r / DIAL_RADIUS), 1))
	box.set_corner_radius_all(ceili(half))
	canvas.draw_style_box(box, Rect2(centre - Vector2.ONE * half, Vector2.ONE * half * 2.0))


## A disc of `fill` rimmed `rim` `width` inside its edge.
static func disc(canvas: CanvasItem, centre: Vector2, r: float, fill: Color, rim: Color, width: float) -> void:
	canvas.draw_circle(centre, r, rim, true, -1.0, true)
	canvas.draw_circle(centre, maxf(r - width, 0.0), fill, true, -1.0, true)


## Where the notches of a level stand on the rim (radians), the middle one on top.
static func notch_angles() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for index in PIPS.TOP:
		out.append(-PI * 0.5 + deg_to_rad((NOTCH_DEG + NOTCH_GAP_DEG) * (float(index) - float(PIPS.TOP - 1) * 0.5)))
	return out


## On `canvas` round `centre` (a chamber of radius `r`) the notches of `level` in a tier that lets it grow to `cap` (none:
## no level): a held one thick and light, an open one thin and dim, a locked one dotted; grey in a jam.
static func draw_notches(canvas: CanvasItem, centre: Vector2, r: float, level: int, cap: int, jammed: bool = false) -> void:
	if level <= 0:
		return
	var s := r / DIAL_RADIUS
	var marks := PIPS.marks_of(level, level, cap)
	var angles := notch_angles()
	var half := deg_to_rad(NOTCH_DEG) * 0.5
	for index in mini(marks.size(), angles.size()):
		var from := angles[index] - half
		var to := angles[index] + half
		match marks[index]:
			PIPS.Mark.HELD, PIPS.Mark.GAIN:
				var at := r - NOTCH_HELD * s * 0.5
				canvas.draw_arc(centre, at, from, to, 8, Color(0.0, 0.0, 0.0, 0.55), (NOTCH_HELD + 1.2) * s, true)
				canvas.draw_arc(centre, at, from, to, 8, COLOR_JAMMED_RIM if jammed else LEVEL_INK, NOTCH_HELD * s, true)
			PIPS.Mark.OPEN:
				canvas.draw_arc(centre, r - NOTCH_THIN * s * 0.5, from, to, 8, OPEN_INK, NOTCH_THIN * s, true)
			_:
				for dot in 3:
					var angle := lerpf(from, to, (float(dot) + 0.5) / 3.0)
					canvas.draw_circle(centre + Vector2.from_angle(angle) * (r - NOTCH_THIN * s * 0.5), NOTCH_THIN * s * 0.6, LOCKED_INK)
