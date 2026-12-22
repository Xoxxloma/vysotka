## The kit a place of PlaceRooms is laid with: its obstacles' kinds and the sizes of its places, how its things,
## kits, places, ways in and hazards go in, the solid of a net of ducts, a fork's third door.
extends RefCounted

const WALL := &"wall"
## The rooms of the vents: a concrete duct (a column of the walls' concrete, no neon: those rooms are dark)
## and a row of the heating mains on their supports.
const DUCT := &"duct"
const MAINS := &"mains"
## The net of ducts: the steel between two ducts (PlaceRooms._carve), drawn
## cut low (ObstacleLook._duct_wall) so the ducts show from the camera.
const DUCT_WALL := &"duct_wall"
## A wall kit on a duct wall's side instead of a room's 3 m wall: lowered so
## its top (the cables' tray, WALL_KIT_TOP on a room's wall) runs just under
## the cut's edge (ObstacleLook.mass_height(), §8д.8) - the camera sees it there.
const WALL_KIT_TOP := 2.4
## The Housekeeper's eye's top on a room's wall (its bracket, upravdom_eye).
const EYE_TOP := 2.9


## How far a wall kit is lowered on a duct wall's side now (negative): its
## things `top` high on a room's wall then end just under the cut.
static func on_duct_cut(top: float = WALL_KIT_TOP) -> float:
	return ObstacleLook.mass_height() - top
const SCAFFOLD := &"scaffold"


const KIT_PREFIX := "kit:"
## Rules §8г.4: an island's theme (RoomLayout.islands): the rows of seats; the
## other rooms' islands are assemblies (rooms/kits).
const ISLAND_SEATS := &"seats"
## The things of an island stand this close (§8г.4: tight).
const ISLAND_GAP := 0.1
## §8д.3: the sizes of the places (_places) and the walls they stand against - the normal into the room from it.
const SMALL := Kit.SIZE_SMALL
const MEDIUM := Kit.SIZE_MEDIUM
const LARGE := Kit.SIZE_LARGE
const AT_NORTH := Vector2(0.0, 1.0)
const AT_SOUTH := Vector2(0.0, -1.0)
const AT_WEST := Vector2(1.0, 0.0)
const AT_EAST := Vector2(-1.0, 0.0)
## A doorway of a fork: half its width with its frame, the floor before it, and
## how far from a corner it stands at least.
const DOOR_HALF := 1.4
const DOOR_FRONT := 2.0
const DOOR_CORNER := 2.0


static func _base(size: Vector2, spawn: Vector2, spawns: Array[Vector2]) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.size = size
	layout.player_spawn = spawn
	layout.enemy_spawns = PackedVector2Array(spawns)
	return layout


## Obstacles with their kinds and the yaw (degrees) their things are turned by.
static func _things(layout: RoomLayout, things: Array) -> void:
	var rects: Array[Rect2] = []
	var kinds: Array[StringName] = []
	var yaws: Array[float] = []
	for thing: Array in things:
		rects.append(thing[0])
		kinds.append(thing[1])
		var yaw: float = thing[2] if thing.size() > 2 else 0.0
		yaws.append(yaw)
	layout.obstacles = rects
	layout.obstacle_kinds = kinds
	layout.obstacle_yaws = yaws


## Kits that are obstacles (Kit, game/rooms/kits), after _things: [kit name, centre, yaw (degrees: the kit's
## front turned from +Z, south; 180 faces north, -90 east, 90 west), break class (optional: the kit's own)].
## Its obstacle is the kit's block turned by the yaw to the nearest quarter.
static func _kits(layout: RoomLayout, kits: Array) -> void:
	while layout.obstacle_kinds.size() < layout.obstacles.size():
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < layout.obstacles.size():
		layout.obstacle_yaws.append(0.0)
	while layout.obstacle_breaks.size() < layout.obstacles.size():
		layout.obstacle_breaks.append(&"")
	for kit: Array in kits:
		var name: String = kit[0]
		var centre: Vector2 = kit[1]
		var yaw: float = kit[2]
		var block := Kit.block_of(name)
		if posmod(roundi(yaw / 90.0), 2) == 1:
			block = Vector2(block.y, block.x)
		layout.obstacles.append(Rect2(centre - block * 0.5, block))
		layout.obstacle_kinds.append(StringName(KIT_PREFIX + name))
		layout.obstacle_yaws.append(yaw)
		var breaks: StringName = kit[3] if kit.size() > 3 else Kit.break_class_of(name)
		layout.obstacle_breaks.append(breaks)


