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
	# The shafts a way off the side wall, toward the middle - thrown into from every side.
	&"open": 7.35,
	&"pillars": 2.0,
	&"block": 3.5,
	# Past the end of the lane wall: between that wall and the shaft there would be a slot a metre wide.
	# Against the east wall: 0.5 m off it would leave a pocket a body is pressed into.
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
const TIER_REST := &"hall"
## The rest room's assemblies are the flats' and the common ones (§8д.5), in its places (PlaceRooms._places'
## rows): a medium one by the far wall, one by the near wall, a small one by each.
const REST_THEMES: Array[StringName] = [Assemblies.FLATS, Assemblies.COMMON]
const REST_EYE := Vector2(3.0, -4.98)
const REST_PLACES: Array = [
	[Rect2(-9.5, -5.0, 4.5, 2.6), Kit.SIZE_MEDIUM, Vector2(0.0, 1.0)],
	[Rect2(1.5, 2.1, 4.5, 2.9), Kit.SIZE_MEDIUM, Vector2(0.0, -1.0)],
	[Rect2(10.5, -5.0, 2.0, 1.9), Kit.SIZE_SMALL, Vector2(0.0, 1.0)],
	[Rect2(-8.0, 3.1, 2.0, 1.9), Kit.SIZE_SMALL, Vector2(0.0, -1.0)],
]
## The paths of the tier (TierPlan names them the same).
const PATH_STAIRS := &"stairs"
const PATH_VENT := &"vent"
const PATH_FLATS := &"flats"
## Tier 2's places are «t2_<form>» (§8с.4): a form of tier 1's (or the workshops' own, WorkshopRooms) set as
## the workshops (Workshops.make): their assemblies, floor, light, lines and haze.
const T2_PREFIX := "t2_"
## Rules §8яв.4, §8яв.6а: rooms a tier gives once (either version).
const ONCE_A_TIER: Array[StringName] = [&"t2_shaft_room", &"t2_sewing_hall"]
## Rooms that lay no machines (§8с.13, Workshops.lay) - only on an even fighting place of tier 2.
const NO_MACHINES: Array[StringName] = [&"t2_sewing_hall"]
## Tier 3's places are «t3_<form>» (docs/levels/tier3.md §1): a form of OfficeRooms' or of tier 1's set as
## the institution (Offices.make).
const T3_PREFIX := "t3_"
## The room of «Начальник отдела» - the meeting hall (the open floor of its pinball).
const T3_CHIEF_ROOM := &"t3_meeting_hall"
## Tier 4's places are «t4_<form>»: a form of tier 1's set as the palace (Palace.make), beside its own
## rooms (PalaceRooms).
const T4_PREFIX := "t4_"
## Tier 4's boss's room: tier 1's pillar hall set as the palace (tier 2's boss room's form).
const T4_BOSS := &"t4_pillar_hall"
## The obstacle kinds of a room (RoomLayout.obstacle_kinds).
const PILLAR := &"pillar"
const TABLE := &"table"


## The place `path` gives first on `tier` while it is free (TierDef.first); &"" for none.
static func tier_first(path: StringName, tier: int = 1) -> StringName:
	return Tiers.def(tier).first.get(path, &"")


## The form a tiered place is made of (§8с.4): its id without T2_PREFIX, T3_PREFIX or T4_PREFIX;
## `id` itself for any other.
static func form_of(id: StringName) -> StringName:
	var text := String(id)
	for prefix: String in [T3_PREFIX, T4_PREFIX]:
		if text.begins_with(prefix):
			return StringName(text.trim_prefix(prefix))
	return StringName(text.trim_prefix(T2_PREFIX)) if text.begins_with(T2_PREFIX) else id


## The prefix of `tier`'s places (TierDef.prefix: "" tier 1, T2_PREFIX, T3_PREFIX, T4_PREFIX).
static func tier_prefix(tier: int) -> String:
	return Tiers.def(tier).prefix


