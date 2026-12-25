## The storekeeper's deal (§8ш.3): an augmentation of the drum given for one of a choice.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/storekeeper/choice": 3.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var holds := port.drum != null and not Augments.chambers_held(port.drum.drum).is_empty()
	return [row(&"opt_1", {"choice": roundi(tuned(&"event/storekeeper/choice"))}, holds)]


func take(_choice: StringName, _deal: EventDeal) -> void:
	var hot: Array[StringName] = []
	var ids := Augments.draw_offer(port.drum.drum, port.augment_rng(), roundi(tuned(&"event/storekeeper/choice")), port.pool, Styles.leading(port.run), 1, port.overclock_chance(), hot, Styles.modules_only(port.run), false)
	port.offer_augments(ids, hot, true)
