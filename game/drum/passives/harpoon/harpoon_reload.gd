## The one «Гарпун» bit is dead within `harpoon_reload/window` s, of anything - `harpoon_reload/share` of the recharge comes
## back (rules §8яяг), no oftener than every `harpoon_reload/every` s. A boss hooked takes `harpoon_reload/boss` s off it.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_reload/share": 0.7,
	&"harpoon_reload/window": 3.0,
	&"harpoon_reload/every": 8.0,
	&"harpoon_reload/every_l2": 7.0,
	&"harpoon_reload/every_l3": 6.0,
	&"harpoon_reload/boss": 0.5,
	&"harpoon_reload/boss_l2": 0.65,
	&"harpoon_reload/boss_l3": 0.8,
}

## The bitten ones (instance id) -> the seconds left to them to die in.
var _bitten: Dictionary[int, float] = {}
## Seconds till a death may pay again.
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
		_pay()
		return
	_bitten[enemy.get_instance_id()] = tune(&"harpoon_reload/window")
	if enemy.has_trait(Traits.BOSS_BODY) and port.cut_cooldown(tune(&"harpoon_reload/boss")) > 0.0:
		CHARGE_LOOK.flash(port.hero)


func _on_killed(enemy: Actor, _hit: HitInfo) -> void:
	if _bitten.erase(enemy.get_instance_id()):
		_pay()


## A charged drum waits: the next death may still pay.
func _pay() -> void:
	if _rest > 0.0 or port.cooldown_left() <= 0.0:
		return
	_rest = tune(&"harpoon_reload/every")
	port.refund(tune(&"harpoon_reload/share"))
	CHARGE_LOOK.flash(port.hero)
