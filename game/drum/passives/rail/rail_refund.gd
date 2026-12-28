## «Гиперболоид» through two or more gives `rail_refund/two` s of the recharge back, through a boss `rail_refund/boss`
## (rules §8яяг); once a shot, the larger of the two.
extends PassiveEffect

const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_refund/two": 1.0,
	&"rail_refund/two_l2": 1.25,
	&"rail_refund/two_l3": 1.5,
	&"rail_refund/boss": 0.8,
	&"rail_refund/boss_l2": 1.0,
	&"rail_refund/boss_l3": 1.2,
}

## What each shot has paid: a standing beam and its repeat strike in turns.
var _paid: Dictionary[Shot, float] = {}


func _init() -> void:
	tuning = TUNING


func room_started() -> void:
	_paid.clear()


func shot_ended(shot: Shot, _at: Vector3) -> void:
	_paid.erase(shot)


func shot_hit(shot: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
	var paid: float = _paid.get(shot, 0.0)
	var due := tune(&"rail_refund/two") if shot.struck_ids.size() > 1 else 0.0
	if enemy.has_trait(Traits.BOSS_BODY):
		due = maxf(due, tune(&"rail_refund/boss"))
	if due <= paid:
		return
	port.cut_cooldown(due - paid)
	if paid <= 0.0:
		CHARGE_LOOK.flash(port.hero)
	_paid[shot] = due
