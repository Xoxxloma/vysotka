## «Стриж» killed with his flight, the lane or the landing (rules §8яяг): `lunge_refund/share` of the whole recharge
## given back; a boss struck by it - `lunge_refund/boss`. Once a shot: a kill after the boss's pays the difference.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"lunge_refund/share": 0.4,
	&"lunge_refund/share_l2": 0.48,
	&"lunge_refund/share_l3": 0.56,
	&"lunge_refund/boss": 0.12,
	&"lunge_refund/boss_l2": 0.16,
	&"lunge_refund/boss_l3": 0.2,
}

## The shot being paid and the share it has paid.
var _shot: Shot
var _paid: float = 0.0


func _init() -> void:
	tuning = TUNING


func shot_hit(shot: Shot, enemy: Actor, _amount: float, killed: bool) -> void:
	if shot != _shot:
		_shot = shot
		_paid = 0.0
	var due := 0.0
	if killed:
		due = tune(&"lunge_refund/share")
	elif enemy.has_trait(Traits.BOSS_BODY):
		due = tune(&"lunge_refund/boss")
	if due > _paid:
		port.refund(due - _paid)
		_paid = due
