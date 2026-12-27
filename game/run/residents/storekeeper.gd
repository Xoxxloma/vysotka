## The storekeeper's deal (§8ш.3): an augmentation of the drum given for one of a choice.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/storekeeper/choice": 3.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [row(&"opt_1", {"choice": roundi(tuned(&"event/storekeeper/choice"))}, _has_to_give())]


func take(_choice: StringName, _deal: EventDeal) -> void:
	offer_exchange(roundi(tuned(&"event/storekeeper/choice")))
