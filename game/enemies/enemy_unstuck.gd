## An enemy's body kept out of what it must not stand in (Q-12, rules 8я-и, task 26's A3;
## task 46 T4 - out of enemy.gd): parted from another body's very centre, kept off a
## pit's edge, put back out of a wall or a prop it was pressed into (the nearest free
## spot, its frames remembered for the soak's UNSTUCK line), its neighbours' separation.
## Enemy holds it (_unstuck); the body's state is the enemy's. No class_name:
## preload("res://enemies/enemy_unstuck.gd").
extends RefCounted

## Task 48.3: a walk held this long by enemies' bodies (no way on) passes through them.
const JAM_SEC := 1.5
## ...when it is this far or farther from its target (the crowd round the hero keeps its bodies).
const JAM_FAR := 4.0

var e: Enemy
var _pressed_looks: int = 0
var _press_probe: Shape3D
## Where and when (physics frame) the guard last put it back (RESCUE_AGAIN_*).
var _rescued_from: Vector2 = Vector2.INF
var _rescued_frame: int = -1000000
var _told_set_in: bool = false
## Its last WALL_HISTORY frames: [x, z, push, thrown, held, stunned, spawning, neighbours' press].
var _wall_history: Array[PackedFloat32Array] = []
var _last_separation: float = 0.0
## Task 48.3: how long its walk has gone nowhere against an enemy's body, and where it stood.
var _jammed: float = 0.0
var _jam_was: Vector2 = Vector2.INF


func _init(host: Enemy) -> void:
	e = host


## Q-12: a body with the very centre of another enemy's (or the target's) is
## moved UNSTACK_STEP across the floor first, the way its id points (each its own
## way): the physics then parts them across the floor, not along their axis.
func _unstack() -> void:
	var here := Enemy.flat(e.global_position)
	var stacked := false
	if is_instance_valid(e.target) and Enemy.flat_distance(e.target.global_position, here) < Enemy.UNSTACK_DISTANCE:
		stacked = true
	if not stacked:
		for node: Node in e.get_tree().get_nodes_in_group(Enemy.GROUP):
			if node == e or node is not Enemy:
				continue
			if Enemy.flat_distance((node as Enemy).global_position, here) < Enemy.UNSTACK_DISTANCE:
				stacked = true
				break
	if stacked:
		# Plan 26, A3: a step at a wall never into it - by its collisions with the
		# walls and the edges only (the body it stands in is no stop: they part).
		var mask := e.collision_mask
		e.collision_mask = mask & (Layers.WORLD | Layers.RAIL)
		e.move_and_collide(unstack_direction() * Enemy.UNSTACK_STEP)
		e.collision_mask = mask


## Plan 26, A3 (QA's trace of the night bot's seed 6): its push spent while its
## body still lies part way over a pit (its middle short of it) - put back on its
## nav's open floor before the edge's body comes back into its mask: that body's
## push out of its box goes any way, by a wall into the wall (the stairwell 0.5 m
## off the wall pressed a shock-worker in, the run stuck). As the hero is
## (Player._wedged).
func _off_the_edge() -> void:
	if not is_instance_valid(e._arena):
		e._arena = e.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	var arena := e._arena as Arena
	if arena == null or e.nav == null or arena.over_pit(e.global_position):
		return
	if not arena.over_pit(e.global_position, e.body_radius - Enemy.EDGE_WEDGE):
		return
	var at := Vector2(e.global_position.x, e.global_position.z)
	var open := e.nav.nearest_open(at)
	if open.is_equal_approx(at):
		return
	var info := _unstuck_info(e.nav.layout(), at, open)
	info["why"] = "edge"
	# How far its body lay over the pit's edge (its middle short of it).
	var over := 0.0
	for pit: Rect2 in Assemblies.holes_of(e.nav.layout()):
		var nearest := at.clamp(pit.position, pit.end)
		over = maxf(over, e.body_radius - nearest.distance_to(at))
	info["depth"] = snappedf(over, 0.01)
	e.global_position = Vector3(open.x, e.global_position.y, open.y)
	e.velocity = Vector3.ZERO
	e.wall_rescues += 1
	Events.enemy_unstuck.emit(e, info)


