## The registry of the rooms (§8а, §8с.4): the rooms of no place of the house by their ids (_own_rooms), and the
## places - a form (RoomForms) dressed by its tier's family (_dressers(), by the tier's dress TierDef.dress; the tier
## found once here, by the place's prefix TierDef.prefix). Every layout is validated by tests (spawns free, every
## enemy spawn can reach the player spawn).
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
## Tier 1's places' dress (the house's: its passport, assemblies, walls, floor) and the forks' spread (§8б.19).
const HOUSE_DRESS := preload("res://rooms/house_dress.gd")
const SERVICE_WAYS := preload("res://rooms/service_ways.gd")
const DOOR_SPREAD := preload("res://rooms/door_spread.gd")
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


## The place `path` gives first on `tier` while it is free (TierDef.first); &"" for none.
static func tier_first(path: StringName, tier: int = 1) -> StringName:
	return Tiers.def(tier).first.get(path, &"")


## The prefix of `tier`'s places (TierDef.prefix: "" tier 1, "t2_", "t3_", "t4_").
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


## The rooms that are no place of the house (no passport, no assemblies, no mounts for the house's neon and
## hologram): id -> its maker (mirrored) -> RoomLayout. The basement (§8з), the hall (§8н.7), the stairs between the
## tiers (§8с.2), the roof (§8ф.2), the Brigade's assembly hall (§8у.9), the Host's studio (§8яе.1), a resident's
## event room on either tier (§8яп.2).
static func _own_rooms() -> Dictionary[StringName, Callable]:
	var out: Dictionary[StringName, Callable] = {
		Basement.ID: Basement.make,
		Lobby.ID: func(_mirrored: bool) -> RoomLayout: return Lobby.make(),
		Stairway.ID: func(_mirrored: bool) -> RoomLayout: return Stairway.make(),
		RoofRoom.ID: func(_mirrored: bool) -> RoomLayout: return RoofRoom.make(),
		AssemblyHall.ID: func(_mirrored: bool) -> RoomLayout: return AssemblyHall.make(),
		StudioRoom.ID: func(_mirrored: bool) -> RoomLayout: return StudioRoom.make(),
	}
	for id: StringName in EventRoom.ids():
		out[id] = func(_mirrored: bool) -> RoomLayout: return EventRoom.make(id)
	for id: StringName in ClassRooms.IDS:
		out[id] = func(_mirrored: bool) -> RoomLayout: return ClassRooms.make(id)
	return out


## The families that dress a form as their tier's place, by the tier's dress (TierDef.dress; "" - tier 1, the
## house's): (layout, form, picks, seed, spread, fight) -> void.
static func _dressers() -> Dictionary[String, Callable]:
	return {
		"": HOUSE_DRESS.dress,
		TierDef.WORKS_DRESS: Workshops.dress,
		TierDef.OFFICE_DRESS: Offices.dress,
		TierDef.PALACE_DRESS: Palace.dress,
		TierDef.POSTAL_DRESS: SERVICE_WAYS.dress,
		TierDef.BACKSTAGE_DRESS: SERVICE_WAYS.dress,
	}


## A fresh layout for `id`; `mirrored` flips it left-right. A place: its form (RoomForms) under the place's id, its
## tier's dress and the form's own look (RoomLayout.dress, .look), dressed by its tier's family - its themes (§8д.5,
## the place's passport), its places set with assemblies by `seed` and the run's `picks` (§8д.3-4; none: the run's
## first room), its fork spread (`spread`, §8б.19), and the mounts of its walls (RoomMounts, §8д.12, §8д.17).
static func make(id: StringName, mirrored: bool = false, picks: AssemblyPicks = null, seed: int = 0, spread: bool = false) -> RoomLayout:
	var own: Callable = _own_rooms().get(id, Callable())
	if own.is_valid():
		var room: RoomLayout = own.call(mirrored)
		room.dress = TierDef.dress_of_place(id)
		return room
	var form := PlaceKit.form_of(id)
	var layout := RoomForms.make(form, mirrored)
	layout.id = StringName(PlaceKit.prefix_of(id) + String(layout.id))
	layout.dress = TierDef.dress_of_place(id)
	layout.look = RoomForms.look_of(form)
	var tier_dress := TierDress.of(layout)
	if not tier_dress.takes_hatches():
		EnvSpots.hatches_to_walls(layout)
	if not tier_dress.takes_chutes():
		EntryPoints.chutes_to_doors(layout)
	var dresser: Callable = _dressers()[layout.dress]
	dresser.call(layout, form, picks, seed, spread, RoomForms.is_fight_id(form))
	return layout
