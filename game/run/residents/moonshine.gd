## The moonshiner's deal (§8ш.3, §8яу.64): his drink - health for psychosis; the hero all but whole - a swap of an
## upgrade in its place (§8л.13).
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/moonshine/heal": 40.0,
	&"event/moonshine/psychosis": 15.0,
	## The hero's health this share of its most or more - he swaps an upgrade instead of healing.
	&"event/moonshine/swap_from": 0.9,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if _swaps():
		return [row(&"opt_2", {})]
	return [row(&"opt_1", {"health": roundi(tuned(&"event/moonshine/heal")), "psychosis": roundi(tuned(&"event/moonshine/psychosis"))})]


func take(choice: StringName, deal: EventDeal) -> void:
	if choice == &"opt_2":
		deal.swap = true
		port.open_swap()
		return
	deal.hp_gained = port.heal(tuned(&"event/moonshine/heal"))
	psychosis(tuned(&"event/moonshine/psychosis"), deal)


## The hero whole enough to swap, an upgrade taken to give up.
func _swaps() -> bool:
	var health := port.health
	if health == null or health.max_hp <= 0.0 or port.swap_choices().is_empty():
		return false
	return health.hp >= health.max_hp * tuned(&"event/moonshine/swap_from") - 0.001