## Plan 26, A3: its middle in a wall or a thing of the room (the layout's
## geometry, no physics: RoomLayout.is_free at no radius) - put back on its nav's
## nearest open point, its push gone. Not the bosses, the roof's core and
## antennas, a dummy, the Brigade's workers, one rooted (moved by their own rules);
## never one that has not stood on free floor yet (the game set it in a thing:
## the Host on his stage - the critic on 0890207); never over a hole (it falls
## there; nor off a cracked section, 33.11c: it walks off or falls). True when put back.
func _out_of_walls() -> bool:
	if e._wall_check < 0:
		e._wall_check = e.get_instance_id() % Enemy.WALL_CHECK_FRAMES
	e._wall_check += 1
	if e._wall_check < Enemy.WALL_CHECK_FRAMES:
		return false
	e._wall_check = 0
	# (One rooted too - the fused, grown into its machine, never moves, §8т.2;
	# QA's seed 46 caught it put back off its machine.)
	if e.nav == null or e is Boss or e is HouseCore or e is RoofAntenna or e is Dummy or e is BrigadeWorker or e.rooted:
		return false
	var layout := e.nav.layout()
	var at := Vector2(e.global_position.x, e.global_position.z)
	if layout == null or e._flight._over_shaft() or e._flight._over_hatch() or e._flight._over_drop() or layout.on_crack(at):
		return false
	if layout.is_free(at, 0.0):
		# Its middle out of the walls: is its body pressed into them, two looks running?
		var pressed := _pressed_into_walls()
		e._seen_free = e._seen_free or not pressed
		_pressed_looks = _pressed_looks + 1 if pressed else 0
		if _pressed_looks < 2 or not e._seen_free:
			return false
	elif not e._seen_free:
		# Set there by the game itself (a stage, a dais), never on free floor yet:
		# its place - told once (the critic: a spawn in a prop is the night bot's find).
		if not _told_set_in:
			_told_set_in = true
			var info := _unstuck_info(layout, at, at)
			info["why"] = "set_in"
			Events.enemy_unstuck.emit(e, info)
		return false
	_pressed_looks = 0
	# The least way out first (the lead: pressed 7 cm, put 0.5 m off by a nav
	# cell's step - seen); the nav's nearest open cell when none is near, or
	# when it is back on the spot it was just put off (RESCUE_AGAIN_*).
	var frame := Engine.get_physics_frames()
	var again := frame - _rescued_frame <= Enemy.RESCUE_AGAIN_FRAMES and _rescued_from.is_finite() and _rescued_from.distance_to(at) < Enemy.RESCUE_AGAIN_NEAR
	var open := Vector2.INF if again else _free_near(layout, at)
	if not open.is_finite():
		open = e.nav.nearest_open(at)
	_rescued_from = at
	_rescued_frame = frame
	if open.is_equal_approx(at):
		return false
	var info := _unstuck_info(layout, at, open)
	e.global_position = Vector3(open.x, e.global_position.y, open.y)
	e.velocity = Vector3.ZERO
	e._knockback = Vector3.ZERO
	e.wall_rescues += 1
	Events.enemy_unstuck.emit(e, info)
	return true


## Plan 26 (the lead, QA's doubled seeds: loaders pressed 7-11 cm into a wall
## put 0.51-0.62 m off - a nav cell's step, seen): the nearest place, up to
## RESCUE_REACH off, where its whole body is clear of the walls, things and
## pits' edges and the layout has room for it - along the contact's normal
## first, then round it - RESCUE_GAP past the touch; INF when none is.
func _free_near(layout: RoomLayout, at: Vector2) -> Vector2:
	var own := _body_shape()
	if own == null or not e.is_inside_tree():
		return Vector2.INF
	var space := e.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = own.shape
	query.collision_mask = Layers.WORLD | Layers.RAIL
	query.exclude = [e.get_rid()]
	# Its whole body, lifted off the floor it stands on (the floor is WORLD too).
	var base := e.global_transform * own.transform
	base.origin.y += Enemy.RESCUE_LIFT
	query.transform = base
	var ways: Array[Vector2] = []
	var rest := space.get_rest_info(query)
	if not rest.is_empty():
		var normal: Vector3 = rest["normal"]
		if Vector2(normal.x, normal.z).length() > 0.1:
			ways.append(Vector2(normal.x, normal.z).normalized())
	var around: Array[Vector2] = []
	for k in Enemy.RESCUE_WAYS:
		around.append(Vector2.from_angle(TAU * float(k) / float(Enemy.RESCUE_WAYS)))
	# Along the normal all the way out first, then each step round it.
	for pass_ways: Array[Vector2] in [ways, around]:
		var step := Enemy.RESCUE_STEP
		while step <= Enemy.RESCUE_REACH + 0.001:
			for way in pass_ways:
				var to := at + way * (step + Enemy.RESCUE_GAP)
				if not layout.is_free(to, e.body_radius):
					continue
				query.transform = Transform3D(base.basis, base.origin + Vector3(to.x - at.x, 0.0, to.y - at.y))
				if space.intersect_shape(query, 1).is_empty():
					return to
			step += Enemy.RESCUE_STEP
	return Vector2.INF


