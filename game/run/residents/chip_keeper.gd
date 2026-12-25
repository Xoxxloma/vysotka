## The Chip Keeper's deal (§8ш.9): one of the upgrades taken given up for good, by choice - scrap for it, and psychosis
## down to the cobalt (the floor itself stays).
extends ResidentDeal

const SHUFFLE := preload("res://core/shuffle.gd")
const TUNING: Dictionary[StringName, float] = {
	&"event/chip_keeper/scrap": 50.0,
	## The upgrades she would take, at most.
	&"event/chip_keeper/choice": 4.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if port.swap_choices().is_empty():
		return [row(&"opt_1", {}, false, "OPT_1_NONE")]
	return [row(&"opt_1", {"scrap": roundi(tuned(&"event/chip_keeper/scrap"))})]


func take(_choice: StringName, _deal: EventDeal) -> void:
	var ids := port.swap_choices()
	SHUFFLE.in_place(ids, port.upgrade_rng())
	ids.resize(mini(ids.size(), maxi(roundi(tuned(&"event/chip_keeper/choice")), 1)))
	var cards: Array[Dictionary] = []
	for id in ids:
		cards.append(Upgrades.card(port.run, id))
	port.choose(cards, _hand_over)


func _hand_over(id: StringName) -> void:
	var deal := picked()
	port.give_up_upgrade(id)
	deal.given_up = id
	give_scrap(roundi(tuned(&"event/chip_keeper/scrap")), deal)
	psychosis(-Psychosis.MAX, deal)
	port.told(deal)
