## Rules §8б.19 (task 47.4, the author: «можно их время от времени разносить по
## разным стенам»): a fork's doors on different walls. Every room of the tiers'
## pools that may spread (a flat's doors, not the ventilation) knows its side
## places: on a side wall, not the way in's nor the south one, in its half nearer
## the far wall, DOOR_STEP off the other doors, the door's front free and no body
## or hole nearer DoorSpread.TRAP to it; spread, doors 1 and 2 stand there and door
## 0 stays. The forks of a tier take turns, the first by the run's seed; `fork/spread`
## 0 keeps them together.
extends TestCase

const SPREAD := preload("res://rooms/door_spread.gd")


func cleanup() -> void:
	Tuning.set_value(&"fork/spread", SPREAD.TUNING[&"fork/spread"])
	super.cleanup()


func _pool() -> Array[StringName]:
	var ids: Array[StringName] = []
	for tier in [1, 2]:
		for path: StringName in RoomTemplates.TIER_POOL:
			for id in RoomTemplates.tier_pool(path, tier):
				if not ids.has(id):
					ids.append(id)
	return ids


func test_the_side_places_of_the_pools_rooms() -> bool:
	var counts := {0: 0, 1: 0, 2: 0}
	for id in _pool():
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var name := "%s%s" % [id, " mirrored" if mirrored else ""]
			if not SPREAD.takes_part(layout):
				check(layout.side_doors.is_empty(), "%s: a room that keeps its doors has no side places" % name)
				continue
			counts[layout.side_doors.size()] += 1
			var far := layout.inward_normal(layout.doors[0])
			var spawn := layout.player_spawn
			var entry := Vector2(signf(spawn.x), 0.0) if absf(spawn.x) > absf(spawn.y) else Vector2(0.0, signf(spawn.y))
			for at in layout.side_doors:
				var normal := layout.inward_normal(at)
				check(absf(normal.dot(far)) < 0.01, "%s %s: on a side wall" % [name, at])
				check(not normal.is_equal_approx(-entry), "%s %s: not the way in's" % [name, at])
				check(not normal.is_equal_approx(Vector2(0.0, -1.0)), "%s %s: not the south wall" % [name, at])
				check(at.dot(-far) >= -0.01, "%s %s: in the half nearer the far wall" % [name, at])
				check(not SPREAD.traps(layout, at, normal), "%s %s: no trap before it" % [name, at])
				check(layout.doors[0].distance_to(at) >= RoomTemplates.DOOR_STEP - 0.01, "%s %s: off door 0" % [name, at])
	print("SIDE PLACES ", counts)
	check(counts[2] + counts[1] > 0, "some rooms of the pools can spread their forks")
	return true


func test_spread_doors_one_and_two_go_to_the_side_places() -> bool:
	for id in _pool():
		var together := RoomTemplates.make(id, false)
		var apart := RoomTemplates.make(id, false, null, 0, true)
		if together.side_doors.is_empty():
			check_eq(apart.doors, together.doors, "%s: no side place - its doors stay" % id)
			continue
		check_eq(apart.doors.size(), together.doors.size(), "%s: as many doors" % id)
		check_eq(apart.doors[0], together.doors[0], "%s: door 0 stays on the far wall" % id)
		for index in together.side_doors.size():
			check_eq(apart.doors[index + 1], together.side_doors[index], "%s: door %d on its side place" % [id, index + 1])
	return true


func test_the_room_keeps_off_its_spread_doors() -> bool:
	# The assemblies and the walls' dress laid after the doors keep off the spread ones.
	var checked := 0
	for id in _pool():
		var apart := RoomTemplates.make(id, false, null, 7, true)
		if apart.side_doors.is_empty():
			continue
		checked += 1
		for at in apart.side_doors:
			var normal := apart.inward_normal(at)
			var along := Vector2(normal.y, -normal.x).abs()
			var front := Rect2(at - along * PlaceRooms.DOOR_HALF, Vector2.ZERO).expand(at + along * PlaceRooms.DOOR_HALF + normal * PlaceRooms.DOOR_FRONT).expand(at - along * PlaceRooms.DOOR_HALF + normal * PlaceRooms.DOOR_FRONT)
			for place in apart.places:
				check(not (place["rect"] as Rect2).intersects(front), "%s %s: no assembly before the door" % [id, at])
	check(checked > 0, "control: rooms spread")
	return true


func test_the_forks_take_turns() -> bool:
	check(not SPREAD.spread_at(0, 0) and SPREAD.spread_at(1, 0) and not SPREAD.spread_at(2, 0), "the first together, then apart, then together")
	check(SPREAD.spread_at(0, 1) and not SPREAD.spread_at(1, 1), "or the first apart")
	Tuning.set_value(&"fork/spread", 0.0)
	check(not SPREAD.spread_at(1, 0) and not SPREAD.spread_at(0, 1), "fork/spread 0: all on the far wall")
	return true


func test_the_rooms_that_keep_their_doors() -> bool:
	for id: StringName in [RoomTemplates.BASEMENT, RoomTemplates.LOBBY, RoomTemplates.STAIRWAY, StudioRoom.ID]:
		var layout := RoomTemplates.make(id, false, null, 0, true)
		check(layout.side_doors.is_empty(), "%s keeps its doors" % id)
	for id: StringName in RoomTemplates.tier_pool(TierPlan.VENT):
		var layout := RoomTemplates.make(id, false, null, 0, true)
		check(layout.side_doors.is_empty(), "the ventilation's %s keeps its doors" % id)
	return true