## Its body's own collision shape (the first CollisionShape3D child).
func _body_shape() -> CollisionShape3D:
	for child in e.get_children():
		if child is CollisionShape3D and (child as CollisionShape3D).shape != null:
			return child
	return null


## Plan 26: a body met in this frame's move (an enemy, the hero).
func _touched_a_body() -> bool:
	for index in e.get_slide_collision_count():
		if e.get_slide_collision(index).get_collider() is CharacterBody3D:
			return true
	return false


## Task 48.3 (the author's run 548821, room 9, «слева вверху ОПЯТЬ застряли
## враги» - task 42's corner): a walk that goes nowhere while enemies' bodies hold
## it, JAM_FAR or more from its target, passes through the other enemies after
## JAM_SEC (Enemy's squeeze, ended in _steered once it is clear of them). The
## steering's own squeeze meets only a body that stands still; two healers walking
## into the wave's last shooter pinned it in a corner, all three pushing for good.
func _unjam(delta: float) -> void:
	if e is Boss:
		return  # Her bodies' layers are her own (the charge, the finale).
	var here := Vector2(e.global_position.x, e.global_position.z)
	var went := here.distance_to(_jam_was) if _jam_was.is_finite() else INF
	_jam_was = here
	var wants := e.move_velocity.length() * delta
	if e._squeezing:
		_jammed = 0.0
		# Stopped while it passes (its walk over): out of the squeeze once clear.
		if wants < 0.0001 and not _inside_somebody():
			_end_squeeze()
		return
	if wants < 0.0001 or went >= wants * Enemy.STEER_HEADWAY or not _held_by_enemies():
		_jammed = 0.0
		return
	if e.has_live_target() and e.distance_to_target() < JAM_FAR:
		_jammed = 0.0
		return
	_jammed += delta
	if _jammed < JAM_SEC:
		return
	_jammed = 0.0
	e._squeezing = true
	e.collision_layer &= ~Layers.ENEMY_BODY
	e.collision_mask &= ~Layers.ENEMY_BODY
	e._repath_left = 0.0


## Task 48.3: this frame's move met an enemy's body.
func _held_by_enemies() -> bool:
	for index in e.get_slide_collision_count():
		if e.get_slide_collision(index).get_collider() is Enemy:
			return true
	return false


## Task 48.3: an enemy's body (one that blocks) overlaps its own, as _steered asks.
func _inside_somebody() -> bool:
	for node: Node in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		if node == e or node is not Enemy:
			continue
		var other: Enemy = node
		if other._blocks() and Enemy.flat_distance(other.global_position, e.global_position) < e.body_radius + other.body_radius + Enemy.STEER_GAP:
			return true
	return false


func _end_squeeze() -> void:
	e._squeezing = false
	e.collision_layer |= Layers.ENEMY_BODY
	e.collision_mask |= Layers.ENEMY_BODY
	e._repath_left = 0.0


## Plan 26 (the walls win): out of the walls and the things alone - its own
## recovery with only them in its mask (the pits' edges too while it walks).
func _out_of_world() -> void:
	var mask := e.collision_mask
	e.collision_mask = Layers.WORLD | (mask & Layers.RAIL)
	e.move_and_collide(Vector3.ZERO)
	e.collision_mask = mask


func _remember_frame() -> void:
	_wall_history.append(PackedFloat32Array([
		e.global_position.x, e.global_position.z, e._knockback.length(), 1.0 if e._thrown else 0.0,
		1.0 if e._holder != null else 0.0, 1.0 if e._stun_left > 0.0 else 0.0,
		1.0 if e._spawn_left > 0.0 else 0.0, _last_separation,
	]))
	if _wall_history.size() > Enemy.WALL_HISTORY:
		_wall_history.pop_front()


