## The queue's deal (§8ш.3): a place in it bought - a random upgrade, shown on its card.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/queue/price": 40.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var price := roundi(tuned(&"event/queue/price"))
	return [row(&"opt_1", {"price": price}, port.run.scrap >= price)]


func take(_choice: StringName, deal: EventDeal) -> void:
	pay_scrap(roundi(tuned(&"event/queue/price")), deal)
	var ids := Upgrades.draw(port.run.upgrades, port.upgrade_rng(), port.perks, Styles.held_back(port.run, true))
	if ids.is_empty():
		return
	port.grant_upgrade(ids[0])
	deal.upgrade = ids[0]
	port.show_card(ids[0])
