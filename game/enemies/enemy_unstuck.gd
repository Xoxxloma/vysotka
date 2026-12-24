## An enemy's body kept out of what it must not stand in (rules 8я-и): parted from another body's very centre,
## kept off a pit's edge, put back out of a wall or a prop (its frames kept for the soak's UNSTUCK line), its
## neighbours' separation. A part of the enemy (docs/engineering.md §14 П1): it sees its body as an Actor, the room's
## grid and the others come with the ask. No class_name: preload("res://enemies/enemy_unstuck.gd").
extends RefCounted

## Two bodies with one centre are parted by the physics along their axis: straight up. One of them is first
## moved UNSTACK_STEP across the floor, by its id, when the two are nearer than UNSTACK_DISTANCE.
const UNSTACK_STEP := 0.02
const UNSTACK_DISTANCE := 0.005
## A body pressed into the walls deeper than this (its own shape this much
## narrower still meets them), two looks running, is put back too.
const WALL_PRESS := 0.06
## Its body this far over a pit (its middle short of it) as its push ends: off the edge first.
const EDGE_WEDGE := 0.15
## The frames of its past kept for a put-back's line (half a second).
const WALL_HISTORY := 30
## The guard's least way out - its steps, how far, the ways round, the gap past the touch (_free_near).
const RESCUE_STEP := 0.02
const RESCUE_REACH := 0.6
const RESCUE_WAYS := 16
const RESCUE_GAP := 0.02
const RESCUE_LIFT := 0.05
## Pressed again within RESCUE_AGAIN_FRAMES and RESCUE_AGAIN_NEAR of its last put-back: the nav's cell (the way
## off its spot), not the least way - a body put out a little could stand back on its spot again and again.
const RESCUE_AGAIN_FRAMES := 60
const RESCUE_AGAIN_NEAR := 0.3

var _body: Actor
var _pressed_looks: int = 0
var _press_probe: Shape3D
## Where its press probe stands on the body (its own shape's place).
var _press_at: Transform3D
## Where and when (physics frame) the guard last put it back (RESCUE_AGAIN_*).
var _rescued_from: Vector2 = Vector2.INF
var _rescued_frame: int = -1000000
var _told_set_in: bool = false
## It has stood on free floor - one the game set in a thing of its own (the Host on his stage) is never put
## back.
var _seen_free: bool = false
## The times it was put back (the log, tests).
var _rescues: int = 0
## Its last WALL_HISTORY frames: [x, z, push, stunned, spawning, neighbours' press].
var _wall_history: Array[PackedFloat32Array] = []
var _last_separation: float = 0.0


func _init(body: Actor) -> void:
	_body = body


func rescues() -> int:
	return _rescues


## It stood on the room's floor (it came in by a way): pressed into a wall at once, it is put back.
func stood_free() -> void:
	_seen_free = true


## How hard its neighbours pressed it at its last separation(), m/s.
func pressed() -> float:
	return _last_separation


## A body with the very centre of another enemy's (of `others`) or of its target (at `target_at`; INF: none) is
## moved UNSTACK_STEP across the floor first, the way its id points (each its own way): the physics then parts them
## across the floor, not along their axis.
func unstack(target_at: Vector3, others: Array[Actor]) -> void:
	var here := Flat.of(_body.global_position)
	var stacked := false
	if target_at.is_finite() and Flat.distance(target_at, here) < UNSTACK_DISTANCE:
		stacked = true
	if not stacked:
		for other in others:
			if Flat.distance(other.global_position, here) < UNSTACK_DISTANCE:
				stacked = true
				break
	if stacked:
		# A step at a wall never into it - by its collisions with the walls and the edges only (the
		# body it stands in is no stop: they part).
		var mask := _body.collision_mask
		_body.collision_mask = mask & (Layers.WORLD | Layers.RAIL)
		_body.move_and_collide(_unstack_direction() * UNSTACK_STEP)
		_body.collision_mask = mask


## Its push spent while its body still lies part way over a pit of `arena` (its middle short of it) - put back on
## the open floor of `nav` before the edge's body comes back into its mask: that body's push out of its box goes any
## way, by a wall into the wall. As the hero is (Player._wedged).
func off_the_edge(arena: Arena, nav: RoomNav) -> void:
	if arena == null or nav == null or arena.over_pit(_body.global_position):
		return
	if not arena.over_pit(_body.global_position, _body.body_radius - EDGE_WEDGE):
		return
	var at := Vector2(_body.global_position.x, _body.global_position.z)
	var open := nav.nearest_open(at)
	if open.is_equal_approx(at):
		return
	var info := _unstuck_info(nav.layout(), at, open)
	info["why"] = "edge"
	# How far its body lay over the pit's edge (its middle short of it).
	var over := 0.0
	for pit: Rect2 in Assemblies.holes_of(nav.layout()):
		var nearest := at.clamp(pit.position, pit.end)
		over = maxf(over, _body.body_radius - nearest.distance_to(at))
	info["depth"] = snappedf(over, 0.01)
	_body.global_position = Vector3(open.x, _body.global_position.y, open.y)
	_body.velocity = Vector3.ZERO
	_rescues += 1
	Events.enemy_unstuck.emit(_body, info)


