## The neighbours' tour, F1 event/tour 1 from a new run: the residents' rooms alone, lap after lap
## (each tier's own, the stray thing with tier 2's), the deals as in the game, the hero never dying,
## psychosis short of its breakdown. 2 - the residents not ready yet (ResidentDef.ready), each one's room with a fighting
## room of his tier after it: what his deal does there is seen. RunDirector's F1Part starts each tier of it.
class_name NeighbourTour
extends RefCounted

const KNOB := &"event/tour"
## The knob's stand of the residents not ready yet.
const WAITING := 2
## A tour room's plan slot keys: its event, its lap (from 1).
const EVENT_KEY := "event"
const LAP_KEY := "tour_lap"
## Psychosis on the tour at most this: the breakdown comes at Psychosis.MAX.
const PSYCHOSIS_TOP := 99.0


static func on() -> bool:
	return ResidentEvents.tuned(KNOB) >= 0.5 and not tiers().is_empty()


## The stand is the not ready ones'.
static func _of_waiting() -> bool:
	return roundi(ResidentEvents.tuned(KNOB)) == WAITING


## `tier`'s residents on the tour (ResidentDef.tour), in the registry's order.
static func stops(tier: int) -> Array[StringName]:
	var waiting := _of_waiting()
	return ResidentEvents.ids().filter(func(id: StringName) -> bool:
		var one := ResidentEvents.def(id)
		return one.ready != waiting and one.tour == tier)


## The tiers the tour goes through.
static func tiers() -> Array[int]:
	var out: Array[int] = []
	out.assign(range(1, Tiers.MOST + 1).filter(func(tier: int) -> bool: return not stops(tier).is_empty()))
	return out


## `tier`'s rooms of lap `lap`: its stops, each an event room of its resident (then a fight on the stand of the
## not ready).
static func plan(tier: int, lap: int) -> TierPlan:
	var out := TierPlan.new()
	out.number = tier
	for id in stops(tier):
		out.rooms.append(_room(Tiers.EVENT, id, lap))
		if _of_waiting():
			out.rooms.append(_room(Tiers.FIGHT, &"", lap))
	return out


static func _room(type: StringName, event: StringName, lap: int) -> Dictionary:
	return {"type": type, "second_half": false, "fork_after": false, "ordinal": 0, "decree": &"", EVENT_KEY: event, LAP_KEY: lap}


## The lap of room `room` (from 1) of `plan`; 0 when it is no tour room.
static func lap_of(plan: TierPlan, room: int) -> int:
	if plan == null or room < 1 or room > plan.rooms.size():
		return 0
	return int(plan.rooms[room - 1].get(LAP_KEY, 0))


## The event of room `room` of `plan`; &"" when it is no resident's of the tour.
static func event_of(plan: TierPlan, room: int) -> StringName:
	return StringName(plan.rooms[room - 1].get(EVENT_KEY, &"")) if lap_of(plan, room) > 0 else &""


## Out of room `room` of `plan`: (tier, lap) of the tour's next tier when it is
## the tour's tier's last room - the next of tiers() the same lap, after the last of them the first,
## the next lap; (0, 0) when the way on is the plan's own next room.
static func next_stop(plan: TierPlan, room: int) -> Vector2i:
	var lap := lap_of(plan, room)
	if lap <= 0 or room < plan.rooms.size():
		return Vector2i.ZERO
	var through := tiers()
	var next := through.find(plan.number) + 1
	return Vector2i(through[next], lap) if next < through.size() else Vector2i(through[0], lap + 1)


## How a neighbour of room `room` opens (NeighbourTalks.opening): the first lap
## his meeting talk, the next ones a greeting; out of the tour as the game does.
static func meeting_of(plan: TierPlan, room: int) -> int:
	var lap := lap_of(plan, room)
	if lap <= 0:
		return NeighbourTalks.AUTO
	return NeighbourTalks.TALK if lap == 1 else NeighbourTalks.GREET


## The stray thing of lap `lap`: the three in turn, one a lap.
static func stray_of(lap: int) -> StringName:
	var things := ResidentEvents.def(ResidentEvents.STRAY_THING).strays.keys()
	return things[maxi(lap - 1, 0) % things.size()]
