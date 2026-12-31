## Where the surroundings to throw enemies into go (§2.16-19): place() lays `env/count_min`–`env/count_max`
## switchboards, chute hatches, steam pipes and barrels, plus a room's gas cylinders, into a RoomLayout by the
## room's seed. EnvTargets builds them.
class_name EnvSpots
extends RefCounted

const SHUFFLE := preload("res://core/shuffle.gd")
const KINDS: Array[StringName] = [
	RoomLayout.HAZARD_PANEL, RoomLayout.HAZARD_PIPE, RoomLayout.HAZARD_HATCH, RoomLayout.HAZARD_BARREL,
]
## Candidate places along a wall: this step, and this far from its corners.
const STEP := 0.5
const CORNER := 2.0
## Kept clear: from the doors, the shaft, obstacles, the player's spawn, enemy
## spawn points, and between the objects.
const FROM_DOOR := 3.0
const FROM_SHAFT := 1.5
## A hole's gap to a wall or a thing is a touch or this at least: a narrower pocket traps bodies.
const POCKET_WAY := 1.6
const FROM_OBSTACLE := 1.2
const FROM_PLAYER := 5.0
const FROM_SPAWN := 2.0
const BETWEEN := 4.0
## A barrel stands out in the room (§2.16: not only at the walls): this far from the walls, off the open
## middle, on a grid of this step.
const BARREL_FROM_WALL := 2.0
const BARREL_FROM_MIDDLE := 3.0
const BARREL_STEP := 1.0


## Lays the objects into `layout` (its hatches, panels and pipes) by its seed:
## its id, its size and where its shaft is.
static func place(layout: RoomLayout) -> void:
	layout.hatches = []
	layout.panels = PackedVector2Array()
	layout.pipes = PackedVector2Array()
	layout.barrels = PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([String(layout.id), layout.size, layout.shaft])
	# env/count_max 0: a room with none (the acceptance pushes enemies into bare walls).
	var high := roundi(EnvKnobs.tuned(&"env/count_max"))
	if high <= 0:
		return
	var low := clampi(roundi(EnvKnobs.tuned(&"env/count_min")), 0, high)
	var count := rng.randi_range(low, high)
	var taken: Array[Vector2] = []
	# The room's own gas cylinders first, and one other hazard at least beside them.
	for at in layout.gas:
		if layout.barrels.size() < high:
			layout.barrels.append(at)
			taken.append(at)
	var kinds := KINDS.duplicate()
	if not layout.barrels.is_empty():
		kinds.erase(RoomLayout.HAZARD_BARREL)
		count = clampi(maxi(count, layout.barrels.size() + 1), 0, high)
	# The room's own drops (the gallery's edge and pits) are hazards of it too.
	if not layout.drops.is_empty():
		count = clampi(maxi(count, layout.drops.size() + layout.barrels.size()), 0, high)
	count = clampi(count - layout.barrels.size() - layout.drops.size(), 0, kinds.size())
	SHUFFLE.in_place(kinds, rng)
	var spots := _candidates(layout)
	SHUFFLE.in_place(spots, rng)
	var floor_spots := _floor_candidates(layout)
	SHUFFLE.in_place(floor_spots, rng)
	var hatch := EnvKnobs.tuned(&"env/hatch_size")
	for kind: StringName in kinds.slice(0, count):
		if kind == RoomLayout.HAZARD_BARREL:
			for at: Vector2 in floor_spots:
				if _far_from(at, taken, BETWEEN):
					layout.barrels.append(at)
					taken.append(at)
					break
			continue
		for spot: Array in spots:
			var at: Vector2 = spot[0]
			var inward: Vector2 = spot[1]
			if not _far_from(at, taken, BETWEEN):
				continue
			if kind == RoomLayout.HAZARD_HATCH:
				var rect := _hatch_rect(at, inward, hatch)
				if not _hatch_fits(layout, rect):
					continue
				layout.hatches.append(rect)
			elif kind == RoomLayout.HAZARD_PANEL:
				layout.panels.append(at)
			else:
				layout.pipes.append(at)
			taken.append(at)
			break


## A tier that takes no hatches (TierDress.takes_hatches): each hatch of `layout` gives way to a thing on the wall it
## lay against - the kind of the two the room has fewer of, a pipe first - or, by no wall, to a barrel in its place:
## as many surroundings to throw into as before (§2.16). After the ways in are laid: they keep where they were.
static func hatches_to_walls(layout: RoomLayout) -> void:
	for rect in layout.hatches:
		var on_wall := false
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var at := rect.get_center() + side * rect.size * 0.5
			if layout.inward_normal(at) != -side:
				continue
			if layout.panels.size() < layout.pipes.size():
				layout.panels.append(at)
			else:
				layout.pipes.append(at)
			on_wall = true
			break
		if not on_wall:
			layout.barrels.append(rect.get_center())
	layout.hatches = []


