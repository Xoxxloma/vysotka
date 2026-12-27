## «Разрядник» holds longer (rules §8яяг): those it strikes are stunned `chain_hold/stun` s; one it stunned less than
## `chain_hold/rest` s ago - the chamber's own time only. The bosses' bodies are not held.
extends PassiveEffect

const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_hold/stun": 2.0,
	&"chain_hold/rest": 4.0,
}

var _clock: float = 0.0
## When the chamber last began to hold each body (its instance id).
var _held_at: Dictionary[int, float] = {}


func _init() -> void:
	tuning = TUNING


func advance(delta: float) -> void:
	_clock += delta


func room_started() -> void:
	_held_at.clear()


func shot_hit(_shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	var foe := enemy as Enemy
	if killed or foe == null or foe.has_trait(Traits.BOSS_BODY):
		return
	var body := foe.get_instance_id()
	var last: float = _held_at.get(body, -INF)
	var rested := _clock - last >= tune(&"chain_hold/rest")
	_held_at[body] = _clock
	if not rested:
		return
	port.stun(foe, tune(&"chain_hold/stun"))
	if foe.is_stunned():
		CRACKLE.over(foe, tune(&"chain_hold/stun"))
