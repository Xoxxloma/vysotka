## The fire of the shooter's bottle (rules §7, D-040): a puddle on the floor for
## `shooter/puddle_sec`; every `shooter/puddle_tick` it deals
## `shooter/puddle_damage` to everyone in it: the player and, while
## `enemy/friendly_fire` is on (task 110: off), the enemies too, its own shooter as well. The
## puddle is the circle of the bottle's mark, cut where walls stand; it goes out
## with the room it burns in (outside a room, with its shooter).
## Task 51.6: how it looks is FireLook's (fire_look.gd). Its time over, it burns
## no more and is no puddle (out of GROUP, covers() false, its loop silent); its
## node stays the moment its look dies out (embers, smoke), then goes.
class_name FirePuddle
extends Node3D

const FIRE_TAG := &"fire"
## Every burning puddle is in this group.
const GROUP := &"fire_puddles"
## Height of the fire over the floor: over the floor's tiles, under the telegraphs.
const FLOOR_Y := 0.03
## Eye height of the query for those it burns, as for every enemy blow.
const EYE_HEIGHT := 1.0
const MAX_VICTIMS := 32
const TIME_EPSILON := 0.00001
## Its look: the fuel on the floor, the tongues over it, its dying out.
const FIRE_LOOK := preload("res://enemies/fire_look.gd")

var centre: Vector3 = Vector3.ZERO
## Where the puddle ends in each direction, in order around the centre.
var outline: PackedVector3Array = PackedVector3Array()
var radius: float = 0.0
## Whose fire it is: the shooter, which may be gone by the time it burns.
var source: Node

var _elapsed: float = 0.0
var _next_tick: float = 0.0
var _room: WeakRef
var _look: Node3D
var _heard: Node3D
var _out: bool = false


## Call before add_child(): a puddle of `p_radius` at `p_centre` that fills
## `p_outline` and burns for `source` while `room` (the room's geometry, see
## room_of()) stands.
func setup(p_source: Node, p_centre: Vector3, p_outline: PackedVector3Array, p_radius: float, room: Node) -> FirePuddle:
	source = p_source
	centre = Vector3(p_centre.x, 0.0, p_centre.z)
	outline = p_outline
	radius = p_radius
	_room = weakref(room) if room != null else null
	return self


func _ready() -> void:
	name = "FirePuddle"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	# Task 47.7 (No. 57): its fire's loop where it burns (gone with it).
	_heard = Node3D.new()
	_heard.name = "Heard"
	add_child(_heard)
	_heard.position = centre
	Events.sfx_loop.emit(&"fire_loop", _heard, true)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_next_tick = Shooter.tuned(&"shooter/puddle_tick")
	# §7а (the lead on 35.6's frames): a lying zone in its material, not a red
	# fill; task 51.6: burning fuel over the zone's own shape, tongues standing
	# over it, embers and smoke (FireLook) - all its time, then dying out.
	_look = FIRE_LOOK.new().setup(centre, outline, radius, FLOOR_Y)
	add_child(_look)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _room_is_gone():
		queue_free()
		return
	if _out:
		# Burnt out: only its look dying; gone with it.
		if not is_instance_valid(_look) or _look.is_queued_for_deletion():
			queue_free()
		return
	_elapsed += delta
	var duration := burn_sec()
	var tick := maxf(Shooter.tuned(&"shooter/puddle_tick"), 0.05)
	while _next_tick <= _elapsed + TIME_EPSILON and _next_tick <= duration + TIME_EPSILON:
		burn()
		_next_tick += tick
	if _elapsed >= duration - TIME_EPSILON:
		_go_out()
		return
	if is_instance_valid(_look):
		_look.call(&"burn_left", duration - _elapsed)


## How long it burns: `shooter/puddle_sec` (the Brigade's fire its own, BrigadeFire).
func burn_sec() -> float:
	return Shooter.tuned(&"shooter/puddle_sec")


## Seconds the puddle has burned.
func elapsed() -> float:
	return _elapsed


## True once its time is over: it burns nobody, only its look dies out.
func is_out() -> bool:
	return _out


## Its look (FireLook); null once it is gone.
func look() -> Node3D:
	return _look if is_instance_valid(_look) else null


## Its time is over: no puddle any more - out of its group, silent, its look
## dying out (then its node goes).
func _go_out() -> void:
	_out = true
	remove_from_group(GROUP)
	name = "FireOut"
	if is_instance_valid(_heard):
		Events.sfx_loop.emit(&"fire_loop", _heard, false)
	if is_instance_valid(_look):
		_look.call(&"go_out")
	else:
		queue_free()


## True when `point` (flat) is in the fire.
func covers(point: Vector3) -> bool:
	if _out:
		return false
	var polygon := PackedVector2Array()
	for at in outline:
		polygon.append(Vector2(at.x, at.z))
	return polygon.size() >= 3 and Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), polygon)


## One tick of the fire on everyone in it (rules §7: its own too).
func burn() -> void:
	if _out:
		return
	var by: Node = source if is_instance_valid(source) else null
	for box in victims(get_world_3d(), centre, radius, outline):
		box.take_hit(HitInfo.make(Shooter.tuned(&"shooter/puddle_damage") * Enemy.damage_scale_of(by), HitInfo.KIND_AREA, by, Vector3.ZERO, 0.0, FIRE_TAG))


## The hurtboxes a fire of `radius` at `centre` reaches: the player's and, while
## `enemy/friendly_fire` is on, those of enemies that act (past the spawn mark,
## not in flight; one held still burns), whose owner stands inside `outline`.
static func victims(world: World3D, at: Vector3, reach: float, zone: PackedVector3Array) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	if world == null or zone.size() < 3:
		return out
	var polygon := PackedVector2Array()
	for point in zone:
		polygon.append(Vector2(point.x, point.z))
	var mask := Layers.PLAYER_HURTBOX
	if Tuning.f(&"enemy/friendly_fire", Enemy.BASE_TUNING[&"enemy/friendly_fire"]) > 0.0:
		mask |= Layers.ENEMY_HURTBOX
	var shape := SphereShape3D.new()
	shape.radius = reach + 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, EYE_HEIGHT, at.z))
	query.collision_mask = mask
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in world.direct_space_state.intersect_shape(query, MAX_VICTIMS):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var box: Hurtbox = collider
		if out.has(box):
			continue
		var owner := box.get_parent() as Node3D
		if owner == null:
			continue
		if owner is Enemy:
			var enemy: Enemy = owner
			if not enemy.is_active() or enemy.is_thrown():
				continue
		var stands := owner.global_position
		if Geometry2D.is_point_in_polygon(Vector2(stands.x, stands.z), polygon):
			out.append(box)
	return out


## The geometry of the room `node` is in: a fire goes out with it. Null outside a room.
static func room_of(node: Node) -> Node:
	if node == null or not node.is_inside_tree():
		return null
	var arena := node.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	return arena.get_node_or_null(^"Geometry") if arena != null else null


func _room_is_gone() -> bool:
	if _room == null:
		return not is_instance_valid(source)
	var room: Variant = _room.get_ref()
	return room == null or (room as Node).is_queued_for_deletion()
