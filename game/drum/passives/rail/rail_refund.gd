## «Гиперболоид» through two or more gives `rail_refund/two` s of the recharge back, through a boss `rail_refund/boss`
## (rules §8яяг); once a shot, the larger of the two.
extends PassiveEffect

const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_refund/two": 1.3,
	&"rail_refund/boss": 1.0,
}

## The shot being paid and what it has paid.
var _shot: Shot
var _paid: float = 0.0


func _init() -> void:
	tuning = TUNING


func shot_hit(shot: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
	if shot != _shot:
		_shot = shot
		_paid = 0.0
	var due := tune(&"rail_refund/two") if shot.struck_ids.size() > 1 else 0.0
	if enemy.has_trait(Traits.BOSS_BODY):
		due = maxf(due, tune(&"rail_refund/boss"))
	if due <= _paid:
		return
	port.cut_cooldown(due - _paid)
	if _paid <= 0.0:
		CHARGE_LOOK.flash(port.hero)
	_paid = due
