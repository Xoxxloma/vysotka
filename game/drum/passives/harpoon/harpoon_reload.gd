## «Гарпун» caught somebody, whoever it is - `harpoon_reload/cut` s off the recharge (rules §8яяг), once a shot; a repeat
## («Дублёр») is a shot of its own.
extends PassiveEffect

const HARPOON := preload("res://drum/effects/harpoon.gd")
const CHARGE_LOOK := preload("res://drum/passives/charge_look.gd")
const TUNING: Dictionary[StringName, float] = {
	&"harpoon_reload/cut": 0.8,
	&"harpoon_reload/cut_l2": 1.0,
	&"harpoon_reload/cut_l3": 1.2,
}

## The room's shots that have paid already: a shot's second hook may come after the repeat's first.
var _paid: Dictionary[Shot, bool] = {}


func _init() -> void:
	tuning = TUNING


func room_started() -> void:
	_paid.clear()


func shot_told(shot: Shot, word: StringName, _at: Vector3, _enemy: Actor) -> void:
	if word != HARPOON.HOOKED or _paid.has(shot):
		return
	_paid[shot] = true
	if port.cut_cooldown(tune(&"harpoon_reload/cut")) > 0.0:
		CHARGE_LOOK.flash(port.hero)
