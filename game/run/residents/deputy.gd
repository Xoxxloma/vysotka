## The Deputy's deal (§8ш.9): a copy taken in the scanner's ring - one of the upgrades taken a level up, by choice, for
## cobalt in the blood (the floor of psychosis); none of them to raise - another's copy, a choice of new upgrades.
extends ResidentDeal

const SHUFFLE := preload("res://core/shuffle.gd")
const TUNING: Dictionary[StringName, float] = {
	&"event/deputy/floor": 20.0,
	## The upgrades he shows to choose from, at most.
	&"event/deputy/choice": 4.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if _raisable().is_empty():
		return [row(&"opt_1", {"choice": Upgrades.choice_size(), "floor": roundi(_cobalt())}, true, "NEW")]
	return [row(&"opt_1", {"floor": roundi(_cobalt())})]


func take(_choice: StringName, deal: EventDeal) -> void:
	var ids := _raisable()
	if ids.is_empty():
		_poison(deal)
		port.offer_upgrades(Styles.draw_upgrades(port.run, port.upgrade_rng(), port.perks))
		return
	SHUFFLE.in_place(ids, port.upgrade_rng())
	ids.resize(mini(ids.size(), maxi(roundi(tuned(&"event/deputy/choice")), 1)))
	# Each card as it will be: its level now and the next one.
	var next := {}
	for id in ids:
		next[id] = port.run.card_level(id) + 1
	Upgrades.offer_levels(port.run, next)
	var cards: Array[Dictionary] = []
	for id in ids:
		var card := Upgrades.card(port.run, id)
		NOW_THEN.put(card, NOW_THEN.taken(id, port.run, port.drum.drum if port.drum != null else null))
		cards.append(card)
	Upgrades.offer_levels(port.run, {})
	port.choose(cards, _raise)


func _raise(id: StringName) -> void:
	var deal := picked()
	port.grant_upgrade(id)
	deal.upgrade = id
	_poison(deal)
	port.told(deal)


## His price, into the blood.
func _poison(deal: EventDeal) -> void:
	if port.drum != null:
		var before := port.drum.psychosis_floor()
		deal.cobalt = port.drum.raise_floor_to(before + _cobalt()) - before


## The cobalt he takes: event/deputy/floor, no more than there is room for under the floor's most (§8яу.8).
func _cobalt() -> float:
	var price := tuned(&"event/deputy/floor")
	if port.drum == null:
		return price
	return clampf(PsychosisLoop.tuned(&"psychosis/floor_max") - port.drum.psychosis_floor(), 0.0, price)


## The upgrades taken that may still grow in this run.
func _raisable() -> Array[StringName]:
	return port.swap_choices().filter(func(id: StringName) -> bool:
		return Upgrades.LEVELS.has_levels(id) and port.run.card_level(id) < Upgrades.LEVELS.cap(id))
