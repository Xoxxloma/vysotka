## The author (11 Dec, the polish backlog: «больше вещей на верхней части стен —
## полки, трубы, провода, плакаты: её видно с камеры»; «можно действительно
## немного подгрузить»): tier 1's places hang more on their walls, by their
## passports' kits (WALL_KITS of their kits):
## - along the free runs of the side walls and the inner walls' side faces
##   (RoomMounts: clear of the doorways, the ways in, the hazards on the wall,
##   the cold tubes, the shaft and what is tall against it) pipes and wires,
##   shelves, stands, portraits - where nothing stands under the run, or the
##   high ones (LOW_OF) over what stands lower; at most FILL of a run. The north
##   walls (the camera's) stay the lit poster's, the paper posters' and the
##   neon's (§8е.6в, PosterLook: a north wall first), and the run with most of
##   the ad hologram's spots stays whole (Hologram.spots_on). They cut the mounts
##   made after (RoomMounts.NOT_NEON);
## - along the top of the room's north, east and west walls a run of pipes and
##   wires (TOP), over all of that, broken at the doorways, the ways in, the shaft.
## By the room's seed and each wall's place as the plain room has it, so a
## mirrored room hangs the mirror of the plain one's (its mounts mirrored).
## Not a class (tools/code_rules_classes.txt): RoomTemplates.WALL_DRESS.
extends RefCounted

## The wall kits a place hangs (each cuts the mounts: RoomMounts.NOT_NEON).
const WALL_KITS: Array[String] = ["wall_pipes", "wall_kitchen", "wall_stand", "wall_portraits", "wall_pipes_run", "wall_shelf_high"]
## The high ones (their lowest thing this high, m) hang over what stands against
## the wall lower than that by ABOVE_CLEAR; the others only where nothing stands.
const LOW_OF: Dictionary[String, float] = {"wall_pipes_run": 1.97, "wall_shelf_high": 1.5}
const ABOVE_CLEAR := 0.12
## The run of pipes and wires along the top of the room's walls (2.6-2.97 m:
## over the cold tubes 2.55, the signs and the posters, under the walls' top 3)
## in TOP's segments end to end; broken at the doorways and their boards
## (TOP_DOOR_CLEAR), the ways in, the shaft; a wall of the three left bare at
## TOP_WALL_SKIP, a segment at TOP_GAP (worn pipes, not a drawn line).
const TOP := "wall_pipes_top"
const TOP_DOOR_CLEAR := 1.7
const TOP_WAY_CLEAR := 1.2
const TOP_WALL_SKIP := 0.25
const TOP_GAP := 0.15
const FILL := 0.75
const RUN_MARGIN := 0.2
const GAP_MIN := 0.6
const GAP_MAX := 1.6
## A kit this far off the wall's line (as the templates' hand-hung ones).
const WALL_OFF := 0.02
## Clear of the wall kits already there that are no mount's cut (the cables, the eye).
const KIT_CLEAR := 0.4


## Hangs `layout`'s walls when it is one of tier 1's places, `id` (its template:
## a mirrored layout's id says so), by `seed`.
static func dress(layout: RoomLayout, id: StringName, seed: int) -> void:
	var kits := kits_of(id)
	if kits.is_empty():
		return
	var flip := -1.0 if String(layout.id).ends_with("_mirrored") else 1.0
	var mounts := RoomMounts.of(layout).filter(func(mount: Dictionary) -> bool:
		return int(mount.get("yields", -1)) < 0 and StringName(mount.get("side", &"")) != RoomMounts.NORTH)
	var holo := _hologram_keep(layout, mounts, flip)
	var others := _others(layout)
	for mount: Dictionary in mounts:
		if mount == holo:
			continue
		var inward: Vector2 = mount["inward"]
		var at: Vector2 = mount["at"]
		var half := float(mount["width"]) * 0.5
		var above := float(mount.get("above", 0.0))
		var hung := kits.filter(func(kit: String) -> bool: return above <= 0.0 or float(LOW_OF.get(kit, 0.0)) >= above + ABOVE_CLEAR)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([id, seed, &"wall_dress", _key(mount, flip)])
		var run := Vector2(-half + RUN_MARGIN, half - RUN_MARGIN)
		var budget := (run.y - run.x) * FILL
		var cursor := run.x + rng.randf_range(0.0, GAP_MIN)
		while budget > 0.0:
			# One of the place's kits that fits what is left of the run.
			var fitting := hung.filter(func(kit: String) -> bool:
				var each := RoomMounts._width_of(kit)
				return each <= budget + 0.01 and cursor + each <= run.y)
			if fitting.is_empty():
				break
			var name: String = fitting[rng.randi_range(0, fitting.size() - 1)]
			var width := RoomMounts._width_of(name)
			# Along +z on a side wall either way: the mirror keeps the order.
			var middle := at + Vector2(0.0, cursor + width * 0.5)
			if _near(others, middle, width):
				cursor += width * 0.5
				continue
			layout.decor.append({"kind": "kit", "kit": name, "at": middle + inward * WALL_OFF, "yaw": yaw_of(inward)})
			budget -= width
			cursor += width + rng.randf_range(GAP_MIN, GAP_MAX)
	_top_runs(layout, id, seed, flip)


