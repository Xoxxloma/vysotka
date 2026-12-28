## «Гарпун» throws what it brought (rules §8яяг): F again within `harpoon_sling/sec` s sends each hooked one along the aim at
## `harpoon_sling/speed` m/s, `harpoon_sling/damage` to it and to everyone it knocks aside on its way. Off one no pull moves
## the hero himself flies, `harpoon_sling/off` m, a flight that counts as a dash, and it takes the same. The cable stays on
## them, white sparks on the drum while F may throw.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CABLE := preload("res://drum/harpoon_look.gd")
const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const SWEEP := preload("res://drum/passives/harpoon/sweep.gd")
const WAY := preload("res://drum/flight_way.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_sling/sec": 1.5,
	&"harpoon_sling/speed": 20.0,
	&"harpoon_sling/damage": 25.0,
	&"harpoon_sling/damage_l2": 35.0,
	&"harpoon_sling/damage_l3": 45.0,
	&"harpoon_sling/reach": 0.7,
	&"harpoon_sling/push": 12.0,
	&"harpoon_sling/off": 5.0,
}
## Slower than this (m/s) a thrown one knocks nobody any more.
const SPENT_SPEED := 5.0


## One in flight.
class Thrown:
	extends RefCounted

	var shot: Shot
	## Perhaps freed since.
	var body: Variant
	var at: Vector3
	var sweep: SWEEP


var _thrown: Array[Thrown] = []
## The cables on those that wait, the seconds they still may.
var _cables: Array[CABLE] = []
var _open: float = 0.0
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	_look = FISTS_LOOK.drum(port.hero, port.stage)


func stop() -> void:
	_let_go()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_thrown.clear()
	_let_go()


func shape(shot: Shot) -> void:
	shot.shape(HARPOON.SLING, tune(&"harpoon_sling/sec"))


func shot_told(shot: Shot, word: StringName, at: Vector3, enemy: Actor) -> void:
	match word:
		HARPOON.PULLED, HARPOON.MET:
			_hold(enemy)
		HARPOON.SLUNG:
			_let_go()
			_throw(shot, at, enemy)


func _hold(enemy: Actor) -> void:
	_open = tune(&"harpoon_sling/sec")
	var cable := CABLE.fire(port.hero, enemy.global_position, port.room())
	cable.attach(enemy)
	_cables.append(cable)
	_look.show_for(_open)


func _let_go() -> void:
	for cable in _cables:
		if is_instance_valid(cable):
			cable.release()
	_cables.clear()
	_look.thin(0)


func _throw(shot: Shot, at: Vector3, enemy: Actor) -> void:
	SWEEP.sparks(port.room(), at)
	if enemy.has_trait(Traits.NO_PULL):
		strike(enemy, tune(&"harpoon_sling/damage"), Vector3.ZERO, 0.0, shot)
		_fly_off(shot, at)
		return
	enemy.clear_knockback()
	strike(enemy, tune(&"harpoon_sling/damage"), shot.toward_aim_point(), tune(&"harpoon_sling/speed"), shot)
	if enemy.health.is_dead():
		return
	var thrown := Thrown.new()
	thrown.shot = shot
	thrown.body = enemy
	thrown.at = at
	thrown.sweep = SWEEP.new()
	thrown.sweep.spare(enemy)
	_thrown.append(thrown)


func advance(delta: float) -> void:
	_open -= delta
	if _open <= 0.0:
		_let_go()
	for index: int in range(_thrown.size() - 1, -1, -1):
		var thrown := _thrown[index]
		if not is_instance_valid(thrown.body) or (thrown.body as Actor).health.is_dead():
			_thrown.remove_at(index)
			continue
		var body: Actor = thrown.body
		var to := Shot.flat(body.global_position)
		thrown.sweep.pass_by(port.targets(), thrown.at, to, tune(&"harpoon_sling/reach"), port.room(), _knock.bind(thrown.shot))
		thrown.at = to
		if body.knockback_velocity().length() < SPENT_SPEED:
			_thrown.remove_at(index)


func _knock(enemy: Actor, aside: Vector3, shot: Shot) -> void:
	strike(enemy, tune(&"harpoon_sling/damage"), aside, tune(&"harpoon_sling/push"), shot)


## The hero off the one at `at`, away from it; short of a wall and of a pit.
func _fly_off(shot: Shot, at: Vector3) -> void:
	var away := shot.from() - at
	away = away.normalized() if away.length() > Shot.POINT_BLANK else -shot.toward_aim_point()
	var metres := WAY.reach(shot, shot.from(), away, tune(&"harpoon_sling/off"))
	if metres >= WAY.least():
		port.hero.launch(away, metres, metres / maxf(tune(&"harpoon_sling/speed"), 0.1), Hero.Flight.AS_DASH)
