## The Accountant's deal (§8ш.10): a module of the drum handed over, any one - its level gone with it, its chamber
## empty; for it another module a level up. Two choices in a row; the drum changes after the second alone, so a deal cut
## short takes nothing. With no such pair - a module out of the drum for a new one of a choice.
extends ResidentDeal

const LEVELS := preload("res://drum/module_levels.gd")
const TUNING: Dictionary[StringName, float] = {
	## The new modules to choose from when none of the drum's may grow.
	&"event/chip_keeper/choice": 3.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if _for_her().is_empty():
		return [row(&"opt_1", {"choice": roundi(tuned(&"event/chip_keeper/choice"))}, port.drum != null, "NEW")]
	return [row(&"opt_1", {})]


func take(_choice: StringName, _deal: EventDeal) -> void:
	if _for_her().is_empty():
		offer_exchange(roundi(tuned(&"event/chip_keeper/choice")))
		return
	var cards: Array[Dictionary] = []
	for id in _for_her():
		cards.append(_module_card(id))
	port.choose(cards, _ask_raise, words("OPT_1_GIVE"))


## `given` chosen to go: which of the others grows.
func _ask_raise(given: StringName) -> void:
	var cards: Array[Dictionary] = []
	for id in _raisable(given):
		cards.append(_module_card(id, true))
	port.choose(cards, _swap.bind(given), words("OPT_1_RAISE"))


## `raised` a level up, `given` out of its chamber (the exchange tells the drum changed, the rise with it).
func _swap(raised: StringName, given: StringName) -> void:
	var drum := port.drum.drum
	drum.raise_level(raised, LEVELS.cap(raised))
	for chamber in drum.chamber_count():
		if drum.module_at(chamber) == given:
			port.drum.exchange(chamber, Drum.EMPTY)
			break
	var deal := picked()
	deal.given_up = given
	deal.gift = raised
	port.told(deal)


## The modules she takes: without one there is another to raise and another that fires. The trophies are in no chamber.
func _for_her() -> Array[StringName]:
	var out: Array[StringName] = []
	if port.drum == null or not port.drum.is_enabled():
		return out
	var drum := port.drum.drum
	var firing := WHEEL.firing(drum).map(drum.module_at)
	for id in drum.module_ids():
		if firing.any(func(other: StringName) -> bool: return other != id) and not _raisable(id).is_empty():
			out.append(id)
	return out


## The drum's modules below their ceiling, `given` not among them.
func _raisable(given: StringName) -> Array[StringName]:
	var drum := port.drum.drum
	return drum.module_ids().filter(func(id: StringName) -> bool: return id != given and LEVELS.can_raise(drum, id))
