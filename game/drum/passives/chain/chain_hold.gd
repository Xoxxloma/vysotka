## «Разрядник» holds longer (rules §8яяг): those it strikes are stunned `chain_hold/stun` s; one the passives stunned
## lately (PassivePort.stun) - the chamber's own time only. A boss, whom no stun holds, takes `chain_hold/boss` more, once a
## shot.
extends PassiveEffect

const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_hold/stun": 2.0,
	&"chain_hold/stun_l2": 2.3,
	&"chain_hold/stun_l3": 2.6,
	&"chain_hold/boss": 10.0,
	&"chain_hold/boss_l2": 14.0,
	&"chain_hold/boss_l3": 18.0,
}

## The shot that struck the boss last, and the bodies of his it struck (instance ids).
var _shot: Shot
var _paid: Array[int] = []


func _init() -> void:
	tuning = TUNING


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	var foe := enemy as Enemy
	if killed or foe == null:
		return
	if foe.has_trait(Traits.DAZE_PROOF):
		_pay(shot, foe)
	elif port.stun(foe, tune(&"chain_hold/stun")):
		CRACKLE.over(foe, tune(&"chain_hold/stun"))


func _pay(shot: Shot, boss: Enemy) -> void:
	if shot != _shot:
		_shot = shot
		_paid.clear()
	if _paid.has(boss.get_instance_id()):
		return
	_paid.append(boss.get_instance_id())
	strike(boss, tune(&"chain_hold/boss"), Vector3.ZERO, 0.0, shot)
