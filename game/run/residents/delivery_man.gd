## The Delivery Man's deal (§8ш.9): a way round by the post's pipe - the nearest ordinary fighting room ahead is out of
## the tier's plan, its own reward with it; the ride costs health. The count to the next upgrade stands still, so an
## upgrade due there comes in the next fight. An elite's room, a rest, the boss's are never passed by.
extends ResidentDeal

const TUNING: Dictionary[StringName, float] = {
	&"event/delivery_man/hp": 15.0,
}


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func rows() -> Array[Row]:
	if _room_past() < 0:
		return [row(&"opt_1", {}, false, "OPT_1_NONE")]
	return [row(&"opt_1", {"health": roundi(tuned(&"event/delivery_man/hp"))})]


func take(_choice: StringName, deal: EventDeal) -> void:
	var at := _room_past()
	deal.gift = port.plan.type_of(at + 1)
	port.plan.apply_edit({"edit": TierPlan.EDIT_REMOVE, "index": at})
	pay_hp(tuned(&"event/delivery_man/hp"), deal)
	# The ways on lead elsewhere now: their signs, a fork's words.
	port.open_doors()


## The index of the room passed by, -1 none. The fork right after the room it follows cannot move onto his room, laid
## with one way on.
func _room_past() -> int:
	var rooms := port.plan.rooms
	for at in range(port.run.room, rooms.size()):
		var type: StringName = rooms[at]["type"]
		var fork: bool = rooms[at]["fork_after"]
		if Tiers.FIGHTING.has(type) and type != Tiers.ELITE and not ChiefRoom.is_chief(rooms[at]) and not (fork and at == port.run.room) and not _between_elites(at):
			return at
	return -1


## Room `at` out would bring two elites together.
func _between_elites(at: int) -> bool:
	return port.plan.type_of(at) == Tiers.ELITE and port.plan.type_of(at + 2) == Tiers.ELITE
