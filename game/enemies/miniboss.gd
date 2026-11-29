## Mini-boss "Управдом": the exam of a run. Each attack is a bigger version of
## one the player already reads: the heavy's slam around itself, a charge down a
## lane, a fan of the shooter's projectiles. Picks by distance and never repeats
## an attack twice in a row. At `boss/phase2_at` of its hp it summons raiders
## once and recovers faster from then on. Cannot be staggered.
##
## Every telegraph is the real damage zone, fixed when the telegraph begins
## (the volley keeps tracking until `boss/volley_lock_before`).
class_name Miniboss
extends Enemy

## A raider called in by phase two. Emitted BEFORE it enters the tree, so the
## wave director can count it towards clearing the floor.
signal summoned(enemy: Enemy)
signal attack_started(attack: Attack)

enum State { IDLE, STALK, TELEGRAPH, CHARGING, RECOVERY }
enum Attack { NONE, SLAM, CHARGE, VOLLEY }

const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const PROJECTILE_SCENE := preload("res://enemies/enemy_projectile.tscn")
const TUNING: Dictionary[StringName, float] = {
	&"boss/hp": 90.0,
	&"boss/speed": 3.2,
	&"boss/knockback_scale": 0.1,
	&"boss/near_range": 4.0,
	&"boss/far_range": 10.0,
	&"boss/slam_telegraph": 0.8,
	&"boss/slam_radius": 3.8,
	&"boss/slam_damage": 2.0,
	&"boss/slam_recovery": 1.0,
	&"boss/charge_telegraph": 0.7,
	&"boss/charge_length": 14.0,
	&"boss/charge_width": 2.2,
	&"boss/charge_speed": 20.0,
	&"boss/charge_damage": 2.0,
	&"boss/charge_recovery": 1.4,
	&"boss/volley_telegraph": 0.7,
	&"boss/volley_lock_before": 0.2,
	&"boss/volley_count": 5.0,
	&"boss/volley_spread_deg": 50.0,
	&"boss/volley_recovery": 0.9,
	&"boss/phase2_at": 0.5,
	&"boss/phase2_recovery_scale": 0.7,
	&"boss/phase2_summons": 2.0,
	&"boss/knockback": 8.0,
	&"boss/stalk_time": 0.8,
	&"boss/summon_telegraph": 0.7,
}
const SLAM_SHAKE := 0.6
## While stalking it stops this fraction of `boss/near_range` short of the target.
const STALK_STOP_RATIO := 0.6
const SUMMON_DISTANCE := 3.0
const SUMMON_STEP := 0.5
const AIM_LINE_LENGTH := 40.0
## The charge probe floats this far above the floor so the floor never blocks it.
const PROBE_LIFT := 0.15
const PROBE_SHRINK := 0.05
## How soon it looks again for a clear line when a volley was due but the target is behind cover.
const VOLLEY_RETRY_SEC := 0.25
const TIMER_EPSILON := 0.00001

var state: State = State.IDLE
## The attack being telegraphed or carried out.
var attack: Attack = Attack.NONE
var last_attack: Attack = Attack.NONE
var phase: int = 1
var telegraph: Telegraph

var _state_left: float = 0.0
var _state_total: float = 0.0
var _attack_direction: Vector3 = Vector3.FORWARD
var _slam_centre: Vector3 = Vector3.ZERO
## The slam's circle cut by walls and obstacles: what is drawn and what is hit.
var _slam_outline: PackedVector3Array = PackedVector3Array()
var _charge_start: Vector3 = Vector3.ZERO
## How far the charge can go before `world` stops it, measured when the telegraph began.
var _charge_travel: float = 0.0
var _charge_travelled: float = 0.0
var _volley_locked: bool = false
## True from the start of a charge until the body is clear of every actor it ran through.
var _passing_through: bool = false
var _struck: Array[Hurtbox] = []

@onready var _label: Label3D = $HpLabel


func _ready() -> void:
	separation_enabled = false
	super._ready()
	telegraph = make_telegraph()
	if health != null:
		health.changed.connect(_on_health_changed)
		_on_health_changed(health.hp, health.max_hp)


