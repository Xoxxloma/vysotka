## The queue's deal (§8ш.3): a place in it bought - a random upgrade, shown
## on its card. Short of the price it is given on trust: a wave more in the next fighting room.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/queue/price": 40.0,
	## The waves more a place on trust costs.
	&"event/queue/waves": 1.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [_trust_row(&"opt_1", roundi(tuned(&"event/queue/price")))]


func take(_choice: StringName, deal: EventDeal) -> void:
	_pay_or_owe(roundi(tuned(&"event/queue/price")), roundi(tuned(&"event/queue/waves")), deal)
	var ids := Upgrades.draw(port.run.upgrades, port.upgrade_rng(), port.perks, Styles.held_back(port.run, true))
	if ids.is_empty():
		return
	port.grant_upgrade(ids[0])
	deal.upgrade = ids[0]
	port.show_card(ids[0])
