## Task 71 S11 (docs/levels/tier3.md §1, §2, §4; the critic's plan, S11): tier 3's
## places «t3_<form>» - a form of OfficeRooms (the department's hall, the archive,
## the reception, the meeting hall) or of tier 1's (its T and L corridors, the
## rest room) set as the institution, as Workshops.make sets tier 2's:
## - no machines (Workshops.lay leaves a place of tier 3), no assemblies of tiers
##   1-2: a tier 1 form's places get the institution's kits (FILL), its junk heaps
##   the paper's (JUNK_SWAPS), its flats' wall things the office's (WALL_SWAPS);
## - its floor wall to wall: dark parquet in the halls and corridors, linoleum in
##   the archive, grey terrazzo (the concrete's) in the reception (FLOORS), only
##   paper on it (DECALS);
## - its walls the classic order (ClassicHall: plaster over a dark dado, pilasters,
##   the far wall's windows), the doors the clean ones (ClassicHall.door_text);
## - its light even, cold neutral white with no blue (LAMP_COLOR; tier3.md §4:
##   saturation no more than 0.05); the Housekeeper keeps his amber (the board
##   over the door, his eye).
## Its surroundings to throw into wear the institution's look (EnvTargets.build on
## a place of tier 3): the server cabinet a switchboard, the water cooler a pipe,
## a pile of paper a barrel. Old props and grey stand-ins only - no generation (the
## author, 17 Dec).
class_name Offices
extends RefCounted

## PlaceLook.LAMP_COLORS' key of the institution's light.
const LAMP_COLOR := "office"
## The floors by form (PlaceLook's patches, whole: wall to wall); a form not here
## parquet. Their shade: the floor no lighter than the workshops' concrete (§8ях).
const FLOORS: Dictionary[StringName, String] = {
	OfficeRooms.ARCHIVE: "linoleum",
	OfficeRooms.RECEPTION: "concrete",
}
const FLOOR_DEFAULT := "parquet"
const FLOOR_LIFT := Color(0.62, 0.6, 0.58)
const FLOOR_TINT := Color(0.8, 0.8, 0.8)
## tier3.md §4: the only litter is paper; task 74: and the machine's marks
## (the zones, the cable trays, the tracks, the stamps, forms with crystals, coolant).
const DECALS: Array[String] = ["newspapers", "folders", "t3_zone", "t3_tray", "t3_tracks", "t3_stamps", "t3_forms", "t3_coolant"]
## The flats' things of tier 1's walls, the institution's in their place; the
## house's neon none (the institution's own light is white).
const WALL_SWAPS: Dictionary[String, String] = {
	"wall_kitchen": "wall_portraits", "hangers": "wall_stand",
}
const WALL_DROPS: Array[String] = ["wall_neon", "threshold", "edge_debris"]
## A tier 1 form's junk heaps and its fallen slab: the paper's pile, the archive's
## boxes (the same blocks; tier3.md §4: an institution in order, only paper).
const JUNK_SWAPS: Dictionary[String, String] = {"junk": "office_paper", "collapse": "office_boxes"}
## What a tier 1 form's places (its assemblies' rects) get, in turn: the first
## that fits the place - flush with its wall, facing out of it.
## Task 74: the cabinets of memory cartridges (the Kadrovik's hall keeps its own).
const FILL: Array[String] = ["office_cartridges", "office_bench", "office_paper"]
const FILL_MIDDLE: Array[String] = ["office_desk_triple", "office_paper"]


## True when `layout` is a place of tier 3 (its mirrored copy too).
static func on(layout: RoomLayout) -> bool:
	return layout != null and String(layout.id).begins_with(RoomTemplates.T3_PREFIX)


## Tier 3's place `id` (RoomTemplates.T3_PREFIX + a form): the form set as the
## institution, its places filled by `seed`, its mounts. (`picks` unused: no
## assemblies of tiers 1-2 here.)
static func make(id: StringName, mirrored: bool, _picks: AssemblyPicks, seed: int, spread: bool = false) -> RoomLayout:
	var form := RoomTemplates.form_of(id)
	var layout: RoomLayout = OfficeRooms.make(form, mirrored) if OfficeRooms.IDS.has(form) or form == OfficeRooms.BOSS_HALL else RoomTemplates._made(form, mirrored)
	layout.id = StringName(RoomTemplates.T3_PREFIX + String(layout.id))
	redress(layout, form)
	RoomTemplates.spread_doors(layout, spread)
	fill_places(layout, seed)
	OfficeRooms.soften(layout)  # Task 73.3: the institution's furniture breaks.
	layout.mounts = RoomMounts.of(layout)
	return layout


