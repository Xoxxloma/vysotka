## Task 60.9 (the author on 60.1: «неплохо бы громиле на первом этаже сделать какие
## нибудь свои уникальные атаки … атаку по кругу, резкое сближение и атака рукой»;
## rules «Громила задания 60.9»): the brute's «Наскок» from `brute/leap_from` 3 m to
## `brute/charge_min_range` 6 m. Its windup `brute/leap_windup` 0.6 s: a red strip
## from it at the hero, as long as its jump and its hand's reach - it follows him the
## first `brute/leap_aim_track` 0.3 s (the jumper's way: the aim stands still the
## last 0.3 s, a step aside gets away). Then a jump of `brute/leap_length` 4 m at
## most (short of him by its body, short of a wall) in `brute/leap_sec` 0.28 s
## through bodies, and its hand at the end: everyone in the strip and not behind a
## wall `brute/leap_damage` 20, pushed at `brute/leap_knockback` 10 along it (its own
## only with brute/friendly_fire). Then it stands `brute/leap_recovery` 0.8 s, open
## (its JAMMED: the blow's thrust, bent). Brute calls it; no class_name:
## preload("res://enemies/brute_leap.gd").
extends RefCounted

const TUNING: Dictionary[StringName, float] = {
	&"brute/leap_from": 3.0,
	&"brute/leap_windup": 0.6,
	&"brute/leap_aim_track": 0.3,
	&"brute/leap_length": 4.0,
	&"brute/leap_sec": 0.28,
	&"brute/leap_reach": 1.0,
	&"brute/leap_width": 1.4,
	&"brute/leap_damage": 20.0,
	&"brute/leap_knockback": 10.0,
	&"brute/leap_recovery": 0.8,
}
const TAG := &"leap"
## It lands this far short of the hero's body (m), its body's radius besides.
const SHORT_OF_HIM := 0.3
## The shortest jump (m): nearer than that it stands and strikes.
const SHORTEST := 0.5
## Its body in the jump passes these (as its charge's).
const THROUGH := Layers.PLAYER_BODY | Layers.ENEMY_BODY
const SHAKE := 0.35

var b: Brute
var _from: Vector3 = Vector3.ZERO
var _direction: Vector3 = Vector3.FORWARD
var _length: float = 0.0
var _aimed: float = 0.0
var _flown: float = 0.0


func _init(host: Brute) -> void:
	b = host


func tune(key: StringName) -> float:
	return b.tune(key)


## From leap_from to charge_min_range, a clear line, and a way for its body.
func may(distance: float) -> bool:
	if distance < tune(&"brute/leap_from") or distance > tune(&"brute/charge_min_range") or tune(&"brute/leap_length") <= 0.0:
		return false
	return b.has_clear_line(b.target.global_position)


## Its windup now: still, the strip at him.
func begin() -> void:
	b.stop()
	b.separation_enabled = false
	_aimed = 0.0
	_aim()
	b._state_total = tune(&"brute/leap_windup")
	b._state_left = b._state_total
	Events.brute_piston_windup.emit(b)  # Its piston hisses through the windup, as the piston's.
	draw()


func tick(delta: float) -> void:
	if b.state == Brute.State.LEAP_WINDUP:
		_aimed += delta
		if _aimed < tune(&"brute/leap_aim_track"):
			_aim()
		b._state_left -= delta
		if b._state_left <= Brute.TIMER_EPSILON:
			_jump()
		else:
			draw()
		return
	_fly(delta)


## The strip turned at the hero from where it stands; the jump's length to him.
func _aim() -> void:
	_from = Brute.flat(b.global_position)
	_direction = b.direction_to_target()
	b.face(_direction)
	var to_him := b.distance_to_target() - b.body_radius - Player.BODY_RADIUS - SHORT_OF_HIM
	_length = clampf(to_him, SHORTEST, tune(&"brute/leap_length"))
	_length = minf(_length, b._free_run(_from, _direction, _length))


## The strip on the floor: its jump and its hand's reach past its body.
func end_point() -> Vector3:
	return _from + _direction * (_length + b.body_radius + tune(&"brute/leap_reach"))


func draw() -> void:
	var done := clampf(1.0 - b._state_left / maxf(b._state_total, 0.01), 0.0, 1.0)
	var to := end_point()
	b.telegraph.show_path(_from, to, _from.lerp(to, maxf(done, 0.02)), tune(&"brute/leap_width"))


func _jump() -> void:
	b._enter(Brute.State.LEAP)
	_flown = 0.0
	# Through bodies (Brute._enter makes them solid again as it leaves the jump).
	b.collision_mask &= ~THROUGH
	b.face(_direction)
	b.move_velocity = _direction * (_length / maxf(tune(&"brute/leap_sec"), 0.05))


func _fly(delta: float) -> void:
	_flown += delta
	var travelled := Brute.flat(b.global_position).distance_to(_from)
	var left := _length - travelled
	if left <= 0.05 or _flown >= tune(&"brute/leap_sec") * 1.5:
		_land()
		return
	var speed := _length / maxf(tune(&"brute/leap_sec"), 0.05)
	b.move_velocity = _direction * minf(speed, left / delta if delta > 0.0 else speed)
	b.telegraph.show_path(Brute.flat(b.global_position), end_point(), Brute.flat(b.global_position), tune(&"brute/leap_width"))


## Down: its hand on everyone in the strip, then it stands open.
func _land() -> void:
	b.stop()
	Events.sfx.emit(&"brute_piston_hit", b.global_position)
	var outline := _outline()
	var polygon := PackedVector2Array()
	for point in outline:
		polygon.append(Vector2(point.x, point.z))
	var here := Brute.flat(b.global_position)
	var reach := here.distance_to(end_point()) + tune(&"brute/leap_width")
	for found in b.player_hurtboxes_near(here, reach):
		if Geometry2D.is_point_in_polygon(Vector2(found.global_position.x, found.global_position.z), polygon):
			found.take_hit(_hit())
	for other in b._own_in(outline, b.global_position):
		other.hurtbox.take_hit(_hit())
	Events.camera_shake_requested.emit(SHAKE)
	b._enter(Brute.State.JAMMED)
	b._state_left = tune(&"brute/leap_recovery") * b.rest_scale()


## The strip from where it landed to its hand's reach.
func _outline() -> PackedVector3Array:
	var here := Brute.flat(b.global_position)
	var side := _direction.cross(Vector3.UP) * tune(&"brute/leap_width") * 0.5
	var to := end_point()
	var back := here - _direction * b.body_radius
	return PackedVector3Array([back - side, back + side, to + side, to - side])


func _hit() -> HitInfo:
	return HitInfo.make(tune(&"brute/leap_damage"), HitInfo.KIND_AREA, b, _direction, tune(&"brute/leap_knockback"), TAG)
