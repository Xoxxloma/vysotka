## The Lightman's deal (§8ш.9): the beam the house finds the hero by led away for scrap - the tier's alarm a rung down
## till the tier's end (the save's alarm stays), never under none.
extends ResidentDeal

const ALARM := preload("res://run/alarm.gd")
const TUNING: Dictionary[StringName, float] = {
	&"event/lightman/price": 40.0,
	&"event/lightman/alarm": 1.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if ALARM.rungs(port.run, port.plan.added_decrees()) <= 0:
		return [row(&"opt_1", {}, false, "OPT_1_NONE")]
	var price := roundi(tuned(&"event/lightman/price"))
	return [row(&"opt_1", {"price": price, "alarm": roundi(tuned(&"event/lightman/alarm"))}, port.run.scrap >= price)]


func take(_choice: StringName, deal: EventDeal) -> void:
	pay_scrap(roundi(tuned(&"event/lightman/price")), deal)
	shift_alarm(-roundi(tuned(&"event/lightman/alarm")), deal)
