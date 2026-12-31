## «Штурмовщина» (rules §8яф.13, the Brigade's, a branch of the strong strike): the strike deals `per` more of its damage
## for each living enemy within `radius` of the hero as it comes out, `most` at most - to everyone its arc takes. A
## boss is one enemy, however many bodies are his; phantoms are none. What counts by the strike's damage («Таран-привод»'s
## far blow, «Литавры»'s ring) grows with it by its own share.
extends TrophyEffect

const TUNING: Dictionary[StringName, float] = {
	&"trophy/rush_work/per": 0.2,
	&"trophy/rush_work/most": 0.6,
	&"trophy/rush_work/radius": 4.0,
}

## The share in the strike coming out now, not told of yet.
var _share: float = 0.0


func _init() -> void:
	tuning = TUNING


func listen() -> void:
	if port.strike != null:
		port.strike.give(id, _on_blow)
	Events.enemy_hit.connect(_on_enemy_hit)


func stop() -> void:
	if is_instance_valid(port.strike):
		port.strike.take(id)


## What the strike's blow asks (Strike.give).
func _on_blow() -> float:
	_share = 0.0
	if held():
		_share = clampf(tune(&"trophy/rush_work/per") * near(), 0.0, maxf(tune(&"trophy/rush_work/most"), 0.0))
	return _share


## The record's word of it: once a strike that landed with a share in it, not once an enemy.
func _on_enemy_hit(_enemy: Actor, hit: HitInfo) -> void:
	if _share > 0.0 and port.by_hero(hit) and hit.tag == HitInfo.TAG_STRIKE:
		_share = 0.0
		Events.trophy_worked.emit(id, PROC, 1.0)


## How many stand near him now, measured to the body: whomever the strike reaches is among them.
func near() -> int:
	var count := 0
	var boss_near := 0
	var radius := tune(&"trophy/rush_work/radius")
	for enemy in port.targets():
		if Phantom.is_phantom(enemy) or Flat.distance(enemy.global_position, port.hero.global_position) > radius + Shot.body_of(enemy):
			continue
		if enemy.has_trait(Traits.BOSS_BODY):
			boss_near = 1
		else:
			count += 1
	return count + boss_near
