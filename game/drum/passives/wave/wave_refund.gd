## Each «Импульс» struck takes `wave_refund/each` s off the recharge, a boss `wave_refund/boss`; `wave_refund/most` a
## shot at the most (rules §8яяг). White sparks fly from the struck to the drum.
extends PassiveEffect

const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_refund/each": 0.25,
	&"wave_refund/each_l2": 0.3,
	&"wave_refund/each_l3": 0.35,
	&"wave_refund/boss": 0.9,
	&"wave_refund/boss_l2": 1.05,
	&"wave_refund/boss_l3": 1.2,
	&"wave_refund/most": 1.2,
	&"wave_refund/most_l2": 1.4,
	&"wave_refund/most_l3": 1.6,
}

## The shot being paid and what it has paid, s.
var _shot: Shot
var _paid: float = 0.0


func _init() -> void:
	tuning = TUNING


func shot_hit(shot: Shot, enemy: Actor, _amount: float, _killed: bool) -> void:
	if shot != _shot:
		_shot = shot
		_paid = 0.0
	var due := tune(&"wave_refund/boss" if enemy.has_trait(Traits.BOSS_BODY) else &"wave_refund/each")
	due = minf(due, tune(&"wave_refund/most") - _paid)
	if due <= 0.0:
		return
	if _paid <= 0.0:
		CHARGE_LOOK.flash(port.hero)
	_paid += due
	port.cut_cooldown(due)
	CHARGE_LOOK.fly(port.room(), enemy.global_position, port.hero)