## 1.0 in phase one, `boss/phase2_recovery_scale` in phase two.
func recovery_scale() -> float:
	return tune(&"boss/phase2_recovery_scale") if phase >= 2 else 1.0


## Rule 19: slam up close, charge in the middle, volley from afar; never the
## attack it has just done: then the neighbour by distance.
func choose_attack(distance: float) -> Attack:
	var near := tune(&"boss/near_range")
	var far := tune(&"boss/far_range")
	var preferred := Attack.CHARGE
	if distance < near:
		preferred = Attack.SLAM
	elif distance > far:
		preferred = Attack.VOLLEY
	if preferred != last_attack:
		return preferred
	if preferred != Attack.CHARGE:
		return Attack.CHARGE
	return Attack.SLAM if distance < (near + far) * 0.5 else Attack.VOLLEY


## Starts the telegraph of `next`. The zone is fixed here.
func begin_attack(next: Attack) -> void:
	if next == Attack.NONE:
		return
	attack = next
	last_attack = next
	state = State.TELEGRAPH
	stop()
	_struck.clear()
	_attack_direction = direction_to_target() if has_live_target() else facing
	face(_attack_direction)
	match next:
		Attack.SLAM:
			_state_total = tune(&"boss/slam_telegraph")
			_slam_centre = flat(global_position)
			_slam_outline = blast_outline(_slam_centre, tune(&"boss/slam_radius"))
		Attack.CHARGE:
			_state_total = tune(&"boss/charge_telegraph")
			_charge_start = flat(global_position)
			_charge_travel = _free_travel(_charge_start, _attack_direction, tune(&"boss/charge_length"))
		Attack.VOLLEY:
			_state_total = tune(&"boss/volley_telegraph")
			_volley_locked = false
	_state_left = _state_total
	_draw_telegraph()
	attack_started.emit(next)


func slam_centre() -> Vector3:
	return _slam_centre


## Where the charge being telegraphed will stop.
func charge_end() -> Vector3:
	return _charge_start + _attack_direction * _charge_travel


## Directions of the volley's projectiles, left to right.
func volley_directions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var count := maxi(roundi(tune(&"boss/volley_count")), 1)
	var spread := deg_to_rad(tune(&"boss/volley_spread_deg"))
	for i in count:
		var angle := 0.0 if count == 1 else lerpf(spread * 0.5, -spread * 0.5, float(i) / float(count - 1))
		out.append(_attack_direction.rotated(Vector3.UP, angle))
	return out


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"boss/hp")


func _knockback_scale() -> float:
	return tune(&"boss/knockback_scale")


func _tick(delta: float) -> void:
	_update_collisions()
	if phase == 1 and health.hp <= health.max_hp * tune(&"boss/phase2_at"):
		_enter_phase_two()
	if not has_live_target():
		if state != State.IDLE:
			_enter_idle()
		return
	match state:
		State.IDLE:
			_enter_stalk()
		State.STALK:
			_stalk(delta)
		State.TELEGRAPH:
			_telegraph(delta)
		State.CHARGING:
			_charge(delta)
		State.RECOVERY:
			if _timer_done(delta):
				_enter_stalk()


func _enter_idle() -> void:
	state = State.IDLE
	attack = Attack.NONE
	stop()
	telegraph.clear()


func _enter_stalk() -> void:
	state = State.STALK
	attack = Attack.NONE
	_state_left = tune(&"boss/stalk_time")


func _enter_recovery(recovery_key: StringName) -> void:
	state = State.RECOVERY
	attack = Attack.NONE
	stop()
	telegraph.clear()
	_state_left = tune(recovery_key) * recovery_scale()


