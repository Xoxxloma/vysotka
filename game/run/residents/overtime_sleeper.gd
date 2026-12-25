## The Overtime Sleeper's deal (§8ш.9): a sleep in the next capsule - a share of the most of the health back, and the tier's alarm a rung up till
## the tier's end (the save's alarm stays); the hero all but whole sleeps ahead - the most of his health up.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/overtime_sleeper/hp_share": 0.5,
	&"event/overtime_sleeper/alarm": 1.0,
	## The hero's health this share of its most or more - the most of it up by hp_max instead of a sleep's healing.
	&"event/overtime_sleeper/full_from": 0.9,
	&"event/overtime_sleeper/hp_max": 25.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if hale(tuned(&"event/overtime_sleeper/full_from")):
		return [row(&"opt_1", {"health": roundi(tuned(&"event/overtime_sleeper/hp_max")), "alarm": roundi(tuned(&"event/overtime_sleeper/alarm"))}, true, "MAX")]
	return [row(&"opt_1", {"health": roundi(tuned(&"event/overtime_sleeper/hp_share") * 100.0), "alarm": roundi(tuned(&"event/overtime_sleeper/alarm"))})]


func take(_choice: StringName, deal: EventDeal) -> void:
	if hale(tuned(&"event/overtime_sleeper/full_from")):
		raise_health(tuned(&"event/overtime_sleeper/hp_max"), deal)
	elif port.health != null:
		deal.hp_gained = port.heal(port.health.max_hp * tuned(&"event/overtime_sleeper/hp_share"))
	shift_alarm(roundi(tuned(&"event/overtime_sleeper/alarm")), deal)
