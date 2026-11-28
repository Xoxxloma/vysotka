## Hitscan gun with a small magazine. It never refills on its own: rounds come
## back only through add_ammo(), which Loadout calls for landed melee hits.
class_name Gun
extends WeaponBase

signal fired(from: Vector3, to: Vector3)
signal dry_fired
signal ammo_changed(current: int, maximum: int)

const AMMO_MAX_KEY := &"gun/ammo_max"
const TUNING: Dictionary[StringName, float] = {
	&"gun/damage": 3.0,
	&"gun/range": 30.0,
	&"gun/cooldown": 0.18,
	&"gun/ammo_max": 6.0,
	&"gun/ammo_per_melee_hit": 1.0,
	&"gun/ammo_per_melee_kill": 1.0,
	&"gun/knockback": 2.0,
	&"gun/buffer": 0.1,
}
const TRACER_SEC := 0.06
const TRACER_WIDTH := 0.05
const TRACER_COLOR := Color(1.0, 0.95, 0.3, 0.9)

var ammo: int = 0

var _cooldown_left: float = 0.0
var _tracer: MeshInstance3D
var _tracer_left: float = 0.0


func _ready() -> void:
	super._ready()
	var box := BoxMesh.new()
	box.size = Vector3(TRACER_WIDTH, TRACER_WIDTH, 1.0)
	_tracer = MeshInstance3D.new()
	_tracer.name = "Tracer"
	_tracer.mesh = box
	_tracer.material_override = make_glow_material(TRACER_COLOR)
	_tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tracer.top_level = true
	# Appears in place: interpolation would smear it from the previous shot.
	_tracer.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tracer.visible = false
	add_child(_tracer)

	Tuning.value_changed.connect(_on_tuning_changed)
	ammo = max_ammo()
	_announce_ammo()


func max_ammo() -> int:
	return maxi(roundi(tune(AMMO_MAX_KEY)), 0)


## Rounds a landed melee hit gives back; a kill adds the bonus.
func rounds_for_melee_hit(killed: bool) -> int:
	var rounds := roundi(tune(&"gun/ammo_per_melee_hit"))
	if killed:
		rounds += roundi(tune(&"gun/ammo_per_melee_kill"))
	return rounds


## Adds rounds up to the maximum. Returns how many were actually added.
func add_ammo(count: int) -> int:
	if count <= 0:
		return 0
	var before := ammo
	_set_ammo(ammo + count)
	return ammo - before


## Fires one round. False while cooling down or empty (empty also emits dry_fired).
func try_fire() -> bool:
	if _cooldown_left > 0.0:
		return false
	if ammo <= 0:
		dry_fired.emit()
		return false
	_cooldown_left = tune(&"gun/cooldown")
	_set_ammo(ammo - 1)

	var from := attack_origin()
	var aim := aim_direction()
	var to := from + aim * tune(&"gun/range")
	var query := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD | Layers.ENEMY_HURTBOX)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	# An enemy standing on top of the muzzle must still be hit.
	query.hit_from_inside = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		var position_hit: Variant = result.get("position")
		if position_hit is Vector3:
			to = position_hit
		var collider: Variant = result.get("collider")
		if collider is Hurtbox:
			var hurtbox: Hurtbox = collider
			hurtbox.take_hit(HitInfo.make(
				tune(&"gun/damage"),
				HitInfo.KIND_BULLET,
				attacker(),
				aim,
				tune(&"gun/knockback")
			))
	fired.emit(from, to)
	Events.player_shot.emit(from, to)
	_show_tracer(from, to)
	return true


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _action() -> StringName:
	return &"shoot"


func _buffer_sec() -> float:
	return tune(&"gun/buffer")


## A press waits out the cooldown, then is spent on a shot or on a dry click.
func _use() -> bool:
	if _cooldown_left > 0.0:
		return false
	try_fire()
	return true


func _advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if _tracer_left > 0.0:
		_tracer_left -= delta
		if _tracer_left <= 0.0:
			_tracer.visible = false


func _set_ammo(value: int) -> void:
	var clamped := clampi(value, 0, max_ammo())
	if clamped == ammo:
		return
	ammo = clamped
	_announce_ammo()


func _announce_ammo() -> void:
	var maximum := max_ammo()
	ammo_changed.emit(ammo, maximum)
	Events.ammo_changed.emit(ammo, maximum)


func _on_tuning_changed(key: StringName, _value: float) -> void:
	if key != AMMO_MAX_KEY:
		return
	ammo = mini(ammo, max_ammo())
	_announce_ammo()


func _show_tracer(from: Vector3, to: Vector3) -> void:
	var span := to - from
	var length := span.length()
	if length < 0.01:
		return
	var basis_along := Basis.looking_at(span / length, Vector3.UP) * Basis.from_scale(Vector3(1.0, 1.0, length))
	_tracer.global_transform = Transform3D(basis_along, from + span * 0.5)
	_tracer.visible = true
	_tracer_left = TRACER_SEC
