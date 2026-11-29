## The player's fists: a series of three punches over an arc in front of the aim.
## Each punch damages every enemy Hurtbox in the arc once; the third one (the
## finisher) hits harder and knocks back. Stands under Player/WeaponMount.
##
## The series goes on while the next punch starts within `fists/combo_window` of
## the previous one; otherwise it starts over. After the finisher the fists rest
## for `fists/finisher_recovery`. With an enemy in the hands (the Grab beside
## this node) there is no punch.
##
## Damage is made only by PlayerDamage.hit(), so `player/damage_scale` applies;
## `fists/damage_scale` is the fists' own multiplier (the rage module). The hit
## of a finisher carries HitInfo.tag = FINISHER_TAG.
class_name Fists
extends WeaponBase

signal swing_started
## Emitted only when Hurtbox.take_hit() returned true.
signal hit_landed(hurtbox: Hurtbox, hit: HitInfo)
## The swing has landed: how many enemies it damaged and how many of them it killed.
signal swing_resolved(hits: int, kills: int)

const TUNING: Dictionary[StringName, float] = {
	&"fists/damage": 10.0,
	&"fists/finisher_damage": 15.0,
	&"fists/damage_scale": 1.0,
	&"fists/range": 2.2,
	&"fists/arc_deg": 110.0,
	## Seconds from the start of one punch to the start of the next.
	&"fists/interval": 0.28,
	## The next punch of the series must start within this time of the previous one.
	&"fists/combo_window": 0.6,
	## Seconds from the start of the finisher to the next punch.
	&"fists/finisher_recovery": 0.45,
	&"fists/windup": 0.05,
	&"fists/knockback": 3.0,
	&"fists/finisher_knockback": 12.0,
	&"fists/buffer": 0.1,
}
const SERIES := 3
const FINISHER_TAG := &"finisher"
const MAX_TARGETS := 32
const ARC_SEGMENTS := 10
const ARC_FLASH_SEC := 0.08
## The swing is the hero's: his muted teal.
const ARC_COLOR := Color(Palette.HERO, 0.55)
## Closer than this the target has no usable direction: it counts as in the arc.
const POINT_BLANK := 0.05

var _cooldown_left: float = 0.0
var _windup_left: float = 0.0
var _swinging: bool = false
## Which punch of the series the next press throws: 0, 1 or 2 (the finisher).
var _next_step: int = 0
## Which punch of the series is in the air or landed last.
var _step: int = 0
var _since_swing: float = INF
var _arc: MeshInstance3D
var _arc_mesh: ImmediateMesh
var _arc_left: float = 0.0


func _ready() -> void:
	super._ready()
	_arc_mesh = ImmediateMesh.new()
	_arc = MeshInstance3D.new()
	_arc.name = "ArcFlash"
	_arc.mesh = _arc_mesh
	_arc.material_override = make_glow_material(ARC_COLOR)
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.top_level = true
	# Appears in place: interpolation would smear it from the previous swing.
	_arc.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_arc.visible = false
	add_child(_arc)


func is_ready_to_swing() -> bool:
	return _cooldown_left <= 0.0 and not _swinging and not owner_is_dashing() and not _hands_full()


## Starts a punch; the hit lands after `fists/windup`. False until the interval
## since the last punch has passed, in a dash and with an enemy in the hands.
func try_swing() -> bool:
	if not is_ready_to_swing():
		return false
	if _since_swing > tune(&"fists/combo_window"):
		_next_step = 0
	_step = _next_step
	_next_step = (_step + 1) % SERIES
	_since_swing = 0.0
	_cooldown_left = tune(&"fists/finisher_recovery") if is_finisher() else tune(&"fists/interval")
	_windup_left = tune(&"fists/windup")
	_swinging = true
	swing_started.emit()
	Events.player_swung.emit()
	if _windup_left <= 0.0:
		_resolve_swing()
	return true


## Which punch of the series was thrown last: 0, 1 or 2.
func combo_step() -> int:
	return _step


## True when the punch thrown last is the third of its series.
func is_finisher() -> bool:
	return _step == SERIES - 1


## True while the Grab beside this node holds an enemy.
func _hands_full() -> bool:
	var parent := get_parent()
	if parent == null:
		return false
	var grab := parent.get_node_or_null(^"Grab")
	return grab != null and grab.has_method(&"is_holding") and grab.call(&"is_holding")


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _action() -> StringName:
	return &"punch"


func _buffer_sec() -> float:
	return tune(&"fists/buffer")


func _use() -> bool:
	if _hands_full():
		# The press is spent: it must not come out as a punch after the throw.
		return true
	return try_swing()


## The swing in its windup never lands. Its cooldown still runs.
func _cancel() -> void:
	_swinging = false
	_windup_left = 0.0


func _advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_since_swing += delta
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
	if owner_is_dead():
		swing_resolved.emit(0, 0)
		return
	var origin := attack_origin()
	var aim := aim_direction()
	var reach := tune(&"fists/range")
	var half_arc := deg_to_rad(tune(&"fists/arc_deg")) * 0.5
	if reach <= 0.0:
		swing_resolved.emit(0, 0)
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

	var finisher := is_finisher()
	var damage := tune(&"fists/finisher_damage" if finisher else &"fists/damage") * tune(&"fists/damage_scale")
	var knockback := tune(&"fists/finisher_knockback" if finisher else &"fists/knockback")
	var tag := FINISHER_TAG if finisher else &""
	var space := get_world_3d().direct_space_state
	var struck: Array[Hurtbox] = []
	var hits := 0
	var kills := 0
	for result: Dictionary in space.intersect_shape(query, MAX_TARGETS):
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
		if _wall_between(space, origin, hurtbox):
			continue
		var hit := PlayerDamage.hit(damage, HitInfo.KIND_MELEE, attacker(), push, knockback, tag)
		if hurtbox.take_hit(hit):
			hits += 1
			if hurtbox.health != null and hurtbox.health.is_dead():
				kills += 1
			hit_landed.emit(hurtbox, hit)
	swing_resolved.emit(hits, kills)


## A swing does not reach through `world`: walls and obstacles cover the target.
func _wall_between(space: PhysicsDirectSpaceState3D, origin: Vector3, hurtbox: Hurtbox) -> bool:
	var centre := hurtbox.global_position
	var query := PhysicsRayQueryParameters3D.create(
		origin, Vector3(centre.x, origin.y, centre.z), Layers.WORLD
	)
	return not space.intersect_ray(query).is_empty()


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