## Short walk at the target between attacks, then the attack that fits the distance.
func _stalk(delta: float) -> void:
	var sees := has_clear_line(target.global_position)
	if _timer_done(delta):
		var next := choose_attack(distance_to_target())
		# No slam or volley into a column: neither reaches a target behind it.
		# Keep closing in until the line is clear. The charge needs no line:
		# its lane is measured against the room.
		if next == Attack.CHARGE or sees:
			begin_attack(next)
			return
		_state_left = VOLLEY_RETRY_SEC
	# Behind cover the target is walked round to, however near it is.
	if not sees or distance_to_target() > tune(&"boss/near_range") * STALK_STOP_RATIO:
		walk_to(target.global_position, tune(&"boss/speed"), delta)
		if move_velocity.length_squared() > 0.0001:
			face(move_velocity)
	else:
		stop()
		face(direction_to_target())


func _telegraph(delta: float) -> void:
	_state_left -= delta
	if attack == Attack.VOLLEY and not _volley_locked:
		_attack_direction = direction_to_target()
		face(_attack_direction)
		_volley_locked = _state_left <= tune(&"boss/volley_lock_before") + TIMER_EPSILON
	if _state_left > TIMER_EPSILON:
		_draw_telegraph()
		return
	match attack:
		Attack.SLAM:
			_slam()
			_enter_recovery(&"boss/slam_recovery")
		Attack.CHARGE:
			state = State.CHARGING
			_charge_travelled = 0.0
			# Runs through actors; only the room stops it.
			_passing_through = true
			collision_mask = Layers.WORLD
		Attack.VOLLEY:
			_fire_volley()
			_enter_recovery(&"boss/volley_recovery")


func _draw_telegraph() -> void:
	match attack:
		Attack.SLAM:
			var done := 1.0 if _state_total <= 0.0 else 1.0 - _state_left / _state_total
			telegraph.show_blast(_slam_centre, _slam_outline, tune(&"boss/slam_radius"), done)
		Attack.CHARGE:
			telegraph.show_line(
				_charge_start,
				_charge_start + _attack_direction * (_charge_travel + body_radius),
				tune(&"boss/charge_width"),
				Telegraph.ALPHA_ZONE
			)
		Attack.VOLLEY:
			var from := _muzzle()
			var starts := PackedVector3Array()
			var ends := PackedVector3Array()
			var space := get_world_3d().direct_space_state
			for direction in volley_directions():
				var to := from + direction * AIM_LINE_LENGTH
				var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD))
				var wall_point: Variant = wall.get("position")
				if wall_point is Vector3:
					to = wall_point
				starts.append(from)
				ends.append(to)
			var alpha := Telegraph.ALPHA_STRONG if _volley_locked else Telegraph.ALPHA_ZONE
			telegraph.show_lines(starts, ends, EnemyProjectile.RADIUS * 2.0, alpha)


func _slam() -> void:
	for found in player_hurtboxes_near(_slam_centre, tune(&"boss/slam_radius")):
		var outward := flat(found.global_position) - _slam_centre
		var direction := outward.normalized() if outward.length_squared() > 0.0001 else facing
		found.take_hit(HitInfo.make(
			tune(&"boss/slam_damage"), HitInfo.KIND_MELEE, self, direction, tune(&"boss/knockback")
		))
	Events.camera_shake_requested.emit(SLAM_SHAKE)


## One step down the lane. Ends at the measured stop point or when `world` blocks the body.
func _charge(delta: float) -> void:
	_strike_lane()
	var step := minf(tune(&"boss/charge_speed") * delta, _charge_travel - _charge_travelled)
	var blocked := step <= 0.0001
	if not blocked:
		var before := global_position
		move_and_collide(_attack_direction * step)
		global_position.y = before.y
		var moved := flat_distance(before, global_position)
		_charge_travelled += moved
		blocked = moved < step * 0.5 or _charge_travelled >= _charge_travel - 0.0001
	if blocked:
		_strike_lane()
		_enter_recovery(&"boss/charge_recovery")


