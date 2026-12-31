## The Kadrovik's ride from his desk to another (§8яэ.4): he rolls out before his desk while the whole way lights red
## (kadr/ride_warn), goes it (kadr/ride_speed), striking the hero once, then rolls in backwards to his new seat - no red, no
## blow. All the way he is no body to run into, but one to hit: the glass is his host's.
## No class_name: preload("res://enemies/kadr_ride.gd").
extends RefCounted

const DESKS := preload("res://enemies/kadr_desks.gd")
const ROUTE := preload("res://enemies/kadr_route.gd")
enum Phase { NONE, OUT, WAY, IN }
const TAG := &"kadr_ride"
## The chair's sounds are the Nomenklatura man's: the same chair.
const WINDUP_SOUND := &"nomen_spin_windup"
const ROLL_LOOP := &"nomen_roll_loop"
const BOUNCE_SOUND := &"nomen_bounce"
const HIT_SOUND := &"nomen_hit"
const SIT_SOUND := &"nomen_skid"
const BOUNCE_SHAKE := 0.25
const HIT_SHAKE := 0.5
## The most legs of a way (two bounces).
const LEGS := 3
## After his last blow he is home in this long at most: before his trophy lies there (wave/clear_beat).
const HOME_SEC := 0.75
const HERO_FRICTION := 60.0

var k: Enemy
var phase := Phase.NONE
## The way now, both ends in it.
var way := PackedVector3Array()
var _desks: DESKS
var _to: DESKS.Place
var _marks: Array[Telegraph] = []
var _left: float = 0.0
var _warn: float = 0.0
var _from: Vector3
var _from_facing: Vector3
## The point of `way` he goes to.
var _next: int = 0
var _speed: float = 0.0
var _harmless: bool = false
var _struck: bool = false
var _layer: int = 0


func _init(host: Enemy, desks: DESKS) -> void:
	k = host
	_desks = desks


## Its red strips made as the fight is built (engineering §11.1).
func warm() -> void:
	for i in LEGS:
		var mark := k.make_telegraph()
		mark.name = "RideMark%d" % i
		_marks.append(mark)


## He sets off to another desk of his `hall` with `bounces` bounces, both by `rng`; the seconds he will be on the way, 0 when
## there is nowhere to go.
func begin(hall: Rect2, bounces: int, rng: RandomNumberGenerator) -> float:
	var to := _desks.draw(rng)
	if to == null:
		return 0.0
	var half := k.tune(&"kadr/ride_width") * 0.5
	var route := ROUTE.new(k.get_world_3d().direct_space_state, hall, half,
		func(a: Vector3, b: Vector3) -> bool: return not _desks.crosses(a, b, half))
	way = route.draw(_desks.his().out(), to.out(), clampi(bounces, 0, LEGS - 1), rng)
	if way.is_empty():
		return 0.0
	_to = to
	phase = Phase.OUT
	_warn = maxf(k.tune(&"kadr/ride_warn"), 0.05)
	_left = _warn
	_from = Flat.of(k.global_position)
	_from_facing = k.facing
	_next = 1
	_speed = maxf(k.tune(&"kadr/ride_speed"), 1.0)
	_harmless = false
	_struck = false
	_layer = k.collision_layer
	k.collision_layer = 0
	Events.sfx.emit(WINDUP_SOUND, k.global_position)
	# The chair is heard from here on: its windup is cut past audio/far_m, the hall is longer.
	Events.sfx_loop.emit(ROLL_LOOP, k, true)
	var look := _look()
	if look != null:
		look.windup(_warn)
	_draw()
	return _warn + (_way_left(way[0]) + way[-1].distance_to(_to.at)) / _speed


## The place he is at, or on his way to.
func place() -> DESKS.Place:
	return _to if phase != Phase.NONE else _desks.his()


## His last blow in the ride: the red and the blow gone, his chair rolls on to its place, straight where no desk is
## between, quickly.
func home() -> void:
	if phase == Phase.NONE:
		return
	_harmless = true
	_clear_marks()
	var here := Flat.of(k.global_position)
	if phase == Phase.OUT:
		_to = _desks.his()
		way = PackedVector3Array([_from, here])
		_go_in()
	elif phase == Phase.WAY and not _desks.crosses(here, way[-1], k.tune(&"kadr/ride_width") * 0.5):
		way = PackedVector3Array([here, way[-1]])
		_next = 1
	_speed = maxf(_speed, (_way_left(here) + way[-1].distance_to(_to.at)) / HOME_SEC)


## One tick; true while he is on the way.
func tick(delta: float) -> bool:
	match phase:
		Phase.OUT:
			_roll_out(delta)
		Phase.WAY:
			_go(delta)
		Phase.IN:
			_roll_in(delta)
	return phase != Phase.NONE


## Out before his desk, turning to the way.
func _roll_out(delta: float) -> void:
	_left -= delta
	var share := clampf(1.0 - _left / _warn, 0.0, 1.0)
	_move_to(_from.lerp(way[0], smoothstep(0.0, 1.0, share)))
	_turn(_from_facing, way[1] - way[0], share)
	if _left <= 0.0:
		phase = Phase.WAY
		if _look() != null:
			_look().ram()
	_draw()


