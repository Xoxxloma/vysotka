## «Стриж» killed with his flight, the lane or the landing (rules §8яяг): `lunge_refund/share` of the whole recharge
## given back, once a shot.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"lunge_refund/share": 0.4,
	&"lunge_refund/share_l2": 0.48,
	&"lunge_refund/share_l3": 0.56,
}

## The shot under way has paid.
var _paid: bool = false


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_kill)


func shot_started(_shot: Shot) -> void:
	_paid = false


func _on_kill(_enemy: Actor, hit: HitInfo) -> void:
	if hit.tag == chamber and not _paid:
		_paid = true
		port.refund(tune(&"lunge_refund/share"))
