## The kit a place of PlaceRooms is laid with: its obstacles' kinds and the sizes of its places, how its things,
## kits, places, ways in and hazards go in, the solid of a net of ducts, a fork's third door.
class_name PlaceKit
extends RefCounted

const WALL := &"wall"
## The rooms of the vents: a concrete duct (a column of the walls' concrete, no neon: those rooms are dark)
## and a row of the heating mains on their supports.
const DUCT := &"duct"
const MAINS := &"mains"
## The net of ducts: the steel between two ducts (PlaceKit.carve), drawn
## cut low (ObstacleLook._duct_wall) so the ducts show from the camera.
const DUCT_WALL := &"duct_wall"
## A wall kit on a duct wall's side instead of a room's 3 m wall: lowered so
## its top (the cables' tray, WALL_KIT_TOP on a room's wall) runs just under
## the cut's edge (PlaceKit.mass_height(), §8д.8) - the camera sees it there.
const WALL_KIT_TOP := 2.4
## The Housekeeper's eye's top on a room's wall (its bracket, upravdom_eye).
const EYE_TOP := 2.9

## Rules §8д.8: the masses of the ducts (PlaceKit.DUCT_WALL steel, PlaceKit.DUCT concrete) cut this high
## (`vent/mass_height`), a concrete slab on the cut (a dark cut read as a hole), not see-through. The height keeps
## one standing close behind a mass, on the far side from the camera, seen from his waist and his crown
## wherever the camera's bounds hold its focus.
const MASS_HEIGHT := 1.2
const MASS_KEY := &"vent/mass_height"


## How high the ducts' masses are cut now (MASS_HEIGHT; the next room reads it).
static func mass_height() -> float:
	return maxf(Tuning.f(MASS_KEY, MASS_HEIGHT), 0.3)


## How far a wall kit is lowered on a duct wall's side now (negative): its
## things `top` high on a room's wall then end just under the cut.
static func on_duct_cut(top: float = WALL_KIT_TOP) -> float:
	return mass_height() - top
const SCAFFOLD := &"scaffold"


## Rules §8г.4: an island's theme (RoomLayout.islands): the rows of seats; the
## other rooms' islands are assemblies (rooms/kits).
const ISLAND_SEATS := &"seats"
## The things of an island stand this close (§8г.4: tight).
const ISLAND_GAP := 0.1
## §8д.3: the sizes of the places (add_places) and the walls they stand against - the normal into the room from it.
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
## The rooms' ids every layout reads (the registry is RoomTemplates).
const TIER_REST := &"hall"
## Tier 2's places' prefix (TierDef.prefix's "t2_"), for the looks and pieces that still tell tier 2's places by
## their id until they read the tier's dress (TierDress); a place's prefix is prefix_of().
const T2_PREFIX := "t2_"
## The obstacle kinds of a room (RoomLayout.obstacle_kinds) beside the places' own.
const PILLAR := &"pillar"
const TABLE := &"table"
## Two door places stand this far apart; the first is the middle of the far wall.
const DOOR_STEP := 3.5
## The rest room's assemblies are the flats' and the common ones (§8д.5), in its places (PlaceKit.add_places'
## rows): a medium one by the far wall, one by the near wall, a small one by each.
const REST_THEMES: Array[StringName] = [Kit.FLATS, Kit.COMMON]
## Rules §8г.21, the place's passport: what may be in a place - its floor (surfaces, patches), exits
## (RoomLayout.EXIT_*), railings (false: none, §8г.20; true when not said), ways in (EntryPoint kinds), obstacle
## kinds, kits, decor models, hazards, decor and decal kinds. test_room_passports holds every template to its own,
## plain and mirrored. The flats' places got theirs with the islands (§8г.4); the boss's arena keeps §7а.8.
## A place's "themes" (Kit.THEMES, §8д.5) choose its assemblies, "also" names assemblies of other themes it
## takes: the stairs take the flats' by a wall, the vents only the common crates (the chamber the wrecks too).
const STAIRS_ALSO: Array[String] = ["flat_barricade", "flat_kids", "flat_coats"]
## A fight room's open lift shaft at its far wall (RoomTemplates' forms, the places, the small rooms).
const SHAFT_SIZE := Vector2(3.0, 3.0)
const HOLE_MARGIN := 0.1
## The things of a wall never lie over a doorway - this much clear on each side of a door and over it, as
## far as DOORWAY_DEPTH into the room (and DOORWAY_BEHIND into the wall). A thing on the floor lower than
## WALL_THING_FROM (a mat, shoes at a flat's door) stays.
const DOOR_CLEAR := 0.3
const DOORWAY_DEPTH := 0.35
const DOORWAY_BEHIND := 0.3