## The wall kits place `id` hangs: its passport's of WALL_KITS; none but on
## tier 1's places (the net of ducts its ribs alone).
static func kits_of(id: StringName) -> Array[String]:
	var out: Array[String] = []
	if not PlaceRooms.IDS.has(id) or id == PlaceRooms.VENT_DUCTS:
		return out
	for kit: Variant in PlaceRooms.passport(id).get("kits", []):
		if WALL_KITS.has(String(kit)):
			out.append(String(kit))
	return out


## A wall kit's turn for a wall whose inside looks `inward` (the templates' own).
static func yaw_of(inward: Vector2) -> float:
	if inward.x < -0.5:
		return 90.0
	if inward.x > 0.5:
		return -90.0
	return 0.0


## A mount as the plain room has it (`flip` -1 for a mirrored one): its side
## (east and west swapped back) and place - the same key for both rooms.
static func _key(mount: Dictionary, flip: float) -> Array:
	var side := StringName(mount.get("side", &""))
	if flip < 0.0:
		side = {RoomMounts.EAST: RoomMounts.WEST, RoomMounts.WEST: RoomMounts.EAST}.get(side, side)
	var at: Vector2 = mount["at"]
	return [side, roundi(at.x * flip * 10.0), roundi(at.y * 10.0)]


## The top run of the room's north, east and west walls (TOP) where place `id`'s
## passport has it: the walls' lines less their doorways, ways in and the shaft.
static func _top_runs(layout: RoomLayout, id: StringName, seed: int, flip: float) -> void:
	if not (PlaceRooms.passport(id).get("kits", []) as Array).has(TOP):
		return
	var width := RoomMounts._width_of(TOP)
	for line: Dictionary in RoomMounts._lines(layout).slice(0, 3):
		var from: Vector2 = line["from"]
		var along: Vector2 = line["along"]
		var inward: Vector2 = line["inward"]
		var wall := {"side": line["side"], "at": from + along * float(line["length"]) * 0.5}
		if _chance([id, seed, &"top_wall", _key(wall, flip)]) < TOP_WALL_SKIP:
			continue
		var free: Array[Vector2] = [Vector2(0.0, float(line["length"]))]
		var points: Array = []
		for door in layout.doors:
			points.append([door, TOP_DOOR_CLEAR])
		for way in layout.entry_points:
			points.append([way, TOP_WAY_CLEAR])
		for point: Array in points:
			var on := RoomMounts._on_line(line, point[0])
			if on.y <= RoomMounts.ON_LINE:
				free = RoomMounts._without(free, Vector2(on.x - float(point[1]), on.x + float(point[1])))
		if layout.has_shaft():
			var span := RoomMounts._span(line, layout.shaft)
			if span != Vector2.INF:
				free = RoomMounts._without(free, span)
		for run in free:
			var count := floori((run.y - run.x) / width)
			var start := run.x + ((run.y - run.x) - count * width) * 0.5
			for i in count:
				var at := from + along * (start + width * (i + 0.5)) + inward * WALL_OFF
				if _chance([id, seed, &"top_gap", _key({"side": line["side"], "at": at}, flip)]) < TOP_GAP:
					continue
				layout.decor.append({"kind": "kit", "kit": TOP, "at": at, "yaw": yaw_of(inward)})


## A draw in [0, 1) by `key` alone.
static func _chance(key: Array) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	return rng.randf()


## The widest mount with a spot of the ad hologram (PosterLook.hologram_spot's,
## Hologram.spots_on - their count is no mirror's: by the width), a tie to the
## first as the plain room has them; {} none.
static func _hologram_keep(layout: RoomLayout, mounts: Array, flip: float) -> Dictionary:
	var holes := PlaceLook.floor_holes(layout)
	var doors := PlaceLook.doorways(layout)
	var best: Dictionary = {}
	var widest := 0.0
	var best_key := ""
	for mount: Dictionary in mounts:
		if Hologram.spots_on(layout, mount, holes, doors).is_empty():
			continue
		var width := snappedf(float(mount["width"]), 0.01)
		var key := str(_key(mount, flip))
		if width > widest or (is_equal_approx(width, widest) and key < best_key):
			widest = width
			best = mount
			best_key = key
	return best


## The wall kits there that no mount cuts out (RoomMounts.NOT_NEON): [place, width].
static func _others(layout: RoomLayout) -> Array:
	var out := []
	for item in layout.decor:
		if String(item.get("kind", "")) == "kit" and not RoomMounts.NOT_NEON.has(String(item.get("kit", ""))):
			out.append([item["at"], RoomMounts._width_of(String(item["kit"]))])
	return out


static func _near(others: Array, at: Vector2, width: float) -> bool:
	for other: Array in others:
		if (other[0] as Vector2).distance_to(at) < (width + float(other[1])) * 0.5 + KIT_CLEAR:
			return true
	return false