## Damages player hurtboxes the body is passing over, once per charge, never outside the lane.
func _strike_lane() -> void:
	var half_width := tune(&"boss/charge_width") * 0.5
	var across := _attack_direction.cross(Vector3.UP)
	var boss_along := (flat(global_position) - _charge_start).dot(_attack_direction)
	for found in player_hurtboxes_near(global_position, half_width * 1.5):
		if _struck.has(found):
			continue
		var offset := flat(found.global_position) - _charge_start
		var along := offset.dot(_attack_direction)
		if absf(offset.dot(across)) > half_width or absf(along - boss_along) > half_width:
			continue
		if along < 0.0 or along > _charge_travel + body_radius:
			continue
		var hit := HitInfo.make(
			tune(&"boss/charge_damage"), HitInfo.KIND_MELEE, self, _attack_direction, tune(&"boss/knockback")
		)
		if found.take_hit(hit):
			_struck.append(found)


## The shooter's projectiles, with the shooter's numbers.
func _fire_volley() -> void:
	for direction in volley_directions():
		var projectile := PROJECTILE_SCENE.instantiate() as EnemyProjectile
		projectile.launch(
			direction,
			_shooter_value(&"shooter/projectile_speed"),
			_shooter_value(&"shooter/damage"),
			_shooter_value(&"shooter/knockback"),
			self
		)
		get_parent().add_child(projectile)
		projectile.global_position = _muzzle()
		projectile.reset_physics_interpolation()


func _shooter_value(key: StringName) -> float:
	return Tuning.f(key, Shooter.TUNING[key])


func _muzzle() -> Vector3:
	return Vector3(global_position.x, EYE_HEIGHT, global_position.z)


## Distance the body can travel from `from` along `direction` before `world` stops it.
func _free_travel(from: Vector3, direction: Vector3, length: float) -> float:
	if length <= 0.0:
		return 0.0
	var probe := SphereShape3D.new()
	probe.radius = maxf(body_radius - PROBE_SHRINK, 0.05)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, Vector3(from.x, body_radius + PROBE_LIFT, from.z))
	query.motion = direction * length
	query.collision_mask = Layers.WORLD
	var fractions := get_world_3d().direct_space_state.cast_motion(query)
	if fractions.size() < 1:
		return length
	return length * clampf(fractions[0], 0.0, 1.0)


## After a charge the boss may stand inside the player or a raider. Colliding
## with them again at once would shove the boss out, sometimes into a wall, so
## it stays passable until they have moved apart.
func _update_collisions() -> void:
	if not _passing_through or state == State.CHARGING:
		return
	var probe := SphereShape3D.new()
	probe.radius = body_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, _muzzle())
	query.collision_mask = Layers.PLAYER_BODY | Layers.ENEMY_BODY
	query.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return
	_passing_through = false
	collision_mask = Layers.WORLD | Layers.PLAYER_BODY | Layers.ENEMY_BODY


## Once: calls raiders in around itself. From now on every recovery is shorter.
func _enter_phase_two() -> void:
	phase = 2
	var count := maxi(roundi(tune(&"boss/phase2_summons")), 0)
	var parent := get_parent()
	for i in count:
		var raider := RAIDER_SCENE.instantiate() as Enemy
		raider.setup(target, room_nav)
		var point := _summon_point(i, count)
		raider.position = (parent as Node3D).to_local(point) if parent is Node3D else point
		summoned.emit(raider)
		parent.add_child(raider)
		raider.spawn_in(tune(&"boss/summon_telegraph"))


## Points spread evenly around the boss, starting at its side. Where the room is
## in the way the point comes closer to the boss until a straight walk leads to
## it: on a floor of rooms and corridors a raider never appears behind a wall.
func _summon_point(index: int, count: int) -> Vector3:
	var angle := PI * 0.5 + TAU * float(index) / float(maxi(count, 1))
	var here := flat(global_position)
	var direction := facing.rotated(Vector3.UP, angle)
	var reach := SUMMON_DISTANCE
	if room_nav != null:
		while reach > 0.0 and not room_nav.is_walkable_line(here, here + direction * reach):
			reach -= SUMMON_STEP
	return here + direction * maxf(reach, 0.0)


func _timer_done(delta: float) -> bool:
	_state_left -= delta
	return _state_left <= TIMER_EPSILON


func _on_health_changed(hp: float, max_hp: float) -> void:
	if _label != null:
		_label.text = "%s  %d/%d" % [display_name, ceili(hp), ceili(max_hp)]