static func blank(size: Vector2, spawn: Vector2, spawns: Array[Vector2]) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.size = size
	layout.player_spawn = spawn
	layout.enemy_spawns = PackedVector2Array(spawns)
	return layout


## Obstacles with their kinds and the yaw (degrees) their things are turned by.
static func add_things(layout: RoomLayout, things: Array) -> void:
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


## Kits that are obstacles (Kit, game/rooms/kits), after add_things: [kit name, centre, yaw (degrees: the kit's
## front turned from +Z, south; 180 faces north, -90 east, 90 west), break class (optional: the kit's own)].
## Its obstacle is the kit's block turned by the yaw to the nearest quarter.
static func add_kits(layout: RoomLayout, kits: Array) -> void:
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
		layout.obstacle_kinds.append(StringName(PropScale.KIT_PREFIX + name))
		layout.obstacle_yaws.append(yaw)
		var breaks: StringName = kit[3] if kit.size() > 3 else Kit.break_class_of(name)
		layout.obstacle_breaks.append(breaks)


## The layout's things of an ordinary fight (RoomLayout.fight_kits) among its obstacles.
static func lay_fight_kits(layout: RoomLayout) -> void:
	add_kits(layout, layout.fight_kits)
	layout.fight_kits = []


## add_kits' rows flipped left-right.
static func flip_kits(kits: Array) -> Array:
	var out: Array = []
	for kit: Array in kits:
		var centre: Vector2 = kit[1]
		var yaw: float = kit[2]
		out.append([kit[0], Vector2(-centre.x, centre.y), -yaw] + kit.slice(3))
	return out


## Rules §8г.4: an island of `theme` - rows of kits set tight (ISLAND_GAP) at
## their size now (PropScale: the island stays tight whatever the knobs).
## Each row {from, along, out, kits: [[name, yaw], ...]}: its kits one after
## another from `from` along `along` (an axis), their backs on the line through
## `from`, their depth out along `out` (the other axis, away from that line).
static func add_island(layout: RoomLayout, theme: StringName, rows: Array, with: PackedInt32Array = PackedInt32Array()) -> void:
	pad(layout)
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
			layout.obstacle_kinds.append(StringName(PropScale.KIT_PREFIX + name))
			layout.obstacle_yaws.append(yaw)
			layout.obstacle_breaks.append(Kit.break_class_of(name))
			layout.obstacle_scales.append(scale)
			cursor += extent + ISLAND_GAP
	layout.islands.append({"theme": theme, "members": members})


## §8д.3: the places of the room's assemblies, which Assemblies.dress sets: [rect, size (SMALL / MEDIUM / LARGE),
## the wall it stands against (AT_*; none: in the middle)]. Each keeps the ways round it (a touch or 2.5 m to a
## wall, a thing, a hole), off the doors, the ways in, the hazards and the shaft; a smaller one lies flush to it.
static func add_places(layout: RoomLayout, places: Array) -> void:
	for place: Array in places:
		layout.places.append({"rect": place[0], "size": place[1], "wall": place[2] if place.size() > 2 else Vector2.ZERO})


## The obstacles' lists as long as the obstacles (their scales 0: not said yet).
static func pad(layout: RoomLayout) -> void:
	while layout.obstacle_kinds.size() < layout.obstacles.size():
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < layout.obstacles.size():
		layout.obstacle_yaws.append(0.0)
	while layout.obstacle_breaks.size() < layout.obstacles.size():
		layout.obstacle_breaks.append(&"")
	while layout.obstacle_scales.size() < layout.obstacles.size():
		layout.obstacle_scales.append(0.0)


## More obstacles after add_kits: [rect, kind, yaw], bearing.
static func add_things_more(layout: RoomLayout, things: Array) -> void:
	for thing: Array in things:
		layout.obstacles.append(thing[0])
		layout.obstacle_kinds.append(thing[1])
		var yaw: float = thing[2]
		layout.obstacle_yaws.append(yaw)
		layout.obstacle_breaks.append(&"")