## Rules §8г.4: an island of `theme` - rows of kits set tight (ISLAND_GAP) at
## their size now (PropScale: the island stays tight whatever the knobs).
## Each row {from, along, out, kits: [[name, yaw], ...]}: its kits one after
## another from `from` along `along` (an axis), their backs on the line through
## `from`, their depth out along `out` (the other axis, away from that line).
static func _island(layout: RoomLayout, theme: StringName, rows: Array, with: PackedInt32Array = PackedInt32Array()) -> void:
	_pad(layout)
	var members := with.duplicate()
	for row: Dictionary in rows:
		var from: Vector2 = row["from"]
		var along: Vector2 = row["along"]
		var out: Vector2 = row["out"]
		var cursor := 0.0
		for kit: Array in row["kits"]:
			var name: String = kit[0]
			var yaw: float = kit[1]
			var scale := PropScale.of_kit(name)
			var block := Kit.block_of(name)
			if posmod(roundi(yaw / 90.0), 2) == 1:
				block = Vector2(block.y, block.x)
			block *= scale
			var extent := absf(block.dot(along.abs()))
			var depth := absf(block.dot(out.abs()))
			var a := from + along * cursor
			var b := a + along * extent + out * depth
			members.append(layout.obstacles.size())
			layout.obstacles.append(Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()))
			layout.obstacle_kinds.append(StringName(KIT_PREFIX + name))
			layout.obstacle_yaws.append(yaw)
			layout.obstacle_breaks.append(Kit.break_class_of(name))
			layout.obstacle_scales.append(scale)
			cursor += extent + ISLAND_GAP
	layout.islands.append({"theme": theme, "members": members})


## §8д.3: the places of the room's assemblies, which Assemblies.dress sets: [rect, size (SMALL / MEDIUM / LARGE),
## the wall it stands against (AT_*; none: in the middle)]. Each keeps the ways round it (a touch or 2.5 m to a
## wall, a thing, a hole), off the doors, the ways in, the hazards and the shaft; a smaller one lies flush to it.
static func _places(layout: RoomLayout, places: Array) -> void:
	for place: Array in places:
		layout.places.append({"rect": place[0], "size": place[1], "wall": place[2] if place.size() > 2 else Vector2.ZERO})


## The obstacles' lists as long as the obstacles (their scales 0: not said yet).
static func _pad(layout: RoomLayout) -> void:
	while layout.obstacle_kinds.size() < layout.obstacles.size():
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < layout.obstacles.size():
		layout.obstacle_yaws.append(0.0)
	while layout.obstacle_breaks.size() < layout.obstacles.size():
		layout.obstacle_breaks.append(&"")
	while layout.obstacle_scales.size() < layout.obstacles.size():
		layout.obstacle_scales.append(0.0)


## More obstacles after _kits: [rect, kind, yaw], bearing.
static func _things_more(layout: RoomLayout, things: Array) -> void:
	for thing: Array in things:
		layout.obstacles.append(thing[0])
		layout.obstacle_kinds.append(thing[1])
		var yaw: float = thing[2]
		layout.obstacle_yaws.append(yaw)
		layout.obstacle_breaks.append(&"")


## Kits that are no obstacles (the things of a wall, the small things on a floor) into the decor:
## [kit name, at, yaw, lift (optional)].
static func _dress(layout: RoomLayout, kits: Array) -> void:
	for kit: Array in kits:
		var kit_name: String = kit[0]
		var yaw: float = kit[2]
		var item := {"kind": "kit", "kit": kit_name, "at": kit[1], "yaw": yaw}
		if kit.size() > 3:
			var lift: float = kit[3]
			item["lift"] = lift
		layout.decor.append(item)


## The ways in from the world: [point on a wall, EntryPoint kind].
static func _ways(layout: RoomLayout, ways: Array) -> void:
	layout.entry_points = PackedVector2Array()
	layout.entry_kinds = []
	for way: Array in ways:
		layout.entry_points.append(way[0] as Vector2)
		layout.entry_kinds.append(way[1])


## The hazards as many as `env/count_max` lets, in this order (0: none, as for
## every room): [kind, point or Rect2].
static func _hazards(layout: RoomLayout, hazards: Array) -> void:
	layout.hatches = []
	layout.panels = PackedVector2Array()
	layout.pipes = PackedVector2Array()
	layout.barrels = PackedVector2Array()
	var room := roundi(EnvTargets.tuned(&"env/count_max")) - layout.drops.size()
	for hazard: Array in hazards:
		if room <= 0:
			break
		match hazard[0]:
			EnvTarget.KIND_PANEL:
				layout.panels.append(hazard[1] as Vector2)
			EnvTarget.KIND_PIPE:
				layout.pipes.append(hazard[1] as Vector2)
			EnvTarget.KIND_HATCH:
				layout.hatches.append(hazard[1])
			_:
				layout.barrels.append(hazard[1] as Vector2)
		room -= 1