## Every place along the west, east and far walls, with the way into the room,
## that keeps clear of the doors, the shaft, the obstacles and the spawns.
static func _candidates(layout: RoomLayout) -> Array:
	var half := layout.size * 0.5
	var out: Array = []
	var walls := [
		[Vector2(-half.x, -half.y + CORNER), Vector2(-half.x, half.y - CORNER), Vector2(1.0, 0.0)],
		[Vector2(half.x, -half.y + CORNER), Vector2(half.x, half.y - CORNER), Vector2(-1.0, 0.0)],
		[Vector2(-half.x + CORNER, -half.y), Vector2(half.x - CORNER, -half.y), Vector2(0.0, 1.0)],
	]
	for wall: Array in walls:
		var a: Vector2 = wall[0]
		var b: Vector2 = wall[1]
		var inward: Vector2 = wall[2]
		var steps := floori(a.distance_to(b) / STEP)
		for i in steps + 1:
			var at := a.lerp(b, float(i) / maxf(steps, 1))
			if _clear(layout, at, inward):
				out.append([at, inward])
	return out


## Every place on the floor out in the room (BARREL_FROM_WALL off the walls,
## off the open middle) that keeps clear of the doors, the shaft, the obstacles
## and the spawns.
static func _floor_candidates(layout: RoomLayout) -> Array[Vector2]:
	var half := layout.size * 0.5 - Vector2(BARREL_FROM_WALL, BARREL_FROM_WALL)
	var out: Array[Vector2] = []
	var x := -half.x
	while x <= half.x + 0.001:
		var y := -half.y
		while y <= half.y + 0.001:
			var at := Vector2(x, y)
			if at.length() >= BARREL_FROM_MIDDLE and _floor_clear(layout, at):
				out.append(at)
			y += BARREL_STEP
		x += BARREL_STEP
	return out


static func _floor_clear(layout: RoomLayout, at: Vector2) -> bool:
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).has_point(at):
		return false
	for drop in layout.drops:
		if drop.grow(FROM_SHAFT).has_point(at):
			return false
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).has_point(at):
			return false
	if layout.player_spawn.distance_to(at) < FROM_PLAYER:
		return false
	for spawn in layout.enemy_spawns:
		if spawn.distance_to(at) < FROM_SPAWN:
			return false
	return true


static func _clear(layout: RoomLayout, at: Vector2, inward: Vector2) -> bool:
	for door in layout.doors:
		if door.distance_to(at) < FROM_DOOR:
			return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).has_point(at + inward * 0.5):
		return false
	for drop in layout.drops:
		if drop.grow(FROM_SHAFT).has_point(at + inward * 0.5):
			return false
	var front := at + inward * 1.0
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).has_point(front) or obstacle.grow(FROM_OBSTACLE).has_point(at):
			return false
	if layout.player_spawn.distance_to(at) < FROM_PLAYER:
		return false
	for spawn in layout.enemy_spawns:
		if spawn.distance_to(at) < FROM_SPAWN:
			return false
	return true


static func _far_from(at: Vector2, taken: Array[Vector2], distance: float) -> bool:
	for other in taken:
		if other.distance_to(at) < distance:
			return false
	return true


## The hatch of `size` with its middle on the wall at `at`, in the floor in front.
static func _hatch_rect(at: Vector2, inward: Vector2, size: float) -> Rect2:
	var centre := at + inward * size * 0.5
	return Rect2(centre - Vector2(size, size) * 0.5, Vector2(size, size))


## Inside the room, off the shaft, the obstacles and every spawn point; no pocket by it (a wall or a thing
## across from it stands against it or POCKET_WAY off it; a corner's nook too; corner to corner, or with a
## mass between them, is none).
static func _hatch_fits(layout: RoomLayout, rect: Rect2) -> bool:
	if not layout.bounds().grow(0.001).encloses(rect):
		return false
	var near: Array[Rect2] = Assemblies.walls_of(layout)
	near.append_array(layout.obstacles)
	near.append_array(layout.blocks)
	near.append_array(layout.drops)
	if layout.has_shaft():
		near.append(layout.shaft)
	for solid in near:
		var gap := Assemblies.facing_gap(rect, solid)
		if gap >= Assemblies.HOLE_TOUCH and gap < POCKET_WAY and not Assemblies.shielded(rect, solid, near):
			return false
	if layout.has_shaft() and layout.shaft.grow(FROM_SHAFT).intersects(rect):
		return false
	for drop in layout.drops:
		if drop.grow(FROM_SHAFT).intersects(rect):
			return false
	for obstacle in layout.obstacles:
		if obstacle.grow(FROM_OBSTACLE).intersects(rect):
			return false
	for spawn in layout.enemy_spawns:
		if rect.grow(FROM_SPAWN).has_point(spawn):
			return false
	return not rect.grow(FROM_PLAYER).has_point(layout.player_spawn)
