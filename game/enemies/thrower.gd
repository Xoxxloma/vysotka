## The thrower (rules §7, D-038): a wild one of the Bottom with a crate of
## bottles on its back, the far threat. It keeps `thrower/keep_min`–
## `thrower/keep_max` from the target: walks closer once the target is farther
## than keep_max and stops halfway into that band; backs away once the target
## is nearer than `thrower/flee_range` and stops at keep_min (slower than the
## player: it can be caught). Every `thrower/interval` (counted from the end of
## its spawn mark, while it acts) it throws a bottle along an arc at the spot
## where the target stands at that moment (FireBottle): no line of sight is
## needed. It can be grabbed; thrown, it drops its crate where it lands: a
## puddle of fire there (FirePuddle), and it goes on throwing.
class_name Thrower
extends Enemy

enum Move { STAND, APPROACH, FLEE }

const TUNING: Dictionary[StringName, float] = {
	&"thrower/hp": 40.0,
	&"thrower/speed": 4.5,
	&"thrower/keep_min": 6.0,
	&"thrower/keep_max": 10.0,
	&"thrower/flee_range": 5.0,
	&"thrower/interval": 3.0,
	&"thrower/mark_radius": 1.5,
	&"thrower/flight": 1.0,
	&"thrower/damage": 10.0,
	&"thrower/puddle_sec": 2.0,
	&"thrower/puddle_damage": 4.0,
	&"thrower/puddle_tick": 0.5,
}
## How far ahead the point it backs away to is chosen.
const RETREAT_STEP := 3.0
## The hand the bottle leaves from.
const HAND_HEIGHT := 1.6

var move_state: Move = Move.STAND

var _throw_in: float = 0.0


func _init() -> void:
	role = &"thrower"


func _ready() -> void:
	super._ready()
	_throw_in = tune(&"thrower/interval")


## One of the thrower's Tuning keys: also what its bottles and puddles read.
static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _tuning() -> Dictionary[StringName, float]:
	return TUNING


func _max_hp() -> float:
	return tune(&"thrower/hp")


## Seconds until the next bottle.
func throw_in() -> float:
	return _throw_in


func _tick(delta: float) -> void:
	if not has_live_target():
		move_state = Move.STAND
		stop()
		return
	_throw_in -= delta
	if _throw_in <= 0.0:
		_throw_in = tune(&"thrower/interval") * rest_scale()
		throw_bottle()
	_keep_distance(delta)


## A bottle at the spot where the target stands now. Returns it (null without a target).
func throw_bottle() -> FireBottle:
	if not has_live_target():
		return null
	var at := flat(target.global_position)
	var radius := tune(&"thrower/mark_radius")
	var bottle := FireBottle.new().setup(
		self, global_position + Vector3(0.0, HAND_HEIGHT, 0.0), at, blast_outline(at, radius), radius,
		tune(&"thrower/flight"), _room_rect(), FirePuddle.room_of(self)
	)
	_hazards_parent().add_child(bottle)
	face(at - flat(global_position))
	return bottle


## Thrown: it lands as anybody does, and its crate breaks where it fell.
func _land() -> void:
	var at := flat(global_position)
	var radius := tune(&"thrower/mark_radius")
	var outline := blast_outline(at, radius)
	var parent := _hazards_parent()
	super._land()
	parent.add_child(FirePuddle.new().setup(self, at, outline, radius, FirePuddle.room_of(parent)))


func _keep_distance(delta: float) -> void:
	var distance := distance_to_target()
	var keep_min := tune(&"thrower/keep_min")
	var keep_max := tune(&"thrower/keep_max")
	var flee_range := tune(&"thrower/flee_range")
	match move_state:
		Move.STAND:
			if distance < flee_range:
				move_state = Move.FLEE
			elif distance > keep_max:
				move_state = Move.APPROACH
		Move.APPROACH:
			if distance < flee_range:
				move_state = Move.FLEE
			elif distance <= (keep_min + keep_max) * 0.5:
				move_state = Move.STAND
		Move.FLEE:
			if distance >= keep_min:
				move_state = Move.STAND
	var speed := tune(&"thrower/speed") * pace()
	match move_state:
		Move.APPROACH:
			walk_to(target.global_position, speed, delta)
		Move.FLEE:
			walk_to(global_position - direction_to_target() * RETREAT_STEP, speed, delta)
		Move.STAND:
			stop()
	if move_velocity.length_squared() > 0.0001:
		face(move_velocity)
	else:
		face(direction_to_target())


## Bottles and puddles live beside the enemies, not under the thrower: they
## outlive it.
func _hazards_parent() -> Node:
	var parent := get_parent()
	return parent if parent != null else get_tree().current_scene


## The room's rectangle on XZ the mark is cut to (as make_telegraph() does).
func _room_rect() -> Rect2:
	if room_nav != null and room_nav.has_method(&"bounds"):
		var room: Variant = room_nav.call(&"bounds")
		if room is Rect2:
			return room
	return Rect2()
