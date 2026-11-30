## A rivet of the shooter (rules §7, D-039, after the author's demo): it flies
## straight at `shooter/rivet_speed` from the muzzle, through enemies without
## hurting them, and stops at a wall, at the player, or at the enemy the player
## holds (the living shield); the player or the shield takes
## `shooter/rivet_damage` (tagged SHIELD_TAG on the shield: a full burst kills a
## creep in the hands, and the hands are free, rules §2.7). The player's dash goes through it. Once fired it
## flies whatever becomes of the shooter, and goes out with the room.
class_name Rivet
extends Node3D

const GROUP := &"rivets"
const TAG := &"rivet"
## The tag of a rivet the shield in the player's hands took: absorbed by the
## shield, not friendly fire of the shooter (the run log tells them apart).
const SHIELD_TAG := &"rivet_shield"
## Past this it has missed everything: it is gone.
const MAX_RANGE := 40.0
## Bodies it may pass in one step before it gives up looking (enemies, a dashing player).
const MAX_PASSES := 16
const COLOR_HOT := Color(1.0, 0.35, 0.2)

var direction: Vector3 = Vector3.FORWARD
var speed: float = 14.0
var damage: float = 8.0
var source: Node

var _travelled: float = 0.0
var _exclude: Array[RID] = []
var _room: WeakRef


## Call before add_child(): a rivet from `from` along `p_direction` (flat), of
## `p_source`, past the RIDs in `exclude` (the shooter's own body and hurtbox),
## living while `room` (room_of(): the room's geometry) stands.
func setup(p_source: Node, from: Vector3, p_direction: Vector3, p_speed: float, p_damage: float, exclude: Array[RID], room: Node) -> Rivet:
	source = p_source
	direction = Vector3(p_direction.x, 0.0, p_direction.z).normalized()
	speed = p_speed
	damage = p_damage
	_exclude = exclude.duplicate()
	_room = weakref(room) if room != null else null
	position = from
	return self


func _ready() -> void:
	name = "Rivet"
	add_to_group(GROUP)
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.albedo_color = COLOR_HOT
	var body := CapsuleMesh.new()
	body.radius = 0.05
	body.height = 0.3
	body.material = hot
	var mesh := MeshInstance3D.new()
	mesh.mesh = body
	mesh.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	if direction.length_squared() > 0.0001:
		look_at(global_position + direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _room != null and (_room.get_ref() == null or (_room.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	var from := global_position
	var to := from + direction * speed * delta
	var hit := first_hit(from, to)
	if hit.is_empty():
		global_position = to
		_travelled += speed * delta
		if _travelled > MAX_RANGE:
			queue_free()
		return
	var collider: Variant = hit.get("collider")
	if collider is Hurtbox:
		_strike(collider as Hurtbox)
	queue_free()


## Metres it has flown.
func travelled() -> float:
	return _travelled


## The first wall, player or held enemy between `from` and `to` the rivet
## stops at; empty when the way is clear. Enemies on their feet and a dashing
## player are passed through.
func first_hit(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var exclude := _exclude.duplicate()
	for attempt in MAX_PASSES:
		var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.PLAYER_HURTBOX | Layers.ENEMY_HURTBOX, exclude)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {}
		var collider: Variant = hit.get("collider")
		if collider is Hurtbox and _passes(collider as Hurtbox):
			exclude.append((collider as Hurtbox).get_rid())
			continue
		return hit
	return {}


func _passes(box: Hurtbox) -> bool:
	var owner := box.get_parent()
	if owner is Enemy:
		return not (owner as Enemy).is_held()
	return owner != null and owner.has_method(&"is_dashing") and bool(owner.call(&"is_dashing"))


## The geometry of the room `node` is in: a rivet goes out with it. Null outside a room.
static func room_of(node: Node) -> Node:
	if node == null or not node.is_inside_tree():
		return null
	var arena := node.get_tree().get_first_node_in_group(Enemy.ARENA_GROUP)
	return arena.get_node_or_null(^"Geometry") if arena != null else null


func _strike(box: Hurtbox) -> void:
	var by: Node = source if is_instance_valid(source) else null
	var tag := SHIELD_TAG if box.get_parent() is Enemy else TAG
	box.take_hit(HitInfo.make(damage, HitInfo.KIND_CONTACT, by, direction, 0.0, tag))
