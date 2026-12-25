## The red corner's deal (§8ш.3): the charter read - psychosis off for a share of the run's scrap.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/red_corner/psychosis": 30.0,
	&"event/red_corner/scrap_share": 20.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	return [row(&"opt_1", {"psychosis": roundi(tuned(&"event/red_corner/psychosis")), "share": roundi(tuned(&"event/red_corner/scrap_share"))})]


func take(_choice: StringName, deal: EventDeal) -> void:
	psychosis(-tuned(&"event/red_corner/psychosis"), deal)
	pay_scrap(roundi(float(port.run.scrap) * tuned(&"event/red_corner/scrap_share") / 100.0), deal)
