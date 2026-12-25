## The Fifth from the Left's deal (§8ш.9): the step between «one» and «two» - a dash more till the tier's end, the most
## of the hero's health down to the run's.
extends ResidentDeal

const DASHES := &"player/dash_charges"
const TUNING: Dictionary[StringName, float] = {
	&"event/fifth_left/dashes": 1.0,
	&"event/fifth_left/hp_max": 10.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [row(&"opt_1", {"dashes": roundi(tuned(&"event/fifth_left/dashes")), "health": roundi(tuned(&"event/fifth_left/hp_max"))})]


func take(_choice: StringName, deal: EventDeal) -> void:
	knob(DASHES, Tuning.Op.ADD, tuned(&"event/fifth_left/dashes"))
	last_till_tier_end()
	port.run.max_hp -= tuned(&"event/fifth_left/hp_max")
	port.apply_rewards()
	deal.hp_max = -tuned(&"event/fifth_left/hp_max")
