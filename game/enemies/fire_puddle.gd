## The fire of the shooter's bottle (rules §7, D-040): a puddle on the floor for
## `shooter/puddle_sec`; every `shooter/puddle_tick` it deals
## `shooter/puddle_damage` to everyone in it: the player and, while
## `enemy/friendly_fire` is on, the enemies too, its own shooter as well. The
## puddle is the circle of the bottle's mark, cut where walls stand; it goes out
## with the room it burns in (outside a room, with its shooter).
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
## The fire is a danger: the red of danger, a little warmer, flickering.
const COLOR_FIRE := Color(0.95, 0.2, 0.06)
const ALPHA_LOW := 0.45
const ALPHA_HIGH := 0.75
const FLICKER_HZ := 6.0
const TIME_EPSILON := 0.00001

var centre: Vector3 = Vector3.ZERO
## Where the puddle ends in each direction, in order around the centre.
var outline: PackedVector3Array = PackedVector3Array()
var radius: float = 0.0
## Whose fire it is: the shooter, which may be gone by the time it burns.
var source: Node

var _elapsed: float = 0.0
var _next_tick: float = 0.0
var _room: WeakRef
var _material: StandardMaterial3D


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
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_next_tick = Shooter.tuned(&"shooter/puddle_tick")
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.albedo_color = Color(COLOR_FIRE, ALPHA_HIGH)
	var shape := ImmediateMesh.new()
	if outline.size() >= 3:
		shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in outline.size():
			var next := outline[(i + 1) % outline.size()]
			shape.surface_add_vertex(Vector3(centre.x, FLOOR_Y, centre.z))
			shape.surface_add_vertex(Vector3(outline[i].x, FLOOR_Y, outline[i].z))
			shape.surface_add_vertex(Vector3(next.x, FLOOR_Y, next.z))
		shape.surface_end()
	var fire := MeshInstance3D.new()
	fire.name = "Fire"
	fire.mesh = shape
	fire.material_override = _material
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fire)
	# §8яп.5 (35.6): flames and smoke over it all its time (they go with it).
	FireBottle.BOTTLE_LOOK.flames(self, centre, radius, Shooter.tuned(&"shooter/puddle_sec"))


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _room_is_gone():
		queue_free()
		return
	_elapsed += delta
	var duration := Shooter.tuned(&"shooter/puddle_sec")
	var tick := maxf(Shooter.tuned(&"shooter/puddle_tick"), 0.05)
	while _next_tick <= _elapsed + TIME_EPSILON and _next_tick <= duration + TIME_EPSILON:
		burn()
		_next_tick += tick
	if _elapsed >= duration - TIME_EPSILON:
		queue_free()
		return
	var flicker := 0.5 + 0.5 * sin(_elapsed * TAU * FLICKER_HZ)
	_material.albedo_color = Color(COLOR_FIRE, lerpf(ALPHA_LOW, ALPHA_HIGH, flicker))


## Seconds the puddle has burned.
func elapsed() -> float:
	return _elapsed


## True when `point` (flat) is in the fire.
func covers(point: Vector3) -> bool:
	var polygon := PackedVector2Array()
	for at in outline:
		polygon.append(Vector2(at.x, at.z))
	return polygon.size() >= 3 and Geometry2D.is_point_in_polygon(Vector2(point.x, point.z), polygon)


## One tick of the fire on everyone in it (rules §7: its own too).
func burn() -> void:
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
