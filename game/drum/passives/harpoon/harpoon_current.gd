## «Гарпун»'s cable is live (rules §8яяг): the hooked one brought before the hero, the hero come to it, or fallen of the
## bite - everyone within `harpoon_current/reach` m of it is stunned for `harpoon_current/stun` s, one nothing stuns
## takes `harpoon_current/damage`; once a shot.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_current/reach": 4.0,
	&"harpoon_current/stun": 1.2,
	&"harpoon_current/damage": 12.0,
}
const SOUND := &"bolt_shot"
const BOLT_SEC := 0.3
const BOLT_HIGH := 1.0
const RING_SEC := 0.35

## The room's shots that have gone off already: a shot's second hook may come after the repeat's first.
var _spent: Dictionary[Shot, bool] = {}


func _init() -> void:
	tuning = TUNING


func room_started() -> void:
	_spent.clear()


func shot_told(shot: Shot, word: StringName, at: Vector3, enemy: Actor) -> void:
	if _spent.has(shot) or (word == HARPOON.HOOKED and not enemy.health.is_dead()):
		return
	_spent[shot] = true
	var reach := shot.lengthened(tune(&"harpoon_current/reach"))
	Events.sfx.emit(SOUND, Vector3.INF)
	shot.traces.ring(at, reach, ChamberFx.FLASH_WHITE, RING_SEC, 0.3)
	ChamberFx.discharge(shot.stage, Shot.flat(port.hero.global_position), at, BOLT_SEC, BOLT_HIGH)
	for struck in port.targets():
		var here := Shot.flat(struck.global_position)
		if here.distance_to(at) > reach + Shot.body_of(struck):
			continue
		if struck != enemy:
			ChamberFx.discharge(shot.stage, at, here, BOLT_SEC, BOLT_HIGH)
		port.stun(struck, tune(&"harpoon_current/stun"))
		if not struck.is_stunned():
			strike(struck, tune(&"harpoon_current/damage"), Vector3.ZERO, 0.0, shot)
