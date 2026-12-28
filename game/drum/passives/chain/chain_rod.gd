## The strong strike makes a lightning rod of the one it lands on (rules §8яяг): for `chain_rod/sec` s the next bolt of
## «Разрядник» starts with him, however far within its limit, and strikes him `chain_rod/more` harder. One mark, small
## lightning over him; a shot he is out of reach of leaves it.
extends PassiveEffect

const CHAIN := preload("res://drum/effects/chain.gd")
const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_rod/more": 0.8,
	&"chain_rod/more_l2": 1.05,
	&"chain_rod/more_l3": 1.3,
	&"chain_rod/sec": 6.0,
}
const LINES := 4
const RIM := 0.03

## The marked one, seconds left of it, what is seen over him.
var _marked: Actor
var _left: float = 0.0
var _look: CRACKLE


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.STRIKE, _on_strike)


func stop() -> void:
	_let_go()


func room_started() -> void:
	_let_go()


func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0 or not is_instance_valid(_marked) or _marked.health.is_dead():
		_let_go()


func shot_started(shot: Shot) -> void:
	if _left <= 0.0 or not is_instance_valid(_marked) or not CHAIN.in_limit(shot, _marked):
		return
	shot.lead = _marked
	shot.might.raise(tune(&"chain_rod/more"), _marked)
	_let_go()


func _on_strike(enemy: Actor, _hit: HitInfo) -> void:
	if enemy.health.is_dead():
		return
	if enemy != _marked:
		_let_go()
		_look = CRACKLE.new()
		_look.lines = LINES
		_look.rim = RIM
		_look.radius = Shot.body_of(enemy) + CRACKLE.BODY_OUT
		enemy.add_child(_look)
	_marked = enemy
	_left = tune(&"chain_rod/sec")


func _let_go() -> void:
	_marked = null
	_left = 0.0
	if is_instance_valid(_look):
		_look.queue_free()
	_look = null
