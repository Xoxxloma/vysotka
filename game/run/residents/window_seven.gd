## Window No. 7's deal (§8ш.9): a good paper now - a choice of upgrades; and one of the tier's decrees, drawn, on the
## next fighting room that has none of its own - on the next tier's first where this one has no such room left.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	## The rooms that come with a decree for it.
	&"event/window_seven/decrees": 1.0,
}

var _owed: int = 0


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	var here := port.fights_ahead().any(func(room: Dictionary) -> bool: return room.get("decree", &"") == &"")
	return [row(&"opt_1", {"choice": Upgrades.choice_size()}, true, "OPT_1" if here else "OPT_1_LATER")]


func take(_choice: StringName, _deal: EventDeal) -> void:
	_owed = maxi(roundi(tuned(&"event/window_seven/decrees")), 0)
	port.offer_upgrades(Styles.draw_upgrades(port.run, port.upgrade_rng(), port.perks))


func acting() -> bool:
	return _owed > 0


## One the run has not met, while the tier's set has any.
func decree_on(type: StringName) -> StringName:
	var fit := Decree.open_on(port.run.level).filter(func(id: StringName) -> bool:
		return Decree.fits_room(id, type, true) and Decree.exists(id))
	var fresh := fit.filter(func(id: StringName) -> bool: return not port.run.decrees_had.has(id))
	var among := fresh if not fresh.is_empty() else fit
	if among.is_empty() or not Decree.enabled():
		return &""
	_owed -= 1
	return among[port.run.rng(RunState.STREAM_TIER + 21).randi_range(0, among.size() - 1)]
