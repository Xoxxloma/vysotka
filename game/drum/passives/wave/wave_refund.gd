## Each «Импульс» struck takes `wave_refund/each` s off the recharge, `wave_refund/most` a shot at the
## most (rules §8яяг). White sparks fly from the struck to the drum.
extends PassiveEffect

const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"wave_refund/each": 0.6,
	&"wave_refund/each_l2": 0.7,
	&"wave_refund/each_l3": 0.8,
	&"wave_refund/most": 2.4,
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
	var due := minf(tune(&"wave_refund/each"), tune(&"wave_refund/most") - _paid)
	if due <= 0.0:
		return
	if _paid <= 0.0:
		CHARGE_LOOK.flash(port.hero)
	_paid += due
	port.cut_cooldown(due)
	CHARGE_LOOK.fly(port.room(), enemy.global_position, port.hero)
