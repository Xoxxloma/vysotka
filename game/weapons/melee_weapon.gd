## Close-range swing: an arc in front of the aim that damages every enemy
## Hurtbox once. Landed hits are what refills the gun (see Loadout).
class_name MeleeWeapon
extends WeaponBase

signal swing_started
## Emitted only when Hurtbox.take_hit() returned true.
signal hit_landed(hurtbox: Hurtbox, hit: HitInfo)

const MAX_TARGETS := 32
const ARC_SEGMENTS := 10
const ARC_FLASH_SEC := 0.08
const ARC_COLOR := Color(0.3, 1.0, 1.0, 0.55)
## Closer than this the target has no usable direction: it counts as in the arc.
const POINT_BLANK := 0.05

var _cooldown_left: float = 0.0
var _windup_left: float = 0.0
var _swinging: bool = false
var _arc: MeshInstance3D
var _arc_mesh: ImmediateMesh
var _arc_left: float = 0.0


func _ready() -> void:
	_arc_mesh = ImmediateMesh.new()
	_arc = MeshInstance3D.new()
	_arc.name = "ArcFlash"
	_arc.mesh = _arc_mesh
	_arc.material_override = make_glow_material(ARC_COLOR)
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.top_level = true
	_arc.visible = false
	add_child(_arc)


func is_ready_to_swing() -> bool:
	return _cooldown_left <= 0.0 and not _swinging


## Starts a swing; the hit lands after `melee/windup`. False while cooling down.
func try_swing() -> bool:
	if not is_ready_to_swing():
		return false
	_cooldown_left = Tuning.f(&"melee/cooldown", 0.35)
	_windup_left = Tuning.f(&"melee/windup", 0.05)
	_swinging = true
	swing_started.emit()
	if _windup_left <= 0.0:
		_resolve_swing()
	return true


func _action() -> StringName:
	return &"melee"


func _buffer_sec() -> float:
	return Tuning.f(&"melee/buffer", 0.1)


func _use() -> bool:
	return try_swing()


func _advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _arc_left > 0.0:
		_arc_left -= delta
		if _arc_left <= 0.0:
			_arc.visible = false
	if _swinging:
		_windup_left -= delta
		if _windup_left <= 0.0:
			_resolve_swing()


func _resolve_swing() -> void:
	_swinging = false
	var origin := attack_origin()
	var aim := aim_direction()
	var reach := Tuning.f(&"melee/range", 2.2)
	var half_arc := deg_to_rad(Tuning.f(&"melee/arc_deg", 110.0)) * 0.5
	if reach <= 0.0:
		return
	_show_arc(origin, aim, reach, half_arc)

	var shape := SphereShape3D.new()
	shape.radius = reach
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, origin)
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var damage := Tuning.f(&"melee/damage", 2.0)
	var knockback := Tuning.f(&"melee/knockback", 6.0)
	var struck: Array[Hurtbox] = []
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, MAX_TARGETS):
		var collider: Variant = result.get("collider")
		if collider is not Hurtbox:
			continue
		var hurtbox: Hurtbox = collider
		if struck.has(hurtbox):
			continue
		var to_target := hurtbox.global_position - origin
		to_target.y = 0.0
		var push := aim
		if to_target.length() > POINT_BLANK:
			push = to_target.normalized()
			if aim.angle_to(push) > half_arc:
				continue
		struck.append(hurtbox)
		var hit := HitInfo.make(damage, HitInfo.KIND_MELEE, attacker(), push, knockback)
		if hurtbox.take_hit(hit):
			hit_landed.emit(hurtbox, hit)


func _show_arc(origin: Vector3, aim: Vector3, reach: float, half_arc: float) -> void:
	_arc_mesh.clear_surfaces()
	_arc_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := origin + aim.rotated(Vector3.UP, -half_arc) * reach
	for i in range(1, ARC_SEGMENTS + 1):
		var angle := lerpf(-half_arc, half_arc, float(i) / ARC_SEGMENTS)
		var next := origin + aim.rotated(Vector3.UP, angle) * reach
		_arc_mesh.surface_add_vertex(origin)
		_arc_mesh.surface_add_vertex(previous)
		_arc_mesh.surface_add_vertex(next)
		previous = next
	_arc_mesh.surface_end()
	_arc.global_transform = Transform3D.IDENTITY
	_arc.visible = true
	_arc_left = ARC_FLASH_SEC
