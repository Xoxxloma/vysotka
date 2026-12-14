## Rules §8яф.18 (task 56): «Горячий цех»'s billet - the hero's. A phantom he killed
## throws it at the nearest real enemy: a hot bar of steel on an arc, `flight` s;
## landed, every enemy within `radius` of its spot takes `damage` × the fists'
## damage scale as it lands (§8яф.8) and a push of `push` out of its middle - the
## hero's blow (PlayerDamage), tagged TAG; then it lies cooling and goes.
## The Brigade's billet's look (BrigadeBillet: its bar, its arc, its spin, its hot
## and cold) with no red circle on the floor: red is the enemies' and the danger's
## to the hero - this one is his, it must not read as theirs. Never the hero.
class_name HotBillet
extends Node3D

signal landed(hits: int)

const GROUP := &"hot_billets"
const TAG := &"hot_shop"
## It leaves the phantom at its hands' height.
const FROM_HEIGHT := 1.2

var hero: Node
var from: Vector3 = Vector3.ZERO
var at: Vector3 = Vector3.ZERO
var flight: float = 0.6
var radius: float = 2.0
var damage: float = 70.0
var push: float = 8.0

var _time: float = 0.0
var _landed: bool = false
var _hits: int = 0
var _bar: MeshInstance3D
var _glow: StandardMaterial3D
var _spin_axis: Vector3 = Vector3.RIGHT
## One hot material kept for the game: the kind's shader stays compiled between
## the billets (engineering §7.1: no compile in the middle of a fight after the first).
static var _kept: StandardMaterial3D


## Call before add_child(): from `p_from` (where the phantom fell) to the floor at
## `p_at` in `p_flight` s; `p_damage` and `p_push` to all within `p_radius` of it.
func setup(p_hero: Node, p_from: Vector3, p_at: Vector3, p_flight: float, p_radius: float, p_damage: float, p_push: float) -> HotBillet:
	hero = p_hero
	from = Vector3(p_from.x, FROM_HEIGHT, p_from.z)
	at = Vector3(p_at.x, 0.0, p_at.z)
	flight = maxf(p_flight, 0.05)
	radius = p_radius
	damage = p_damage
	push = p_push
	return self


func _ready() -> void:
	name = "HotBillet"
	add_to_group(GROUP)
	top_level = true
	global_transform = Transform3D.IDENTITY
	if _kept == null:
		_kept = StandardMaterial3D.new()
		_kept.albedo_color = BrigadeBillet.HOT
		_kept.emission_enabled = true
		_kept.emission = BrigadeBillet.HOT
		_kept.emission_energy_multiplier = BrigadeBillet.GLOW_HOT
	_glow = _kept.duplicate() as StandardMaterial3D
	var box := BoxMesh.new()
	box.size = BrigadeBillet.SIZE
	_bar = MeshInstance3D.new()
	_bar.name = "Bar"
	_bar.mesh = box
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
		_place_bar()
		if _time >= flight:
			_land()
		return
	var cooled := clampf((_time - flight) / BrigadeBillet.COOL_SEC, 0.0, 1.0)
	_glow.albedo_color = BrigadeBillet.HOT.lerp(BrigadeBillet.COLD, cooled)
	_glow.emission = BrigadeBillet.HOT.lerp(BrigadeBillet.COLD, cooled)
	_glow.emission_energy_multiplier = lerpf(BrigadeBillet.GLOW_HOT, 0.0, cooled)
	if cooled >= 1.0:
		queue_free()


## Where it is on its arc now (a parabola from the phantom to the floor).
func point_at(share: float) -> Vector3:
	var t := clampf(share, 0.0, 1.0)
	var line := from.lerp(at + Vector3(0.0, BrigadeBillet.SIZE.y * 0.5, 0.0), t)
	return line + Vector3(0.0, BrigadeBillet.ARC_HEIGHT * 4.0 * t * (1.0 - t), 0.0)


## True once it has landed (lying, cooling, harmless).
func is_landed() -> bool:
	return _landed


## The enemies it struck as it landed.
func hits() -> int:
	return _hits


func _place_bar() -> void:
	_bar.global_position = point_at(_time / flight)
	if not _landed:
		_bar.global_basis = Basis(_spin_axis, BrigadeBillet.SPIN * _time)


func _land() -> void:
	Events.sfx.emit(&"hot_bar_land", at)
	_landed = true
	_bar.global_position = at + Vector3(0.0, BrigadeBillet.SIZE.y * 0.5, 0.0)
	# Lying flat, along the way it flew.
	_bar.global_basis = Basis(Vector3.UP, atan2(_spin_axis.x, _spin_axis.z))
	_hits = _strike()
	landed.emit(_hits)


## Every enemy within `radius` of its spot: `damage` × the fists' damage scale now
## and a push out of its middle, as the hero's blow. How many it struck.
func _strike() -> int:
	if not is_inside_tree():
		return 0
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 2.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
	query.collision_mask = Layers.ENEMY_HURTBOX
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var struck: Array[Hurtbox] = []
	for result: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var hurtbox := result.get("collider") as Hurtbox
		if hurtbox != null and not struck.has(hurtbox):
			struck.append(hurtbox)
	var count := 0
	for hurtbox in struck:
		var away := Vector3(hurtbox.global_position.x - at.x, 0.0, hurtbox.global_position.z - at.z)
		var hit := PlayerDamage.hit(damage * Trophies.fist_scale(), HitInfo.KIND_DRUM, hero if is_instance_valid(hero) else null, away.normalized() if away.length() > 0.01 else Vector3.BACK, push, TAG)
		if hurtbox.take_hit(hit):
			count += 1
	return count
