## Where a blow over the floor lands: a circle, a ring, a sector of a circle, a strip or a circle's cap (its part past
## a line), flat in the world's XZ. One shape says who is hit (victims) and what is drawn (outline, draw), so the red
## is the real place. For the enemies' area blows.
class_name BlowArea
extends RefCounted

enum Shape { ROUND, STRIP, CAP }

## The pieces of a cap's arc as it is drawn.
const CAP_SEGMENTS := 24

var shape: Shape = Shape.ROUND
## A round one's middle; a strip's start.
var centre: Vector3 = Vector3.ZERO
## A round one: from `inner` to `outer` m, `half` rad to each side of `way` (PI: all round). A strip: `outer` m long
## along `way`, `half` m to each side of it. A cap: what of the circle of `outer` lies `inner` m past its middle along `way`.
var inner: float = 0.0
var outer: float = 0.0
var way: Vector3 = Vector3.FORWARD
var half: float = PI


static func ring(at: Vector3, from_m: float, to_m: float) -> BlowArea:
	var out := BlowArea.new()
	out.centre = Flat.of(at)
	out.inner = from_m
	out.outer = to_m
	return out


static func circle(at: Vector3, radius: float) -> BlowArea:
	return ring(at, 0.0, radius)


## A sector `degrees` wide round `along`.
static func sector(at: Vector3, along: Vector3, degrees: float, radius: float) -> BlowArea:
	var out := circle(at, radius)
	out.way = _flat_way(along)
	out.half = deg_to_rad(degrees) * 0.5
	return out


static func strip(from: Vector3, along: Vector3, length: float, width: float) -> BlowArea:
	var out := circle(from, length)
	out.shape = Shape.STRIP
	out.way = _flat_way(along)
	out.half = width * 0.5
	return out


## The part of the circle at `at` that lies `from_m` and more from its middle along `along`: two of them, back to back,
## leave a passage between.
static func cap(at: Vector3, along: Vector3, from_m: float, radius: float) -> BlowArea:
	var out := ring(at, from_m, radius)
	out.shape = Shape.CAP
	out.way = _flat_way(along)
	return out


static func _flat_way(along: Vector3) -> Vector3:
	var flat := Flat.of(along)
	return flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD


## True when `point` lies in it.
func has(point: Vector3) -> bool:
	var offset := Flat.of(point) - centre
	if shape == Shape.STRIP:
		var along := offset.dot(way)
		return along >= 0.0 and along <= outer and (offset - way * along).length() <= half
	var away := offset.length()
	if shape == Shape.CAP:
		return away <= outer and offset.dot(way) >= inner
	if away < inner or away > outer:
		return false
	return half >= PI or away < 0.05 or way.angle_to(offset) <= half


## The hero's boxes in it `by` reaches (no wall between: Enemy.player_hurtboxes_near); `margin` m past its outer edge.
func victims(by: Enemy, margin: float = 0.0) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	var reach := outer + margin
	if shape == Shape.STRIP:
		reach += half
	for found: Hurtbox in by.player_hurtboxes_near(centre, reach):
		if has(found.global_position) or (margin > 0.0 and has(found.global_position - _towards(found) * margin)):
			out.append(found)
	return out


func _towards(found: Hurtbox) -> Vector3:
	return (Flat.of(found.global_position) - centre).normalized()


## Its outer edge seen from its centre, cut where the world stands in the way of `by`'s blow (Telegraph.show_blast):
## a sector's starts at its apex; a strip's four corners; a cap's arc.
func outline(by: Enemy) -> PackedVector3Array:
	if shape == Shape.STRIP:
		return Telegraph.strip(centre, centre + way * outer, half * 2.0)
	if shape == Shape.CAP:
		return _cap_outline()
	return by.blast_outline(centre, outer) if half >= PI else by.blast_outline(centre, outer, way, half)


func _cap_outline() -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := acos(clampf(inner / maxf(outer, 0.01), 0.0, 1.0))
	for index in CAP_SEGMENTS + 1:
		out.append(centre + way.rotated(Vector3.UP, lerpf(from, -from, float(index) / CAP_SEGMENTS)) * outer)
	return out


## Drawn on `telegraph`: its edge, its part grown so far (`fill` 0..1) filled. `edge` its outline() taken once as its
## warning began.
func draw(telegraph: Telegraph, edge: PackedVector3Array, fill: float) -> void:
	if shape == Shape.STRIP:
		var end := centre + way * outer
		telegraph.show_path(centre, end, centre.lerp(end, clampf(fill, 0.0, 1.0)), half * 2.0)
	elif shape == Shape.CAP:
		# Its fill grows by its light: it has no one side to grow from.
		telegraph.show_polygon_lit(edge, Telegraph.fill_alpha() * (1.0 + clampf(fill, 0.0, 1.0)))
	elif inner > 0.0:
		telegraph.show_ring(centre, inner, outer, fill)
	else:
		telegraph.show_blast(centre, edge, outer, fill)
