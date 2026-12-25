## The snitch's deals (§8ш.3): his whisper bought - the next elite with no shield; or let him report - scrap, and a
## wave more in the next fighting room.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/snitch/price": 20.0,
	&"event/snitch/reward": 30.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var price := roundi(tuned(&"event/snitch/price"))
	return [row(&"opt_1", {"price": price}, port.run.scrap >= price), row(&"opt_2", {"scrap": roundi(tuned(&"event/snitch/reward"))})]


func take(choice: StringName, deal: EventDeal) -> void:
	if choice == &"opt_1":
		pay_scrap(roundi(tuned(&"event/snitch/price")), deal)
		port.run.bare_elites += 1
	else:
		give_scrap(roundi(tuned(&"event/snitch/reward")), deal)
		port.run.extra_waves += 1
