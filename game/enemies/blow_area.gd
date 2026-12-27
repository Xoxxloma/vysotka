## Where a blow over the floor lands: a circle, a ring, a sector of a circle, a strip or what is near a block - all round
## it, a ring or a sector of that, flat in the world's XZ. One shape says who is hit (victims) and what is drawn
## (outline, draw), so the red is the real place. For the enemies' area blows.
class_name BlowArea
extends RefCounted

enum Shape { ROUND, STRIP, ROUND_BLOCK }

## The pieces of a block's corner as it is drawn.
const CORNER_SEGMENTS := 6
## And of the arc of a sector of one.
const ARC_SEGMENTS := 24
## A way out to a block's edge is halved so many times: to a centimetre.
const REACH_STEPS := 12

var shape: Shape = Shape.ROUND
## A round one's middle; a strip's start.
var centre: Vector3 = Vector3.ZERO
## A round one: from `inner` to `outer` m, `half` rad to each side of `way` (PI: all round). A strip: `outer` m long
## along `way`, `half` m to each side of it.
## Round a block: from `inner` to `outer` m off its edge, `half` rad to each side of `way` seen from its middle, `block`
## its half size (x, z).
var inner: float = 0.0
var outer: float = 0.0
var way: Vector3 = Vector3.FORWARD
var half: float = PI
var block: Vector2 = Vector2.ZERO
## Drawn whole from the first, its light the timer; else a round one's red grows out from its middle to its edge.
var red_at_once: bool = false


static func ring(at: Vector3, from_m: float, to_m: float) -> BlowArea:
	var out := BlowArea.new()
	out.centre = Flat.of(at)
	out.inner = from_m
	out.outer = to_m
	return out


## The ring of it that lies from `from_m` to `to_m` out.
func band(from_m: float, to_m: float) -> BlowArea:
	var out := ring(centre, from_m, to_m)
	out.shape = shape
	out.block = block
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


## What is no farther than `metres` from `rect` (the world's x, z), itself too.
static func round_block(rect: Rect2, metres: float) -> BlowArea:
	var middle := rect.get_center()
	var out := circle(Vector3(middle.x, 0.0, middle.y), metres)
	out.shape = Shape.ROUND_BLOCK
	out.block = rect.size * 0.5
	return out


## What of round_block() is seen from its middle within `degrees` round `along`, less than half a turn.
static func block_sector(rect: Rect2, metres: float, along: Vector3, degrees: float) -> BlowArea:
	var out := round_block(rect, metres)
	out.way = _flat_way(along)
	out.half = deg_to_rad(degrees) * 0.5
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
	var away := _off_block(offset) if shape == Shape.ROUND_BLOCK else offset.length()
	if away < inner or away > outer:
		return false
	return half >= PI or away < 0.05 or way.angle_to(offset) <= half


## How far a point is from the block's edge; 0 on it.
func _off_block(offset: Vector3) -> float:
	return (Vector2(offset.x, offset.z).abs() - block).max(Vector2.ZERO).length()


## How far from the block's middle the way `along` comes to `metres` off its edge.
func block_reach(along: Vector3, metres: float) -> float:
	var near := 0.0
	var far := block.length() + metres
	for _step in REACH_STEPS:
		var middle := (near + far) * 0.5
		if _off_block(along * middle) <= metres:
			near = middle
		else:
			far = middle
	return near


## The hero's boxes in it `by` reaches (no wall between: Enemy.player_hurtboxes_near); `margin` m past its outer edge.
func victims(by: Enemy, margin: float = 0.0) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	var reach := outer + margin + block.length()
	if shape == Shape.STRIP:
		reach += half
	for found: Hurtbox in by.player_hurtboxes_near(centre, reach):
		if has(found.global_position) or (margin > 0.0 and has(found.global_position - _towards(found) * margin)):
			out.append(found)
	return out


func _towards(found: Hurtbox) -> Vector3:
	return (Flat.of(found.global_position) - centre).normalized()


## Its outer edge seen from its centre, cut where the world stands in the way of `by`'s blow (Telegraph.show_blast):
## a sector's starts at its apex, a block's too; a strip's four corners; a block's rounded corners.
func outline(by: Enemy) -> PackedVector3Array:
	if shape == Shape.STRIP:
		return Telegraph.strip(centre, centre + way * outer, half * 2.0)
	if shape == Shape.ROUND_BLOCK:
		return block_edge(outer) if half >= PI else _block_sector_outline()
	return by.blast_outline(centre, outer) if half >= PI else by.blast_outline(centre, outer, way, half)


func _block_sector_outline() -> PackedVector3Array:
	var out := PackedVector3Array([centre])
	for index in ARC_SEGMENTS + 1:
		var along := way.rotated(Vector3.UP, lerpf(half, -half, float(index) / ARC_SEGMENTS))
		out.append(centre + along * block_reach(along, outer))
	return out


func _edge_at(metres: float) -> PackedVector3Array:
	return block_edge(metres) if shape == Shape.ROUND_BLOCK else Telegraph.circle_points(centre, metres)


## The line `metres` off the block's edge.
func block_edge(metres: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for corner in 4:
		for index in CORNER_SEGMENTS + 1:
			var turn := (corner + float(index) / CORNER_SEGMENTS) * PI * 0.5
			var side := Vector2(cos((corner + 0.5) * PI * 0.5), sin((corner + 0.5) * PI * 0.5)).sign()
			out.append(centre + Vector3(side.x * block.x + cos(turn) * metres, 0.0, side.y * block.y + sin(turn) * metres))
	return out


## Drawn on `telegraph`: its edge, its part grown so far (`fill` 0..1) filled. `edge` its outline() taken once as its
## warning began.
func draw(telegraph: Telegraph, edge: PackedVector3Array, fill: float) -> void:
	if shape == Shape.STRIP:
		var end := centre + way * outer
		telegraph.show_path(centre, end, centre.lerp(end, clampf(fill, 0.0, 1.0)), half * 2.0)
	elif inner > 0.0 or (shape == Shape.ROUND_BLOCK and half >= PI):
		telegraph.show_ring(_edge_at, inner, outer, fill)
	elif shape == Shape.ROUND_BLOCK or red_at_once:
		# Its fill grows by its light.
		telegraph.show_polygon_lit(edge, Telegraph.fill_alpha() * (1.0 + clampf(fill, 0.0, 1.0)))
	else:
		telegraph.show_blast(centre, edge, outer, fill)
