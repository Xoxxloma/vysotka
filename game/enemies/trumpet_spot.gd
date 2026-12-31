## Where the trumpeter stands (tier4.md §1: a hazard or a wall 6-10 m ahead of his wall): a place
## at a wall with the hero in hold on a clear line, best with a hazard on his cone's line, then a
## wall; counted on the room's layout, not on physics. preload("res://enemies/trumpet_spot.gd").
extends RefCounted

## Places along each wall this far apart, this far from the corners.
const STEP := 1.0
const CORNER := 1.0
## His place is this far past his body from the wall.
const FROM_WALL := 0.4
## The line is looked along in steps of this.
const SAMPLE := 0.5
## A hazard point is this big a square (a panel's face, a barrel).
const POINT_SIZE := 0.8
## Scores: a hazard on the line, a wall on it; walking costs this a metre, the hero past the
## cone's reach this a metre.
const ON_HAZARD := 2.0
const ON_WALL := 1.0
const WALK_COST := 0.05
const FAR_COST := 0.3


## The room's hazards as rects in its XZ: the panels, pipes, barrels and bare ones in the
## tree (EnvTargets.targets), the hatches (stage traps open among them) and the drops.
static func hazards(enemy: Enemy, arena: Arena) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if arena == null or arena.layout == null:
		return out
	for target in EnvTargets.targets(enemy):
		var local := arena.to_local(target.global_position)
		var size := Vector2(maxf(target.span, POINT_SIZE), POINT_SIZE)
		out.append(Rect2(Vector2(local.x, local.z) - size * 0.5, size))
	out.append_array(arena.layout.hatches)
	out.append_array(arena.layout.drops)
	return out


## The best place (world, flat) for him now: INF when none has the hero in hold on a clear
## line. `hold`: the hero's nearest and farthest; `cone`: its reach and half its angle (radians);
## `radius`: his body.
static func best(arena: Arena, here: Vector3, hero: Vector3, spots: Array[Rect2], hold: Vector2, cone: Vector2, radius: float) -> Vector3:
	if arena == null or arena.layout == null:
		return Vector3.INF
	var layout := arena.layout
	var at := _local(arena, here)
	var aim := _local(arena, hero)
	var near := hold.x
	var far := hold.y
	var best_score := -INF
	var best_at := Vector2.INF
	for place in places(layout, radius):
		var to_hero := aim - place
		var distance := to_hero.length()
		if distance < near or distance > far:
			continue
		var along := to_hero / distance
		var wall := wall_along(layout, place, along, far + SAMPLE)
		if wall < distance:
			continue
		var score := 0.0
		if hazard_along(spots, place, along, near, far, cone.y):
			score = ON_HAZARD
		elif wall >= near and wall <= far:
			score = ON_WALL
		score -= WALK_COST * place.distance_to(at) + FAR_COST * maxf(distance - cone.x, 0.0)
		if score > best_score:
			best_score = score
			best_at = place
	if best_at == Vector2.INF:
		return Vector3.INF
	var world := arena.to_global(Vector3(best_at.x, 0.0, best_at.y))
	return Vector3(world.x, 0.0, world.z)


## The places along the four walls (the room's XZ) a body of `radius` stands free at.
static func places(layout: RoomLayout, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var half := layout.size * 0.5
	var inset := radius + FROM_WALL
	for side: Vector2 in [Vector2(-1.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, -1.0), Vector2(0.0, 1.0)]:
		var length := (half.y if side.x != 0.0 else half.x) - CORNER
		var count := floori(length * 2.0 / STEP)
		for index in count + 1:
			var offset := -length + STEP * index
			var place := Vector2(side.x * (half.x - inset), offset) if side.x != 0.0 else Vector2(offset, side.y * (half.y - inset))
			if layout.is_free(place, radius):
				out.append(place)
	return out


## How far from `from` along `along` the first wall, obstacle or block is (the room's XZ),
## up to `most`.
static func wall_along(layout: RoomLayout, from: Vector2, along: Vector2, most: float) -> float:
	var room := layout.bounds()
	var travelled := SAMPLE
	while travelled <= most:
		var point := from + along * travelled
		if not room.has_point(point) or _blocked(layout, point):
			return travelled
		travelled += SAMPLE
	return INF


## True when a point of a hazard lies in the cone from `from` along `along` (half its angle
## `half`), `near`..`far` from it: the hazard's point nearest each point of the line.
static func hazard_along(spots: Array[Rect2], from: Vector2, along: Vector2, near: float, far: float, half: float) -> bool:
	for spot in spots:
		var travelled := near
		while travelled <= far:
			var point := from + along * travelled
			var nearest := point.clamp(spot.position, spot.end)
			var offset := nearest - from
			var distance := offset.length()
			if distance >= near and distance <= far and absf(along.angle_to(offset)) <= half:
				return true
			travelled += SAMPLE
	return false


static func _blocked(layout: RoomLayout, point: Vector2) -> bool:
	for index in layout.obstacles.size():
		if layout.obstacles[index].has_point(point) and not layout.is_broken(index):
			return true
	for block in layout.blocks:
		if block.has_point(point):
			return true
	return false


static func _local(arena: Arena, world: Vector3) -> Vector2:
	var local := arena.to_local(world)
	return Vector2(local.x, local.z)
