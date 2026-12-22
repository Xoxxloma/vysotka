## The piano's bite (§7.4: it hurts the hero alone): a `piano/bite_deg` half-circle `piano/bite_reach` past its
## body, cut by walls, fixed and drawn red as the windup begins; the lunge (piano.gd) stays inside it. Piano calls
## it; no class_name: preload("res://enemies/piano_bite.gd").
extends RefCounted

const TAG := &"bite"
## The half-circle's arc in this many pieces.
const ARC_SEGMENTS := 16
const SHAKE := 0.45

var b: Brute
## The zone fixed as the windup began: its middle (the body's then), its way, its outline.
var centre: Vector3 = Vector3.ZERO
var direction: Vector3 = Vector3.FORWARD
var outline: PackedVector3Array = PackedVector3Array()


func _init(host: Brute) -> void:
	b = host


func tune(key: StringName) -> float:
	return b.tune(key)


## How far from its middle the bite reaches (m): its body and `piano/bite_reach`.
func radius() -> float:
	return b.body_radius + tune(&"piano/bite_reach")


## True when `point` (flat) is within reach of a body at `from` looking along `along`, and
## within its half-circle.
func in_reach(point: Vector3, from: Vector3, along: Vector3) -> bool:
	var offset := Flat.of(point) - Flat.of(from)
	if offset.length() > radius():
		return false
	if offset.length_squared() < 0.0001:
		return true
	return rad_to_deg(along.angle_to(offset)) <= tune(&"piano/bite_deg") * 0.5


## The hero within its half-circle now (as it stands and looks) and a clear line to him.
func may() -> bool:
	if not b.has_live_target():
		return false
	return in_reach(b.target.global_position, b.global_position, b.facing) and b.has_clear_line(b.target.global_position)


## The windup begins: the zone fixed where it stands, along its front.
func begin() -> void:
	centre = Flat.of(b.global_position)
	direction = b.facing
	outline = sector(centre, direction)


## The half-circle from `from` along `along` (flat world points: its middle, then the arc
## from one side to the other), each ray cut short of the first wall.
func sector(from: Vector3, along: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array([from])
	var half := deg_to_rad(tune(&"piano/bite_deg")) * 0.5
	var reach := radius()
	for i in ARC_SEGMENTS + 1:
		var way := along.rotated(Vector3.UP, lerpf(-half, half, float(i) / ARC_SEGMENTS))
		var length := reach
		var hit: Variant = b._world_hit(from, from + way * reach).get("position")
		if hit is Vector3:
			length = maxf(Flat.distance(hit, from) - Enemy.BLAST_WALL_GAP, 0.0)
		out.append(from + way * length)
	return out


## True when `point` (flat) lies in the fixed zone.
func covers(point: Vector3) -> bool:
	if outline.size() < 3:
		return false
	var polygon := PackedVector2Array()
	for at in outline:
		polygon.append(Vector2(at.x, at.z))
	return Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), polygon)


## The zone on the floor, its red stronger as the windup runs out (`done` 0..1), as the
## brute's grab before its hands.
func draw(done: float) -> void:
	if b.telegraph == null:
		return
	b.telegraph.show_polygon(outline, lerpf(Telegraph.ALPHA_ZONE * 0.6, Telegraph.ALPHA_STRONG, clampf(done, 0.0, 1.0)))


## The lid bites: the hero in the zone (never its own). The hurtboxes it hit (tests).
func land() -> Array[Node]:
	var struck: Array[Node] = []
	Events.sfx.emit(&"brute_slam", b.global_position)  # Its own sound is still to come.
	for found in b.player_hurtboxes_near(centre, radius()):
		if covers(found.global_position):
			found.take_hit(_hit(found.global_position))
			struck.append(found)
	Events.camera_shake_requested.emit(SHAKE)
	return struck


func clear() -> void:
	outline = PackedVector3Array()
	if b.telegraph != null:
		b.telegraph.clear()


## The bite on whoever stands at `at`: pushed away from its middle.
func _hit(at: Vector3) -> HitInfo:
	var away := Flat.of(at) - centre
	var way := away.normalized() if away.length_squared() > 0.0001 else direction
	return HitInfo.make(tune(&"piano/bite_damage"), HitInfo.KIND_AREA, b, way, tune(&"piano/bite_knockback"), TAG)
