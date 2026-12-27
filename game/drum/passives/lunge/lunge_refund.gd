## «Стриж» killed with his flight, the lane or the landing (rules §8яяг): `lunge_refund/share` of the whole recharge
## given back, once a shot.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"lunge_refund/share": 0.5,
}

## The shot that has paid already.
var _paid: Shot


func _init() -> void:
	tuning = TUNING


func shot_hit(shot: Shot, _enemy: Actor, _amount: float, killed: bool) -> void:
	if not killed or shot == _paid:
		return
	_paid = shot
	port.refund(tune(&"lunge_refund/share"))
