## A tier 1 form set as the palace (docs/levels/tier4.md §1.0 «Цвет и свет», §3), as Offices sets tier 3's: palace_*
## kits in its places (FILL, ROWS), marble columns for junk (COLUMNS), the palace's wall things (WALL_SWAPS), floors
## wall to wall with no carpet (no burgundy on the fighting floor). No class_name: preload it.
extends RefCounted

const FAR_WINDOWS := preload("res://rooms/far_windows.gd")
## The highest thing that may stand under a window (a bust on its pedestal: its glass starts at 0.83, ClassicHall).
const UNDER_WINDOW := 1.2
## tier4.md §1.0, §3 № 10: its ways on - a double door of dark wood in its casing, wide and high over the doorway cut
## through the wall (Door.WIDTH x HEIGHT), its depth off the wall. A resident's room has it for its way in too (§8яр.1).
const DOOR := "palace_door"
const DOOR_SIZE := Vector3(2.5, 2.75, 0.24)
## The floors by form (PlaceLook's surfaces, whole); a form not here FLOOR_DEFAULT.
const FLOORS: Dictionary[StringName, String] = {
	&"gallery_v2": "palace_parquet", &"corridor_t": "palace_parquet", &"corridor_l": "palace_parquet",
}
const FLOOR_DEFAULT := "palace_marble"
## A room of its own's floors as the palace's (redress_own): its parquet the palace's.
const OWN_FLOORS: Dictionary[String, String] = {"parquet": "palace_parquet"}
## Each floor's shade (PlaceLook's "lift" of its picture): under the palace's light the floor round the hero
## has a median of 0.24-0.35 (§1.0).
const FLOOR_LIFTS: Dictionary[String, Color] = {
	"palace_marble": Color(1.75, 1.75, 1.75), "palace_parquet": Color(2.0, 2.0, 2.0),
}
## tier 1's wall things the palace's in their place (the same spot, the same turn).
const WALL_SWAPS: Dictionary[String, String] = {
	"wall_kitchen": "palace_portrait_screen", "wall_portraits": "palace_portrait_screen",
	"wall_stand": "palace_portrait_screen", "hangers": "palace_sconce",
	"wall_shelf_high": "palace_sconce", "electrical": "palace_sconce",
}
## tier 1's wall and floor things the palace has none of (and every model: rubble).
const WALL_DROPS: Array[String] = [
	"wall_neon", "threshold", "edge_debris", "wall_pipes", "wall_pipes_run", "wall_pipes_top",
	"wall_cables", "fled",
]
## A form's things set as the palace's in their rects: a row of kits along the rect's
## long side, flush with its side nearest the room's walls, facing out of it.
const ROWS: Dictionary[StringName, Array] = {
	&"kit:stage": ["palace_presidium_table", "palace_presidium_table"],
	&"kit:chair_row": ["palace_banquette", "palace_banquette"],
	&"scaffold": ["palace_floor_urn", "palace_display_case", "palace_floor_urn"],
	&"kit:collapse": ["palace_palm_tub", "palace_bust_pedestal", "palace_palm_tub"],
}
## A form's heaps of junk: marble columns of the same body (ClassicHall.column).
const COLUMNS: Array[StringName] = [&"junk"]
## A form's places (its assemblies' rects): at a wall a row of FILL, off the walls one
## of FILL_MIDDLE (fill_places).
const FILL: Array = [
	["palace_sofa"], ["palace_holo_fireplace"], ["palace_banquette", "palace_banquette"],
	["palace_console_table", "palace_floor_urn"], ["palace_banquette"], ["palace_floor_urn"],
]
## A place's rows are those this share of the longest that fits, or longer.
const FULL := 0.6
const FILL_MIDDLE: Array = [
	["palace_bust_pedestal", "palace_display_case", "palace_display_case", "palace_bust_pedestal"],
	["palace_display_case", "palace_display_case"], ["palace_palm_tub", "palace_bust_pedestal", "palace_palm_tub"],
	["palace_display_case"], ["palace_bust_pedestal"],
]


