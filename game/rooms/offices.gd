## Tier 3's places «t3_<form>» (docs/levels/tier3.md §1, §2, §4): a form of OfficeRooms or of tier 1 set as the
## institution - no machines or tier 1-2 assemblies, its own kits (FILL, JUNK_SWAPS, WALL_SWAPS), floors, paper
## litter (DECALS), classic walls (ClassicHall) and even cold white light (LAMP_COLOR).
class_name Offices
extends RefCounted

## The far wall's windows, the fork's side doors, the rooms' groups of things (no class_name of their own).
const HALL_SETS := preload("res://rooms/hall_sets.gd")
const FAR_WINDOWS := preload("res://rooms/far_windows.gd")
const DOOR_SPREAD := preload("res://rooms/door_spread.gd")
## PlaceLook.LAMP_COLORS' key of the institution's light.
const LAMP_COLOR := "office"
## The floor wall to wall (PlaceLook's patches): the form's own whole floor (the archive's linoleum, the
## reception's concrete), else parquet. No lighter than the workshops' concrete (§8ях).
const FLOOR_DEFAULT := "parquet"
const FLOOR_LIFT := Color(0.62, 0.6, 0.58)
const FLOOR_TINT := Color(0.8, 0.8, 0.8)
## tier3.md §4: the only litter is paper, and the machine's marks.
const DECALS: Array[String] = ["newspapers", "folders", "t3_zone", "t3_tray", "t3_tracks", "t3_stamps", "t3_forms", "t3_coolant"]
## The flats' wall things of tier 1, the institution's in their place; no house neon (the institution's light is white).
const WALL_SWAPS: Dictionary[String, String] = {
	"wall_kitchen": "wall_portraits", "hangers": "wall_stand",
}
const WALL_DROPS: Array[String] = ["wall_neon", "threshold", "edge_debris"]
## A tier 1 form's junk heaps and fallen slab: the paper pile and the archive's boxes (tier3.md §4: only paper).
const JUNK_SWAPS: Dictionary[String, String] = {"junk": "office_paper", "collapse": "office_boxes"}
## What a tier 1 form's places get: the first that fits the place, flush with its wall, facing out of it.
const FILL: Array[String] = ["office_cartridges", "office_bench", "office_paper"]
const FILL_MIDDLE: Array[String] = ["office_desk_triple", "office_paper"]


## True when `layout` is a place of tier 3 (its mirrored copy too): its tier's dress the institution's.
static func on(layout: RoomLayout) -> bool:
	return layout != null and TierDef.dress_of_place(layout.id) == TierDef.OFFICE_DRESS


## Sets tier 3's place `layout` (its form `form` laid, its id the place's: RoomTemplates.make) as the institution,
## its places filled by `seed`. (`picks` and `fight` unused: no tier 1-2 assemblies here.)
static func dress(layout: RoomLayout, form: StringName, _picks: AssemblyPicks, seed: int, spread: bool, _fight: bool) -> void:
	redress(layout, form)
	HALL_SETS.lay(layout)
	DOOR_SPREAD.spread_doors(layout, spread)
	fill_places(layout, seed)
	OfficeRooms.soften(layout)  # the institution's furniture breaks.
	layout.mounts = RoomMounts.of(layout)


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
		if obstacle.begins_with(PropScale.KIT_PREFIX) and JUNK_SWAPS.has(obstacle.trim_prefix(PropScale.KIT_PREFIX)):
			layout.obstacle_kinds[index] = StringName(PropScale.KIT_PREFIX + JUNK_SWAPS[obstacle.trim_prefix(PropScale.KIT_PREFIX)])
	var decals: Array[Dictionary] = []
	for decal: Dictionary in layout.decals:
		if DECALS.has(String(decal.get("kind", ""))):
			decals.append(decal)
	layout.decals = decals
	layout.surface = RoomLayout.SURFACE_TILES
	layout.floor_patches = [{
		"rect": layout.bounds(), "surface": _own_floor(layout), "whole": true, "lift": FLOOR_LIFT,
	}] as Array[Dictionary]
	layout.floor_tint = FLOOR_TINT
	layout.haze = 0.0
	layout.neon = false
	layout.spare_junk = [] as Array[Dictionary]
	if form != PlaceKit.TIER_REST:
		FAR_WINDOWS.lay(layout)
	layout.decor.append({"kind": "wainscot"})


## The surface of the floor `layout`'s form laid wall to wall (OfficeRooms' own), else FLOOR_DEFAULT.
static func _own_floor(layout: RoomLayout) -> String:
	for patch: Dictionary in layout.floor_patches:
		if patch.get("whole", false):
			var surface: String = patch.get("surface", FLOOR_DEFAULT)
			return surface
	return FLOOR_DEFAULT


## A tier 1 form's places (its assemblies' rects, PlaceKit.add_places): each the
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
	PlaceKit.add_kits(layout, kits)
	layout.places = [] as Array[Dictionary]
