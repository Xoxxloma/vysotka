## The red corner's deals (§8ш.3), each for a share of the run's scrap: the charter read - psychosis off, while there is
## any to take off; the dues paid - the most of the armour up till the run's end, always.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/red_corner/psychosis": 30.0,
	&"event/red_corner/scrap_share": 20.0,
	&"event/red_corner/armor": 10.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var out: Array[Row] = []
	if can_relieve():
		out.append(row(&"opt_1", {"psychosis": roundi(tuned(&"event/red_corner/psychosis")), "share": roundi(tuned(&"event/red_corner/scrap_share"))}))
	var dues := scrap_row(&"opt_2", _dues(), {"armor": roundi(tuned(&"event/red_corner/armor"))})
	if out.is_empty():
		dues.instead = ARMOR_ALONE
	out.append(dues)
	return out


func take(choice: StringName, deal: EventDeal) -> void:
	if choice == &"opt_1":
		psychosis(-tuned(&"event/red_corner/psychosis"), deal)
	else:
		raise_armor(tuned(&"event/red_corner/armor"), deal)
	pay_scrap(_dues(), deal)


func _dues() -> int:
	return roundi(float(port.run.scrap) * tuned(&"event/red_corner/scrap_share") / 100.0)