## Kits that are no obstacles (the things of a wall, the small things on a floor) into the decor:
## [kit name, at, yaw, lift (optional)].
static func add_decor(layout: RoomLayout, kits: Array) -> void:
	for kit: Array in kits:
		var kit_name: String = kit[0]
		var yaw: float = kit[2]
		var item := {"kind": "kit", "kit": kit_name, "at": kit[1], "yaw": yaw}
		if kit.size() > 3:
			var lift: float = kit[3]
			item["lift"] = lift
		layout.decor.append(item)


## The ways in from the world: [point on a wall, EntryPoint kind].
static func set_ways(layout: RoomLayout, ways: Array) -> void:
	layout.entry_points = PackedVector2Array()
	layout.entry_kinds = []
	for way: Array in ways:
		layout.entry_points.append(way[0] as Vector2)
		layout.entry_kinds.append(way[1])


## The hazards as many as `env/count_max` lets, in this order (0: none, as for
## every room): [kind, point or Rect2].
static func set_hazards(layout: RoomLayout, hazards: Array) -> void:
	layout.hatches = []
	layout.panels = PackedVector2Array()
	layout.pipes = PackedVector2Array()
	layout.barrels = PackedVector2Array()
	var room := roundi(EnvKnobs.tuned(&"env/count_max")) - layout.drops.size()
	for hazard: Array in hazards:
		if room <= 0:
			break
		match hazard[0]:
			RoomLayout.HAZARD_PANEL:
				layout.panels.append(hazard[1] as Vector2)
			RoomLayout.HAZARD_PIPE:
				layout.pipes.append(hazard[1] as Vector2)
			RoomLayout.HAZARD_HATCH:
				layout.hatches.append(hazard[1])
			_:
				layout.barrels.append(hazard[1] as Vector2)
		room -= 1


## The solid of a room laid as its ways (the net of ducts): what of `room` none
## of `floors` covers, cut into rectangles - the rows of the grid of their
## edges, a row's spans joined with the same spans of the row above. The same
## rectangles in the same order every time.
static func carve(room: Rect2, floors: Array[Rect2]) -> Array[Rect2]:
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
			if covered(Vector2((xs[i] + xs[i + 1]) * 0.5, middle_y), floors):
				i += 1
				continue
			var start := xs[i]
			while i < xs.size() - 1 and not covered(Vector2((xs[i] + xs[i + 1]) * 0.5, middle_y), floors):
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


static func covered(point: Vector2, floors: Array[Rect2]) -> bool:
	for way in floors:
		if way.has_point(point):
			return true
	return false


## §8а.5: the door places of a room of the tier's pool - its two of RoomTemplates and a third where a doorway
## fits: on the same wall first, the spot nearest its middle that keeps clear of the shaft, of the things by the
## wall, of the ways in and the hazards on it and DOOR_STEP from the other doors; on a side wall when the far one is full.
static func three_doors(layout: RoomLayout) -> PackedVector2Array:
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
				if best == Vector2.INF and door_fits(layout, at, normal, doors):
					best = at
			offset += 0.5
		if best != Vector2.INF:
			doors.append(best)
			return doors
	return doors


static func door_fits(layout: RoomLayout, at: Vector2, normal: Vector2, doors: PackedVector2Array) -> bool:
	for other in doors:
		if other.distance_to(at) < DOOR_STEP:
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

## Two places in the wall far from the entrance: its middle, and one beside it
## on the side the shaft is not on.
static func door_places(layout: RoomLayout) -> PackedVector2Array:
	var half := layout.size * 0.5
	if absf(layout.player_spawn.x) > absf(layout.player_spawn.y):
		# The entrance is at a side wall: the far wall is the opposite side.
		var x := -signf(layout.player_spawn.x) * half.x
		return PackedVector2Array([Vector2(x, 0.0), Vector2(x, -DOOR_STEP)])
	var z := -signf(layout.player_spawn.y) * half.y
	var side := -1.0
	if layout.has_shaft() and layout.shaft.get_center().x < 0.0:
		side = 1.0
	return PackedVector2Array([Vector2(0.0, z), Vector2(side * DOOR_STEP, z)])


