## A drum chamber drawn the way the HUD dial draws it (DrumWidget.dial_look, §8як.8) on the screens that show
## the drum large: chamber choice and reorder. Category from its card; rims and halo scaled from DIAL_RADIUS;
## an overclocked one wears the static edge (§8яу.6), a silent one its felt (§8ш.9). No class_name: preload("res://ui/dial_chamber.gd").
extends RefCounted

const OVERCLOCK := preload("res://ui/overclock_look.gd")
const MUTE := preload("res://ui/mute_look.gd")
## The dial chamber's radius the rims and halo are measured on.
const DIAL_RADIUS := 15.0
## The ring's share of the dial's pale (the screens' chambers' names cross it).
const RING_ALPHA := 0.45


## What `chamber` of `drum` is drawn as - DrumWidget.dial_kind's names: &"active",
## &"passive" or &"empty".
static func kind_of(drum: Drum, chamber: int) -> StringName:
	if drum.module_at(chamber) == ModuleDb.NONE:
		return &"empty"
	if drum.is_passive_chamber(chamber):
		return &"passive"
	return &"active"


## The dial's ring at rest (recharge done, whole) round `middle`, `radius` - the screen's own place and width,
## RING_ALPHA of it so the chambers' names stay readable.
static func draw_ring(canvas: CanvasItem, middle: Vector2, radius: float, width: float = 4.0) -> void:
	canvas.draw_arc(middle, radius, 0.0, TAU, 96, Color(DrumWidget.COLOR_RING, RING_ALPHA), width, true)


## Draws `chamber` of `drum` on `canvas` at `centre`, `r` its radius; `hammer`: the
## one under the hammer (its halo, its icon's glow up).
static func draw(canvas: CanvasItem, drum: Drum, chamber: int, centre: Vector2, r: float, hammer: bool) -> void:
	var s := r / DIAL_RADIUS
	var kind := kind_of(drum, chamber)
	if hammer:
		canvas.draw_arc(centre, r + 5.0 * s, 0.0, TAU, 48, Color(DrumWidget.DIAL_TEAL, 0.45), 2.0 * s, true)
	match kind:
		&"active":
			_disc(canvas, centre, r, DrumWidget.DIAL_ACTIVE, DrumWidget.DIAL_TEAL, 2.0 * s)
		&"empty":
			_disc(canvas, centre, r * 0.86, DrumWidget.DIAL_EMPTY, DrumWidget.DIAL_EMPTY_RIM, s)
		_:
			var points := PackedVector2Array()
			for i in 6:
				var angle := deg_to_rad(60.0 * i + 30.0)
				points.append(centre + Vector2(cos(angle), sin(angle)) * r)
			canvas.draw_colored_polygon(points, DrumWidget.DIAL_PASSIVE)
			points.append(points[0])
			canvas.draw_polyline(points, DrumWidget.DIAL_PASSIVE_RIM, 1.6 * s, true)
	if drum.is_overclocked_chamber(chamber):
		OVERCLOCK.draw_edge(canvas, centre, r)
	var module := drum.module_at(chamber)
	if MUTE.is_mute(drum, chamber):
		MUTE.draw(canvas, module, centre, r)
		return
	var size := 2.0 * r * (DrumWidget.ICON_SHARE_SPECIAL if kind == &"empty" else DrumWidget.ICON_SHARE)
	var glow := DrumWidget.ICON_GLOW_HAMMER if hammer else DrumWidget.ICON_GLOW
	ChamberIcon.draw_chamber(canvas, kind, module, centre, size, glow, kind == &"active")


## A disc of `fill` rimmed `rim` `width` inside its edge (a panel's border).
static func _disc(canvas: CanvasItem, centre: Vector2, r: float, fill: Color, rim: Color, width: float) -> void:
	canvas.draw_circle(centre, r, rim, true, -1.0, true)
	canvas.draw_circle(centre, maxf(r - width, 0.0), fill, true, -1.0, true)


