## «Гарпун» pulls what it brought once more (rules §8яяг): F again within `harpoon_sling/sec` s brings each hooked one who
## is off the hero by then, whoever moved him - a strong strike, the hero's own dash - `harpoon_sling/damage` to him and to
## everyone he comes by; to one no pull moves the hero flies again, a flight that counts as a dash. Those with less than
## `harpoon_sling/least` m to come stay, and F is the drum's. The cable stays on them, white sparks on the drum while F pulls.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CABLE := preload("res://drum/harpoon_look.gd")
const CABLES := preload("res://drum/passives/harpoon/cable_sweep.gd")
const FISTS_LOOK := preload("res://drum/passives/fists_look.gd")
const SWEEP := preload("res://drum/sweep.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_sling/sec": 1.0,
	&"harpoon_sling/least": 1.0,
	&"harpoon_sling/damage": 25.0,
	&"harpoon_sling/damage_l2": 32.0,
	&"harpoon_sling/damage_l3": 40.0,
	&"harpoon_sling/reach": 0.7,
	&"harpoon_sling/push": 12.0,
}


## One that came and may be pulled again.
class Held:
	extends RefCounted

	var shot: Shot
	## Perhaps freed since.
	var body: Variant
	var cable: CABLE


var _held: Array[Held] = []
var _open: float = 0.0
var _cables: CABLES
var _look: FISTS_LOOK


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	_cables = CABLES.new(port, _knock)
	_look = FISTS_LOOK.drum(port.hero, port.stage)


func stop() -> void:
	_let_go()
	if is_instance_valid(_look):
		_look.queue_free()


func room_started() -> void:
	_cables.clear()
	_let_go()


func shape(shot: Shot) -> void:
	shot.shape(HARPOON.AGAIN, tune(&"harpoon_sling/sec"))
	shot.shape(HARPOON.AGAIN_FROM, tune(&"harpoon_sling/least"))


func shot_told(shot: Shot, word: StringName, at: Vector3, enemy: Actor) -> void:
	match word:
		HARPOON.PULLED, HARPOON.MET:
			_hold(shot, enemy)
		HARPOON.TUGGED:
			_let_go()
			SWEEP.sparks(port.room(), at)
			strike(enemy, tune(&"harpoon_sling/damage"), Vector3.ZERO, 0.0, shot)
			_cables.begin(shot, at, enemy)
		HARPOON.TUG_OVER:
			_cables.over(shot, at, enemy, tune(&"harpoon_sling/reach"))


func advance(delta: float) -> void:
	_cables.advance(delta, tune(&"harpoon_sling/reach"))
	if _held.is_empty():
		return
	_open -= delta
	if _open <= 0.0:
		_let_go()
	elif _held.any(_would_come):
		_look.show_for(_open)
	else:
		_look.thin(0)


func _hold(shot: Shot, enemy: Actor) -> void:
	_open = tune(&"harpoon_sling/sec")
	var caught := Held.new()
	caught.shot = shot
	caught.body = enemy
	caught.cable = CABLE.fire(port.hero, enemy.global_position, port.room())
	caught.cable.attach(enemy)
	_held.append(caught)


func _would_come(caught: Held) -> bool:
	return is_instance_valid(caught.body) and not (caught.body as Actor).health.is_dead() and HARPOON.Cable.way_left(caught.shot, caught.body as Actor) >= tune(&"harpoon_sling/least")


func _let_go() -> void:
	for caught in _held:
		if is_instance_valid(caught.cable):
			caught.cable.release()
	_held.clear()
	_look.thin(0)


func _knock(enemy: Actor, aside: Vector3, shot: Shot) -> void:
	strike(enemy, tune(&"harpoon_sling/damage"), aside, tune(&"harpoon_sling/push"), shot)
