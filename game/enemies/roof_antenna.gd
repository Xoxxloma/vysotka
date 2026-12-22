## Rules §8ф.3 with the critic's §8ф.7 (task 21, idea 6): an antenna of the
## Housekeeper's core - a radio dish on a lattice mast (the kit roof_antenna).
## While one stands, the core takes no damage (HouseCore). An enemy for the
## drum (in the room's count: it works between the waves); never moves, is
## never pushed, grabbed, stunned or an elite. Health `roof/antenna_hp` 400 (a
## risen one `roof/rebuild_share` of it). The fists on it `roof/antenna_fist`
## x0.5, the drum as on anyone; an enemy thrown into it or flung into it
## faster than the shaft's edge lets go (§2.14, 6 m/s) - `roof/antenna_ram`
## 100 (the waves are its shells; the flung one takes its slam as on a wall).
## Broken, it keels over and sparks, a wreck till the room ends. A red light on
## its head: an enemy's.
class_name RoofAntenna
extends Enemy

const ROLE := &"antenna"
const SCENE := "res://enemies/roof_antenna.tscn"
const KIT := "roof_antenna"
## A flung enemy strikes it this close (beyond the two bodies: the bodies keep
## apart by about this, a flung one turns aside short of the mast) and flying at it.
const RAM_MARGIN := 0.6
const RAM_AIM := 0.3
const RAM_TAG := &"antenna_ram"
const LIGHT_AT := Vector3(0.0, 3.55, 0.0)
const FALL_SEC := 0.9
const FALL_TILT := 1.35
const SPARK_SEC := 2.5

## A risen one's share of its health (HouseCore's rebuild); 1 the first ones.
var hp_share: float = 1.0
## Fallen (its wreck).
var broken: bool = false
var _rammed: Dictionary[int, bool] = {}
var _fall_age: float = -1.0
var _fall_axis: Vector3 = Vector3.RIGHT
var _sparks: CPUParticles3D
var _light: MeshInstance3D


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	separation_enabled = false
	knockback_scale = 0.0
	if health != null:
		health.pre_hit = _pre_hit
	_dress()


func _tuning() -> Dictionary[StringName, float]:
	return HouseCore.TUNING


func _max_hp() -> float:
	return tune(&"roof/antenna_hp") * clampf(hp_share, 0.05, 1.0)


func _knockback_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func apply_knockback(_impulse: Vector3) -> void:
	pass


func stun(_seconds: float) -> void:
	pass


func make_elite() -> void:
	pass


## A thrown enemy stops at it (§2.10): the mast holds.
func stops_thrown() -> bool:
	return true


## Never put back out of walls (EnemyUnstuck): it stands where the roof set it.
func is_fixed_body() -> bool:
	return true


func is_active() -> bool:
	return not broken and super.is_active()


## §8ф.7: the fists x0.5; a thrown or flung enemy `roof/antenna_ram`.
func _pre_hit(hit: HitInfo) -> bool:
	if broken:
		return false
	if hit.kind == HitInfo.KIND_THROW:
		hit.amount = tune(&"roof/antenna_ram")
	elif Guards.is_fist(hit):
		hit.amount *= maxf(tune(&"roof/antenna_fist"), 0.0)
	return true


func _tick(_delta: float) -> void:
	move_velocity = Vector3.ZERO
	_rams()


## §8ф.7: an enemy flung into it (as fast as goes over the shaft's edge) - the
## blow `roof/antenna_ram`, once a flight; it takes its slam as on a wall.
func _rams() -> void:
	var speed := tune(&"shaft/min_speed")
	for node in get_tree().get_nodes_in_group(Groups.ENEMIES):
		if node == self or node is not Enemy or node is RoofAntenna or node is HouseCore:
			continue
		var other: Enemy = node
		var id := other.get_instance_id()
		if other.knockback_velocity().length() < speed:
			_rammed.erase(id)
			continue
		if _rammed.has(id) or flat_distance(other.global_position, global_position) > body_radius + other.body_radius + RAM_MARGIN:
			continue
		var at_it := Enemy.flat(global_position - other.global_position).normalized()
		if other.knockback_velocity().normalized().dot(at_it) < RAM_AIM:
			continue
		_rammed[id] = true
		# The hero's doing: he flung it (a blow, a wave, a ram of his).
		hurtbox.take_hit(HitInfo.make(tune(&"roof/antenna_ram"), HitInfo.KIND_THROW, target, Enemy.flat(global_position - other.global_position).normalized(), 0.0, RAM_TAG))
		other.clear_knockback()
		other.stun(tune(&"enemy/wall_slam_stun"))


## Broken: it keels over away from the blow and sparks, its wreck left lying.
func _die(hit: HitInfo) -> void:
	broken = true
	_interrupt()
	stop()
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.set_deferred(&"monitorable", false)
	var away := Enemy.flat(hit.direction) if hit != null and hit.direction != Vector3.ZERO else Vector3.FORWARD
	_fall_axis = Vector3.UP.cross(away.normalized() if away.length_squared() > 0.0001 else Vector3.FORWARD).normalized()
	_fall_age = 0.0
	if _light != null:
		_light.visible = false
	if _sparks != null:
		_sparks.emitting = true
		get_tree().create_timer(SPARK_SEC, false).timeout.connect(func() -> void:
			if is_instance_valid(_sparks):
				_sparks.emitting = false)


func _process(delta: float) -> void:
	delta *= WorldTime.of(self)  # §8яо.2: the world's step (Четвёртое измерение)
	if _fall_age < 0.0 or visual == null:
		return
	_fall_age = minf(_fall_age + delta, FALL_SEC)
	var share := ease(_fall_age / FALL_SEC, 2.6)
	visual.basis = Basis(_fall_axis, FALL_TILT * share)


## Its look: the kit's mast and dish, a red light on its head (an enemy's),
## sparks for its fall.
func _dress() -> void:
	if visual == null:
		return
	var kit := Kit.make(KIT, hash([global_position.x, global_position.z]))
	if kit != null:
		visual.add_child(kit)
	_light = MeshInstance3D.new()
	_light.name = "RedLight"
	var bulb := SphereMesh.new()
	bulb.radius = 0.09
	bulb.height = 0.18
	var red := StandardMaterial3D.new()
	red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	red.albedo_color = Palette.DANGER
	bulb.material = red
	_light.mesh = bulb
	_light.position = LIGHT_AT
	visual.add_child(_light)
	_sparks = CPUParticles3D.new()
	_sparks.name = "Sparks"
	_sparks.emitting = false
	_sparks.amount = 24
	_sparks.lifetime = 0.5
	_sparks.position = Vector3(0.0, 3.0, 0.0)
	_sparks.direction = Vector3.UP
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 2.0
	_sparks.initial_velocity_max = 4.0
	_sparks.gravity = Vector3(0.0, -9.0, 0.0)
	var dot := SphereMesh.new()
	dot.radius = 0.025
	dot.height = 0.05
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(0.85, 0.9, 1.0)
	dot.material = white
	_sparks.mesh = dot
	visual.add_child(_sparks)
