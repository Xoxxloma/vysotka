## The shooter's rivet (§7, D-039): flies straight at shooter/rivet_speed through enemies unharmed, stops at a
## wall or the player (shooter/rivet_damage); the dash goes through it. Once fired it outlives its shooter and
## goes out with the room.
class_name Rivet
extends Node3D

const GROUP := &"rivets"
const TAG := &"rivet"
## Past this it has missed everything: it is gone.
const MAX_RANGE := 40.0
## Bodies it may pass in one step before it gives up looking (a dashing player).
const MAX_PASSES := 16
## A light tracer, not a model: a white-hot head and a streak behind it, TRACER_LENGTH long (shorter while
## it has not flown so far).
const COLOR_HOT := Color(1.0, 0.95, 0.82)
const TRACER_LENGTH := 1.1
const TRACER_RADIUS := 0.018
const TRACER_ALPHA := 0.55

var direction: Vector3 = Vector3.FORWARD
var speed: float = 14.0
var damage: float = 8.0
var source: Node

## Its shooter's role, kept: he may be gone by its hit (HitInfo.shot_by).
var _shot_by: StringName = &""
var _travelled: float = 0.0
var _tracer: MeshInstance3D
var _exclude: Array[RID] = []
var _room: WeakRef


## Call before add_child(): a rivet from `from` along `p_direction` (flat), of
## `p_source`, past the RIDs in `exclude` (the shooter's own body and hurtbox),
## living while `room` (room_of(): the room's geometry) stands.
func setup(p_source: Node, from: Vector3, p_direction: Vector3, p_speed: float, p_damage: float, exclude: Array[RID], room: Node) -> Rivet:
	source = p_source
	_shot_by = (p_source as Actor).role if p_source is Actor else &""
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
	var head := SphereMesh.new()
	head.radius = 0.04
	head.height = 0.08
	head.material = hot
	var mesh := MeshInstance3D.new()
	mesh.name = "Head"
	mesh.mesh = head
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color(COLOR_HOT, TRACER_ALPHA)
	var streak := CylinderMesh.new()
	streak.top_radius = TRACER_RADIUS
	streak.bottom_radius = TRACER_RADIUS * 0.3
	streak.height = 1.0
	streak.material = glow
	_tracer = MeshInstance3D.new()
	_tracer.name = "Tracer"
	_tracer.mesh = streak
	_tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tracer)
	_stretch_tracer()
	if direction.length_squared() > 0.0001:
		look_at(global_position + direction, Vector3.UP)


## The streak behind the head, as long as it has flown, TRACER_LENGTH at most.
## The node looks along -Z: behind it is +Z.
func _stretch_tracer() -> void:
	if _tracer == null:
		return
	var length := clampf(_travelled, 0.05, TRACER_LENGTH)
	_tracer.scale = Vector3(1.0, length, 1.0)
	_tracer.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_tracer.position = Vector3(0.0, 0.0, length * 0.5)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _room != null and (_room.get_ref() == null or (_room.get_ref() as Node).is_queued_for_deletion()):
		queue_free()
		return
	var from := global_position
	var to := from + direction * speed * delta
	var hit := first_hit(from, to)
	if hit.is_empty():
		global_position = to
		_travelled += speed * delta
		_stretch_tracer()
		if _travelled > MAX_RANGE:
			queue_free()
		return
	var collider: Variant = hit.get("collider")
	if collider is Hurtbox:
		_strike(collider as Hurtbox)
	# Its hit sound: the hero, a wall, a shield.
	Events.sfx.emit(_hit_sound(), hit.get("position", global_position))
	queue_free()


## The sound of its hit.
func _hit_sound() -> StringName:
	return &"rivet_hit"


## What its blow goes by (HitInfo.tag): a shot of another kind names its own.
func _hit_tag() -> StringName:
	return TAG


## Metres it has flown.
func travelled() -> float:
	return _travelled


## The first wall or player between `from` and `to` the rivet stops at; empty
## when the way is clear. A dashing player is passed through.
func first_hit(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var exclude := _exclude.duplicate()
	for attempt in MAX_PASSES:
		var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.PLAYER_HURTBOX, exclude)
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
	return owner is Hero and (owner as Hero).is_dashing()


## The geometry of the room `node` is in: a rivet goes out with it. Null outside a room.
static func room_of(node: Node) -> Node:
	if node == null or not node.is_inside_tree():
		return null
	var arena := node.get_tree().get_first_node_in_group(Groups.ARENA)
	return arena.get_node_or_null(^"Geometry") if arena != null else null


func _strike(box: Hurtbox) -> void:
	var by: Node = source if is_instance_valid(source) else null
	var hit := HitInfo.make(damage, HitInfo.KIND_CONTACT, by, direction, 0.0, _hit_tag()).afar()
	hit.shot_by = _shot_by
	box.take_hit(hit)
