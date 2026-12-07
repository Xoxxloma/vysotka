## Rules §8т.2 with the critic's §8т.7 (task 21, idea 4): the fused (приросший) -
## a worker grown into his machine. He never moves; the room's generator puts
## 0-2 by a wall or a machine (Workshops.fused_spots), there from the first wave
## (RunDirector, WaveDirector.adopt). His manipulator strikes an arc of
## `fused/arc_deg` 120° and `fused/reach` 3 m every `fused/period` 3 s while the
## hero is near (blow to blow, as the press: the telegraph inside the period - the
## lead, QA's question): its telegraph `fused/warn` 0.9 s (a red sector on the floor),
## then `fused/damage` 25 and a push. Health `fused/hp` 140. Neither pushed nor
## grabbed; the drum's shot hits him as anyone, and an enemy thrown into him
## `fused/throw_scale` x2 (the answer is a throw). He holds the room while it
## fights: after its last wave his machine stalls and he goes limp, switched
## off (power_off, WaveDirector lets the room clear) - the threat is in the
## fight, nothing to clear up. Never an elite.
## His look: the creep's model waist-deep in a server cabinet, a manipulator
## for his arm.
class_name Fused
extends Enemy

const ROLE := &"fused"
const TUNING: Dictionary[StringName, float] = {
	&"fused/hp": 140.0,
	&"fused/reach": 3.0,
	&"fused/arc_deg": 120.0,
	&"fused/period": 3.0,
	&"fused/warn": 0.9,
	&"fused/damage": 25.0,
	&"fused/knockback": 6.0,
	&"fused/throw_scale": 2.0,
	## He swings only with the hero this much past his reach at most.
	&"fused/wake": 1.5,
}
## The second share of a thrown enemy's blow (its tag: no third).
const THROW_TAG := &"fused_throw"
## §8яа.8: a knocked body this near beyond the two bodies hits him.
const KNOCK_REACH := 0.3
const CABINET := "server_cabinet"
const ARM := "manipulator_arm"
const LIMP_TILT := 0.45

## Blows struck (tests); switched off after the last wave.
var strikes: int = 0
## §8яа.8: the knocked bodies that hit him this flight (instance ids).
var _knocked_in: Dictionary[int, bool] = {}
var powered: bool = true
var _period_left: float = 0.0
var _warn_left: float = -1.0
var _aim: Vector3 = Vector3.FORWARD
var _zone: PackedVector2Array = PackedVector2Array()
var telegraph: Telegraph


func _init() -> void:
	role = ROLE


func _ready() -> void:
	super._ready()
	separation_enabled = false
	knockback_scale = 0.0
	# Plan 26 (QA's trace of seed 204): grown into its machine - no step of its
	# own, a body pressed into it pushed out by its own move (Enemy.rooted).
	rooted = true
	telegraph = make_telegraph()
	_period_left = tune(&"fused/period") * 0.5
	_dress()


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"fused/hp")


## Never pushed (rules §8т.2).
func _knockback_scale() -> float:
	return 0.0


func _strike_knockback_scale() -> float:
	return 0.0


func apply_knockback(_impulse: Vector3) -> void:
	pass


## Never grabbed.
func can_be_grabbed() -> bool:
	return false


## Never an elite (§8т.5).
func make_elite() -> void:
	pass


## True while his strike is telegraphed.
func is_winding_up() -> bool:
	return _warn_left >= 0.0


## Seconds of the telegraph left; 0 outside it.
func windup_left() -> float:
	return maxf(_warn_left, 0.0)


## His sector now (world XZ points), as the telegraph draws it.
func zone() -> PackedVector2Array:
	return _zone


