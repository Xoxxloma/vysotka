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

## The share the shot under way has paid.
var _paid: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_kill)


func shot_started(_shot: Shot) -> void:
	_paid = 0.0


func shot_hit(_shot: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
	if enemy.has_trait(Traits.BOSS_BODY):
		_pay(tune(&"lunge_refund/boss"))


func _on_kill(_enemy: Actor, hit: HitInfo) -> void:
	if hit.tag == chamber:
		_pay(tune(&"lunge_refund/share"))


func _pay(due: float) -> void:
	if due > _paid:
		port.refund(due - _paid)
		_paid = due
