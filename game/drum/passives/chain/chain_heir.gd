## A weakened one dead by the hero leaves his charge to the nearest (rules §8яяг): the enemy within `chain_heir/reach` m of
## him takes `chain_heir/damage` and is stunned for `chain_heir/stun` s, no oftener than every `chain_heir/every` s. One
## nothing stuns takes the damage alone; whom this very blow killed leaves nothing (PassiveEffect.hear).
extends PassiveEffect

const CRACKLE := preload("res://drum/passives/crackle_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"chain_heir/damage": 15.0,
	&"chain_heir/damage_l2": 20.0,
	&"chain_heir/damage_l3": 25.0,
	&"chain_heir/stun": 1.0,
	&"chain_heir/reach": 6.0,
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
	var at := Shot.flat(dead.global_position)
	var heir: Actor = null
	var shot := port.shot_of(chamber)
	var best := shot.lengthened(tune(&"chain_heir/reach"))
	for enemy in port.targets():
		var distance := Shot.flat(enemy.global_position).distance_to(at)
		if enemy != dead and distance <= best:
			best = distance
			heir = enemy
	if heir == null:
		return
	_rest = tune(&"chain_heir/every")
	var to := Shot.flat(heir.global_position)
	ChamberFx.discharge(port.room(), at, to, BOLT_SEC, BOLT_HIGH)
	Events.sfx.emit(SOUND, heir.global_position)
	strike(heir, tune(&"chain_heir/damage"), (to - at).normalized(), 0.0, shot)
	if port.stun(heir, tune(&"chain_heir/stun")):
		CRACKLE.over(heir as Enemy, tune(&"chain_heir/stun"))
