## Task 71, S8 (the author, journal 69: a talking mini-boss «в середине уровня»;
## the plan of task 71, S8): «Начальник отдела»'s room in tier 3's plan - the
## fighting room right before the middle rest turns ELITE with the mark
## `"chief": true` (`t3/chief` 1 on, 0 off). Its waves: the chief alone (he calls
## his clerks himself, ChiefOfDepartment). The room keeps an elite room's reward;
## a decree is no part of it (two chiefs under «Аврал»).
## His room's place (places()): the meeting hall of S11 first (`t3_meeting_hall`),
## while it is not there the wide places of open floor (OfficeForce.OPEN_FLOOR,
## no corridor - his body 1.08 m, the author's 70.1).
## The calls into the plan and the room (TierPlan.build, the director's tier
## waves, the roles' scenes, the room's place) are game-developer A's (the lead, 71).
class_name ChiefRoom
extends RefCounted

const ROLE := &"chief"
const SCENE_PATH := "res://enemies/chief.tscn"
const MARK := "chief"
const TIER := 3
const TUNING: Dictionary[StringName, float] = {&"t3/chief": 1.0}
## The meeting hall (game-developer-3's S11), then the wide places of tier 1.
const MEETING_HALL := &"t3_meeting_hall"
const WIDE_PLACES: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2"]


static func on() -> bool:
	return Tuning.f(&"t3/chief", TUNING[&"t3/chief"]) > 0.0


## Tier 3's plan: the last fighting room before the middle rest becomes the chief's.
static func mark(plan: TierPlan) -> void:
	if plan == null or plan.number != TIER or not on():
		return
	for index in plan.rooms.size():
		if plan.rooms[index]["type"] != TierPlan.REST:
			continue
		for back in range(index - 1, -1, -1):
			if TierPlan.FIGHTING.has(plan.rooms[back]["type"]):
				plan.rooms[back]["type"] = TierPlan.ELITE
				plan.rooms[back][MARK] = true
				plan.rooms[back]["decree"] = &""
				return
		return


## True for the chief's room of a plan.
static func is_chief(room: Dictionary) -> bool:
	return bool(room.get(MARK, false))


## The chief's room's waves (the director's rows): he alone.
static func waves() -> Array:
	return [[{"role": ROLE, "elite": false}]]


## The places his room may be (TierPlan.pick_room's `only`): the meeting hall when
## the game has it, else the wide ones.
static func places() -> Array[StringName]:
	var out: Array[StringName] = []
	if RoomTemplates.is_fight_id(MEETING_HALL):
		out.append(MEETING_HALL)
		return out
	for id in WIDE_PLACES:
		if RoomTemplates.is_fight_id(id):
			out.append(id)
	return out
