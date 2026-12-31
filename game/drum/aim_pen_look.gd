## The strokes of the aims and the marks on the floor (aim_shape.gd, aim_rings_look.gd) into one mesh: begin(), the
## strokes, end(). Each white line has a dark one under it. No class_name: preload("res://drum/aim_pen_look.gd").
extends RefCounted

## The outline's width inside the shape's edge, a line's width.
const EDGE := 0.07
const LINE := 0.12
## The shares of light of a line and of a fill.
const LINE_ALPHA := 0.85
const FILL_ALPHA := 0.1
## A dark stroke under every white line, this much wider each side, this low under
## it: the white reads on a lit pale floor too (no colour of its own).
const UNDER := 0.035
const UNDER_ALPHA := 0.4
const UNDER_DROP := 0.01
const CONE_SEGMENTS := 24
const RING_SEGMENTS := 40
## The target's mark of the hero (teal: his own): a small ring and four ticks round it.
const POINT_TICK := 0.2
const POINT_GAP := 0.04
const POINT_SEGMENTS := 20

var mesh: ImmediateMesh = ImmediateMesh.new()
## Vertices drawn since begin().
var _drawn: int = 0


## A new drawing in place of the last.
func begin() -> void:
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	_drawn = 0


## The drawing done; nothing drawn (a lunge with no way and no splash) - an unseen point at `at`: a surface needs a
## vertex.
func end(at: Vector3 = Vector3.ZERO) -> void:
	if _drawn == 0:
		quad(at, at, at, at, Color(ChamberFx.FLASH_WHITE, 0.0))
	mesh.surface_end()


## A filled circle round `at`.
func disc(at: Vector3, radius: float, fill: Color) -> void:
	var previous := Vector3.FORWARD * radius
	for index in range(1, RING_SEGMENTS + 1):
		var next := Vector3.FORWARD.rotated(Vector3.UP, TAU * float(index) / RING_SEGMENTS) * radius
		_vertex(at, fill)
		_vertex(at + previous, fill)
		_vertex(at + next, fill)
		previous = next


## The hero's target mark at `at` - a small ring and four ticks, `color` (teal).
func point(at: Vector3, color: Color, radius: float) -> void:
	arc(at, Vector3.FORWARD, radius, PI, POINT_SEGMENTS, color)
	for turn in 4:
		var way := Vector3.FORWARD.rotated(Vector3.UP, PI * 0.5 * turn)
		segment(at + way * (radius + POINT_GAP), at + way * (radius + POINT_GAP + POINT_TICK), EDGE, color)


## A strip from `from` along `aim`: its faint fill, its two sides and its far end.
func strip(from: Vector3, aim: Vector3, length: float, width: float, edge: Color, fill: Color) -> void:
	var side := Vector3(-aim.z, 0.0, aim.x)
	var half := width * 0.5
	var inner := maxf(half - EDGE, 0.0)
	var far := from + aim * maxf(length, 0.0)
	quad(from - side * half, from + side * half, far + side * half, far - side * half, fill)
	var middle := (half + inner) * 0.5
	for turn: float in [-1.0, 1.0]:
		segment(from + side * middle * turn, far + side * middle * turn, half - inner, edge)
	var back := aim * minf(EDGE, maxf(length, 0.0)) * 0.5
	segment(far - side * half - back, far + side * half - back, back.length() * 2.0, edge)


## A cone round `from` along `aim`: its faint fill, its two sides and its rim.
func cone(from: Vector3, aim: Vector3, reach: float, half: float, edge: Color, fill: Color) -> void:
	var previous := from + aim.rotated(Vector3.UP, -half) * reach
	for index in range(1, CONE_SEGMENTS + 1):
		var next := from + aim.rotated(Vector3.UP, lerpf(-half, half, float(index) / CONE_SEGMENTS)) * reach
		_vertex(from, fill)
		_vertex(previous, fill)
		_vertex(next, fill)
		previous = next
	arc(from, aim, reach, half, CONE_SEGMENTS, edge)
	if half < PI - 0.01:
		for turn: float in [-1.0, 1.0]:
			segment(from, from + aim.rotated(Vector3.UP, half * turn) * reach, EDGE, edge)


## A ring round `centre`, `width` wide inside `radius`.
func ring(centre: Vector3, radius: float, color: Color, width: float = EDGE) -> void:
	arc(centre, Vector3.FORWARD, radius, PI, RING_SEGMENTS, color, width)


## The rim of an arc round `centre` about `aim`, `width` (EDGE) wide inside `radius` (`half` PI: a ring).
func arc(centre: Vector3, aim: Vector3, radius: float, half: float, segments: int, color: Color, width: float = EDGE) -> void:
	var inner := maxf(radius - width, 0.0)
	var dark := _under(color)
	var low := centre - Vector3(0.0, UNDER_DROP, 0.0)
	var previous := aim.rotated(Vector3.UP, -half)
	for index in range(1, segments + 1):
		var next := aim.rotated(Vector3.UP, lerpf(-half, half, float(index) / segments))
		quad(low + previous * (radius + UNDER), low + next * (radius + UNDER), low + next * maxf(inner - UNDER, 0.0), low + previous * maxf(inner - UNDER, 0.0), dark)
		quad(centre + previous * radius, centre + next * radius, centre + next * inner, centre + previous * inner, color)
		previous = next


func segment(from: Vector3, to: Vector3, width: float, color: Color) -> void:
	var along := to - from
	if along.length() < Shot.POINT_BLANK:
		return
	var across := Vector3(-along.z, 0.0, along.x).normalized()
	var side := across * width * 0.5
	var wide := across * (width * 0.5 + UNDER)
	var drop := Vector3(0.0, -UNDER_DROP, 0.0)
	quad(from - wide + drop, from + wide + drop, to + wide + drop, to - wide + drop, _under(color))
	quad(from - side, from + side, to + side, to - side, color)


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		_vertex(corner, color)


static func _under(color: Color) -> Color:
	return Color(0.0, 0.0, 0.0, UNDER_ALPHA * color.a)


func _vertex(at: Vector3, color: Color) -> void:
	_drawn += 1
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(Vector3(at.x, at.y + Shot.TRACES.TRACE_HEIGHT, at.z))
