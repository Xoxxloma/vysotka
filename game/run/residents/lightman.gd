## The Lightman's deal (§8ш.9): the beam the house finds the hero by led away for scrap - the tier's alarm a rung down
## till the tier's end (the save's alarm stays), never under none. He takes what
## scrap there is.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/lightman/price": 40.0,
	&"event/lightman/alarm": 1.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [scrap_row(&"opt_1", roundi(tuned(&"event/lightman/price")), {"alarm": roundi(tuned(&"event/lightman/alarm"))})]


func take(_choice: StringName, deal: EventDeal) -> void:
	pay_scrap(roundi(tuned(&"event/lightman/price")), deal)
	shift_alarm(-roundi(tuned(&"event/lightman/alarm")), deal)
