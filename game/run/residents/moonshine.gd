## The moonshiner's deal (§8ш.3, §8яу.64): his drink - health for psychosis; the hero all but whole - a swap of an
## upgrade in its place (§8л.13), with none taken yet the most of his health up.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/moonshine/heal": 40.0,
	&"event/moonshine/psychosis": 15.0,
	## The hero's health this share of its most or more - he swaps an upgrade instead of healing.
	&"event/moonshine/swap_from": 0.9,
	## The most of the health up by this for one with no upgrade to swap.
	&"event/moonshine/hp_max": 10.0,
}
## Row.instead of the swap: his words before it are of the swap, the row itself its ordinary one.
const SWAP := "SWAP"


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if _swaps():
		var swap := row(&"opt_2", {})
		swap.instead = SWAP
		return [swap]
	if _hale():
		return [row(&"opt_1", {"health": roundi(tuned(&"event/moonshine/hp_max")), "psychosis": roundi(tuned(&"event/moonshine/psychosis"))}, true, "MAX")]
	return [row(&"opt_1", {"health": roundi(tuned(&"event/moonshine/heal")), "psychosis": roundi(tuned(&"event/moonshine/psychosis"))})]


func take(choice: StringName, deal: EventDeal) -> void:
	if choice == &"opt_2":
		deal.swap = true
		port.open_swap()
		return
	if _hale():
		raise_health(tuned(&"event/moonshine/hp_max"), deal)
	else:
		deal.hp_gained = port.heal(tuned(&"event/moonshine/heal"))
	psychosis(tuned(&"event/moonshine/psychosis"), deal)


## The hero whole enough to swap, an upgrade taken to give up.
func _swaps() -> bool:
	return _hale() and not port.swap_choices().is_empty()


func _hale() -> bool:
	return hale(tuned(&"event/moonshine/swap_from"))
