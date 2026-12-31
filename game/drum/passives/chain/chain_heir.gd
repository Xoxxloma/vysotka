## A weakened one dead by the hero leaves his charge to the nearest (rules §8яяг): the `chain_heir/most` enemies nearest him
## within `chain_heir/reach` m take `chain_heir/damage` each and are stunned for `chain_heir/stun` s, no oftener than every
## `chain_heir/every` s. Dead by the bolt itself, his heirs are stunned by that shot: the longer of its stuns holds
## (shot_stuns.gd). One nothing stuns takes the damage alone; whom this very blow killed leaves nothing (PassiveEffect.hear).
extends PassiveEffect

const NEAR := preload("res://drum/near.gd")
const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_heir/damage": 14.0,
	&"chain_heir/damage_l2": 18.0,
	&"chain_heir/damage_l3": 23.0,
	&"chain_heir/stun": 1.0,
	&"chain_heir/reach": 6.0,
	&"chain_heir/most": 2.0,
	&"chain_heir/every": 0.5,
}
const SOUND := &"shock_hit"
const BOLT_SEC := 0.3
const BOLT_HIGH := 1.0

var _rest: float = 0.0
## The chamber's last shot: a death by its blow is of that shot.
var _shot: Shot


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.KILL, _on_kill, true)


func advance(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)


func shot_started(shot: Shot) -> void:
	_shot = shot


func _on_kill(dead: Actor, hit: HitInfo) -> void:
	if _rest > 0.0:
		return
	var shot := port.shot_of(chamber)
	var heirs := _heirs_of(dead, shot.lengthened(tune(&"chain_heir/reach")))
	if heirs.is_empty():
		return
	_rest = tune(&"chain_heir/every")
	var bolt := _shot if hit.tag == chamber else null
	var at := Shot.flat(dead.global_position)
	Events.sfx.emit(SOUND, heirs[0].global_position)
	for heir in heirs:
		var to := Shot.flat(heir.global_position)
		ChamberFx.discharge(port.room(), at, to, BOLT_SEC, BOLT_HIGH)
		strike(heir, tune(&"chain_heir/damage"), (to - at).normalized(), 0.0, shot)
		if port.stun(heir, tune(&"chain_heir/stun"), bolt):
			CRACKLE.over(heir as Enemy, tune(&"chain_heir/stun"))


## Whom the charge of `dead` goes to: the nearest within `reach` m of him, `chain_heir/most` at most.
func _heirs_of(dead: Actor, reach: float) -> Array[Actor]:
	var others := port.targets().filter(func(enemy: Actor) -> bool: return enemy != dead)
	return NEAR.several(others, dead.global_position, reach, roundi(tune(&"chain_heir/most")))
