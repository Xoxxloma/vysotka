## Rules §8б.19 (task 47.4, the author: «сейчас все двери находятся рядом… можно их
## время от времени разносить по разным стенам»): a fork's doors on different walls.
## The forks of a tier take turns, together and spread (the first by the run's seed;
## `fork/spread` 0 keeps them all on the far wall). Spread, door 0 stays on the far
## wall (the room's board over it, the way on of a plain room) and doors 1 and 2 go
## to the side walls, one a side, into the half nearer the far wall - never the wall
## of the way in nor the south one (its face is turned from the camera). A place
## passes PlaceRooms' door check and the bot's trap check: no body and no hole
## nearer TRAP to the door's front (the bot wedged in gaps of 0.5-1.6 m); a side
## with no such place keeps its door on the far wall. Rooms of fixed doors (the
## neighbours' events, «Капремонт», the studio, the stairway, the hall, the
## basement) and the ventilation keep theirs: they never come here.
## The side places are found once a layout is made (RoomLayout.side_doors), before
## its assemblies, its walls' dress and its mounts - all of them keep off the doors
## the room is built with.
extends RefCounted

const TUNING: Dictionary[StringName, float] = {&"fork/spread": 1.0}
const TRAP := 1.6
## Along a side wall: from this far off the far corner, in steps of STEP, to its middle.
const STEP := 0.5


## True for a room whose fork may be spread: a flat's doors (no grate, no blast,
## no landing's), not the ventilation, two places at least.
static func takes_part(layout: RoomLayout) -> bool:
	return layout.exit_look == RoomLayout.EXIT_DOOR and not layout.themes.has(&"vent") and layout.doors.size() >= 2


## The places on the side walls for doors 1 and 2 of `layout` - none, one or two,
## the first on the west side, then the east.
static func side_places(layout: RoomLayout) -> PackedVector2Array:
	var out := PackedVector2Array()
	if layout.doors.is_empty():
		return out
	var half := layout.size * 0.5
	var far := layout.inward_normal(layout.doors[0])
	var spawn := layout.player_spawn
	var entry := Vector2(signf(spawn.x), 0.0) if absf(spawn.x) > absf(spawn.y) else Vector2(0.0, signf(spawn.y))
	var taken := PackedVector2Array([layout.doors[0]])
	for normal: Vector2 in [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]:
		# The side walls: across the far one; not the way in's (its normal points
		# away from the spawn's side), not the south one (its inward normal north).
		if absf(normal.dot(far)) > 0.5 or normal.is_equal_approx(-entry) or normal.is_equal_approx(Vector2(0.0, -1.0)):
			continue
		var wall := -normal * half
		var along := -far
		var length := absf(half.dot(along.abs()))
		var offset := length - PlaceRooms.DOOR_CORNER
		while offset >= 0.0:
			var at := wall + along * offset
			if PlaceRooms._door_fits(layout, at, normal, taken) and not traps(layout, at, normal):
				out.append(at)
				taken.append(at)
				break
			offset -= STEP
	return out


## True when a body or a hole of `layout` stands nearer TRAP to the front of a door
## at `at` facing `normal` (its doorway's width, PlaceRooms.DOOR_FRONT deep).
static func traps(layout: RoomLayout, at: Vector2, normal: Vector2) -> bool:
	var along := Vector2(normal.y, -normal.x).abs()
	var front := Rect2(at - along * PlaceRooms.DOOR_HALF, Vector2.ZERO).expand(at + along * PlaceRooms.DOOR_HALF + normal * PlaceRooms.DOOR_FRONT).expand(at - along * PlaceRooms.DOOR_HALF + normal * PlaceRooms.DOOR_FRONT)
	var bodies: Array[Rect2] = []
	bodies.append_array(layout.obstacles)
	bodies.append_array(layout.drops)
	bodies.append_array(layout.hatches)
	if layout.has_shaft():
		bodies.append(layout.shaft)
	for rect in bodies:
		if _apart(rect, front) < TRAP:
			return true
	return false


## Doors 1 and 2 of `layout` to its side places (those it has): the fork spread.
static func spread(layout: RoomLayout) -> void:
	var doors := layout.doors.duplicate()
	for index in mini(layout.side_doors.size(), doors.size() - 1):
		doors[index + 1] = layout.side_doors[index]
	layout.doors = doors


## True when the fork after room `ordinal` (the tier's forks counted from 0) is
## spread: they take turns, the first by `first` (0 or 1, the run's seed's).
static func spread_at(ordinal: int, first: int) -> bool:
	if Tuning.f(&"fork/spread", TUNING[&"fork/spread"]) < 0.5:
		return false
	return (ordinal + first) % 2 == 1


static func _apart(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)
