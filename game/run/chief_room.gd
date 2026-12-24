## «Начальник отдела»'s room in tier 3's plan: the fighting room right before the middle rest
## turns ELITE with `"chief": true` (`t3/chief`), its waves the chief alone (he calls his clerks
## himself); in the meeting hall, else the wide open floor (his body 1.08 m: no corridor).
class_name ChiefRoom
extends RefCounted

const MARK := "chief"
const TIER := 3
const TUNING: Dictionary[StringName, float] = {&"t3/chief": 1.0}
## The meeting hall, then the wide places of tier 1.
const MEETING_HALL := &"t3_meeting_hall"
const WIDE_PLACES: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2"]


static func on() -> bool:
	return Tuning.f(&"t3/chief", TUNING[&"t3/chief"]) > 0.0


## True when tier `tier`'s plan gets his room (mark): TierPlan's order keeps its place for an elite (§8а.3).
static func marks(tier: int) -> bool:
	return tier == TIER and on()


## Tier 3's plan: the last fighting room before the middle rest becomes the chief's. It keeps
## an elite room's reward; no decree on it (two chiefs under «Аврал»).
static func mark(plan: TierPlan) -> void:
	if plan == null or not marks(plan.number):
		return
	for index in plan.rooms.size():
		if plan.rooms[index]["type"] != Tiers.REST:
			continue
		for back in range(index - 1, -1, -1):
			if Tiers.FIGHTING.has(plan.rooms[back]["type"]):
				plan.rooms[back]["type"] = Tiers.ELITE
				plan.rooms[back][MARK] = true
				plan.rooms[back]["decree"] = &""
				return
		return


## True for the chief's room of a plan.
static func is_chief(room: Dictionary) -> bool:
	return bool(room.get(MARK, false))


## The chief's room's waves (the director's rows): he alone.
static func waves() -> Array:
	return [[{"role": Roles.CHIEF, "elite": false}]]


## The places his room may be (TierPlan.pick_room's `only`): the meeting hall when
## the game has it, else the wide ones.
static func places() -> Array[StringName]:
	var out: Array[StringName] = []
	if RoomForms.is_fight_id(MEETING_HALL):
		out.append(MEETING_HALL)
		return out
	for id in WIDE_PLACES:
		if RoomForms.is_fight_id(id):
			out.append(id)
	return out
