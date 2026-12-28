## «Гарпун» bites the same body harder each time (rules §8яяг): `harpoon_again/share` more for each hook it had before,
## MOST of them at most; one weakened before the shot counts as hooked once already. A body's count is kept for
## `harpoon_again/keep` s after its last hook.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const REACH_FX := preload("res://drum/reach_fx.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_again/share": 0.25,
	&"harpoon_again/share_l2": 0.3,
	&"harpoon_again/share_l3": 0.35,
	&"harpoon_again/keep": 10.0,
}
const MOST := 3
const SPARKS := 10
const SPARK_SPEED := 4.0
const FLARE := 0.8
const LOOK_SEC := 0.45

## By a body's instance id: its hooks so far, the seconds they are kept.
var _hooks: Dictionary[int, int] = {}
var _left: Dictionary[int, float] = {}
## The one the hook bites now.
var _biting: Actor


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.WEAK, _on_weak)


func room_started() -> void:
	_hooks.clear()
	_left.clear()
	_biting = null


func advance(delta: float) -> void:
	for body: int in _left.keys():
		_left[body] -= delta
		if _left[body] <= 0.0:
			_left.erase(body)
			_hooks.erase(body)


func shot_told(shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	match word:
		HARPOON.BITES:
			_biting = enemy
			var before: int = _hooks.get(enemy.get_instance_id(), 0)
			_harder(shot, enemy, before)
		HARPOON.HOOKED:
			_biting = null
			var body := enemy.get_instance_id()
			var had: int = _hooks.get(body, 0)
			_hooks[body] = mini(had + 1, MOST)
			_left[body] = tune(&"harpoon_again/keep")


## Told between the two words, before the bite lands (Shot).
func _on_weak(shot: Shot, enemy: Actor) -> void:
	var body := enemy.get_instance_id()
	if enemy != _biting or _hooks.has(body):
		return
	_hooks[body] = 1
	_harder(shot, enemy, 1)


func _harder(shot: Shot, enemy: Actor, hooks: int) -> void:
	if hooks <= 0:
		return
	shot.might.raise(tune(&"harpoon_again/share") * hooks, enemy)
	var holder := Node3D.new()
	port.room().add_child(holder)
	var at := enemy.global_position + Vector3.UP
	REACH_FX.flare(holder, at, FLARE * (1.0 + 0.5 * hooks), Color.WHITE, LOOK_SEC * 0.5)
	REACH_FX.burst(holder, at, SPARKS * hooks, SPARK_SPEED, LOOK_SEC)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(LOOK_SEC + 0.1)