## A room fights are held in (FIGHT_IDS; a place of tier 2 by its form, the
## workshops' own forms too).
static func is_fight_id(id: StringName) -> bool:
	var form := form_of(id)
	return FIGHT_IDS.has(form) or WorkshopRooms.IDS.has(form) or OfficeRooms.IDS.has(form) or PalaceRooms.IDS.has(form)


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
	if String(id).begins_with(T2_PREFIX):
		return Workshops.make(id, mirrored, picks, seed, spread)
	# A place of tier 3 - a form set as the institution.
	if String(id).begins_with(T3_PREFIX):
		return Offices.make(id, mirrored, picks, seed, spread)
	# A place of tier 4 - a form of tier 1's set as the palace.
	if String(id).begins_with(T4_PREFIX):
		return Palace.make(id, mirrored, picks, seed, spread)
	var layout := _made(id, mirrored)
	var passport := PlaceRooms.passport(id)
	layout.themes.assign(passport.get("themes", []))
	spread_doors(layout, spread)
	Assemblies.dress(layout, layout.id, picks, seed)
	# Tier 1's walls fuller, its tiled floor worn.
	WALL_DRESS.dress(layout, id, seed)
	FLOOR_WEAR.lay(layout, id, seed)
	layout.mounts = RoomMounts.of(layout)
	return layout


## A room that may spread its fork (§8б.19) learns its side places
## (DOOR_SPREAD); `spread`, its doors 1 and 2 go there - before its assemblies, its
## walls' dress and its mounts, which keep off the doors it is built with.
static func spread_doors(layout: RoomLayout, spread: bool) -> void:
	# The auditorium's ways out are its own (no door on its far wall: the stage).
	if not DOOR_SPREAD.takes_part(layout) or PalaceRooms.is_auditorium(layout):
		return
	layout.side_doors = DOOR_SPREAD.side_places(layout)
	if spread:
		DOOR_SPREAD.spread(layout)


## The layout of `id` before its passport and dress: another module's room, or tier 1's own form with its
## shaft, doors, surroundings and ways in.
static func _made(id: StringName, mirrored: bool) -> RoomLayout:
	# «Капремонт»'s own rooms (§8ям.6; tier 2's by Workshops.make) and tier 4's (PalaceRooms).
	if CapitalRooms.IDS.has(id) or PalaceRooms.IDS.has(id):
		return CapitalRooms.make(id, mirrored) if CapitalRooms.IDS.has(id) else PalaceRooms.make(id, mirrored)
	# The long corridor lays its own walls, ways in and hazards (CorridorTemplate).
	if id == CorridorTemplate.ID:
		return CorridorTemplate.make(mirrored)
	# The crowding's small rooms (§8ям.7) and the wide corridors.
	if SmallRooms.IDS.has(id) or WideCorridors.IDS.has(id):
		return WideCorridors.make(id, mirrored) if WideCorridors.IDS.has(id) else SmallRooms.make(id, mirrored)
	# The rooms made as places lay their own things, ways in and hazards.
	if PlaceRooms.IDS.has(id) or id == PlaceRooms.BOSS:
		return PlaceRooms.make(id, mirrored)
	var layout := _bare_form(id)
	if layout == null:
		layout = _furnished_form(id)
	if layout == null:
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
		# Its places are no obstacles: the assemblies set into them are.
		layout.obstacles = [] as Array[Rect2]
	return layout


## Tier 1's forms of bare obstacles and ways in; null for another id.
static func _bare_form(id: StringName) -> RoomLayout:
	var layout: RoomLayout = null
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
		&"bunkers":
			layout = _room(id, Vector2(28.0, 16.0), [
				Rect2(-9.0, -4.0, 1.5, 1.5), Rect2(-3.0, -1.0, 1.5, 1.5), Rect2(3.5, -5.0, 1.5, 1.5),
				Rect2(8.0, 0.0, 1.5, 1.5), Rect2(-6.5, 3.0, 1.5, 1.5), Rect2(2.0, 3.5, 1.5, 1.5),
			], Vector2(0.0, 6.5), [
				Vector2(-11.5, -6.0), Vector2(0.0, -6.5), Vector2(11.5, -6.0),
				Vector2(-12.0, 1.0), Vector2(12.0, -3.0), Vector2(6.0, -1.5),
			])
	return layout


