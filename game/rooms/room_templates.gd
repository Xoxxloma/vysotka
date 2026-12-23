## The pool of hand-made room layouts. Pure data: adding a room is adding a
## function here and its id to IDS. Every layout is validated by tests
## (spawns free, every enemy spawn can reach the player spawn).
##
## A fight room has an open lift shaft of SHAFT_SIZE at its far (north) wall,
## clear of the enemy spawn points and of the middle of that wall, where the
## doors stand.
class_name RoomTemplates
extends RefCounted

## The crowding's small rooms (§8ям.7; no path's pool has them).
const SmallRooms := preload("res://rooms/small_rooms.gd")
## The wide straight corridors of tiers 1 and 2.
const WideCorridors := preload("res://rooms/wide_corridors.gd")


const IDS: Array[StringName] = [
	&"open", &"pillars", &"hall", &"block", &"lanes", &"courtyard", &"split", &"bunkers",
	&"pillar_hall", &"kitchen", &"corridor", &"gallery",
	&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t",
	&"vent_ducts", &"vent_box", &"tech_floor",
	&"small_kitchen", &"small_landing", &"small_shop",
	&"wide_corridor", &"cable_corridor",
]
## The boss's arena and the room of rest of the tier (§8а).
const TIER_BOSS := PlaceRooms.BOSS
## Tier 1's places: the wall kits along the walls the camera sees, the tiled floor's patches and litter (make).
const WALL_DRESS := preload("res://rooms/wall_dress.gd")
const DOOR_SPREAD := preload("res://rooms/door_spread.gd")
const FLOOR_WEAR := preload("res://rooms/floor_wear.gd")
## The basement, where a run begins (§8з, Basement).
const BASEMENT := Basement.ID
## The hall between the shelter and room 1 (§8н.7, Lobby).
const LOBBY := Lobby.ID
## The stairs between tier 1 and tier 2 (§8с.2, Stairway).
const STAIRWAY := Stairway.ID
## The roof, the run's last room (§8ф.2).
const ROOF := RoofRoom.ID
## Tier 2's stand-in boss room (§8с.1): a horde in the hall of pillars (30 x 20 m, 10-15 enemies at once)
## set as the workshops; the Brigade's own is AssemblyHall (§8у).
const TIER2_BOSS := &"t2_pillar_hall"
## The paths of the tier (TierPlan names them the same).
const PATH_STAIRS := &"stairs"
const PATH_VENT := &"vent"
const PATH_FLATS := &"flats"
## Rules §8яв.4, §8яв.6а: rooms a tier gives once (either version).
const ONCE_A_TIER: Array[StringName] = [&"t2_shaft_room", &"t2_sewing_hall"]
## Rooms that lay no machines (§8с.13, Workshops.lay) - only on an even fighting place of tier 2.
const NO_MACHINES: Array[StringName] = [&"t2_sewing_hall"]
## The room of «Начальник отдела» - the meeting hall (the open floor of its pinball).
const T3_CHIEF_ROOM := &"t3_meeting_hall"
## Tier 4's boss's room: tier 1's pillar hall set as the palace (tier 2's boss room's form).
const T4_BOSS := &"t4_pillar_hall"


## The place `path` gives first on `tier` while it is free (TierDef.first); &"" for none.
static func tier_first(path: StringName, tier: int = 1) -> StringName:
	return Tiers.def(tier).first.get(path, &"")


## The prefix of `tier`'s places (TierDef.prefix: "" tier 1, T2_PREFIX, T3_PREFIX, T4_PREFIX).
static func tier_prefix(tier: int) -> String:
	return Tiers.def(tier).prefix


## The rooms of the tier's pool on `path` (§8а.7, TierDef.pools): ids of templates; tiers 2-4 have their
## own (§8с.3).
static func tier_pool(path: StringName, tier: int = 1) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(Tiers.def(tier).pools.get(path, []))
	return out


## True when `id` has a mirrored version (a different room for the tier, §8а.8).
static func can_mirror(id: StringName) -> bool:
	return id != TIER_BOSS


## A fresh layout for `id`; `mirrored` flips it left-right. With its themes (§8д.5, the place's passport),
## its places set with assemblies by `seed` and the run's `picks` (§8д.3-4, Assemblies.dress; none: the
## run's first room), and the mounts of its walls for the neon and the hologram (RoomMounts, §8д.12, §8д.17).
static func make(id: StringName, mirrored: bool = false, picks: AssemblyPicks = null, seed: int = 0, spread: bool = false) -> RoomLayout:
	# The basement is no place of the house (§8з): no passport, no assemblies, no mounts for the house's
	# neon and hologram.
	if id == Basement.ID:
		return Basement.make(mirrored)
	# The hall, no place of the house either (§8н.7).
	if id == Lobby.ID:
		return Lobby.make()
	# The stairs between the tiers, nor them (§8с.2).
	if id == Stairway.ID:
		return Stairway.make()
	# The roof, nor it (§8ф.2).
	if id == RoofRoom.ID:
		return RoofRoom.make()
	# The Brigade's assembly hall (§8у.9).
	if id == AssemblyHall.ID:
		return AssemblyHall.make()
	# The Host's studio, nor it (§8яе.1).
	if id == StudioRoom.ID:
		return StudioRoom.make()
	# A resident's event room on either tier, nor it (§8яп.2).
	if EventRoom.IDS.has(id):
		return EventRoom.make(id)
	# Tier 4's own rooms' bare forms (Palace.make sets them as the palace).
	if PalaceRooms.IDS.has(id):
		return PalaceRooms.make(id, mirrored)
	# A place of tier 2 - a form set as the workshops (§8с.4).
	if String(id).begins_with(PlaceKit.T2_PREFIX):
		return Workshops.make(id, mirrored, picks, seed, spread)
	# A place of tier 3 - a form set as the institution.
	if String(id).begins_with(PlaceKit.T3_PREFIX):
		return Offices.make(id, mirrored, picks, seed, spread)
	# A place of tier 4 - a form of tier 1's set as the palace.
	if String(id).begins_with(PlaceKit.T4_PREFIX):
		return Palace.make(id, mirrored, picks, seed, spread)
	var layout := RoomForms.make(id, mirrored)
	var passport := PlaceRooms.passport(id)
	layout.themes.assign(passport.get("themes", []))
	RoomForms.spread_doors(layout, spread)
	Assemblies.dress(layout, layout.id, picks, seed)
	# Tier 1's walls fuller, its tiled floor worn.
	WALL_DRESS.dress(layout, id, seed)
	FLOOR_WEAR.lay(layout, id, seed)
	layout.mounts = RoomMounts.of(layout)
	return layout
