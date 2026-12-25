## The Overtime Sleeper's deal (§8ш.9): a sleep in the next capsule - some health back, and the tier's alarm a rung up till
## the tier's end (the save's alarm stays).
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/overtime_sleeper/hp": 60.0,
	&"event/overtime_sleeper/alarm": 1.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [row(&"opt_1", {"health": roundi(tuned(&"event/overtime_sleeper/hp")), "alarm": roundi(tuned(&"event/overtime_sleeper/alarm"))})]


func take(_choice: StringName, deal: EventDeal) -> void:
	deal.hp_gained = port.heal(tuned(&"event/overtime_sleeper/hp"))
	shift_alarm(roundi(tuned(&"event/overtime_sleeper/alarm")), deal)
