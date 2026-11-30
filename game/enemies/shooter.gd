## The shooter (rules §7, D-039, instead of the thrower of D-038): a wild one of
## the Bottom with a home-made rivet gun. It keeps `shooter/keep_min`–
## `shooter/keep_max` from the target: nearer than `shooter/flee_range`, it backs
## away to keep_min (slower than the player: it can be caught); farther than
## keep_max, it comes back to the middle of the band.
##
## To aim it needs a clear line to the target: no wall and no body in the way
## (a rivet stops at the first one, its own cover too). With none it goes round
## the target, within its band, to the nearest spot it sees it from. Its attack: a red aim line for
## `shooter/aim`, then a flash at the muzzle and a burst of `shooter/burst`
## rivets (Rivet) `shooter/burst_gap` apart. The line follows the target
## through the aim and the burst, turning no faster than `shooter/turn_deg` a
## second: running across it the player gets away, standing he is hit unless
## he holds a shield. Then it reloads `shooter/reload` and hides meanwhile: it
## heads for the spot HIDE_BEHIND past the nearest creep on the line from the
## target, within its band. The first burst comes `shooter/first_shot` after
## its spawn mark at the earliest. Stunned, grabbed or thrown, the attack is
## dropped. It can be grabbed.
##
## Attack tokens (rules 7.3, task 2 step 4): it aims only with a shot token
## (AttackTokens, `ai/shot_tokens` at once: one burst at a time) and gives it
## back as its burst is over or dropped; without one it keeps moving.
class_name Shooter
extends Enemy

enum State { MOVE, AIM, BURST, RELOAD }

const TUNING: Dictionary[StringName, float] = {
	&"shooter/hp": 40.0,
	&"shooter/speed": 4.5,
	&"shooter/keep_min": 7.0,
	&"shooter/keep_max": 11.0,
	&"shooter/flee_range": 5.0,
	&"shooter/first_shot": 2.0,
	&"shooter/aim": 0.8,
	&"shooter/turn_deg": 35.0,
	&"shooter/burst": 6.0,
	&"shooter/burst_gap": 0.15,
	&"shooter/rivet_speed": 14.0,
	&"shooter/rivet_damage": 5.0,
	&"shooter/reload": 1.5,
}
## The gun: how high and how far in front of the body the rivets leave.
const MUZZLE_HEIGHT := 1.25
const MUZZLE_OUT := 0.55
## The aim line on the floor: its width, and how far it reaches without a wall.
const LINE_WIDTH := 0.16
const LINE_REACH := 30.0
## A body this near the line (beyond its radius) is in the way of the rivets.
const LINE_CLEARANCE := 0.15
## Hiding: this far behind a creep, which may be this far from the shooter.
const HIDE_BEHIND := 1.4
const HIDE_REACH := 6.0
## Stepping aside to see the target: the turns off its bearing tried on the
## ring round the target, degrees.
const RING_ANGLES: Array[float] = [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 90.0, -90.0, 120.0, -120.0]
## Close enough to its spot: it stops there.
const SETTLE := 0.4
const RETREAT_STEP := 3.0
const MUZZLE_FLASH_SEC := 0.07
const COLOR_MUZZLE := Color(1.0, 0.3, 0.18)

var state: State = State.MOVE
var telegraph: Telegraph

var _state_left: float = 0.0
var _ready_in: float = 0.0
var _shots_left: int = 0
var _aim_direction: Vector3 = Vector3.FORWARD
var _fleeing: bool = false
var _approaching: bool = false
var _muzzle_left: float = 0.0
var _muzzle_flash: MeshInstance3D


func _init() -> void:
	role = &"shooter"


func _ready() -> void:
	super._ready()
	if health == null:
		return
	telegraph = make_telegraph()
	# The first burst `first_shot` after the spawn mark: its aim begins `aim` earlier.
	_ready_in = maxf(tune(&"shooter/first_shot") - tune(&"shooter/aim"), 0.0)
	_muzzle_flash = MeshInstance3D.new()
	_muzzle_flash.name = "Flash"
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = COLOR_MUZZLE
	var ball := SphereMesh.new()
	ball.radius = 0.14
	ball.height = 0.28
	ball.material = glow
	_muzzle_flash.mesh = ball
	_muzzle_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_muzzle_flash.visible = false
	_muzzle_flash.top_level = true
	_muzzle_flash.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_muzzle_flash)


## One of the shooter's Tuning keys.
static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"shooter/hp")


## True while the aim line is on the floor: the aim and the burst.
func is_aiming() -> bool:
	return state == State.AIM or state == State.BURST