func _go(delta: float) -> void:
	var step := _speed * delta
	var here := Flat.of(k.global_position)
	while step > 0.0 and phase == Phase.WAY:
		var left := here.distance_to(way[_next])
		if left > step:
			here = here.move_toward(way[_next], step)
			break
		step -= left
		here = way[_next]
		_next += 1
		if _next >= way.size():
			_go_in()
		else:
			Events.sfx.emit(BOUNCE_SOUND, here)
			Events.camera_shake_requested.emit(BOUNCE_SHAKE)
			DustCloud.puff(here, k.get_parent())
	_move_to(here)
	if phase != Phase.WAY:
		return
	k.face(way[_next] - way[_next - 1])
	_strike()
	_draw()


func _go_in() -> void:
	phase = Phase.IN
	_clear_marks()
	_from_facing = k.facing
	# The brake: his chair turns no more. (The dead keeps his pose.)
	if _look() != null and not _harmless:
		_look().strike()


## Backwards to his seat, turning to the hall; the hero in the way is moved out before the desk.
func _roll_in(delta: float) -> void:
	var here := Flat.of(k.global_position).move_toward(Flat.of(_to.at), _speed * delta)
	_move_to(here)
	var left := here.distance_to(Flat.of(_to.at))
	_turn(_from_facing, _to.facing, 1.0 - left / maxf(way[-1].distance_to(Flat.of(_to.at)), 0.01))
	_make_way()
	if left > 0.01:
		return
	_desks.sit_at(_to)
	k.global_position = _to.at
	k.face(_to.facing)
	k.collision_layer = _layer
	phase = Phase.NONE
	Events.sfx_loop.emit(ROLL_LOOP, k, false)
	Events.sfx.emit(SIT_SOUND, k.global_position)


## The hero under him is moved out into the hall, along the way the desk faces.
func _make_way() -> void:
	var hero := k.target as CharacterBody3D
	if hero == null:
		return
	var near := k.body_radius + Hero.BODY_RADIUS
	var off := Flat.of(hero.global_position - k.global_position)
	if off.length() >= near:
		return
	var ahead := off.dot(_to.facing)
	var aside := off - _to.facing * ahead
	hero.move_and_collide(_to.facing * (sqrt(maxf(near * near - aside.length_squared(), 0.0)) - ahead + 0.02))


func _strike() -> void:
	if _struck or _harmless:
		return
	for found in k.player_hurtboxes_near(Flat.of(k.global_position), k.tune(&"kadr/ride_width") * 0.5):
		_struck = true
		found.take_hit(_hit(found.global_position))
		Events.sfx.emit(HIT_SOUND, found.global_position)
		Events.camera_shake_requested.emit(HIT_SHAKE)
		return


## Thrown aside off the way, kadr/ride_knock metres on his friction.
func _hit(at: Vector3) -> HitInfo:
	var right := k.facing.cross(Vector3.UP)
	var side := 1.0 if Flat.of(at - k.global_position).dot(right) >= 0.0 else -1.0
	var friction := Tuning.f(&"player/friction", HERO_FRICTION)
	var speed := sqrt(2.0 * maxf(friction, 0.0) * maxf(k.tune(&"kadr/ride_knock"), 0.0))
	return HitInfo.make(k.tune(&"kadr/ride_damage"), HitInfo.KIND_AREA, k, (k.facing + right * side).normalized(), speed, TAG)


func _look() -> Tier3Look:
	return k.visual.get_node_or_null(^"Look") as Tier3Look if k.visual != null else null


func _move_to(at: Vector3) -> void:
	k.global_position = Vector3(at.x, k.global_position.y, at.z)


func _turn(from: Vector3, to: Vector3, share: float) -> void:
	var angle := from.signed_angle_to(to, Vector3.UP)
	k.face(from.rotated(Vector3.UP, angle * clampf(share, 0.0, 1.0)))


## The metres of the way from `here` on.
func _way_left(here: Vector3) -> float:
	var out := 0.0
	var at := Flat.of(here)
	for i in range(_next, way.size()):
		out += at.distance_to(way[i])
		at = way[i]
	return out


## The whole way red, a strip a leg: the timer grows over it in the warning; on the way - what is left of it.
func _draw() -> void:
	if _harmless:
		return
	var width := k.tune(&"kadr/ride_width")
	var grown := _way_left(way[0]) * clampf(1.0 - _left / _warn, 0.0, 1.0) if phase == Phase.OUT else 0.0
	for i in _marks.size():
		if i + 1 < _next or i + 1 >= way.size():
			_marks[i].clear()
			continue
		var from := Flat.of(k.global_position) if phase == Phase.WAY and i + 1 == _next else way[i]
		_marks[i].show_path(from, way[i + 1], from.move_toward(way[i + 1], grown), width)
		grown = maxf(grown - from.distance_to(way[i + 1]), 0.0)


func _clear_marks() -> void:
	for mark in _marks:
		mark.clear()