## The solid of a room laid as its ways (the net of ducts): what of `room` none
## of `floors` covers, cut into rectangles - the rows of the grid of their
## edges, a row's spans joined with the same spans of the row above. The same
## rectangles in the same order every time.
static func _carve(room: Rect2, floors: Array[Rect2]) -> Array[Rect2]:
	var xs: Array[float] = [room.position.x, room.end.x]
	var ys: Array[float] = [room.position.y, room.end.y]
	for way in floors:
		for x: float in [way.position.x, way.end.x]:
			if x > room.position.x and x < room.end.x and not xs.has(x):
				xs.append(x)
		for y: float in [way.position.y, way.end.y]:
			if y > room.position.y and y < room.end.y and not ys.has(y):
				ys.append(y)
	xs.sort()
	ys.sort()
	var out: Array[Rect2] = []
	var growing: Dictionary = {}
	for j in ys.size() - 1:
		var middle_y := (ys[j] + ys[j + 1]) * 0.5
		var spans: Array[Vector2] = []
		var i := 0
		while i < xs.size() - 1:
			if _covered(Vector2((xs[i] + xs[i + 1]) * 0.5, middle_y), floors):
				i += 1
				continue
			var start := xs[i]
			while i < xs.size() - 1 and not _covered(Vector2((xs[i] + xs[i + 1]) * 0.5, middle_y), floors):
				i += 1
			spans.append(Vector2(start, xs[i]))
		var next: Dictionary = {}
		for span in spans:
			if growing.has(span):
				var block: Rect2 = growing[span]
				block.size.y = ys[j + 1] - block.position.y
				next[span] = block
			else:
				next[span] = Rect2(span.x, ys[j], span.y - span.x, ys[j + 1] - ys[j])
		for span: Vector2 in growing:
			if not next.has(span):
				out.append(growing[span])
		growing = next
	for span: Vector2 in growing:
		out.append(growing[span])
	return out


static func _covered(point: Vector2, floors: Array[Rect2]) -> bool:
	for way in floors:
		if way.has_point(point):
			return true
	return false


## §8а.5: the door places of a room of the tier's pool - its two of RoomTemplates and a third where a doorway
## fits: on the same wall first, the spot nearest its middle that keeps clear of the shaft, of the things by the
## wall, of the ways in and the hazards on it and DOOR_STEP from the other doors; on a side wall when the far one is full.
static func _three_doors(layout: RoomLayout) -> PackedVector2Array:
	var doors := layout.doors.duplicate()
	if doors.is_empty():
		return doors
	var half := layout.size * 0.5
	var walls: Array[Vector2] = [layout.inward_normal(doors[0])]
	for normal: Vector2 in [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]:
		# Not the wall of the way in (the near one).
		var spawn_side := Vector2(signf(layout.player_spawn.x), 0.0) if absf(layout.player_spawn.x) > absf(layout.player_spawn.y) else Vector2(0.0, signf(layout.player_spawn.y))
		if not walls.has(normal) and normal != -spawn_side:
			walls.append(normal)
	for normal in walls:
		var along := Vector2(normal.y, -normal.x).abs()
		var reach := (half.x if along.x > 0.5 else half.y) - DOOR_CORNER
		var wall_point := -normal * Vector2(half.x, half.y)
		var best := Vector2.INF
		var offset := 0.0
		while offset <= reach:
			for side: float in [1.0, -1.0]:
				var at := wall_point + along * offset * side
				if best == Vector2.INF and _door_fits(layout, at, normal, doors):
					best = at
			offset += 0.5
		if best != Vector2.INF:
			doors.append(best)
			return doors
	return doors


static func _door_fits(layout: RoomLayout, at: Vector2, normal: Vector2, doors: PackedVector2Array) -> bool:
	for other in doors:
		if other.distance_to(at) < RoomTemplates.DOOR_STEP:
			return false
	var along := Vector2(normal.y, -normal.x).abs()
	var front := Rect2(at - along * DOOR_HALF, Vector2.ZERO).expand(at + along * DOOR_HALF + normal * DOOR_FRONT).expand(at - along * DOOR_HALF + normal * DOOR_FRONT)
	if layout.has_shaft() and layout.shaft.grow(0.8).intersects(front):
		return false
	for rect in layout.obstacles:
		if rect.grow(0.3).intersects(front):
			return false
	# Nor before the places of its assemblies (set after the doors).
	for place in layout.places:
		if (place["rect"] as Rect2).grow(0.3).intersects(front):
			return false
	for drop in layout.drops:
		if drop.intersects(front):
			return false
	for hatch in layout.hatches:
		if hatch.grow(0.5).intersects(front):
			return false
	for point in layout.entry_points + layout.panels + layout.pipes:
		if point.distance_to(at) < DOOR_HALF + 1.0:
			return false
	return true