func _tick(delta: float) -> void:
	move_velocity = Vector3.ZERO
	if not powered:
		return
	_take_knocked()
	if _warn_left >= 0.0:
		_warn_left -= delta
		if _warn_left < 0.0:
			_strike()
		return
	_period_left -= delta
	if _period_left > 0.0 or not has_live_target():
		if has_live_target():
			face(direction_to_target())
		return
	if distance_to_target() > tune(&"fused/reach") + tune(&"fused/wake"):
		_period_left = 0.2
		return
	# Blow to blow `fused/period`: the telegraph's seconds are in it.
	_period_left = maxf(tune(&"fused/period") - tune(&"fused/warn"), 0.0)
	_aim = direction_to_target()
	face(_aim)
	var outline := Telegraph.sweep_outline(global_position, _aim, tune(&"fused/reach"), deg_to_rad(tune(&"fused/arc_deg")) * 0.5, 0.0)
	_zone = PackedVector2Array()
	for point in outline:
		_zone.append(Vector2(point.x, point.z))
	telegraph.show_polygon(outline)
	_warn_left = tune(&"fused/warn")


func _strike() -> void:
	_warn_left = -1.0
	telegraph.clear()
	strikes += 1
	for found in player_hurtboxes_near(global_position, tune(&"fused/reach")):
		var centre := Vector2(found.global_position.x, found.global_position.z)
		if not Geometry2D.is_point_in_polygon(centre, _zone):
			continue
		found.take_hit(HitInfo.make(tune(&"fused/damage"), HitInfo.KIND_AREA, self, _aim, tune(&"fused/knockback")))


## Stunned or the like: his strike in the telegraph is dropped.
func _interrupt() -> void:
	_warn_left = -1.0
	if telegraph != null:
		telegraph.clear()


## Rules §8яа.8 (task 22): an enemy knocked into him by the strong strike slams
## into him as into a wall - its own wall's blow - and he takes the wall's blow
## `fused/throw_scale` times (enemy/wall_slam_damage x2), once a flight.
func _take_knocked() -> void:
	var body := Enemy.knocked_into(self, body_radius, KNOCK_REACH)
	for id: int in _knocked_in.keys():
		var other := instance_from_id(id) as Enemy
		if other == null or not other.is_knocked():
			_knocked_in.erase(id)
	if body == null or _knocked_in.has(body.get_instance_id()) or health == null or health.is_dead():
		return
	_knocked_in[body.get_instance_id()] = true
	var amount := body.tune(&"enemy/wall_slam_damage") * maxf(tune(&"fused/throw_scale"), 0.0)
	var source := body.pushed_by()
	var hit := PlayerDamage.hit(amount, HitInfo.KIND_THROW, source, flat(global_position - body.global_position).normalized(), 0.0, THROW_TAG) if source != null else HitInfo.make(amount, HitInfo.KIND_THROW, null, Vector3.ZERO, 0.0, THROW_TAG)
	hurtbox.take_hit(hit)
	body.call(&"_slam_into_wall", flat(body.global_position - global_position).normalized())


## §8т.7: an enemy thrown into him hits him `fused/throw_scale` times - the
## blow again, once.
func _on_hit_taken(hit: HitInfo) -> void:
	if hit.kind != HitInfo.KIND_THROW or hit.tag == THROW_TAG or health == null or health.is_dead():
		return
	var more := tune(&"fused/throw_scale") - 1.0
	if more <= 0.0:
		return
	health.apply_hit(HitInfo.make(hit.amount * more, HitInfo.KIND_THROW, hit.source, Vector3.ZERO, 0.0, THROW_TAG))


## §8т.7: the room's last wave is down - his machine stalls, he goes limp:
## switched off, in nobody's way of the fight (no hurtbox), not counted.
func power_off() -> void:
	if not powered:
		return
	powered = false
	_interrupt()
	stop()
	if hurtbox != null:
		hurtbox.set_deferred(&"monitorable", false)
	if visual != null:
		visual.rotation.x = -LIMP_TILT


func is_active() -> bool:
	return powered and super.is_active()


## The cabinet he grew into round his waist, the manipulator for his right arm.
func _dress() -> void:
	if visual == null:
		return
	var cabinet := EnvTarget._model(CABINET, Vector3(1.0, 1.0, 1.0))
	if cabinet != null:
		cabinet.name = "Cabinet"
		cabinet.position = Vector3(0.0, 0.0, 0.05)
		visual.add_child(cabinet)
	var arm := EnvTarget._model(ARM, Vector3(0.45, 0.75, 0.8))
	if arm != null:
		arm.name = "Arm"
		arm.position = Vector3(0.45, 1.0, -0.2)
		visual.add_child(arm)