## A form flipped left-right: its id, obstacles, spawns, shaft, doors, gas, drops, places and spare junk.
static func mirror_form(layout: RoomLayout) -> void:
	layout.id = StringName(String(layout.id) + "_mirrored")
	var flipped: Array[Rect2] = []
	for rect in layout.obstacles:
		flipped.append(Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y))
	layout.obstacles = flipped
	# The kinds follow their obstacles: the order of the list is kept.
	layout.player_spawn.x = -layout.player_spawn.x
	var spawns := PackedVector2Array()
	for point in layout.enemy_spawns:
		spawns.append(Vector2(-point.x, point.y))
	layout.enemy_spawns = spawns
	if layout.has_shaft():
		layout.shaft = Rect2(-layout.shaft.end.x, layout.shaft.position.y, layout.shaft.size.x, layout.shaft.size.y)
	var doors := PackedVector2Array()
	for point in layout.doors:
		doors.append(Vector2(-point.x, point.y))
	layout.doors = doors
	var gas := PackedVector2Array()
	for point in layout.gas:
		gas.append(Vector2(-point.x, point.y))
	layout.gas = gas
	var drops: Array[Rect2] = []
	for rect in layout.drops:
		drops.append(Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y))
	layout.drops = drops
	# The places of its assemblies, their walls with them (§8д.3).
	var places: Array[Dictionary] = []
	for place in layout.places:
		var copy := place.duplicate()
		var rect: Rect2 = place["rect"]
		copy["rect"] = Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y)
		var wall: Vector2 = place.get("wall", Vector2.ZERO)
		copy["wall"] = Vector2(-wall.x, wall.y)
		places.append(copy)
	layout.places = places
	var junk: Array[Dictionary] = []
	for spare in layout.spare_junk:
		var spare_yaw: float = spare.get("yaw", 0.0)
		junk.append({"at": Vector2(-(spare["at"] as Vector2).x, (spare["at"] as Vector2).y), "yaw": -spare_yaw})
	layout.spare_junk = junk

## A place flipped left-right: mirror_form(), and what a place lays besides (yaws, hazards, ways in, patches,
## decals, decor).
static func mirror(layout: RoomLayout) -> void:
	mirror_form(layout)
	layout.fight_kits = flip_kits(layout.fight_kits)
	var yaws: Array[float] = []
	for yaw in layout.obstacle_yaws:
		yaws.append(-yaw)
	layout.obstacle_yaws = yaws
	layout.hatches = _flip_rects(layout.hatches)
	var stands: Array[Vector3] = []
	for stand in layout.stands:
		stands.append(Vector3(-stand.x, stand.y, stand.z))
	layout.stands = stands
	layout.panels = _flipped(layout.panels)
	layout.pipes = _flipped(layout.pipes)
	layout.barrels = _flipped(layout.barrels)
	layout.entry_points = _flipped(layout.entry_points)
	var patches: Array[Dictionary] = []
	for patch in layout.floor_patches:
		var copy := patch.duplicate()
		copy["rect"] = _flip_rect(patch["rect"] as Rect2)
		patches.append(copy)
	layout.floor_patches = patches
	var decals: Array[Dictionary] = []
	for decal in layout.decals:
		var copy := decal.duplicate()
		copy["at"] = Vector2(-(decal["at"] as Vector2).x, (decal["at"] as Vector2).y)
		var decal_yaw: float = decal.get("yaw", 0.0)
		copy["yaw"] = -decal_yaw
		decals.append(copy)
	layout.decals = decals
	var decor: Array[Dictionary] = []
	for item in layout.decor:
		var copy := item.duplicate()
		for key: String in ["at", "from_point", "to_point"]:
			if copy.has(key):
				copy[key] = Vector2(-(copy[key] as Vector2).x, (copy[key] as Vector2).y)
		if item.get("kind") == "railing" or item.get("kind") == "fallen_edge":
			var from_x: float = item["from"]
			var to_x: float = item["to"]
			copy["from"] = -to_x
			copy["to"] = -from_x
			if item.has("edge"): copy["edge"] = _flip_rect(item["edge"] as Rect2)
		elif item.get("kind") == "aisle_line":
			# A walkway's ends are points.
			copy["from"] = Vector2(-(item["from"] as Vector2).x, (item["from"] as Vector2).y)
			copy["to"] = Vector2(-(item["to"] as Vector2).x, (item["to"] as Vector2).y)
		elif item.get("kind") == "windows":
			copy["wall"] = "west" if item["wall"] == "east" else ("east" if item["wall"] == "west" else item["wall"])
		if copy.has("yaw"):
			var turned: float = copy["yaw"]
			copy["yaw"] = -turned
		if copy.has("edge"):
			copy["edge"] = _flip_rect(item["edge"] as Rect2)
		if copy.has("rect"):
			copy["rect"] = _flip_rect(item["rect"] as Rect2)
		if copy.has("skip"):
			copy["skip"] = _flip_rects(item["skip"] as Array)
		decor.append(copy)
	layout.decor = decor