## Its middle in a wall or a thing of the room (the layout's geometry, no physics: RoomLayout.is_free at no
## radius) - put back on the nearest open point of `nav`, its push gone. Never one that has not stood on free floor
## yet (the game set it there, as the Host on his stage); never off a cracked section (it walks off or falls). Its
## host asks it of a body it may move, not over a hole. True when put back.
func out_of_walls(nav: RoomNav) -> bool:
	var layout := nav.layout()
	var at := Vector2(_body.global_position.x, _body.global_position.z)
	if layout.on_crack(at):
		return false
	if layout.is_free(at, 0.0):
		# Its middle out of the walls: is its body pressed into them, two looks running?
		var pressed_in := _pressed_into_walls()
		_seen_free = _seen_free or not pressed_in
		_pressed_looks = _pressed_looks + 1 if pressed_in else 0
		if _pressed_looks < 2 or not _seen_free:
			return false
	elif not _seen_free:
		# Set there by the game itself (a stage, a dais), never on free floor yet: its place, told once.
		if not _told_set_in:
			_told_set_in = true
			var told := _unstuck_info(layout, at, at)
			told["why"] = "set_in"
			Events.enemy_unstuck.emit(_body, told)
		return false
	_pressed_looks = 0
	# The least way out first; the nav's nearest open cell when none is near, or when it is back on the
	# spot it was just put off (RESCUE_AGAIN_*).
	var frame := Engine.get_physics_frames()
	var again := frame - _rescued_frame <= RESCUE_AGAIN_FRAMES and _rescued_from.is_finite() and _rescued_from.distance_to(at) < RESCUE_AGAIN_NEAR
	var open := Vector2.INF if again else _free_near(layout, at)
	if not open.is_finite():
		open = nav.nearest_open(at)
	_rescued_from = at
	_rescued_frame = frame
	if open.is_equal_approx(at):
		return false
	var info := _unstuck_info(layout, at, open)
	_body.global_position = Vector3(open.x, _body.global_position.y, open.y)
	_body.velocity = Vector3.ZERO
	_body.clear_knockback()
	_rescues += 1
	Events.enemy_unstuck.emit(_body, info)
	return true


## The nearest place, up to RESCUE_REACH off, where its whole body is clear of the walls, things and pits' edges
## and the layout has room for it - along the contact's normal first, then round it - RESCUE_GAP past the touch
## (a nav cell's step would put a body pressed in by centimetres half a metre off); INF when none is.
func _free_near(layout: RoomLayout, at: Vector2) -> Vector2:
	var own := _body_shape()
	if own == null or not _body.is_inside_tree():
		return Vector2.INF
	var space := _body.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = own.shape
	query.collision_mask = Layers.WORLD | Layers.RAIL
	query.exclude = [_body.get_rid()]
	# Its whole body, lifted off the floor it stands on (the floor is WORLD too).
	var base := _body.global_transform * own.transform
	base.origin.y += RESCUE_LIFT
	query.transform = base
	var ways: Array[Vector2] = []
	var rest := space.get_rest_info(query)
	if not rest.is_empty():
		var normal: Vector3 = rest["normal"]
		if Vector2(normal.x, normal.z).length() > 0.1:
			ways.append(Vector2(normal.x, normal.z).normalized())
	var around: Array[Vector2] = []
	for k in RESCUE_WAYS:
		around.append(Vector2.from_angle(TAU * float(k) / float(RESCUE_WAYS)))
	# Along the normal all the way out first, then each step round it.
	for pass_ways: Array[Vector2] in [ways, around]:
		var step := RESCUE_STEP
		while step <= RESCUE_REACH + 0.001:
			for way in pass_ways:
				var to := at + way * (step + RESCUE_GAP)
				if not layout.is_free(to, _body.body_radius):
					continue
				query.transform = Transform3D(base.basis, base.origin + Vector3(to.x - at.x, 0.0, to.y - at.y))
				if space.intersect_shape(query, 1).is_empty():
					return to
			step += RESCUE_STEP
	return Vector2.INF


## Its body's own collision shape (the first CollisionShape3D child).
func _body_shape() -> CollisionShape3D:
	for child in _body.get_children():
		if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
			return child
	return null


## A body met in this frame's move (an enemy, the hero).
func touched_a_body() -> bool:
	for index in _body.get_slide_collision_count():
		if _body.get_slide_collision(index).get_collider() is CharacterBody3D:
			return true
	return false


## The walls win: out of the walls and the things alone - its own recovery with only them in its mask (the
## pits' edges too while it walks).
func out_of_world() -> void:
	var mask := _body.collision_mask
	_body.collision_mask = Layers.WORLD | (mask & Layers.RAIL)
	_body.move_and_collide(Vector3.ZERO)
	_body.collision_mask = mask


