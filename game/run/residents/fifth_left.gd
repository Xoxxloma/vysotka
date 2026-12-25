## The Fifth from the Left's deal (§8ш.9): the step between «one» and «two» - a dash more till the tier's end, the most
## of the hero's health down to the run's. With the most dashes he may have (Hero.dashes_full) they come back sooner.
extends ResidentDeal

const COOLDOWN := &"player/dash_cooldown"
const TUNING: Dictionary[StringName, float] = {
	&"event/fifth_left/dashes": 1.0,
	&"event/fifth_left/sooner": 0.3,
	&"event/fifth_left/hp_max": 10.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var health := roundi(tuned(&"event/fifth_left/hp_max"))
	if Hero.dashes_full():
		return [row(&"opt_1", {"cut": Strings.percent(tuned(&"event/fifth_left/sooner")), "health": health}, true, "OPT_1_FULL")]
	return [row(&"opt_1", {"dashes": roundi(tuned(&"event/fifth_left/dashes")), "health": health})]


func take(_choice: StringName, deal: EventDeal) -> void:
	if Hero.dashes_full():
		knob(COOLDOWN, Tuning.Op.MUL, maxf(1.0 - tuned(&"event/fifth_left/sooner"), 0.1))
	else:
		knob(Hero.DASH_CHARGES, Tuning.Op.ADD, tuned(&"event/fifth_left/dashes"))
	last_till_tier_end()
	port.run.max_hp -= tuned(&"event/fifth_left/hp_max")
	port.apply_rewards()
	deal.hp_max = -tuned(&"event/fifth_left/hp_max")
