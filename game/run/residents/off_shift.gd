## The off-shift fixer's deals (§8ш.3, §8ш.6): the drum's chambers reordered for free in his room; or health for the
## fists stronger to the tier's end, within the fists' cap; with the fists at it - scrap for
## the modules' damage as long.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/off_shift/hp": 20.0,
	&"event/off_shift/fists": 10.0,
	## The drum's modules hit this share harder with the fists at their cap; its price in scrap.
	&"event/off_shift/drum": 0.1,
	&"event/off_shift/drum_price": 40.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var reorder := row(&"opt_1", {}, port.drum != null and port.drum.is_enabled())
	var gain := _gain()
	if gain <= 0.0001:
		return [reorder, scrap_row(&"opt_2", roundi(tuned(&"event/off_shift/drum_price")), {"damage": Strings.percent(tuned(&"event/off_shift/drum"))}, "DRUM")]
	return [reorder, row(&"opt_2", {"health": roundi(tuned(&"event/off_shift/hp")), "damage": roundi(gain * 100.0)})]


func take(choice: StringName, deal: EventDeal) -> void:
	if choice == &"opt_1":
		port.set_free_reorder(true)
		return
	var gain := _gain()
	if gain <= 0.0001:
		pay_scrap(roundi(tuned(&"event/off_shift/drum_price")), deal)
		knob(MODULE_DAMAGE, Tuning.Op.MUL, 1.0 + tuned(&"event/off_shift/drum"))
		last_till_tier_end()
		return
	pay_hp(tuned(&"event/off_shift/hp"), deal)
	port.run.punch_tier += gain
	deal.fists = gain
	port.apply_rewards()


func left() -> void:
	port.set_free_reorder(false)


## What the fists gain (a share): the deal's, no more than the cap leaves them (TierRewards.punch_cap).
func _gain() -> float:
	return minf(maxf(TierRewards.punch_cap() - port.run.punch_tier, 0.0), tuned(&"event/off_shift/fists") / 100.0)
