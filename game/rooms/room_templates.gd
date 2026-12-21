## The pool of hand-made room layouts. Pure data: adding a room is adding a
## function here and its id to IDS. Every layout is validated by tests
## (spawns free, every enemy spawn can reach the player spawn).
##
## A fight room has an open lift shaft of SHAFT_SIZE at its far (north) wall,
## clear of the enemy spawn points and of the middle of that wall, where the
## doors stand.
class_name RoomTemplates
extends RefCounted

## Rules §8ям.7 (task 31.12): the crowding's small rooms (no path's pool has them).
const SmallRooms := preload("res://rooms/small_rooms.gd")
## Task 77.7: the wide straight corridors of tiers 1 and 2 (wide_corridors.gd).
const WideCorridors := preload("res://rooms/wide_corridors.gd")

## Rooms with a lift shaft: the ones fights are held in.
const FIGHT_IDS: Array[StringName] = [
	&"open", &"pillars", &"block", &"lanes", &"courtyard", &"bunkers", &"pillar_hall", &"kitchen",
	&"corridor", &"gallery", &"kitchen_v2", &"pillar_hall_v2", &"gallery_v2",
	&"corridor_l", &"corridor_kitchen", &"corridor_t", &"vent_ducts", &"vent_box", &"tech_floor",
	&"small_kitchen", &"small_landing", &"small_shop",
	&"wide_corridor", &"cable_corridor",
]
const SHAFT_SIZE := Vector2(3.0, 3.0)
## Two door places stand this far apart; the first is the middle of the far wall.
const DOOR_STEP := 3.5
## Where the west edge of the shaft is in each fight room (world X); it always touches the far wall.
const SHAFT_X: Dictionary[StringName, float] = {
	# Plan 26 (R-55, the lead): the shafts a way (1.6 m and more) off the side
	# wall, toward the middle - thrown into from every side.
	&"open": 7.35,
	&"pillars": 2.0,
	&"block": 3.5,
	# Past the end of the lane wall: between that wall and the shaft there would be a slot a metre wide.
	# Against the east wall (plan 26, A3: 0.5 m off it a pocket a body is pressed into).
	&"lanes": 10.0,
	&"courtyard": 2.0,
	&"bunkers": -7.0,
	&"pillar_hall": 10.35,
	&"kitchen": 9.35,
	&"corridor": CorridorTemplate.SHAFT_X,
	&"gallery": 12.0,
	&"kitchen_v2": PlaceRooms.SHAFT_X[&"kitchen_v2"],
	&"pillar_hall_v2": PlaceRooms.SHAFT_X[&"pillar_hall_v2"],
	&"gallery_v2": PlaceRooms.SHAFT_X[&"gallery_v2"],
	&"corridor_l": PlaceRooms.SHAFT_X[&"corridor_l"],
	&"corridor_kitchen": PlaceRooms.SHAFT_X[&"corridor_kitchen"],
	&"corridor_t": PlaceRooms.SHAFT_X[&"corridor_t"],
	&"vent_ducts": PlaceRooms.SHAFT_X[&"vent_ducts"],
	&"vent_box": PlaceRooms.SHAFT_X[&"vent_box"],
	&"tech_floor": PlaceRooms.SHAFT_X[&"tech_floor"],
	&"small_kitchen": SmallRooms.SHAFT_X[&"small_kitchen"],
	&"small_landing": SmallRooms.SHAFT_X[&"small_landing"],
	&"small_shop": SmallRooms.SHAFT_X[&"small_shop"],
	&"wide_corridor": WideCorridors.SHAFT_X[&"wide_corridor"],
	&"cable_corridor": WideCorridors.SHAFT_X[&"cable_corridor"],
}

