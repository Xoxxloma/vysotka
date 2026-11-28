## Shooter's bullet: flies straight, dies on `world`, damages the first player
## Hurtbox that accepts the hit. A Hurtbox that refused it (dash i-frames) is
## passed through and never tried again. Lives its own life once fired: the
## shooter may die before it lands.
class_name EnemyProjectile
extends Area3D

const GROUP := &"enemy_projectiles"
const MAX_LIFE_SEC := 3.0
const RADIUS := 0.2
const MAX_TARGETS := 8

var direction: Vector3 = Vector3.FORWARD
var speed: float = 0.0
var damage: float = 0.0
var knockback: float = 0.0
## Reported as HitInfo.source while it still exists; afterwards the projectile
## reports itself and carries the same `display_name`.
var source: Node = null
## Name of who fired it, for the death screen.
var display_name: String = ""

var _life_left: float = MAX_LIFE_SEC
var _passed: Array[Hurtbox] = []
var _probe: SphereShape3D


## Call before add_child(); set global_position right after it.
func launch(p_direction: Vector3, p_speed: float, p_damage: float, p_knockback: float, p_source: Node) -> void:
	direction = Vector3(p_direction.x, 0.0, p_direction.z).normalized()
	speed = p_speed
	damage = p_damage
	knockback = p_knockback
	source = p_source
	if p_source != null:
		var source_name: Variant = p_source.get(&"display_name")
		if source_name is String:
			display_name = source_name


func _ready() -> void:
	add_to_group(GROUP)
	collision_layer = 0
	collision_mask = Layers.WORLD | Layers.PLAYER_HURTBOX
	_probe = SphereShape3D.new()
	_probe.radius = RADIUS


func _physics_process(delta: float) -> void:
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return
	var space := get_world_3d().direct_space_state
	var from := global_position
	var to := from + direction * speed * delta

	# Sweep the step so a thin wall cannot be skipped.
	var wall_query := PhysicsRayQueryParameters3D.create(from, to + direction * RADIUS, Layers.WORLD)
	var wall := space.intersect_ray(wall_query)
	if not wall.is_empty():
		var wall_point: Variant = wall.get("position")
		if wall_point is Vector3:
			to = wall_point
	global_position = to

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform = Transform3D(Basis.IDENTITY, to)
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in space.intersect_shape(query, MAX_TARGETS):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var found: Hurtbox = collider
		if _passed.has(found):
			continue
		var attacker: Node = source if is_instance_valid(source) else self
		if found.take_hit(HitInfo.make(damage, HitInfo.KIND_BULLET, attacker, direction, knockback)):
			queue_free()
			return
		_passed.append(found)
	if not wall.is_empty():
		queue_free()