## Plan 26, A3: the put-back's line - who, from, to, why (its middle in a wall or
## its body pressed in), how deep (its radius less the room's clearance there),
## and its last half second: the strongest push, a throw, a hold, a stun, an
## entry, the neighbours' strongest press, how far it went.
func _unstuck_info(layout: RoomLayout, at: Vector2, open: Vector2) -> Dictionary:
	var push := 0.0
	var press := 0.0
	var flags := {"thrown": false, "held": false, "stunned": false, "entering": false}
	for frame in _wall_history:
		push = maxf(push, frame[2])
		press = maxf(press, frame[7])
		flags["thrown"] = bool(flags["thrown"]) or frame[3] > 0.5
		flags["held"] = bool(flags["held"]) or frame[4] > 0.5
		flags["stunned"] = bool(flags["stunned"]) or frame[5] > 0.5
		flags["entering"] = bool(flags["entering"]) or frame[6] > 0.5
	var went := 0.0
	if not _wall_history.is_empty():
		var first := _wall_history[0]
		went = Vector2(first[0], first[1]).distance_to(at)
	var script := e.get_script() as Script
	var info := {
		"who": "%s/%s" % [script.get_global_name() if script != null else e.get_class(), e.role],
		"elite": e.is_elite,
		"from": [snappedf(at.x, 0.01), snappedf(at.y, 0.01)],
		"to": [snappedf(open.x, 0.01), snappedf(open.y, 0.01)],
		"why": "middle" if not layout.is_free(at, 0.0) else "pressed",
		"depth": snappedf(e.body_radius - _clearance(layout, at), 0.01),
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


## Plan 26, A3: its body's shape WALL_PRESS narrower, where it stands, meets the
## walls (Layers.WORLD): it is pressed into them deeper than that.
func _pressed_into_walls() -> bool:
	if not e.is_inside_tree():
		return false
	if _press_probe == null:
		var own: CollisionShape3D = null
		for child in e.get_children():
			if child is CollisionShape3D:
				own = child
				break
		if own == null or own.shape == null:
			return false
		_press_probe = own.shape.duplicate()
		if _press_probe is CapsuleShape3D:
			var capsule := _press_probe as CapsuleShape3D
			capsule.radius = maxf(capsule.radius - Enemy.WALL_PRESS, 0.05)
			capsule.height = maxf(capsule.height - Enemy.WALL_PRESS * 2.0, capsule.radius * 2.0)
		elif _press_probe is CylinderShape3D:
			var cylinder := _press_probe as CylinderShape3D
			cylinder.radius = maxf(cylinder.radius - Enemy.WALL_PRESS, 0.05)
			cylinder.height = maxf(cylinder.height - Enemy.WALL_PRESS * 2.0, 0.1)
		elif _press_probe is SphereShape3D:
			var sphere := _press_probe as SphereShape3D
			sphere.radius = maxf(sphere.radius - Enemy.WALL_PRESS, 0.05)
		else:
			return false
		e.set_meta(&"press_shape_at", own.transform)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _press_probe
	query.transform = e.global_transform * (e.get_meta(&"press_shape_at") as Transform3D)
	query.collision_mask = Layers.WORLD
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [e.get_rid()]
	return not e.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## The way across the floor this enemy steps off a body at its very centre: fixed by its id.
func unstack_direction() -> Vector3:
	var angle := fposmod(float(e.get_instance_id() % 7919) * 2.39996, TAU)
	return Vector3(cos(angle), 0.0, sin(angle))


## Push away from enemies closer than `enemy/separation_radius`.
func _separation() -> Vector3:
	var radius := e.tune(&"enemy/separation_radius")
	if radius <= 0.0:
		return Vector3.ZERO
	var push := Vector3.ZERO
	for node: Node in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		if node == e or node is not Enemy:
			continue
		var other: Enemy = node
		if not other._blocks():
			continue
		var away := Enemy.flat(e.global_position) - Enemy.flat(other.global_position)
		var distance := away.length()
		if distance >= radius:
			continue
		if distance < 0.001:
			# Same spot: split along X in a stable order instead of dividing by zero.
			away = Vector3.RIGHT if e.get_instance_id() > other.get_instance_id() else Vector3.LEFT
		push += away.normalized() * (1.0 - distance / radius)
	return push.limit_length(1.0) * e.tune(&"enemy/separation_speed")
