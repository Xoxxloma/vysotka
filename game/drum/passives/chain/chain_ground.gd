## Whom the hero sends into a wall or into another earths a discharge (rules §8яяг): `chain_ground/damage` to him and to all
## within `chain_ground/radius` m of him, no push, no oftener than every `chain_ground/every` s. A boss, whom nothing sends
## anywhere, the strong strike earths.
extends PassiveEffect

const TUNING: Dictionary[StringName, float] = {
	&"chain_ground/damage": 15.0,
	&"chain_ground/damage_l2": 20.0,
	&"chain_ground/damage_l3": 25.0,
	&"chain_ground/radius": 3.0,
	&"chain_ground/every": 0.5,
}
const SOUND := &"shock_hit"
const BOLT_SEC := 0.25
const BOLT_HIGH := 0.9
const RING_SEC := 0.3

var _rest: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	hear(BuildWords.WALL, _earth)
	# A boss's stand-in for the wall: the row says WALL alone.
	follow(port.facts.strike_landed, _on_strike)


func advance(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)


func _on_strike(enemy: Actor, hit: HitInfo) -> void:
	if enemy.has_trait(Traits.DAZE_PROOF):
		_earth(enemy, hit)


func _earth(enemy: Actor, _hit: HitInfo) -> void:
	if _rest > 0.0:
		return
	_rest = tune(&"chain_ground/every")
	var at := Shot.flat(enemy.global_position)
	var shot := port.shot_of(chamber)
	var radius := shot.lengthened(tune(&"chain_ground/radius"))
	shot.traces.ring(at, radius, ChamberFx.FLASH_WHITE, RING_SEC, 0.3)
	ChamberFx.flash(port.room(), at, ChamberFx.FLASH_WHITE, 4.0, 0.15, radius * 1.5)
	Events.sfx.emit(SOUND, enemy.global_position)
	for near in port.targets():
		var here := Shot.flat(near.global_position)
		if here.distance_to(at) > radius:
			continue
		if near != enemy:
			ChamberFx.discharge(port.room(), at, here, BOLT_SEC, BOLT_HIGH)
		strike(near, tune(&"chain_ground/damage"), Vector3.ZERO, 0.0, shot)
