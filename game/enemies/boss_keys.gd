## The bunch of keys the Triple-Faced's concierge throws like a boomerang (rules
## §7а.4): out along her aim up to `reach` (or to a wall) and back to her hand;
## `damage` on the hero once on the way out and once on the way back (dodge it
## twice). The model of boss_keys, spinning; no signal colour.
class_name BossKeysThrow
extends Node3D

const GROUP := &"boss_keys_thrown"
const TAG := &"keys"
const HEIGHT := 1.2
const HIT_RADIUS := 0.6
const SPIN := 14.0

var source: Node3D
var aim: Vector3 = Vector3.FORWARD
var reach: float = 9.0
var speed: float = 14.0
var damage: float = 10.0

var _out: bool = true
var _travelled: float = 0.0
var _hit_out: bool = false
var _hit_back: bool = false
var _spinner: Node3D


## Call before add_child(): from `from` along `p_aim`.
func setup(p_source: Node3D, from: Vector3, p_aim: Vector3, p_reach: float, p_speed: float, p_damage: float) -> BossKeysThrow:
	source = p_source
	aim = Vector3(p_aim.x, 0.0, p_aim.z).normalized() if p_aim.length() > 0.01 else Vector3.FORWARD
	reach = p_reach
	speed = p_speed
	damage = p_damage
	position = Vector3(from.x, HEIGHT, from.z)
	return self


func _ready() -> void:
	name = "BossKeysThrow"
	add_to_group(GROUP)
	top_level = true
	global_position = position
	_spinner = Node3D.new()
	_spinner.name = "Spinner"
	add_child(_spinner)
	var model := BossLook.held_model(&"keys")
	if model != null:
		model.rotation = Vector3(PI * 0.5, 0.0, 0.0)
		_spinner.add_child(model)
	else:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.1
		ring.outer_radius = 0.14
		var steel := StandardMaterial3D.new()
		steel.albedo_color = Color(0.55, 0.56, 0.58)
		steel.metallic = 0.6
		ring.material = steel
		var mesh := MeshInstance3D.new()
		mesh.mesh = ring
		_spinner.add_child(mesh)


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_spinner.rotation.y += SPIN * delta
	if _out:
		var step := aim * speed * delta
		if _blocked(global_position, global_position + step):
			_out = false
		else:
			global_position += step
			_travelled += step.length()
			if _travelled >= reach:
				_out = false
	else:
		var home := global_position
		if is_instance_valid(source):
			home = Vector3(source.global_position.x, HEIGHT, source.global_position.z)
		var to := home - global_position
		if to.length() <= HIT_RADIUS or not is_instance_valid(source):
			if is_instance_valid(source) and source.has_method(&"_keys_back"):
				source.call(&"_keys_back")
			queue_free()
			return
		global_position += to.normalized() * minf(speed * delta, to.length())
	_strike()


## The hero within HIT_RADIUS: hit once a way.
func _strike() -> void:
	if (_out and _hit_out) or (not _out and _hit_back):
		return
	var shape := SphereShape3D.new()
	shape.radius = HIT_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox == null:
			continue
		var flying := aim if _out else -aim
		hurtbox.take_hit(HitInfo.make(damage, HitInfo.KIND_MELEE, source if is_instance_valid(source) else self, flying, 0.0, TAG))
		Events.sfx.emit(&"keys_hit", hurtbox.global_position)  # Task 47.7, No. 107.
		if _out:
			_hit_out = true
		else:
			_hit_back = true
		return


func _blocked(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
