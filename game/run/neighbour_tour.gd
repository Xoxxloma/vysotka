## The neighbours' tour (the author 10 Dec, for build task-35e-tour: «сделать
## сборку так, чтобы я повстречал всех соседей ... по кругу, чтобы я с каждым
## встретился пару раз», «ТОЛЬКО КОМНАТЫ С СОСЕДЯМИ БЕЗ ВРАГОВ»), F1 event/tour 1
## from a new run (0, the default and TestCase's pin: the game as it is). The run
## is the residents' rooms alone - no fight, rest, boss, fork or decree; «Дальше»
## leads to the next resident: tier 1's five in tier 1's vestibule, tier 2's four
## and the stray thing in tier 2's checkpoint (EventRoom by the tier), then the
## same again, lap after lap without end. The first lap each neighbour's meeting
## talk whatever his save's mark (the marks set as ever), the greetings after
## (NeighbourTalks.opening). The deals as in the game; the hero never dies there
## (Health.never_dies) and psychosis stops short of its breakdown (Psychosis.ceiling)
## - the author may take any deal. RunDirector's F1Part starts each tier of it.
class_name NeighbourTour
extends RefCounted

const KNOB := &"event/tour"
## Each tier's stops, in order.
const STOPS: Dictionary[int, Array] = {
	1: [ResidentEvents.MOONSHINE, ResidentEvents.QUEUE, ResidentEvents.SNITCH, ResidentEvents.RADIO, ResidentEvents.GRANNY],
	2: [ResidentEvents.FOREMAN, ResidentEvents.STOREKEEPER, ResidentEvents.RED_CORNER, ResidentEvents.OFF_SHIFT, ResidentEvents.STRAY_THING],
}
## A tour room's plan slot keys: its event, its lap (from 1).
const EVENT_KEY := "event"
const LAP_KEY := "tour_lap"
## Psychosis on the tour at most this: the breakdown comes at Psychosis.MAX.
const PSYCHOSIS_TOP := 99.0


static func on() -> bool:
	return ResidentEvents.tuned(KNOB) >= 0.5


## `tier`'s rooms of lap `lap`: its stops, each an event room of its resident.
static func plan(tier: int, lap: int) -> TierPlan:
	var out := TierPlan.new()
	out.number = tier
	for id: StringName in STOPS.get(tier, []):
		out.rooms.append({"type": TierPlan.EVENT, "second_half": false, "fork_after": false, "ordinal": 0, "decree": &"", EVENT_KEY: id, LAP_KEY: lap})
	return out


## The lap of room `room` (from 1) of `plan`; 0 when it is no tour room.
static func lap_of(plan: TierPlan, room: int) -> int:
	if plan == null or room < 1 or room > plan.rooms.size():
		return 0
	return int(plan.rooms[room - 1].get(LAP_KEY, 0))


## The event of room `room` of `plan`; &"" when it is no tour room.
static func event_of(plan: TierPlan, room: int) -> StringName:
	return StringName(plan.rooms[room - 1].get(EVENT_KEY, &"")) if lap_of(plan, room) > 0 else &""


## Out of room `room` of `plan`: (tier, lap) of the tour's next tier when it is
## the tour's tier's last room - tier 1 to tier 2 the same lap, tier 2 to tier 1
## the next; (0, 0) when the way on is the plan's own next room.
static func next_stop(plan: TierPlan, room: int) -> Vector2i:
	var lap := lap_of(plan, room)
	if lap <= 0 or room < plan.rooms.size():
		return Vector2i.ZERO
	return Vector2i(2, lap) if plan.number < 2 else Vector2i(1, lap + 1)


## How a neighbour of room `room` opens (NeighbourTalks.opening): the first lap
## his meeting talk, the next ones a greeting; out of the tour as the game does.
static func meeting_of(plan: TierPlan, room: int) -> int:
	var lap := lap_of(plan, room)
	if lap <= 0:
		return NeighbourTalks.AUTO
	return NeighbourTalks.TALK if lap == 1 else NeighbourTalks.GREET


## The stray thing of lap `lap`: the three in turn, one a lap.
static func stray_of(lap: int) -> StringName:
	return ResidentEvents.STRAYS[maxi(lap - 1, 0) % ResidentEvents.STRAYS.size()]
