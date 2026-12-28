## A weakened one dead by the hero leaves his charge to the nearest (rules §8яяг): the `chain_heir/most` enemies nearest him
## within `chain_heir/reach` m take `chain_heir/damage` each and are stunned for `chain_heir/stun` s, no oftener than every
## `chain_heir/every` s. One nothing stuns takes the damage alone; whom this very blow killed leaves nothing
## (PassiveEffect.hear).
extends PassiveEffect

const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_heir/damage": 15.0,
	&"chain_heir/damage_l2": 20.0,
	&"chain_heir/damage_l3": 25.0,
	&"chain_heir/stun": 1.0,
	&"chain_heir/reach": 6.0,
	&"chain_heir/most": 2.0,
	&"chain_heir/every": 0.5,
}
const SOUND := &"shock_hit"
const BOLT_SEC := 0.3
const BOLT_HIGH := 1.0

var _rest: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_kill, true)


func advance(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)


func _on_kill(dead: Actor, _hit: HitInfo) -> void:
	if _rest > 0.0:
		return
	var shot := port.shot_of(chamber)
	var heirs := _heirs_of(dead, shot.lengthened(tune(&"chain_heir/reach")))
	if heirs.is_empty():
		return
	_rest = tune(&"chain_heir/every")
	var at := Shot.flat(dead.global_position)
	Events.sfx.emit(SOUND, heirs[0].global_position)
	for heir in heirs:
		var to := Shot.flat(heir.global_position)
		ChamberFx.discharge(port.room(), at, to, BOLT_SEC, BOLT_HIGH)
		strike(heir, tune(&"chain_heir/damage"), (to - at).normalized(), 0.0, shot)
		if port.stun(heir, tune(&"chain_heir/stun")):
			CRACKLE.over(heir as Enemy, tune(&"chain_heir/stun"))


## Whom the charge of `dead` goes to: the nearest within `reach` m of him, `chain_heir/most` at most.
func _heirs_of(dead: Actor, reach: float) -> Array[Actor]:
	var gap := func(enemy: Actor) -> float: return Flat.distance(enemy.global_position, dead.global_position)
	var near := port.targets().filter(func(enemy: Actor) -> bool: return enemy != dead and gap.call(enemy) <= reach)
	near.sort_custom(func(a: Actor, b: Actor) -> bool: return gap.call(a) < gap.call(b))
	return near.slice(0, roundi(tune(&"chain_heir/most")))
