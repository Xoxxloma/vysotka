## «Гарпун» bites the same body harder each time (rules §8яяг): `harpoon_again/share` more for each hook it had before,
## MOST of them at most; one weakened before the shot counts as hooked once already. A body's count is kept for
## `harpoon_again/keep` s after its last hook. A white cross on it, greater with each hook.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CROSS_LOOK := preload("res://drum/passives/cross_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_again/share": 0.25,
	&"harpoon_again/share_l2": 0.3,
	&"harpoon_again/share_l3": 0.35,
	&"harpoon_again/keep": 10.0,
}
const MOST := 3
const CROSS := 0.5
const CROSS_MORE := 0.3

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
	CROSS_LOOK.on(port.room(), enemy.global_position, shot.aim(), CROSS + CROSS_MORE * hooks)
