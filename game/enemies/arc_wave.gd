## Task 105.10 (84.1, the critic's plan §2.2): an arc of the violinist's phrase - a red
## band `width` wide on the floor (`violin/arc_width` 0.8 m), a sector `degrees` wide
## (`violin/arc_deg` 100°) round where he aimed, going out from him at `speed`
## (`violin/arc_speed` 9 m/s) till `range` (`violin/arc_range` 11 m). The geometry of
## the Kadrovik's ring (KadrCircular) cut to a sector, with a reach of its own.
## - What hurts is what is drawn: it touches the hero once as the band reaches his body,
##   inside the sector, for `damage` (`violin/arc_damage` 11), with no push.
## - The dash's i-frames take him through it (dodged once an arc, as the ring).
## - It hurts no enemy (the plan: «своих не бьёт»): it looks for the hero alone, and the
##   enemy in his hands is no shield against it.
## - The world's bodies stop it, ray by ray: each piece of the sector ends at the first
##   wall, column or prop on its way out (a cover of the hall is a cover from it); the
##   hero behind one is not touched.
## Once out it goes whatever becomes of the violinist; it goes with the room.
## No class_name: the violinist preloads it (a new class in the shared tree breaks the
## import till it is run).
extends Node3D

const GROUP := &"violin_arcs"
const TAG := &"violin_arc"
## The hero's body round his centre (the band touches him within its half and this).
const BODY := 0.35
## The sector's pieces (one ray each, at its build) and the band's lanes (Telegraph
## draws a line up to 0.4 m solid, a wider one a zone with its outline - a grid of
## boxes along the band: three side by side, each a hair wider than its share, make 0.8).
const SEGMENTS := 24
const BAND_LINES := 3
## Where it starts: this far out from the violinist's centre (past his body and bow).
const START := 0.6

var source: Node3D
var centre: Vector3 = Vector3.ZERO
## The way it goes (flat, unit) and the sector's half (radians).
var direction: Vector3 = Vector3.FORWARD
var half: float = deg_to_rad(50.0)
var speed: float = 9.0
var reach_max: float = 11.0
var width: float = 0.8
var damage: float = 11.0
var hero: Node3D
## The record (tests): it struck the hero; he went through it in his dash.
var hits: int = 0
var dodged: int = 0

var _time: float = 0.0
var _done: bool = false
## Each piece's reach: the first body of the world on its way out, else reach_max.
var _ends: PackedFloat32Array = PackedFloat32Array()
var _telegraph: Telegraph
var _room: WeakRef


## Call before add_child(): an arc from `p_centre` along `p_direction`, `degrees` wide.
func setup(p_source: Node3D, p_centre: Vector3, p_direction: Vector3, degrees: float, p_speed: float, p_range: float, p_width: float, p_damage: float, p_hero: Node3D) -> Node3D:
	source = p_source
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	var flat_way := Vector3(p_direction.x, 0.0, p_direction.z)
	direction = flat_way.normalized() if flat_way.length_squared() > 0.0001 else Vector3.FORWARD
	half = deg_to_rad(clampf(degrees, 1.0, 359.0)) * 0.5
	speed = maxf(p_speed, 0.1)
	reach_max = maxf(p_range, START + 0.1)
	width = maxf(p_width, 0.05)
	damage = p_damage
	hero = p_hero
	return self


func _ready() -> void:
	name = "ArcWave"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	_room = weakref(Rivet.room_of(self)) if Rivet.room_of(self) != null else null
	_telegraph = Telegraph.new()
	_telegraph.name = "Band"
	add_child(_telegraph)
	_cast_ends()
	_draw()


## Its radius now (from the violinist's centre).
func reach() -> float:
	return START + speed * _time


## The angle of piece `index`'s middle off `direction` (radians, -half..half).
func piece_angle(index: int) -> float:
	return -half + (float(index) + 0.5) * (2.0 * half / float(SEGMENTS))


## The way of the sector at `offset` radians off its middle (flat, unit).
func way_at(offset: float) -> Vector3:
	return direction.rotated(Vector3.UP, offset)


## True when `point` (flat) lies inside the sector's angle.
func in_sector(point: Vector3) -> bool:
	var offset := Vector3(point.x - centre.x, 0.0, point.z - centre.z)
	if offset.length_squared() < 0.0001:
		return true
	return absf(direction.signed_angle_to(offset, Vector3.UP)) <= half


## How far piece `index` goes before a body of the world stops it.
func end_of(index: int) -> float:
	return _ends[index] if index >= 0 and index < _ends.size() else reach_max


