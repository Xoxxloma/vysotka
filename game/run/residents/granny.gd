## The granny's deal (§8ш.3): Captcha held - health for a choice of upgrades.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/granny/hp": 25.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	# The choice as many as it really is («Выбор из четырёх», §8у.13).
	return [row(&"opt_1", {"health": roundi(tuned(&"event/granny/hp")), "choice": Upgrades.choice_size()})]


func take(_choice: StringName, deal: EventDeal) -> void:
	pay_hp(tuned(&"event/granny/hp"), deal)
	port.offer_upgrades(Styles.draw_upgrades(port.run, port.upgrade_rng(), port.perks))
