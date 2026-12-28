## The one «Гарпун» bit is dead within `harpoon_reload/window` s, of anything - the recharge comes back, as much of
## it as a passive may give (rules §8яяг; `passive/refund_most`); no oftener than every `harpoon_reload/every` s.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_reload/window": 3.0,
	&"harpoon_reload/every": 5.0,
}

## The bitten ones (instance id) -> the seconds left to them to die in.
var _bitten: Dictionary[int, float] = {}
## Seconds till it may charge again.
var _rest: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_killed)


func advance(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	for bitten: int in _bitten.keys():
		_bitten[bitten] -= delta
		if _bitten[bitten] <= 0.0:
			_bitten.erase(bitten)


func shot_told(_shot: Shot, word: StringName, _at: Vector3, enemy: Actor) -> void:
	if word != HARPOON.HOOKED:
		return
	if enemy.health.is_dead():
		_charge()
	else:
		_bitten[enemy.get_instance_id()] = tune(&"harpoon_reload/window")


func _on_killed(enemy: Actor, _hit: HitInfo) -> void:
	if _bitten.erase(enemy.get_instance_id()):
		_charge()


## A charged drum waits: the next death may still pay.
func _charge() -> void:
	if _rest > 0.0 or port.cooldown_left() <= 0.0:
		return
	_rest = tune(&"harpoon_reload/every")
	port.refund(1.0)
	CHARGE_LOOK.flash(port.hero)