## This frame for the put-back's line: its push (m/s), stunned, under its spawn mark.
func remember(push: float, stunned: bool, spawning: bool) -> void:
	_wall_history.append(PackedFloat32Array([
		_body.global_position.x, _body.global_position.z, push, 1.0 if stunned else 0.0,
		1.0 if spawning else 0.0, _last_separation,
	]))
	if _wall_history.size() > WALL_HISTORY:
		_wall_history.pop_front()


## The put-back's line - who, from, to, why (its middle in a wall or its body pressed in), how deep (its radius
## less the room's clearance there), and its last half second: the strongest push, a throw, a hold, a stun, an
## entry, the neighbours' strongest press, how far it went.
func _unstuck_info(layout: RoomLayout, at: Vector2, open: Vector2) -> Dictionary:
	var push := 0.0
	var press := 0.0
	var flags := {"stunned": false, "entering": false}
	for frame in _wall_history:
		push = maxf(push, frame[2])
		press = maxf(press, frame[5])
		flags["stunned"] = bool(flags["stunned"]) or frame[3] > 0.5
		flags["entering"] = bool(flags["entering"]) or frame[4] > 0.5
	var went := 0.0
	if not _wall_history.is_empty():
		var first := _wall_history[0]
		went = Vector2(first[0], first[1]).distance_to(at)
	var script := _body.get_script() as Script
	var info := {
		"who": "%s/%s" % [script.get_global_name() if script != null else _body.get_class(), _body.role],
		"elite": _body.is_elite,
		"from": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)],
		"to": [snappedf(open.x, 0.01), snappedf(open.y, 0.01)],
		"why": "middle" if not layout.is_free(at, 0.0) else "pressed",
		"depth": snappedf(_body.body_radius - _clearance(layout, at), 0.01),
		"push_max": snappedf(push, 0.1), "press_max": snappedf(press, 0.1),
		"went": snappedf(went, 0.01),
	}
	info.merge(flags)
	return info


## How far `at` stands from the room's walls and things (RoomLayout's geometry): 0 inside one.
static func _clearance(layout: RoomLayout, at: Vector2) -> float:
	var room := layout.bounds()
	if not room.has_point(at):
		return 0.0
	var least := minf(minf(at.x - room.position.x, room.end.x - at.x), minf(at.y - room.position.y, room.end.y - at.y))
	for index in layout.obstacles.size():
		if layout.is_broken(index):
			continue
		var rect := layout.obstacles[index]
		var nearest := at.clamp(rect.position, rect.end)
		least = minf(least, nearest.distance_to(at))
	return least


## Its body's shape WALL_PRESS narrower, where it stands, meets the walls (Layers.WORLD): it is pressed into
## them deeper than that.
func _pressed_into_walls() -> bool:
	if not _body.is_inside_tree():
		return false
	if _press_probe == null:
		var own: CollisionShape3D = null
		for child in _body.get_children():
			if child is CollisionShape3D:
				own = child
				break
		if own == null or own.shape == null:
			return false
		_press_probe = own.shape.duplicate()
		if _press_probe is CapsuleShape3D:
			var capsule := _press_probe as CapsuleShape3D
			capsule.radius = maxf(capsule.radius - WALL_PRESS, 0.05)
			capsule.height = maxf(capsule.height - WALL_PRESS * 2.0, capsule.radius * 2.0)
		elif _press_probe is CylinderShape3D:
			var cylinder := _press_probe as CylinderShape3D
			cylinder.radius = maxf(cylinder.radius - WALL_PRESS, 0.05)
			cylinder.height = maxf(cylinder.height - WALL_PRESS * 2.0, 0.1)
		elif _press_probe is SphereShape3D:
			var sphere := _press_probe as SphereShape3D
			sphere.radius = maxf(sphere.radius - WALL_PRESS, 0.05)
		else:
			return false
		_press_at = own.transform
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _press_probe
	query.transform = _body.global_transform * _press_at
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [_body.get_rid()]
	return not _body.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## The way across the floor this enemy steps off a body at its very centre: fixed by its order of coming.
func _unstack_direction() -> Vector3:
	var angle := fposmod(float(_body.appearance % 7919) * 2.39996, TAU)
	return Vector3(cos(angle), 0.0, sin(angle))


## Push away from the bodies of `in_way` closer than `radius` (`enemy/separation_radius`), at most `speed`
## (`enemy/separation_speed`).
func separation(radius: float, speed: float, in_way: Array[Actor]) -> Vector3:
	if radius <= 0.0:
		_last_separation = 0.0
		return Vector3.ZERO
	var push := Vector3.ZERO
	for other in in_way:
		var away := Flat.of(_body.global_position) - Flat.of(other.global_position)
		var distance := away.length()
		if distance >= radius:
			continue
		if distance < 0.001:
			# Same spot: split along X in a stable order instead of dividing by zero.
			away = Vector3.RIGHT if _body.get_instance_id() > other.get_instance_id() else Vector3.LEFT
		push += away.normalized() * (1.0 - distance / radius)
	var apart := push.limit_length(1.0) * speed
	_last_separation = apart.length()
	return apart