## Tier 1's forms with things of their own (the rest's places, pillars, tables and gas, the gallery's drop); null for another id.
static func _furnished_form(id: StringName) -> RoomLayout:
	var layout: RoomLayout = null
	match id:
		&"hall":
			# The rest room's piles are assemblies (the flats', the common ones): its places stand in
			# for obstacles while the surroundings and the ways in are laid round them.
			var rest: Array[Rect2] = []
			for place: Array in REST_PLACES:
				rest.append(place[0])
			layout = _room(id, Vector2(30.0, 10.0), rest, Vector2(-12.5, 0.0), [
				Vector2(12.5, -2.5), Vector2(12.5, 2.5), Vector2(4.0, -3.0),
				Vector2(9.5, 2.5), Vector2(-3.5, -3.0),
			])
			for place: Array in REST_PLACES:
				layout.places.append({"rect": place[0], "size": place[1], "wall": place[2]})
			# §8е.6: the Housekeeper's eye, his sign in every room - on the far wall clear of its hatch,
			# its hazards and its ways in, plain or mirrored.
			layout.decor.append({"kind": "kit", "kit": "upravdom_eye", "at": REST_EYE, "yaw": 0.0})
		&"pillar_hall":
			# The hall of pillars (§8 «Комнаты»): six thick columns round a large open middle - cover
			# from the shooters, a brute led round one; the outer four 2 m off the side walls make the
			# narrow ways. No deeper than 20 m: at the far wall the camera would put the doors' signs
			# under the room line.
			layout = _room(id, Vector2(30.0, 20.0), [
				Rect2(-13.0, -5.0, 2.5, 2.5), Rect2(10.5, -5.0, 2.5, 2.5),
				Rect2(-13.0, 2.5, 2.5, 2.5), Rect2(10.5, 2.5, 2.5, 2.5),
				# One size a room, the inner pair about the axis too.
				Rect2(-7.5, -7.5, 2.5, 2.5), Rect2(5.0, -7.5, 2.5, 2.5),
			], Vector2(0.0, 8.0), [
				Vector2(0.0, -6.5), Vector2(-9.0, -1.0), Vector2(9.0, -1.0),
				Vector2(-4.0, 2.0), Vector2(4.0, 2.0), Vector2(-11.0, -8.5), Vector2(12.0, 8.0),
			])
			layout.obstacle_kinds = [PILLAR, PILLAR, PILLAR, PILLAR, PILLAR, PILLAR]
		&"kitchen":
			# The communal kitchen: two long rows of tables and stoves split it into three lanes, each
			# row broken by one 3 m gap (the narrow way), the gaps apart; the rows are cover the
			# shooters have to be dug out from behind.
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
			# The gallery along the façade (§8 «Комнаты»): its near side an edge with no railing over the
			# drop and two pits bitten out of it; two niches for the shooters on the far side, the doors
			# between them; two crates by the pits leave narrow ways along the drop. Throw them down,
			# do not fall.
			layout = _room(id, Vector2(38.0, 16.0), [
				Rect2(-14.0, -8.0, 1.2, 1.6), Rect2(-9.8, -8.0, 1.2, 1.6),
				Rect2(5.0, -8.0, 1.2, 1.6), Rect2(9.2, -8.0, 1.2, 1.6),
				# (The west crate 2 m off its pit, as the east one: 1.5 m would be a pocket.)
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
		junk.append({"at": Vector2(-(spare["at"] as Vector2).x, (spare["at"] as Vector2).y), "yaw": -float(spare.get("yaw", 0.0))})
	layout.spare_junk = junk