const IDS: Array[StringName] = [
	&"open", &"pillars", &"hall", &"block", &"lanes", &"courtyard", &"split", &"bunkers",
	&"pillar_hall", &"kitchen", &"corridor", &"gallery",
	&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t",
	&"vent_ducts", &"vent_box", &"tech_floor",
	&"small_kitchen", &"small_landing", &"small_shop",
	&"wide_corridor", &"cable_corridor",
]
## Task 6 (rules §8а): the boss's arena and the room of rest of the tier.
const TIER_BOSS := PlaceRooms.BOSS
## The author (11 Dec, the polish backlog): tier 1's places - the wall kits along
## the walls the camera sees, the tiled floor's patches and litter (make).
const WALL_DRESS := preload("res://rooms/wall_dress.gd")
const DOOR_SPREAD := preload("res://rooms/door_spread.gd")
const FLOOR_WEAR := preload("res://rooms/floor_wear.gd")
## Rules §8з (task 15): the basement, where a run begins (Basement).
const BASEMENT := Basement.ID
## Rules §8н.7 (task 19): the hall between the shelter and room 1 (Lobby).
const LOBBY := Lobby.ID
## Rules §8с.2 (task 21): the stairs between tier 1 and tier 2 (Stairway).
const STAIRWAY := Stairway.ID
## Rules §8ф.2 (task 21): the roof, the run's last room.
const ROOF := RoofRoom.ID
## Rules §8с.1: tier 2's boss's stand-in - a horde in the old hall of pillars
## (30 x 20 m, for 10-15 enemies at once) set as the workshops, till the Brigade (§8у).
const TIER2_BOSS := &"t2_pillar_hall"
const TIER_REST := &"hall"
## R-73 (§8д.5): the rest room's assemblies are the flats' and the common ones,
## in its places (PlaceRooms._places' rows): a medium one by the far wall, one
## by the near wall, a small one by each.
const REST_THEMES: Array[StringName] = [Assemblies.FLATS, Assemblies.COMMON]
const REST_EYE := Vector2(3.0, -4.98)
const REST_PLACES: Array = [
	[Rect2(-9.5, -5.0, 4.5, 2.6), Kit.SIZE_MEDIUM, Vector2(0.0, 1.0)],
	[Rect2(1.5, 2.1, 4.5, 2.9), Kit.SIZE_MEDIUM, Vector2(0.0, -1.0)],
	[Rect2(10.5, -5.0, 2.0, 1.9), Kit.SIZE_SMALL, Vector2(0.0, 1.0)],
	[Rect2(-8.0, 3.1, 2.0, 1.9), Kit.SIZE_SMALL, Vector2(0.0, -1.0)],
]
## The paths of the tier (game-developer's TierPlan names them the same).
const PATH_STAIRS := &"stairs"
const PATH_VENT := &"vent"
const PATH_FLATS := &"flats"
## The pool of tier 1 by path (§8а.7); the L corridor is on two. Task 77.7: the
## stairs' the wide corridor by the T and the L (WideCorridors).
const TIER_POOL: Dictionary[StringName, Array] = {
	PATH_STAIRS: [&"corridor_t", &"gallery_v2", &"corridor_l", &"wide_corridor"],
	# Rules §8г.20 (R-57): only the ventilation's places - the L corridor's
	# flat doors were the author's «такие же двери в вентиляции».
	PATH_VENT: [&"vent_ducts", &"vent_box", &"tech_floor"],
	PATH_FLATS: [&"kitchen_v2", &"pillar_hall_v2", &"corridor_kitchen"],
}
## The place a path gives first while it is free (the lead, task 10: the vents'
## net of ducts is the ventilation the hint promises), plain or mirrored.
const TIER_FIRST: Dictionary[StringName, StringName] = {PATH_VENT: &"vent_ducts"}
## Rules §8с.4 (task 21): tier 2's places are «t2_<form>» - a form of tier 1's
## (or one of the workshops' own, WorkshopRooms) set as the workshops
## (Workshops.make): their assemblies, floor, light, lines and haze.
const T2_PREFIX := "t2_"
## Rules §8с.3-4, §8с.12: the pool of tier 2 by path - the workshop (the stairs'
## rules) its halls, the cable tunnel (the vents') its tunnel and chambers, the
## store (the flats') its corridors and its gallery.
const TIER2_POOL: Dictionary[StringName, Array] = {
	# Rules §8яв.4 (task 24): «Цех» - the lathe-assembly halls and the foundries.
	PATH_STAIRS: [&"t2_lathe_hall", &"t2_foundry", &"t2_shaft_room"],
	# §8яв.2г, §8яв.4 (13d95b1): «Вентиляция» again - the vents' ducts.
	PATH_VENT: [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"],
	# «Склад»: its corridors (task 77.7: the wide one too), the dormitory, the sewing hall.
	PATH_FLATS: [&"t2_corridor_t", &"t2_corridor_l", &"t2_cable_corridor", &"t2_gallery_v2", &"t2_dormitory", &"t2_sewing_hall"],
}
## Rules §8яв.4, §8яв.6а: rooms a tier gives once (either version).
const ONCE_A_TIER: Array[StringName] = [&"t2_shaft_room", &"t2_sewing_hall"]
## Rules §8с.13 (the lead after f3c37c7): rooms that lay no machines (Workshops.lay)
## - only on an even fighting place of tier 2.
const NO_MACHINES: Array[StringName] = [&"t2_sewing_hall"]
## §8с.12: the cable tunnel gives its tunnel first, as the vents their ducts.
const TIER2_FIRST: Dictionary[StringName, StringName] = {PATH_VENT: &"t2_cable_tunnel"}
## Task 71 S11 (docs/levels/tier3.md §1): tier 3's places are «t3_<form>» - a form of
## OfficeRooms' or of tier 1's set as the institution (Offices.make).
const T3_PREFIX := "t3_"
## The pool of tier 3 by path (the critic's plan, S11): «Отдел» (the stairs' rules)
## the department's hall, the reception, the meeting hall; «Архив» (the flats')
## the archive and the corridors; «Пневмопочта» (the vents') tier 2's ducts as they
## are (Цеха's workers come up the shafts, tier3.md §1).
const TIER3_POOL: Dictionary[StringName, Array] = {
	PATH_STAIRS: [&"t3_dept_hall", &"t3_reception", &"t3_meeting_hall"],
	PATH_VENT: [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"],
	PATH_FLATS: [&"t3_archive", &"t3_corridor_t", &"t3_corridor_l"],
}
const TIER3_FIRST: Dictionary[StringName, StringName] = {PATH_VENT: &"t2_cable_tunnel"}
## S8: the room of «Начальник отдела» - the meeting hall (the open floor of its pinball).
const T3_CHIEF_ROOM := &"t3_meeting_hall"
## Task 105.4 (the critic's plan §1, §3): tier 4's places are «t4_<form>» - a form of
## tier 1's set as the palace (Palace.make) till its own rooms (105.11, 105.14).
const T4_PREFIX := "t4_"
## The pool of tier 4 by path (docs/levels/tier4.md §1.0): «Театр» (the stairs' rules)
## and «Парадные» (the flats') tier 1's forms; «Изнанка» (the vents') tier 2's ducts as
## they are (the institution's residents come down them, as «Пневмопочта» on tier 3).
## Task 105.11: «Театр»'s auditorium (PalaceRooms) in the communal kitchen's place.
const TIER4_POOL: Dictionary[StringName, Array] = {
	PATH_STAIRS: [&"t4_pillar_hall_v2", &"t4_auditorium", &"t4_courtyard"],
	PATH_VENT: [&"t2_cable_tunnel", &"t2_vent_box", &"t2_tech_floor"],
	PATH_FLATS: [&"t4_gallery_v2", &"t4_corridor_t", &"t4_corridor_l"],
}
const TIER4_FIRST: Dictionary[StringName, StringName] = {PATH_VENT: &"t2_cable_tunnel"}
## Tier 4's boss's room till its stage (105.13, «Генеральная репетиция»): tier 1's pillar
## hall as the palace (tier 2's stand-in's form).
const T4_BOSS := &"t4_pillar_hall"
## The tiers' pools, first places and prefixes (tier_pool, tier_first, tier_prefix);
## a tier past the table its top one's.
const POOLS: Dictionary[int, Dictionary] = {1: TIER_POOL, 2: TIER2_POOL, 3: TIER3_POOL, 4: TIER4_POOL}
const FIRSTS: Dictionary[int, Dictionary] = {1: TIER_FIRST, 2: TIER2_FIRST, 3: TIER3_FIRST, 4: TIER4_FIRST}
const PREFIXES: Dictionary[int, String] = {1: "", 2: T2_PREFIX, 3: T3_PREFIX, 4: T4_PREFIX}
## The obstacle kinds of a room (RoomLayout.obstacle_kinds).
const PILLAR := &"pillar"
const TABLE := &"table"


## The place `path` gives first while it is free (TIER_FIRST; tier 2's
## TIER2_FIRST); &"" for none.
static func tier_first(path: StringName, tier: int = 1) -> StringName:
	return FIRSTS[_table_tier(tier)].get(path, &"")


## The row of POOLS, FIRSTS, PREFIXES `tier` reads (1 to the table's top).
static func _table_tier(tier: int) -> int:
	return clampi(tier, 1, POOLS.size())


## Rules §8с.4: the form a place of tier 2 is made of (its id without
## T2_PREFIX; tier 3's without T3_PREFIX, task 71 S11; tier 4's without T4_PREFIX);
## `id` itself for any other.
static func form_of(id: StringName) -> StringName:
	var text := String(id)
	for prefix: String in [T3_PREFIX, T4_PREFIX]:
		if text.begins_with(prefix):
			return StringName(text.trim_prefix(prefix))
	return StringName(text.trim_prefix(T2_PREFIX)) if text.begins_with(T2_PREFIX) else id


## The prefix of `tier`'s places ("" tier 1, T2_PREFIX, T3_PREFIX, T4_PREFIX).
static func tier_prefix(tier: int) -> String:
	return PREFIXES[_table_tier(tier)]


## A room fights are held in (FIGHT_IDS; a place of tier 2 by its form, the
## workshops' own forms too).
static func is_fight_id(id: StringName) -> bool:
	var form := form_of(id)
	return FIGHT_IDS.has(form) or WorkshopRooms.IDS.has(form) or OfficeRooms.IDS.has(form) or PalaceRooms.IDS.has(form)


## The rooms of the tier's pool on `path` (§8а.7): ids of templates; on tier 2
## its own (§8с.3), on tier 3 its own (task 71 S11), on tier 4 its own (105.4).
static func tier_pool(path: StringName, tier: int = 1) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(POOLS[_table_tier(tier)].get(path, []))
	return out


## True when `id` has a mirrored version (a different room for the tier, §8а.8).
static func can_mirror(id: StringName) -> bool:
	return id != TIER_BOSS


## A fresh layout for `id`; `mirrored` flips it left-right. Task 13 (§8д.12,
## §8д.17): with its themes (§8д.5, the place's passport), its places set with
## assemblies by `seed` and the run's `picks` (§8д.3-4, R-68: Assemblies.dress;
## none: the run's first room), the mounts of its walls for the neon and the
## hologram (RoomMounts) after them.
static func make(id: StringName, mirrored: bool = false, picks: AssemblyPicks = null, seed: int = 0, spread: bool = false) -> RoomLayout:
	# Rules §8з (task 15): the basement is no place of the house - no passport, no
	# assemblies, no mounts for the house's neon and hologram.
	if id == Basement.ID:
		return Basement.make(mirrored)
	# Rules §8н.7: the hall, no place of the house either.
	if id == Lobby.ID:
		return Lobby.make()
	# Rules §8с.2: the stairs between the tiers, nor them.
	if id == Stairway.ID:
		return Stairway.make()
	# Rules §8ф.2 (task 21): the roof, nor it.
	if id == RoofRoom.ID:
		return RoofRoom.make()
	# Rules §8у.9 (task 21): the Brigade's assembly hall (game-developer2's).
	if id == AssemblyHall.ID:
		return AssemblyHall.make()
	# Rules §8яе.1 (plan 26, step 11): the Host's studio, nor it.
	if id == StudioRoom.ID:
		return StudioRoom.make()
	# Rules §8яп.2 (task 35.3): a resident's event room on either tier, nor it.
	if EventRoom.IDS.has(id):
		return EventRoom.make(id)
	# Task 49.P3: the stash between the tiers, nor it.
	if StashRoom.IDS.has(id):
		return StashRoom.make(id)
	# Task 105.11: tier 4's own rooms' bare forms (Palace.make sets them as the palace).
	if PalaceRooms.IDS.has(id):
		return PalaceRooms.make(id, mirrored)
	# Rules §8с.4: a place of tier 2 - a form set as the workshops.
	if String(id).begins_with(T2_PREFIX):
		return Workshops.make(id, mirrored, picks, seed, spread)
	# Task 71 S11: a place of tier 3 - a form set as the institution.
	if String(id).begins_with(T3_PREFIX):
		return Offices.make(id, mirrored, picks, seed, spread)
	# Task 105.4: a place of tier 4 - a form of tier 1's set as the palace.
	if String(id).begins_with(T4_PREFIX):
		return Palace.make(id, mirrored, picks, seed, spread)
	var layout := _made(id, mirrored)
	var passport := PlaceRooms.passport(id)
	layout.themes.assign(passport.get("themes", []))
	spread_doors(layout, spread)
	Assemblies.dress(layout, layout.id, picks, seed)
	# The author (11 Dec, the polish backlog): tier 1's walls fuller, its tiled floor worn.
	WALL_DRESS.dress(layout, id, seed)
	FLOOR_WEAR.lay(layout, id, seed)
	layout.mounts = RoomMounts.of(layout)
	return layout


## Rules §8б.19 (47.4): a room that may spread its fork learns its side places
## (DOOR_SPREAD); `spread`, its doors 1 and 2 go there - before its assemblies, its
## walls' dress and its mounts, which keep off the doors it is built with.
static func spread_doors(layout: RoomLayout, spread: bool) -> void:
	# Task 105.11: the auditorium's ways out are its own (no door on its far wall: the stage).
	if not DOOR_SPREAD.takes_part(layout) or PalaceRooms.is_auditorium(layout):
		return
	layout.side_doors = DOOR_SPREAD.side_places(layout)
	if spread:
		DOOR_SPREAD.spread(layout)


static func _made(id: StringName, mirrored: bool) -> RoomLayout:
	var layout: RoomLayout
	# Rules §8ям.6 (task 31.11): «Капремонт»'s own rooms (tier 2's by Workshops.make); task 105.11 tier 4's (PalaceRooms).
	if CapitalRooms.IDS.has(id) or PalaceRooms.IDS.has(id):
		return CapitalRooms.make(id, mirrored) if CapitalRooms.IDS.has(id) else PalaceRooms.make(id, mirrored)
	# The long corridor lays its own walls, ways in and hazards (CorridorTemplate).
	if id == CorridorTemplate.ID:
		return CorridorTemplate.make(mirrored)
	# Rules §8ям.7: the crowding's small rooms; task 77.7: the wide corridors.
	if SmallRooms.IDS.has(id) or WideCorridors.IDS.has(id):
		return WideCorridors.make(id, mirrored) if WideCorridors.IDS.has(id) else SmallRooms.make(id, mirrored)
	# The rooms of task 4 made as places lay their own things, ways in and hazards.
	if PlaceRooms.IDS.has(id) or id == PlaceRooms.BOSS:
		return PlaceRooms.make(id, mirrored)
	match id:
		&"open":
			layout = _room(id, Vector2(24.0, 14.0), [
				Rect2(-7.0, -2.5, 2.0, 2.0), Rect2(5.0, -2.5, 2.0, 2.0),
			], Vector2(0.0, 4.5), [
				Vector2(-4.0, -4.5), Vector2(0.0, -5.0), Vector2(4.0, -4.5),
				Vector2(-10.0, 0.0), Vector2(10.0, 0.0),
			])
		&"pillars":
			layout = _room(id, Vector2(24.0, 16.0), [
				Rect2(-7.0, -4.5, 2.0, 2.0), Rect2(5.0, -4.5, 2.0, 2.0),
				Rect2(-7.0, 2.0, 2.0, 2.0), Rect2(5.0, 2.0, 2.0, 2.0),
			], Vector2(0.0, 6.0), [
				Vector2(0.0, -6.0), Vector2(-10.0, -6.0), Vector2(10.0, -6.0),
				Vector2(-10.0, 0.0), Vector2(10.0, 0.0), Vector2(0.0, -1.0),
			])
		&"hall":
			# R-73: the rest room's piles are assemblies now (the flats', the
			# common ones): its places stand in for obstacles while the
			# surroundings and the ways in are laid round them.
			var rest: Array[Rect2] = []
			for place: Array in REST_PLACES:
				rest.append(place[0])
			layout = _room(id, Vector2(30.0, 10.0), rest, Vector2(-12.5, 0.0), [
				Vector2(12.5, -2.5), Vector2(12.5, 2.5), Vector2(4.0, -3.0),
				Vector2(9.5, 2.5), Vector2(-3.5, -3.0),
			])
			for place: Array in REST_PLACES:
				layout.places.append({"rect": place[0], "size": place[1], "wall": place[2]})
			# §8е.6 (R-67): the Housekeeper's eye, his sign in every room - on the
			# far wall clear of its hatch, its hazards and its ways in, plain or
			# mirrored.
			layout.decor.append({"kind": "kit", "kit": "upravdom_eye", "at": REST_EYE, "yaw": 0.0})
		&"block":
			layout = _room(id, Vector2(22.0, 16.0), [
				Rect2(-2.0, -3.0, 4.0, 4.0),
			], Vector2(0.0, 6.0), [
				Vector2(0.0, -6.0), Vector2(-8.5, -5.5), Vector2(8.5, -5.5),
				Vector2(-8.5, 1.0), Vector2(8.5, 1.0),
			])
		&"lanes":
			layout = _room(id, Vector2(26.0, 14.0), [
				Rect2(-9.0, -3.0, 8.0, 1.0), Rect2(1.0, -3.0, 8.0, 1.0),
				Rect2(-5.0, 1.5, 10.0, 1.0),
			], Vector2(0.0, 5.0), [
				Vector2(-10.0, -5.5), Vector2(0.0, -5.5), Vector2(7.0, -5.5),
				Vector2(-11.0, 0.0), Vector2(11.0, 0.0),
			])
		&"courtyard":
			layout = _room(id, Vector2(20.0, 20.0), [
				Rect2(-7.0, -7.0, 3.0, 3.0), Rect2(4.0, -7.0, 3.0, 3.0),
				Rect2(-7.0, 4.0, 3.0, 3.0), Rect2(4.0, 4.0, 3.0, 3.0),
			], Vector2(0.0, 8.0), [
				Vector2(0.0, -8.5), Vector2(-8.5, 0.0), Vector2(8.5, 0.0),
				Vector2(-2.5, -3.0), Vector2(2.5, -3.0),
			])
		&"split":
			layout = _room(id, Vector2(26.0, 14.0), [
				# Two 2.5 m doorways: wide enough for the brute.
				Rect2(-0.5, -7.0, 1.0, 3.5), Rect2(-0.5, -1.0, 1.0, 2.0), Rect2(-0.5, 3.5, 1.0, 3.5),
			], Vector2(-9.0, 4.0), [
				Vector2(9.0, -4.5), Vector2(9.0, 4.5), Vector2(5.0, 0.0),
				Vector2(-9.0, -4.5), Vector2(-4.0, -5.0),
			])
		&"pillar_hall":
			# Task 3, the hall of pillars (rules §8 «Комнаты», D-040): six thick
			# columns round a large open middle — cover from the shooters, a fight
			# round the columns, a brute led round one; the outer four stand 2 m off
			# the side walls: the narrow ways along them; ways in from both sides.
			# For 10-15 enemies at once. No deeper than 20 m: at the far wall the
			# camera would put the doors' signs under the room line.
			layout = _room(id, Vector2(30.0, 20.0), [
				Rect2(-13.0, -5.0, 2.5, 2.5), Rect2(10.5, -5.0, 2.5, 2.5),
				Rect2(-13.0, 2.5, 2.5, 2.5), Rect2(10.5, 2.5, 2.5, 2.5),
				# Task 27, §5: one size a room, the inner pair about the axis too.
				Rect2(-7.5, -7.5, 2.5, 2.5), Rect2(5.0, -7.5, 2.5, 2.5),
			], Vector2(0.0, 8.0), [
				Vector2(0.0, -6.5), Vector2(-9.0, -1.0), Vector2(9.0, -1.0),
				Vector2(-4.0, 2.0), Vector2(4.0, 2.0), Vector2(-11.0, -8.5), Vector2(12.0, 8.0),
			])
			layout.obstacle_kinds = [PILLAR, PILLAR, PILLAR, PILLAR, PILLAR, PILLAR]
		&"kitchen":
			# Task 3, the communal kitchen: two long rows of tables and stoves, 18 m
			# of the room's 28, split it into three lanes along it; each row is
			# broken by one gap of 3 m, the door between two lanes (the narrow
			# way), the two gaps apart; the rows are open at both ends. The rows
			# are cover from the shooters, who have to be dug out from behind
			# them. For 10-15 enemies at once.
			layout = _room(id, Vector2(28.0, 20.0), [
				Rect2(-9.0, -4.6, 9.5, 1.2), Rect2(3.5, -4.6, 5.5, 1.2),
				Rect2(-9.0, 3.4, 5.5, 1.2), Rect2(-0.5, 3.4, 9.5, 1.2),
			], Vector2(0.0, 8.0), [
				Vector2(-11.0, -7.0), Vector2(0.0, -7.5), Vector2(6.0, -7.5),
				Vector2(-12.0, 0.0), Vector2(12.0, 0.0), Vector2(0.0, 0.0), Vector2(-11.0, 7.0),
			])
			layout.obstacle_kinds = [TABLE, TABLE, TABLE, TABLE]
			# A gas cylinder by the stove of each long piece of row, in the middle
			# lane: the stoves and the cylinders are the kitchen's hazards.
			layout.gas = PackedVector2Array([Vector2(-5.0, -3.0), Vector2(5.0, 3.0)])
		&"gallery":
			# Task 3, the gallery along the façade (rules §8 «Комнаты», D-040):
			# long; its near side is an edge with no railing over the drop (the
			# whole strip of 2 m by the near wall) and two pits bitten out of the
			# floor by it; on the far side two niches, 3 m between blocks of the
			# wall, for the shooters, the doors between them, the lift shaft at
			# the east end; two crates by the pits leave narrow ways along the
			# drop. The hero comes in by the edge. Throw them down, do not fall.
			# For 10-15 enemies at once.
			layout = _room(id, Vector2(38.0, 16.0), [
				Rect2(-14.0, -8.0, 1.2, 1.6), Rect2(-9.8, -8.0, 1.2, 1.6),
				Rect2(5.0, -8.0, 1.2, 1.6), Rect2(9.2, -8.0, 1.2, 1.6),
				# (Plan 26, R-55: the west crate 2 m off its pit, as the east one is -
				# 1.5 m was a pocket.)
				Rect2(-8.5, 0.0, 2.0, 1.5), Rect2(8.0, 0.5, 2.0, 1.5),
			], Vector2(0.0, 4.5), [
				Vector2(-11.0, -4.5), Vector2(-4.0, -3.5), Vector2(3.5, -3.5),
				Vector2(16.5, -3.0), Vector2(14.0, 2.5), Vector2(-15.0, 2.0),
			])
			# The niches' blocks are of the wall (the corridor's kind), not columns.
			layout.obstacle_kinds = [CorridorTemplate.WALL, CorridorTemplate.WALL, CorridorTemplate.WALL, CorridorTemplate.WALL]
			layout.drops = [
				Rect2(-19.0, 6.0, 38.0, 2.0), Rect2(-7.5, 3.5, 3.0, 2.5), Rect2(8.25, 4.0, 2.5, 2.0),
			] as Array[Rect2]
		&"bunkers":
			layout = _room(id, Vector2(28.0, 16.0), [
				Rect2(-9.0, -4.0, 1.5, 1.5), Rect2(-3.0, -1.0, 1.5, 1.5), Rect2(3.5, -5.0, 1.5, 1.5),
				Rect2(8.0, 0.0, 1.5, 1.5), Rect2(-6.5, 3.0, 1.5, 1.5), Rect2(2.0, 3.5, 1.5, 1.5),
			], Vector2(0.0, 6.5), [
				Vector2(-11.5, -6.0), Vector2(0.0, -6.5), Vector2(11.5, -6.0),
				Vector2(-12.0, 1.0), Vector2(12.0, -3.0), Vector2(6.0, -1.5),
			])
		_:
			push_error("unknown room template `%s`" % id)
			return make(&"open", mirrored)
	if SHAFT_X.has(id):
		layout.shaft = Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), SHAFT_SIZE)
	layout.doors = _door_places(layout)
	if mirrored:
		_mirror(layout)
	# The surroundings to throw into, by the room's own seed (rules §2.16).
	EnvTargets.place(layout)
	# The ways in from the world (rules §8), clear of the surroundings.
	EntryPoints.place(layout)
	if id == TIER_REST:
		# Its places are no obstacles: the assemblies set into them are (R-73).
		layout.obstacles = [] as Array[Rect2]
	return layout


static func _room(
	id: StringName, size: Vector2, obstacles: Array[Rect2], player_spawn: Vector2,
	enemy_spawns: Array[Vector2]
) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.id = id
	layout.size = size
	layout.obstacles = obstacles
	layout.player_spawn = player_spawn
	layout.enemy_spawns = PackedVector2Array(enemy_spawns)
	return layout


## Two places in the wall far from the entrance: its middle, and one beside it
## on the side the shaft is not on.
static func _door_places(layout: RoomLayout) -> PackedVector2Array:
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


static func _mirror(layout: RoomLayout) -> void:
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
	# Task 13 (§8д.3): the places of its assemblies, their walls with them.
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
		junk.append({"at": Vector2(-(spare["at"] as Vector2).x, (spare["at"] as Vector2).y), "yaw": -float(spare.get("yaw", 0.0))})
	layout.spare_junk = junk
