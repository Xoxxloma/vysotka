## «Гарпун» charges the fists with what it tore out (rules §8яяг): the hook killed one it had hooked - the next
## `harpoon_flesh/killed` swings of the fists that hit are `harpoon_flesh/more` (a share) harder; it did not -
## `harpoon_flesh/hooked` of them. A hook that hooked nobody charges none. Sparks on the fists, a line for each swing left.
extends "res://drum/passives/swing_charge.gd"

const HARPOON := preload("res://drum/effects/harpoon.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_flesh/hooked": 1.0,
	&"harpoon_flesh/killed": 3.0,
	&"harpoon_flesh/more": 1.0,
	&"harpoon_flesh/more_l2": 1.25,
	&"harpoon_flesh/more_l3": 1.5,
}

## Whom the hooks bit in this room: a body's instance id -> the last shot that did.
var _bitten: Dictionary[int, Shot] = {}


func _init() -> void:
	tuning = TUNING


func room_started() -> void:
	super()
	_bitten.clear()


func shot_told(shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word == HARPOON.BITES:
		_bitten[enemy.get_instance_id()] = shot
	elif word == HARPOON.HOOKED:
		lay(roundi(tune(&"harpoon_flesh/hooked")))


## The bite's kill, and that of the hero slammed into one no pull moves.
func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if killed and _bitten.get(enemy.get_instance_id()) == shot:
		lay(roundi(tune(&"harpoon_flesh/killed")))


func _waiting(left: int) -> void:
	if is_instance_valid(port.fists):
		port.fists.charge(id, tune(&"harpoon_flesh/more") if left > 0 else 0.0)