## Sets a form's `layout` as the palace (the header) - its things in their rects too.
static func redress(layout: RoomLayout) -> void:
	layout.themes.assign([])
	var decor: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		var kind := String(item.get("kind", ""))
		var kit := String(item.get("kit", ""))
		if kind == "lamp" or kind == "model" or (kind == "kit" and WALL_DROPS.has(kit)):
			continue
		if kind == "kit" and WALL_SWAPS.has(kit):
			item = item.duplicate()
			item["kit"] = WALL_SWAPS[kit]
		decor.append(item)
	layout.decor = decor
	layout.decals = [] as Array[Dictionary]
	layout.surface = RoomLayout.SURFACE_TILES
	var surface: String = FLOORS.get(form_of(layout), FLOOR_DEFAULT)
	layout.floor_patches = [{
		"rect": layout.bounds(), "surface": surface, "whole": true, "lift": FLOOR_LIFTS[surface],
	}] as Array[Dictionary]
	layout.haze = 0.0
	layout.neon = false
	layout.spare_junk = [] as Array[Dictionary]
	_things(layout)
	layout.decor.append({"kind": "wainscot"})


## A dressed form's windows: its own ones and the far wall's, none behind a thing over UNDER_WINDOW.
static func windows(layout: RoomLayout) -> void:
	FAR_WINDOWS.keep_clear(layout, UNDER_WINDOW)
	FAR_WINDOWS.lay(layout, UNDER_WINDOW)


## True when `layout` is a place of tier 4 on a form of tier 1's (not a room of its own).
static func on_form(layout: RoomLayout) -> bool:
	return Palace.on(layout) and RoomForms.FIGHT_IDS.has(form_of(layout))


## The form of tier 1's `layout` is (its mirrored copy's too).
static func form_of(layout: RoomLayout) -> StringName:
	return PlaceKit.form_of(StringName(String(layout.id).trim_suffix(AssemblyPicks.MIRRORED)))


## A room of the palace's own (its things and floor its own): its floor the palace's
## picture in its shade, its dado; no windows (the auditorium's far wall is a curtain).
static func redress_own(layout: RoomLayout) -> void:
	var patches: Array[Dictionary] = []
	for patch: Dictionary in layout.floor_patches:
		var surface: String = OWN_FLOORS.get(String(patch.get("surface", "")), String(patch.get("surface", "")))
		patch = patch.duplicate()
		patch["surface"] = surface
		if FLOOR_LIFTS.has(surface):
			patch["lift"] = FLOOR_LIFTS[surface]
		patches.append(patch)
	layout.floor_patches = patches
	if not layout.decor.any(func(item: Dictionary) -> bool: return String(item.get("kind", "")) == "wainscot"):
		layout.decor.append({"kind": "wainscot"})


## The form's things as the palace's (ROWS, COLUMNS): a row's first kit takes its
## thing's place in the lists (the islands keep their indices), the rest are added.
static func _things(layout: RoomLayout) -> void:
	_pad(layout)
	var kits: Array = []
	for index in layout.obstacles.size():
		var kind := layout.obstacle_kind(index)
		if COLUMNS.has(kind):
			layout.obstacle_kinds[index] = PlaceKit.PILLAR
		elif ROWS.has(kind):
			var rect := layout.obstacles[index]
			var row := _row(layout, ROWS[kind], rect, _wall_side(layout, rect))
			if row.is_empty():
				continue
			var first: Array = row.pop_front()
			layout.obstacles[index] = _rect_of(first)
			layout.obstacle_kinds[index] = StringName(PropScale.KIT_PREFIX + String(first[0]))
			layout.obstacle_yaws[index] = float(first[2])
			layout.obstacle_breaks[index] = Kit.break_class_of(String(first[0]))
			if index < layout.obstacle_scales.size():
				layout.obstacle_scales[index] = 1.0
			kits.append_array(row)
	PlaceKit.add_kits(layout, kits)


## A form's places each a row of FILL (at a wall) or FILL_MIDDLE: of the rows that fit,
## the ones near the longest (FULL of it) - one of them by `seed`, none with a tall thing (UNDER_WINDOW) before a
## form's own window while another fits; the places then none (no assemblies here).
static func fill_places(layout: RoomLayout, seed: int) -> void:
	var kits: Array = []
	for index in layout.places.size():
		var place: Dictionary = layout.places[index]
		var rect: Rect2 = place["rect"]
		var wall: Vector2 = place.get("wall", Vector2.ZERO)
		var rows: Array = []
		var longest := 0.0
		for names: Array in (FILL if wall != Vector2.ZERO else FILL_MIDDLE):
			var row := _row(layout, names, rect, wall)
			if not row.is_empty():
				rows.append([row, _length(names)])
		var clear: Array = []
		for pair: Array in rows:
			var row: Array = pair[0]
			if not _shuts_window(layout, row):
				clear.append(pair)
		rows = clear if not clear.is_empty() else rows
		for pair: Array in rows:
			var length: float = pair[1]
			longest = maxf(longest, length)
		rows = rows.filter(func(row: Array) -> bool: return float(row[1]) >= longest * FULL)
		if not rows.is_empty():
			kits.append_array(rows[absi(hash([seed, index])) % rows.size()][0])
	PlaceKit.add_kits(layout, kits)
	layout.places = [] as Array[Dictionary]