## Sets a form's `layout` as the institution (the header).
static func redress(layout: RoomLayout, form: StringName) -> void:
	layout.themes.assign([])
	var decor: Array[Dictionary] = []
	for item: Dictionary in layout.decor:
		var kind := String(item.get("kind", ""))
		var kit := String(item.get("kit", ""))
		if kind == "kit" and WALL_DROPS.has(kit):
			continue
		if kind == "kit" and WALL_SWAPS.has(kit):
			item = item.duplicate()
			item["kit"] = WALL_SWAPS[kit]
		elif kind == "lamp":
			item = item.duplicate()
			item["color"] = LAMP_COLOR
		decor.append(item)
	layout.decor = decor
	if not decor.any(func(item: Dictionary) -> bool: return String(item.get("kind", "")) == "lamp"):
		# A form lit by its neon alone (the rest room): two lamps over its halves.
		for x: float in [-layout.size.x * 0.25, layout.size.x * 0.25]:
			layout.decor.append({"kind": "lamp", "at": Vector2(x, 0.0), "height": 3.0, "energy": 4.5, "angle": 62.0, "color": LAMP_COLOR})
	for index in layout.obstacles.size():
		var obstacle := String(layout.obstacle_kind(index))
		if obstacle.begins_with(PlaceRooms.KIT_PREFIX) and JUNK_SWAPS.has(obstacle.trim_prefix(PlaceRooms.KIT_PREFIX)):
			layout.obstacle_kinds[index] = StringName(PlaceRooms.KIT_PREFIX + JUNK_SWAPS[obstacle.trim_prefix(PlaceRooms.KIT_PREFIX)])
	var decals: Array[Dictionary] = []
	for decal: Dictionary in layout.decals:
		if DECALS.has(String(decal.get("kind", ""))):
			decals.append(decal)
	layout.decals = decals
	layout.surface = RoomLayout.SURFACE_TILES
	layout.floor_patches = [{
		"rect": layout.bounds(), "surface": FLOORS.get(form, FLOOR_DEFAULT), "whole": true, "lift": FLOOR_LIFT,
	}] as Array[Dictionary]
	layout.floor_tint = FLOOR_TINT
	layout.haze = 0.0
	layout.neon = false
	layout.spare_junk = [] as Array[Dictionary]
	if form != RoomTemplates.TIER_REST:
		Workshops.windows(layout)
	layout.decor.append({"kind": "wainscot"})


## A tier 1 form's places (its assemblies' rects, PlaceRooms._places): each the
## first kit of FILL (FILL_MIDDLE for a place off the walls) that fits it, flush
## with its wall and facing out of it; the places then none (no assemblies here).
static func fill_places(layout: RoomLayout, _seed: int) -> void:
	var kits: Array = []
	for place: Dictionary in layout.places:
		var rect: Rect2 = place["rect"]
		var wall: Vector2 = place.get("wall", Vector2.ZERO)
		for name in (FILL if wall != Vector2.ZERO else FILL_MIDDLE):
			var yaw := -rad_to_deg(atan2(wall.x, wall.y)) if wall != Vector2.ZERO else 0.0
			var block := Kit.block_of(name)
			if posmod(roundi(yaw / 90.0), 2) == 1:
				block = Vector2(block.y, block.x)
			if block.x > rect.size.x + 0.001 or block.y > rect.size.y + 0.001:
				continue
			var at := rect.get_center()
			if wall.x > 0.5:
				at.x = rect.position.x + block.x * 0.5
			elif wall.x < -0.5:
				at.x = rect.end.x - block.x * 0.5
			if wall.y > 0.5:
				at.y = rect.position.y + block.y * 0.5
			elif wall.y < -0.5:
				at.y = rect.end.y - block.y * 0.5
			kits.append([StringName(name), at, yaw])
			break
	PlaceRooms._kits(layout, kits)
	layout.places = [] as Array[Dictionary]
