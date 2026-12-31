## «Гиперболоид» through two or more gives `rail_refund/two` s of the recharge back (rules §8яяг), once a shot.
extends PassiveEffect

const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"rail_refund/two": 1.0,
	&"rail_refund/two_l2": 1.25,
	&"rail_refund/two_l3": 1.5,
}

## The shots that have paid: a standing beam and its repeat strike in turns.
var _paid: Dictionary[Shot, bool] = {}


func _init() -> void:
	tuning = TUNING


func room_started() -> void:
	_paid.clear()


func shot_ended(shot: Shot, _at: Vector3) -> void:
	_paid.erase(shot)


func shot_hit(shot: Shot, _enemy: Actor, _amount: float, _killed: bool) -> void:
	if shot.struck_ids.size() < 2 or _paid.has(shot):
		return
	_paid[shot] = true
	port.cut_cooldown(tune(&"rail_refund/two"))
	CHARGE_LOOK.flash(port.hero)
