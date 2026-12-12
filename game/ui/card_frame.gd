## The frame of a reward by its kind (rules §8б.20-21, task 8; the trophy's gear
## docs/catalog.md's trophies, §8щ.4). The code draws it, so the kind reads the
## same whatever the symbol:
## - an upgrade: a circle, a thin steel rim, cold white on dark steel;
## - an active augmentation: a circle, a thick teal rim with rivets;
## - a passive one: a hexagon like a nut, muted teal;
## - an elite one (a boss's trophy, §8щ.4): a gear of eight teeth, cold white
##   (old power, torn out of the house), a double rim.
## §8яу.1 (task 50): no cursed chamber, no violet circle with a crack. §8яу.6: a
## «перепрошитый» (overclocked) augmentation's frame - `overclocked` - wears the
## overclock's toothed violet ring round it (overclock_look.gd).
## Inside it the owner puts the symbol - an augmentation's icon (ChamberIcon, task
## 30: the cards and the chambers'), else the name. Teal is the hero's (his drum's
## chambers), violet the overclock's; amber and red never - the house manager and
## the enemies.
## The static draw_frame() serves any CanvasItem (the drum widget's chambers too).
class_name CardFrame
extends Control

const UPGRADE := &"upgrade"
const ACTIVE := &"active"
const PASSIVE := &"passive"
const ELITE := &"elite"
const KINDS: Array[StringName] = [UPGRADE, ACTIVE, PASSIVE, ELITE]
const OVERCLOCK := preload("res://ui/overclock_look.gd")

## Cold white on dark steel: the upgrade's rim and the fill of every frame.
const STEEL := Color(0.8, 0.85, 0.92)
const STEEL_DARK := Color(0.12, 0.14, 0.18)
## The passive one's teal, muted; the elite one's (a trophy's, §8щ.4) cold white.
const PASSIVE_COLOR := Color(0.24, 0.52, 0.52)
const ELITE_COLOR := ModuleDb.TROPHY_COLOR
const RIVETS := 8
const GEAR_TEETH := 8
const ARC_POINTS := 64

## What the frame is: one of KINDS.
var kind: StringName = UPGRADE:
	set(value):
		kind = value
		queue_redraw()
## §8яу.6: a «перепрошитый» augmentation's - its violet toothed ring round it.
var overclocked: bool = false:
	set(value):
		overclocked = value
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.5 - 2.0
	draw_frame(self, kind, size * 0.5, radius)
	if overclocked:
		OVERCLOCK.draw_frame_edge(self, size * 0.5, radius)


## The colour that says `kind` (its rim).
static func color_of(frame_kind: StringName) -> Color:
	match frame_kind:
		ACTIVE:
			return Palette.HERO
		PASSIVE:
			return PASSIVE_COLOR
		ELITE:
			return ELITE_COLOR
	return STEEL


## Draws the frame of `frame_kind` on `canvas`, centred on `centre`, `radius` across half.
static func draw_frame(canvas: CanvasItem, frame_kind: StringName, centre: Vector2, radius: float) -> void:
	if radius <= 2.0:
		return
	var color := color_of(frame_kind)
	match frame_kind:
		PASSIVE:
			var nut := _polygon(centre, radius, 6, 0.0)
			canvas.draw_colored_polygon(nut, STEEL_DARK)
			nut.append(nut[0])
			canvas.draw_polyline(nut, color, maxf(radius * 0.07, 3.0), true)
		ELITE:
			var gear := _gear(centre, radius)
			canvas.draw_colored_polygon(gear, STEEL_DARK)
			gear.append(gear[0])
			canvas.draw_polyline(gear, color, maxf(radius * 0.035, 2.0), true)
			canvas.draw_arc(centre, radius * 0.78, 0.0, TAU, ARC_POINTS, color, maxf(radius * 0.035, 2.0), true)
			canvas.draw_arc(centre, radius * 0.7, 0.0, TAU, ARC_POINTS, color, maxf(radius * 0.025, 1.5), true)
		_:
			canvas.draw_circle(centre, radius, STEEL_DARK)
			match frame_kind:
				ACTIVE:
					var width := maxf(radius * 0.11, 5.0)
					canvas.draw_arc(centre, radius - width * 0.5, 0.0, TAU, ARC_POINTS, color, width, true)
					for index in RIVETS:
						var angle := TAU * float(index) / float(RIVETS)
						canvas.draw_circle(centre + Vector2.from_angle(angle) * (radius - width * 0.5), width * 0.3, STEEL_DARK)
				_:
					canvas.draw_arc(centre, radius - 1.5, 0.0, TAU, ARC_POINTS, color, maxf(radius * 0.025, 2.0), true)


## A regular polygon of `sides` around `centre`.
static func _polygon(centre: Vector2, radius: float, sides: int, turn: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in sides:
		points.append(centre + Vector2.from_angle(turn + TAU * float(index) / float(sides)) * radius)
	return points


## A gear: GEAR_TEETH flat teeth on a rim at 0.86 of `radius`.
static func _gear(centre: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var step := TAU / float(GEAR_TEETH)
	for index in GEAR_TEETH:
		var at := step * float(index)
		for part: Array in [[-0.5, 0.86], [-0.3, 1.0], [0.3, 1.0], [0.5, 0.86]]:
			points.append(centre + Vector2.from_angle(at + step * 0.5 * float(part[0])) * radius * float(part[1]))
	return points


## Shim: QA's test_qa_widget8 reads it (the cursed chamber's frame, gone by
## §8яу.1); out with that test's line. Nothing draws it.
const CURSED := &"cursed"