## Seconds of the aim left before the burst; 0 out of the aim.
func aim_left() -> float:
	return maxf(_state_left, 0.0) if state == State.AIM else 0.0


## Rivets of the burst still to fire.
func shots_left() -> int:
	return _shots_left if state == State.BURST else 0


## The way the aim line points (flat, unit).
func aim_direction() -> Vector3:
	return _aim_direction


## Where the rivets leave.
func muzzle() -> Vector3:
	return flat(global_position) + _aim_direction * MUZZLE_OUT + Vector3(0.0, MUZZLE_HEIGHT, 0.0)


## Where the aim line ends: the first wall along it.
func line_end() -> Vector3:
	var from := muzzle()
	var hit := _world_hit(from, from + _aim_direction * LINE_REACH)
	var at: Variant = hit.get("position")
	return flat(at as Vector3) if at is Vector3 else flat(from + _aim_direction * LINE_REACH)


## Seconds of the reload left; 0 out of it.
func reload_left() -> float:
	return maxf(_state_left, 0.0) if state == State.RELOAD else 0.0


## True when nothing stops a rivet from `from` to `to`: no wall, and no body of
## an enemy (but the shooter's own) within its radius and LINE_CLEARANCE of the
## line. The enemy the player holds does not count: it is his shield, and the
## shooter does not step round it (the rivets go into it, rules §7).
func line_is_clear(from: Vector3, to: Vector3) -> bool:
	if not _world_hit(from, to).is_empty():
		return false
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node == self or node is not Enemy:
			continue
		var other: Enemy = node
		if not other._takes_space() or other.is_thrown() or other.is_held():
			continue
		var at := Vector2(other.global_position.x, other.global_position.z)
		if Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at) < other.body_radius + LINE_CLEARANCE:
			return false
	return true


func _interrupt() -> void:
	_enter(State.MOVE)