func _cast_ends() -> void:
	_ends.resize(SEGMENTS)
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	for i in SEGMENTS:
		_ends[i] = reach_max
		if space == null:
			continue
		var way := way_at(piece_angle(i))
		var from := centre + Vector3(0.0, Enemy.EYE_HEIGHT, 0.0)
		var query := PhysicsRayQueryParameters3D.create(from, from + way * reach_max, Layers.WORLD)
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var at: Vector3 = hit["position"]
			_ends[i] = Vector2(at.x - centre.x, at.z - centre.z).length()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)
	if _room != null and (_room.get_ref() == null or (_room.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	var before := reach()
	_time += delta
	_strike(before, reach())
	_draw()
	if reach() - width * 0.5 > _farthest():
		queue_free()


func _farthest() -> float:
	var far := 0.0
	for value in _ends:
		far = maxf(far, value)
	return far


## The piece of the sector `point` (flat) lies in; -1 outside the sector.
func _piece_of(point: Vector3) -> int:
	var offset := Vector3(point.x - centre.x, 0.0, point.z - centre.z)
	var angle := direction.signed_angle_to(offset, Vector3.UP)
	if absf(angle) > half:
		return -1
	return clampi(int((angle + half) / (2.0 * half) * float(SEGMENTS)), 0, SEGMENTS - 1)


## The hero the band swept over this tick (from `before` to `now`), in the sector, short
## of the body of the world that stops its piece.
func _strike(before: float, now: float) -> void:
	if _done or not is_instance_valid(hero) or not hero.is_inside_tree():
		return
	var at_point := Vector3(hero.global_position.x, 0.0, hero.global_position.z)
	var at := at_point.distance_to(centre)
	var band := width * 0.5 + BODY
	if at < before - band or at > now + band:
		return
	var piece := _piece_of(at_point)
	if piece < 0 or at - BODY > end_of(piece):
		return
	var box := hero.get_node_or_null(^"Hurtbox") as Hurtbox
	if box == null:
		return
	var way := (at_point - centre).normalized() if at > 0.01 else direction
	var by: Node = source if is_instance_valid(source) else self
	var hit := HitInfo.make(damage, HitInfo.KIND_CONTACT, by, way, 0.0, TAG)
	if box.health != null and box.health.invulnerable:
		# Once an arc (the log: one dodge, not one a tick of his dash in the band).
		if dodged == 0:
			box.health.note_dodged(hit)
		dodged = 1
		return
	_done = true
	if box.take_hit(hit):
		hits += 1
		Events.sfx.emit(&"rivet_hit", hero.global_position)


## The band: BAND_LINES lanes along the sector's pieces still short of their ends.
func _draw() -> void:
	var now := reach()
	var lane_width := width / float(BAND_LINES)
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	var step := 2.0 * half / float(SEGMENTS)
	for i in SEGMENTS:
		if now - width * 0.5 > end_of(i):
			continue
		var a := way_at(-half + float(i) * step)
		var b := way_at(-half + float(i + 1) * step)
		for lane in BAND_LINES:
			var r := now + (float(lane) - float(BAND_LINES - 1) * 0.5) * lane_width
			# A lane past its piece's wall is cut there.
			r = minf(r, end_of(i))
			if r <= 0.05:
				continue
			starts.append(centre + a * r + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
			ends.append(centre + b * r + Vector3(0.0, Telegraph.FLOOR_Y, 0.0))
	if starts.is_empty():
		_telegraph.clear()
	else:
		# A hair wider than its share: the lanes meet with no seam.
		_telegraph.show_lines(starts, ends, lane_width + 0.02, Telegraph.ALPHA_STRONG)


## The warning of an arc before it goes: a thin red arc `radius` from `from` round
## `way`, `degrees` wide - starts and ends of its pieces for Telegraph.show_lines.
static func warn_lines(from: Vector3, way: Vector3, degrees: float, radius: float) -> Array[PackedVector3Array]:
	var starts := PackedVector3Array()
	var ends := PackedVector3Array()
	var middle := Vector3(way.x, 0.0, way.z).normalized() if Vector3(way.x, 0.0, way.z).length_squared() > 0.0001 else Vector3.FORWARD
	var half_angle := deg_to_rad(degrees) * 0.5
	var step := 2.0 * half_angle / float(SEGMENTS)
	var at := Vector3(from.x, Telegraph.FLOOR_Y, from.z)
	for i in SEGMENTS:
		starts.append(at + middle.rotated(Vector3.UP, -half_angle + float(i) * step) * radius)
		ends.append(at + middle.rotated(Vector3.UP, -half_angle + float(i + 1) * step) * radius)
	return [starts, ends]
