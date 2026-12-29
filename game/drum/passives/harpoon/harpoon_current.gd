## «Гарпун»'s cable is live (rules §8яяг): the hooked one brought before the hero, the hero come to it, or fallen of the
## bite - everyone within `harpoon_current/reach` m of it takes `harpoon_current/damage`, a boss and an elite
## `harpoon_current/heavy`, and is stunned for `harpoon_current/stun` s; once a shot.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_current/reach": 4.0,
	&"harpoon_current/stun": 1.2,
	&"harpoon_current/stun_l2": 1.4,
	&"harpoon_current/stun_l3": 1.6,
	&"harpoon_current/damage": 8.0,
	&"harpoon_current/damage_l2": 12.0,
	&"harpoon_current/damage_l3": 16.0,
	&"harpoon_current/heavy": 12.0,
	&"harpoon_current/heavy_l2": 18.0,
	&"harpoon_current/heavy_l3": 24.0,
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
	var brought := word == HARPOON.PULLED or word == HARPOON.MET or (word == HARPOON.HOOKED and enemy.health.is_dead())
	if not brought or _spent.has(shot):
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
		port.stun(struck, tune(&"harpoon_current/stun"), shot)
		var heavy := struck.is_elite or struck.has_trait(Traits.BOSS_BODY)
		strike(struck, tune(&"harpoon_current/heavy" if heavy else &"harpoon_current/damage"), Vector3.ZERO, 0.0, shot)