func _tick(delta: float) -> void:
	_tick_muzzle(delta)
	if not has_live_target():
		if state != State.MOVE:
			_enter(State.MOVE)
		stop()
		return
	match state:
		State.MOVE:
			_ready_in = maxf(_ready_in - delta, 0.0)
			var clear := _move(delta)
			if _ready_in <= 0.0 and clear and AttackTokens.take(target, AttackTokens.SHOT, self):
				_enter(State.AIM)
		State.AIM:
			stop()
			_turn(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_enter(State.BURST)
			else:
				_draw_line()
		State.BURST:
			stop()
			_turn(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_fire()
				if _shots_left > 0:
					_state_left += tune(&"shooter/burst_gap")
				else:
					_enter(State.RELOAD)
					return
			_draw_line()
		State.RELOAD:
			_hide(delta)
			_state_left -= delta
			if _state_left <= 0.0:
				_enter(State.MOVE)


func _enter(next: State) -> void:
	state = next
	# The token is the burst's: out of the aim and the burst it goes back.
	if next != State.AIM and next != State.BURST:
		AttackTokens.release(self)
	match next:
		State.MOVE:
			telegraph.clear()
			separation_enabled = true
			_shots_left = 0
		State.AIM:
			stop()
			separation_enabled = false
			_state_left = tune(&"shooter/aim")
			_aim_direction = direction_to_target()
			face(_aim_direction)
			_draw_line()
		State.BURST:
			_shots_left = roundi(tune(&"shooter/burst"))
			_state_left = 0.0
			_fire()
			_state_left = tune(&"shooter/burst_gap")
			if _shots_left <= 0:
				_enter(State.RELOAD)
		State.RELOAD:
			telegraph.clear()
			separation_enabled = true
			_state_left = tune(&"shooter/reload") * rest_scale()


## The line turns towards the target, no faster than `shooter/turn_deg` a second.
func _turn(delta: float) -> void:
	var wanted := direction_to_target()
	var angle := _aim_direction.signed_angle_to(wanted, Vector3.UP)
	var most := deg_to_rad(tune(&"shooter/turn_deg")) * delta
	_aim_direction = _aim_direction.rotated(Vector3.UP, clampf(angle, -most, most)).normalized()
	face(_aim_direction)


## Keeps the band and steps aside to see the target. True when it stands in its
## band with a clear line to the target: it may aim.
func _move(delta: float) -> bool:
	var distance := distance_to_target()
	var keep_min := tune(&"shooter/keep_min")
	var keep_max := tune(&"shooter/keep_max")
	if distance < tune(&"shooter/flee_range"):
		_fleeing = true
	elif _fleeing and distance >= keep_min:
		_fleeing = false
	if distance > keep_max:
		_approaching = true
	elif _approaching and distance <= (keep_min + keep_max) * 0.5:
		_approaching = false
	var clear := line_is_clear(muzzle_towards_target(), target.global_position)
	var goal := flat(global_position)
	if _fleeing:
		goal = flat(global_position) - direction_to_target() * RETREAT_STEP
	elif _approaching:
		goal = flat(target.global_position)
	elif not clear:
		goal = _side_step()
	_walk(goal, delta)
	return clear and not _fleeing and not _approaching


## In the reload: behind the nearest creep, within the band; away if the target is too near.
func _hide(delta: float) -> void:
	if distance_to_target() < tune(&"shooter/flee_range"):
		_walk(flat(global_position) - direction_to_target() * RETREAT_STEP, delta)
	else:
		_walk(_hiding_spot(), delta)


func _walk(goal: Vector3, delta: float) -> void:
	if flat_distance(goal, global_position) > SETTLE:
		walk_to(goal, tune(&"shooter/speed") * pace(), delta)
	else:
		stop()
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## The muzzle as it would be turned to the target now.
func muzzle_towards_target() -> Vector3:
	return flat(global_position) + direction_to_target() * MUZZLE_OUT + Vector3(0.0, MUZZLE_HEIGHT, 0.0)


## Where to stand to see the target: on the ring round it at the shooter's
## distance (kept within its band), turned RING_ANGLES off the shooter's bearing,
## the nearest spot to the shooter that is walkable and has a clear line; the
## target itself when there is none (it walks round the obstacle in the way).
func _side_step() -> Vector3:
	var here := flat(global_position)
	var from := flat(target.global_position)
	var bearing := here - from
	if bearing.length_squared() < 0.0001:
		return from
	var radius := clampf(bearing.length(), tune(&"shooter/keep_min"), tune(&"shooter/keep_max"))
	bearing = bearing.normalized()
	var best := from
	var best_distance := INF
	for degrees in RING_ANGLES:
		var spot := from + bearing.rotated(Vector3.UP, deg_to_rad(degrees)) * radius
		if nav != null and not nav.is_walkable_line(spot, spot):
			continue
		var gun := spot + (from - spot).normalized() * MUZZLE_OUT + Vector3(0.0, MUZZLE_HEIGHT, 0.0)
		if not line_is_clear(gun, target.global_position):
			continue
		var distance := here.distance_to(spot)
		if distance < best_distance:
			best_distance = distance
			best = spot
	return best


## HIDE_BEHIND past the creep nearest to the shooter (within HIDE_REACH) on the
## line from the target, kept within the band; where it stands when no creep is near.
func _hiding_spot() -> Vector3:
	var from := flat(target.global_position)
	var best: Enemy = null
	var best_distance := HIDE_REACH
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var creep := node as Creep
		if creep == null or not creep.is_active() or creep.is_held() or creep.is_thrown():
			continue
		var distance := flat_distance(creep.global_position, global_position)
		if distance < best_distance:
			best_distance = distance
			best = creep
	if best == null:
		return flat(global_position)
	var away := flat(best.global_position) - from
	if away.length_squared() < 0.0001:
		return flat(global_position)
	var reach := clampf(away.length() + HIDE_BEHIND, tune(&"shooter/keep_min"), tune(&"shooter/keep_max"))
	return from + away.normalized() * reach


func _draw_line() -> void:
	var alpha := Telegraph.ALPHA_STRONG if state == State.BURST else Telegraph.ALPHA_ZONE
	telegraph.show_line(flat(muzzle()), line_end(), LINE_WIDTH, alpha)


## One rivet along the line as it points now, and the flash at the muzzle.
func _fire() -> void:
	_shots_left -= 1
	var exclude: Array[RID] = [get_rid()]
	if hurtbox != null:
		exclude.append(hurtbox.get_rid())
	var rivet := Rivet.new().setup(
		self, muzzle(), _aim_direction, tune(&"shooter/rivet_speed"), tune(&"shooter/rivet_damage"),
		exclude, Rivet.room_of(self)
	)
	var parent := get_parent()
	if parent != null:
		parent.add_child(rivet)
	_muzzle_flash.global_position = muzzle()
	_muzzle_flash.visible = true
	_muzzle_left = MUZZLE_FLASH_SEC


func _tick_muzzle(delta: float) -> void:
	if _muzzle_left <= 0.0:
		return
	_muzzle_left -= delta
	if _muzzle_left <= 0.0:
		_muzzle_flash.visible = false
