## The neighbours' tour (F1 event/tour): 1 - the residents of the game, 2 - the ones not ready yet, each with a fighting
## room of his tier after his own. A resident not ready comes in no run.
extends "res://tests/resident_case.gd"

const STAND := &"test_resident_stand"
const WHO := &"stand_resident"


func cleanup() -> void:
	ResidentEvents.take(WHO)
	Tuning.remove_modifiers(STAND)
	super()


func _stand(on: int) -> void:
	Tuning.add_modifier(STAND, NeighbourTour.KNOB, Tuning.Op.SET, float(on))


func _give() -> void:
	ResidentEvents.give(WHO, {"tier": 3, "ready": false, "deal": "res://run/residents/red_corner.gd", "model": "granny", "talk": ["NAME"]})


func test_the_not_ready_ones_are_on_their_stand_alone() -> bool:
	_give()
	for tier in range(1, Tiers.levels() + 1):
		for id in ResidentEvents.pool(tier, {}, 99):
			check(ResidentEvents.def(id).ready, "tier %d never draws %s" % [tier, id])
		check(not ResidentEvents.pool(tier, {}, 99).is_empty(), "tier %d has someone to meet" % tier)
	check(not NeighbourTour.stops(3).has(WHO), "nor the game's tour")
	_stand(NeighbourTour.WAITING)
	check(NeighbourTour.on() and NeighbourTour.stops(3).has(WHO), "the second stand is his")
	for tier in NeighbourTour.tiers():
		var plan := NeighbourTour.plan(tier, 1)
		check_eq(plan.size(), NeighbourTour.stops(tier).size() * 2, "tier %d: a fight after each" % tier)
		for room in range(1, plan.size() + 1):
			check_eq(plan.type_of(room), Tiers.EVENT if room % 2 == 1 else Tiers.FIGHT, "tier %d, room %d" % [tier, room])
	return true


## The run straight onto the stand: its author's way in, as the first tour's.
func test_the_stand_opens_on_its_first_resident() -> bool:
	_give()
	_stand(NeighbourTour.WAITING)
	_scene = MAIN_SCENE.instantiate() as MAIN
	add_node(_scene)
	await physics_frames(6)
	_director = _scene.director
	var first := NeighbourTour.tiers()[0]
	check_eq(_director.run.level, first, "its first tier")
	check(_director.resident() != null, "a resident in room 1")
	check_eq(_director.services.events.event_id, NeighbourTour.stops(first)[0], "the first of its stops")
	await _next_fight()
	await _win()
	RunSteps.answer_finds(_director)
	check(_director.ctx.arena.get_doors()[0].is_open(), "the fight won, the way on open")
	return true
