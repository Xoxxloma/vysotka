## Rules §8ял.8 (task 31, the author's pick «заготовки»): a hot billet one of the
## Brigade's workers throws on an arc at the hero's spot. Its red circle (danger)
## t2boss/throw_radius round lies on the floor from the throw - its fill growing
## till it lands, t2boss/throw_warn on. Landed: the hero in the circle takes
## t2boss/throw_damage and a push out of its middle (in a dash he goes through:
## Health dodges, «Встречный» told); then it lies cooling COOL_SEC, harmless, its
## glow going grey, and goes. Hot steel: orange-white, no signal colour; the red
## is its circle's alone.
class_name BrigadeBillet
extends Node3D

signal landed(struck: bool)

const GROUP := &"brigade_billets"
const TAG := &"brigade_billet"
## The billet: a square bar of steel (m).
const SIZE := Vector3(0.75, 0.26, 0.26)
## Its arc's top over the straight line from the hand to the floor (31.8b: a
## lower, quicker arc - the author: «стрельба слишком медленная»).
const ARC_HEIGHT := 1.8
## Its turn in flight (rad a second).
const SPIN := 7.0
## Lying, it cools this long (no harm), then goes.
const COOL_SEC := 2.0
const HOT := Color(1.0, 0.62, 0.22)
const COLD := Color(0.24, 0.23, 0.22)
## Its glow lit / cooled (emission energy).
const GLOW_HOT := 2.6
const SHAKE := 0.12
## The circle's outline (as the Trio's chunks, Boss.RING_WIDTH).
const RING_WIDTH := 0.16

var source: Node3D
## The worker that threw it (the Brigade's; tests: who had a hand free).
var thrower: Node3D
var from: Vector3 = Vector3.ZERO
var at: Vector3 = Vector3.ZERO
var flight: float = 0.8
var radius: float = 1.5
var damage: float = 15.0
var knockback: float = 9.0

var _time: float = 0.0
var _landed: bool = false
var _struck: bool = false
var _telegraph: Telegraph
var _bar: MeshInstance3D
var _glow: StandardMaterial3D
var _spin_axis: Vector3 = Vector3.RIGHT


## Call before add_child(): from `p_from` (a hand) to the floor at `p_at` in
## `p_flight` seconds, its circle `p_radius`, its blow `p_damage` / `p_knockback`.
func setup(p_source: Node3D, p_from: Vector3, p_at: Vector3, p_flight: float, p_radius: float, p_damage: float, p_knockback: float) -> BrigadeBillet:
	source = p_source
	from = p_from
	at = Vector3(p_at.x, 0.0, p_at.z)
	flight = maxf(p_flight, 0.05)
	radius = p_radius
	damage = p_damage
	knockback = p_knockback
	return self


func _ready() -> void:
	name = "BrigadeBillet"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	_telegraph = Telegraph.new()
	_telegraph.name = "Telegraph"
	_telegraph.ring_width = RING_WIDTH
	add_child(_telegraph)
	_telegraph.show_circle(at, radius, 0.0)
	_bar = MeshInstance3D.new()
	_bar.name = "Bar"
	var box := BoxMesh.new()
	box.size = SIZE
	_bar.mesh = box
	_glow = StandardMaterial3D.new()
	_glow.albedo_color = HOT
	_glow.emission_enabled = true
	_glow.emission = HOT
	_glow.emission_energy_multiplier = GLOW_HOT
	_bar.material_override = _glow
	_bar.top_level = true
	add_child(_bar)
	var way := Vector3(at.x - from.x, 0.0, at.z - from.z)
	if way.length_squared() > 0.0001:
		_spin_axis = way.normalized().cross(Vector3.UP).normalized()
	_place_bar()


func _physics_process(delta: float) -> void:
	delta = WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	_time += delta
	if not _landed:
		_telegraph.show_circle(at, radius, clampf(_time / flight, 0.0, 1.0))
		_place_bar()
		if _time >= flight:
			_land()
		return
	var cooled := clampf((_time - flight) / COOL_SEC, 0.0, 1.0)
	_glow.albedo_color = HOT.lerp(COLD, cooled)
	_glow.emission = HOT.lerp(COLD, cooled)
	_glow.emission_energy_multiplier = lerpf(GLOW_HOT, 0.0, cooled)
	if cooled >= 1.0:
		queue_free()


## Where it is on its arc now (a parabola from the hand to the floor).
func point_at(share: float) -> Vector3:
	var t := clampf(share, 0.0, 1.0)
	var line := from.lerp(at + Vector3(0.0, SIZE.y * 0.5, 0.0), t)
	return line + Vector3(0.0, ARC_HEIGHT * 4.0 * t * (1.0 - t), 0.0)


## True once it has landed (lying, cooling, harmless).
func is_landed() -> bool:
	return _landed


## It struck the hero as it landed.
func struck() -> bool:
	return _struck


func _place_bar() -> void:
	var share := clampf(_time / flight, 0.0, 1.0)
	_bar.global_position = point_at(share)
	if not _landed:
		_bar.global_basis = Basis(_spin_axis, SPIN * _time)


func _land() -> void:
	# Task 47.7 (Nos. 117-118): red-hot steel on the concrete, then its cooling ticks.
	Events.sfx.emit(&"hot_bar_land", at)
	Events.sfx.emit(&"billet_cool", at)
	_landed = true
	_telegraph.clear()
	_bar.global_position = at + Vector3(0.0, SIZE.y * 0.5, 0.0)
	# Lying flat, along the way it flew.
	_bar.global_basis = Basis(Vector3.UP, atan2(_spin_axis.x, _spin_axis.z))
	Events.camera_shake_requested.emit(SHAKE)
	_struck = _strike()
	landed.emit(_struck)


## The hero within `radius` of its spot: `damage` and a push out of its middle
## (dashing he goes through: Health dodges it). True when it struck him.
func _strike() -> bool:
	if not is_inside_tree():
		return false
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
	query.collision_mask = Layers.PLAYER_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit_any := false
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 4):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox == null:
			continue
		var away := Vector3(hurtbox.global_position.x - at.x, 0.0, hurtbox.global_position.z - at.z)
		var hit := HitInfo.make(damage, HitInfo.KIND_AREA, source if is_instance_valid(source) else self, away.normalized() if away.length() > 0.01 else Vector3.BACK, knockback, TAG)
		if hurtbox.health != null and hurtbox.health.invulnerable:
			hurtbox.health.note_dodged(hit)
			continue
		hurtbox.take_hit(hit)
		hit_any = true
	return hit_any