## True when a tall thing of `row` (_row) stands before a window of `layout`.
static func _shuts_window(layout: RoomLayout, row: Array) -> bool:
	for kit: Array in row:
		var kit_name: String = kit[0]
		if Kit.high_of(kit_name) > UNDER_WINDOW and FAR_WINDOWS.before_window(layout, _rect_of(kit)):
			return true
	return false


## The rect of `kit` of a row (_row): its name, its middle, its turn.
static func _rect_of(kit: Array) -> Rect2:
	var kit_name: String = kit[0]
	var at: Vector2 = kit[1]
	var yaw: float = kit[2]
	var block := Kit.block_of(kit_name)
	if posmod(roundi(yaw / 90.0), 2) == 1:
		block = Vector2(block.y, block.x)
	return Rect2(at - block * 0.5, block)


static func _length(names: Array) -> float:
	var length := 0.0
	for name: String in names:
		length += Kit.block_of(name).x
	return length


## The kits `names` in a row along `rect`'s long side ([name, centre, yaw] each),
## flush one to the next and with `rect`'s side by `wall` (the way into the room from
## the wall; ZERO: centred), facing out of it; [] when they do not fit.
static func _row(_layout: RoomLayout, names: Array, rect: Rect2, wall: Vector2) -> Array:
	var along_x := rect.size.x >= rect.size.y if wall == Vector2.ZERO else absf(wall.y) > 0.5
	var yaw := -rad_to_deg(atan2(wall.x, wall.y)) if wall != Vector2.ZERO else (0.0 if along_x else 90.0)
	var blocks: Array[Vector2] = []
	var length := 0.0
	var depth := 0.0
	for name: String in names:
		var block := Kit.block_of(name)
		blocks.append(block)
		length += block.x
		depth = maxf(depth, block.y)
	var room := rect.size.x if along_x else rect.size.y
	var deep := rect.size.y if along_x else rect.size.x
	if length > room + 0.001 or depth > deep + 0.001:
		return []
	var axis := Vector2.RIGHT if along_x else Vector2.DOWN
	var across := Vector2.DOWN if along_x else Vector2.RIGHT
	var centre := rect.get_center()
	var out: Array = []
	var from := -length * 0.5
	for k in names.size():
		var block: Vector2 = blocks[k]
		var at := centre + axis * (from + block.x * 0.5)
		# Flush with the wall's side: its back on it.
		if wall != Vector2.ZERO:
			var side := signf(wall.dot(across))
			at += across * side * (-deep * 0.5 + block.y * 0.5)
		out.append([StringName(names[k]), at, yaw])
		from += block.x
	return out


## The way into the room from `rect`'s side nearest the room's walls (its back goes there).
static func _wall_side(layout: RoomLayout, rect: Rect2) -> Vector2:
	var half := layout.size * 0.5
	var gaps: Dictionary[Vector2, float] = {
		Vector2.RIGHT: rect.position.x + half.x, Vector2.LEFT: half.x - rect.end.x,
		Vector2.DOWN: rect.position.y + half.y, Vector2.UP: half.y - rect.end.y,
	}
	var long_x := rect.size.x >= rect.size.y
	var best := Vector2.DOWN if long_x else Vector2.RIGHT
	for side: Vector2 in gaps:
		# Its back along its long side only.
		if (absf(side.y) > 0.5) != long_x:
			continue
		if gaps[side] < gaps[best]:
			best = side
	return best


static func _pad(layout: RoomLayout) -> void:
	while layout.obstacle_kinds.size() < layout.obstacles.size():
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < layout.obstacles.size():
		layout.obstacle_yaws.append(0.0)
	while layout.obstacle_breaks.size() < layout.obstacles.size():
		layout.obstacle_breaks.append(&"")
