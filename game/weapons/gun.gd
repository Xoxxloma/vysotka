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
	# Implant keys, off by default.
	&"gun/ammo_per_gun_kill": 0.0,
	&"gun/pierce": 0.0,
	&"gun/last_round_mult": 1.0,
	&"gun/empty_refill_mult": 1.0,
}
const TRACER_SEC := 0.06
const TRACER_WIDTH := 0.08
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


## Rounds given back for `hits` enemies damaged in melee, `kills` of them killed.
## While the magazine is empty the amount is scaled by `gun/empty_refill_mult`.
func rounds_for_melee(hits: int, kills: int) -> int:
	var rounds := hits * roundi(tune(&"gun/ammo_per_melee_hit"))
	rounds += kills * roundi(tune(&"gun/ammo_per_melee_kill"))
	if ammo <= 0:
		rounds = roundi(rounds * tune(&"gun/empty_refill_mult"))
	return rounds


## Puts exactly `count` rounds in the magazine, between 0 and the maximum.
func set_ammo(count: int) -> void:
	_set_ammo(count)


## Adds rounds up to the maximum. Returns how many were actually added.
func add_ammo(count: int) -> int:
	if count <= 0:
		return 0
	var before := ammo
	_set_ammo(ammo + count)
	return ammo - before


## Fires one round. False while cooling down, while the owner dashes, or empty
## (empty also emits dry_fired).
func try_fire() -> bool:
	if _cooldown_left > 0.0 or owner_is_dashing():
		return false
	if ammo <= 0:
		dry_fired.emit()
		Events.player_dry_fired.emit()
		return false
	_cooldown_left = tune(&"gun/cooldown")
	_set_ammo(ammo - 1)

	var from := attack_origin()
	var aim := aim_direction()
	var reach_end := from + aim * tune(&"gun/range")
	var to := reach_end
	var damage := tune(&"gun/damage")
	if ammo == 0:
		damage *= tune(&"gun/last_round_mult")
	var knockback := tune(&"gun/knockback")
	var pierce_left := maxi(roundi(tune(&"gun/pierce")), 0)
	var space := get_world_3d().direct_space_state
	var passed: Array[RID] = []
	var kills := 0
	# The first scenery on the line (SCENERY_GROUP) and whether an enemy was met:
	# a player fighting on the weak slab must hit the enemy, not the floor.
	var scenery: Hurtbox = null
	var scenery_at := from
	var met_enemy := false
	# One ray per enemy on the line: the first thing hit stops the round unless
	# it is an enemy and the round can still pierce.
	while true:
		var query := PhysicsRayQueryParameters3D.create(from, reach_end, Layers.WORLD | Layers.ENEMY_HURTBOX)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		# An enemy standing on top of the muzzle must still be hit.
		query.hit_from_inside = true
		query.exclude = passed
		var result := space.intersect_ray(query)
		if result.is_empty():
			break
		var collider: Variant = result.get("collider")
		var position_hit: Variant = result.get("position")
		var stops_here := true
		if collider is Hurtbox:
			var hurtbox: Hurtbox = collider
			passed.append(hurtbox.get_rid())
			if hurtbox.is_in_group(SCENERY_GROUP):
				if scenery == null:
					scenery = hurtbox
					if position_hit is Vector3:
						scenery_at = position_hit
				continue
			met_enemy = true
			var hit := HitInfo.make(damage, HitInfo.KIND_BULLET, attacker(), aim, knockback)
			if hurtbox.take_hit(hit) and hurtbox.health != null and hurtbox.health.is_dead():
				kills += 1
			if pierce_left > 0:
				pierce_left -= 1
				stops_here = false
		if stops_here:
			if position_hit is Vector3:
				to = position_hit
			break
	if scenery != null and not met_enemy:
		scenery.take_hit(HitInfo.make(damage, HitInfo.KIND_BULLET, attacker(), aim, knockback))
		to = scenery_at
	if kills > 0:
		add_ammo(kills * roundi(tune(&"gun/ammo_per_gun_kill")))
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
	if _cooldown_left > 0.0 or owner_is_dashing():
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