static func _flip_rect(rect: Rect2) -> Rect2:
	return Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y)


static func _flip_rects(rects: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for rect: Rect2 in rects:
		out.append(_flip_rect(rect))
	return out


static func _flipped(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(Vector2(-point.x, point.y))
	return out


## The prefix of the tier whose place `id` is (TierDef.prefix, §8с.4: "t2_", "t3_", "t4_"); "" for a place of
## tier 1 and a room of no tier.
static func prefix_of(id: StringName) -> String:
	var text := String(id)
	for at: int in TierDef.TABLE:
		var prefix: String = TierDef.TABLE[at]["prefix"]
		if not prefix.is_empty() and text.begins_with(prefix):
			return prefix
	return ""


## The form a tiered place is made of (§8с.4): its id without its tier's prefix (prefix_of); `id` itself for
## any other.
static func form_of(id: StringName) -> StringName:
	var prefix := prefix_of(id)
	return id if prefix.is_empty() else StringName(String(id).trim_prefix(prefix))


## The holes of `layout`'s floor no covering lies over: its chute hatches, its
## drops and its shaft, each grown by HOLE_MARGIN.
static func floor_holes(layout: RoomLayout) -> Array[Rect2]:
	var holes: Array[Rect2] = []
	for hatch in layout.hatches:
		holes.append(hatch.grow(HOLE_MARGIN))
	for drop in layout.drops:
		holes.append(drop.grow(HOLE_MARGIN))
	if layout.has_shaft():
		holes.append(layout.shaft.grow(HOLE_MARGIN))
	return holes


## The openings of `layout`'s doors in the space of its look: the doors of the
## run (on the far wall) and the doors of the flats its enemies come in by,
## each Door.WIDTH and DOOR_CLEAR either side, as high as the door and
## DOOR_CLEAR more, from DOORWAY_BEHIND in the wall to DOORWAY_DEPTH out of it. The room's own spaces past its walls
## (alcoves) are openings too, over their walls' tops.
static func doorways(layout: RoomLayout) -> Array[AABB]:
	var places: Array[Vector2] = []
	for door in layout.doors:
		places.append(door)
	for index in layout.entry_points.size():
		if index < layout.entry_kinds.size() and layout.entry_kinds[index] == RoomLayout.ENTRY_DOOR:
			places.append(layout.entry_points[index])
	var room := layout.bounds()
	var half := Door.WIDTH * 0.5 + DOOR_CLEAR
	var high := Door.HEIGHT + DOOR_CLEAR
	var deep := DOORWAY_DEPTH + DOORWAY_BEHIND
	var out: Array[AABB] = []
	for at in places:
		var to_wall := [absf(at.y - room.position.y), absf(at.y - room.end.y), absf(at.x - room.position.x), absf(at.x - room.end.x)]
		var wall: int = to_wall.find(to_wall.min())
		match wall:
			0:
				out.append(AABB(Vector3(at.x - half, 0.0, room.position.y - DOORWAY_BEHIND), Vector3(half * 2.0, high, deep)))
			1:
				out.append(AABB(Vector3(at.x - half, 0.0, room.end.y - DOORWAY_DEPTH), Vector3(half * 2.0, high, deep)))
			2:
				out.append(AABB(Vector3(room.position.x - DOORWAY_BEHIND, 0.0, at.y - half), Vector3(deep, high, half * 2.0)))
			_:
				out.append(AABB(Vector3(room.end.x - DOORWAY_DEPTH, 0.0, at.y - half), Vector3(deep, high, half * 2.0)))
	for rect in layout.alcoves:
		var wide := rect.grow_individual(DOORWAY_DEPTH, 0.0, DOORWAY_DEPTH, 0.0)
		out.append(AABB(Vector3(wide.position.x, 0.0, wide.position.y), Vector3(wide.size.x, ArenaFrame.WALL_HEIGHT + DOOR_CLEAR, wide.size.y)))
	return out
