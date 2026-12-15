## The author (11 Dec, the polish backlog: «пол — в основном ровная плитка»; «да,
## можно чуть больше изменить», tier 1 only): the open floor of tier 1's tiled
## places (PlaceRooms.IDS on SURFACE_TILES - the kitchen, the hall, the gallery,
## the three corridors) worn through - patches of parquet, linoleum and ripped
## tiles' concrete (PlaceLook's torn pieces), two of them near the room's middle,
## and litter between. §8г.3 holds: no patch under an island or a thing (the
## open floor only, layout.is_free), nor at a doorway, a way in or a hazard;
## over a hole PlaceLook cuts it (its cells). Data of the layout, by the room's
## seed (RoomTemplates.make): the same room the same floor. Not a class
## (tools/code_rules_classes.txt): RoomTemplates.FLOOR_WEAR.
extends RefCounted

const SURFACES: Array[String] = ["concrete", "linoleum", "parquet"]
## The parquet's picture is a neutral dark grey: PlaceLook's cold lift made it
## slate, the dark patch §8г.3 took away - warmed to worn wood ("lift" of a patch).
const PARQUET_LIFT := Color(2.3, 1.9, 1.5)
## A patch for this many square metres of the room's floor; no fewer, no more.
const AREA_PER_PATCH := 30.0
const PATCHES_MIN := 3
const PATCHES_MAX := 9
## Of them near the room's middle (the author's «особенно в центре»).
const MIDDLE_PATCHES := 2
const PATCH_SIZE_MIN := Vector2(1.3, 1.1)
const PATCH_SIZE_MAX := Vector2(2.8, 2.2)
## The open floor a patch's middle needs round it, and its distance from another's.
const FREE_RADIUS := 0.9
const APART := 2.2
## Clear of a doorway and a way in, of a hazard on the floor or the wall.
const DOOR_CLEAR := 2.2
const WAY_CLEAR := 1.6
const HAZARD_CLEAR := 1.2
## Litter between: a decal for this many square metres, of the place's own kinds.
const AREA_PER_LITTER := 80.0
const LITTER_SIZE := Vector2(1.0, 1.6)
const LITTER: Array[String] = ["debris", "newspapers", "folders"]
const GRID := 0.5
## A patch's torn pieces (PlaceLook: 0.6-1 of it, shifted up to 0.2, turned)
## reach this share of its diagonal from its middle.
const REACH := 0.6
## The room's own bodies: the litter keeps off these alone.
const STRUCTURE: Array[StringName] = [CorridorTemplate.WALL, RoomTemplates.PILLAR, PlaceRooms.DUCT, PlaceRooms.DUCT_WALL, PlaceRooms.MAINS, PlaceRooms.SCAFFOLD]


## Wears `layout`'s floor when it is a tiled place of tier 1, `id` (its template:
## a mirrored layout's id says so), by `seed`.
static func lay(layout: RoomLayout, id: StringName, seed: int) -> void:
	if not applies(layout, id):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([layout.id, seed, &"floor_wear"])
	var spots := _spots(layout)
	if spots.is_empty():
		return
	var wanted := clampi(roundi(layout.size.x * layout.size.y / AREA_PER_PATCH), PATCHES_MIN, PATCHES_MAX)
	var taken: Array[Vector2] = []
	# The middle's first: the spots nearest it, one of the few nearest by turn.
	var by_middle := spots.duplicate()
	by_middle.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length() < b.length())
	for i in MIDDLE_PATCHES:
		var near := by_middle.filter(func(at: Vector2) -> bool: return _apart(at, taken))
		if near.is_empty():
			break
		_patch(layout, near[rng.randi_range(0, mini(5, near.size() - 1))], rng, taken)
	_shuffle(spots, rng)
	for at in spots:
		if taken.size() >= wanted:
			break
		if _apart(at, taken):
			_patch(layout, at, rng, taken)
	var kinds := _litter_kinds(id)
	if kinds.is_empty():
		return
	# The litter by the room's walls, columns and masses alone, its own draw: the
	# same whatever the props' scale (§8г.1: the stains keep theirs) - by a thing
	# or a little under it, as an island's litter at its edges (§8г.4).
	var litter := maxi(roundi(layout.size.x * layout.size.y / AREA_PER_LITTER), 2)
	var ground := _litter_spots(layout)
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([layout.id, seed, &"litter"])
	_shuffle(ground, draw)
	var laid: Array[Vector2] = []
	for at in ground:
		if laid.size() >= litter:
			break
		if not _apart(at, laid, APART * 1.5):
			continue
		laid.append(at)
		layout.decals.append({"at": at, "size": draw.randf_range(LITTER_SIZE.x, LITTER_SIZE.y), "kind": kinds[draw.randi_range(0, kinds.size() - 1)], "yaw": draw.randf_range(0.0, 180.0)})


## True for a tiled place of tier 1, `id` its template.
static func applies(layout: RoomLayout, id: StringName) -> bool:
	return PlaceRooms.IDS.has(id) and layout.surface == RoomLayout.SURFACE_TILES


## The points of the open floor a patch may lie on.
static func _spots(layout: RoomLayout) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var half := layout.size * 0.5
	var holes := PlaceLook.floor_holes(layout)
	var x := -half.x + 1.0
	while x <= half.x - 1.0:
		var z := -half.y + 1.0
		while z <= half.y - 1.0:
			var at := Vector2(x, z)
			if layout.is_free(at, FREE_RADIUS) and _clear(layout, at, holes):
				out.append(at)
			z += GRID
		x += GRID
	return out


## The points the litter may lie on: clear of the doorways, the ways in, the
## hazards and the holes, off the room's own bodies (STRUCTURE) - its props not asked.
static func _litter_spots(layout: RoomLayout) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var half := layout.size * 0.5
	var holes := PlaceLook.floor_holes(layout)
	var x := -half.x + 1.0
	while x <= half.x - 1.0:
		var z := -half.y + 1.0
		while z <= half.y - 1.0:
			var at := Vector2(x, z)
			if _off_structure(layout, at) and _clear(layout, at, holes):
				out.append(at)
			z += GRID
		x += GRID
	return out


static func _off_structure(layout: RoomLayout, at: Vector2) -> bool:
	for index in layout.obstacles.size():
		if STRUCTURE.has(layout.obstacle_kind(index)) and layout.obstacles[index].grow(FREE_RADIUS).has_point(at):
			return false
	return true


## Clear of the doorways, the ways in, the hazards and the holes.
static func _clear(layout: RoomLayout, at: Vector2, holes: Array[Rect2]) -> bool:
	for door in layout.doors:
		if at.distance_to(door) < DOOR_CLEAR:
			return false
	for way in layout.entry_points:
		if at.distance_to(way) < WAY_CLEAR:
			return false
	for point in Array(layout.panels) + Array(layout.pipes) + Array(layout.barrels) + Array(layout.gas):
		if at.distance_to(point) < HAZARD_CLEAR:
			return false
	for hole in holes:
		if hole.grow(HAZARD_CLEAR).has_point(at):
			return false
	return true


static func _patch(layout: RoomLayout, at: Vector2, rng: RandomNumberGenerator, taken: Array[Vector2]) -> void:
	var size := Vector2(rng.randf_range(PATCH_SIZE_MIN.x, PATCH_SIZE_MAX.x), rng.randf_range(PATCH_SIZE_MIN.y, PATCH_SIZE_MAX.y))
	# §8г.3: no reach under a thing - its torn pieces' reach (REACH of its size)
	# on open floor, shrunk till it is, or none.
	while not layout.is_free(at, size.length() * REACH):
		size *= 0.85
		if size.x < PATCH_SIZE_MIN.x * 0.7:
			return
	var patch := {"rect": Rect2(at - size * 0.5, size), "surface": SURFACES[rng.randi_range(0, SURFACES.size() - 1)], "yaw": rng.randf_range(0.0, 90.0)}
	if patch["surface"] == "parquet":
		patch["lift"] = PARQUET_LIFT
	layout.floor_patches.append(patch)
	taken.append(at)


static func _apart(at: Vector2, taken: Array[Vector2], apart: float = APART) -> bool:
	for other in taken:
		if at.distance_to(other) < apart:
			return false
	return true


## The litter of place `id`'s passport (its decals) of LITTER's kinds.
static func _litter_kinds(id: StringName) -> Array[String]:
	var out: Array[String] = []
	for kind: Variant in PlaceRooms.passport(id).get("decals", []):
		if LITTER.has(String(kind)):
			out.append(String(kind))
	return out


static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep: Variant = items[i]
		items[i] = items[j]
		items[j] = keep
