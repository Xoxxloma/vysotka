## Task 83.2 (rules §8яяа.2): the easter rooms' places, of tier 2's props (nothing
## ordered) - the Zone and the exit room.
##   The Zone (a nod to «Сталкер»): a rusted, overgrown workshop about 30 x 20 m - the
##   dead machines along the walls, junk and a ceiling's fall on the floor, puddles
##   under the leaking roof, a dusty haze, no neon; the hero in by the south wall, the
##   way out in the north wall at one of three places by the seed (exit_door()). The
##   anomalies and the grass are the field's (run/easter/zone_field.gd).
##   The exit room («Комната» after the Zone): a small bare room, wet floor, a warm lamp,
##   its three rewards' places (REWARDS), the way on in the north wall.
## Both ambient with the wind and the drips (AMBIENCE, HeroWorldSounds.ambience_of), no music.
## No class_name: preload("res://rooms/zone_room.gd").
extends RefCounted

const ZONE_ID := &"easter_zone"
const ROOM_ID := &"easter_room"
const ZONE_SIZE := Vector2(30.0, 20.0)
const ZONE_SPAWN := Vector2(0.0, 8.4)
## The way out's three places along the north wall (x).
const EXITS: Array[float] = [-6.0, 0.0, 6.0]
const ROOM_SIZE := Vector2(12.0, 9.0)
const ROOM_SPAWN := Vector2(0.0, 3.3)
## The exit room's three rewards (x, z), over 3 m apart: E at one never takes another.
const REWARDS: Array[Vector2] = [Vector2(-3.6, -0.6), Vector2(0.0, -1.2), Vector2(3.6, -0.6)]
## The loops of the wind (the roof's) and of the drips (the shelter's): the Zone's quiet.
const AMBIENCE_META := &"ambience"
const AMBIENCE: Array[StringName] = [&"amb_roof_loop", &"amb_shelter_loop"]
## [kit, centre, yaw] (yaw: the front from +Z; -90 faces east). Off the exits' fronts.
const ZONE_KITS: Array = [
	["cnc_lathe", Vector2(-12.0, -9.0), 0.0],
	["shop_machine_row", Vector2(12.0, -9.0), 0.0],
	["oil_barrels", Vector2(-14.0, -3.0), 90.0],
	["junk_tyres", Vector2(-13.9, 2.0), 90.0],
	["crate_stack", Vector2(-13.2, 6.6), 90.0],
	["forklift_broken", Vector2(13.3, -2.0), -90.0],
	["scrap_pile", Vector2(13.9, 3.4), -90.0],
	["brick_stack", Vector2(13.9, 7.4), -90.0],
	["junk_wrecks", Vector2(-6.5, -1.0), 30.0],
	["collapse", Vector2(0.0, -4.6), 0.0],
	["slag_heap", Vector2(5.5, 1.6), 0.0],
	["machine_stub", Vector2(-9.5, 4.2), 0.0],
	["scrap_pile", Vector2(9.0, -5.2), 0.0],
	["ingot_pallet", Vector2(-2.6, 3.6), 0.0],
	["parts_pallet", Vector2(-8.5, 9.2), 0.0],
	["hand_cart", Vector2(8.5, 9.1), 0.0],
]
const ROOM_KITS: Array = [
	["brick_stack", Vector2(-5.1, -3.6), 0.0],
	["junk_tyres", Vector2(5.1, 2.6), -90.0],
]


## The Zone of `seed`: its way out's place drawn by it.
static func make_zone(seed: int) -> RoomLayout:
	var layout := PlaceRooms._base(ZONE_SIZE, ZONE_SPAWN, [Vector2(0.0, -6.0)] as Array[Vector2])
	layout.id = ZONE_ID
	layout.calm_floor = true
	layout.themes.assign([])
	PlaceRooms._kits(layout, ZONE_KITS)
	layout.doors = PackedVector2Array([Vector2(exit_x(seed), -ZONE_SIZE.y * 0.5)])
	PlaceRooms._ways(layout, [[Vector2(0.0, ZONE_SIZE.y * 0.5), EntryPoint.KIND_DOOR]])
	layout.surface = RoomLayout.SURFACE_FACTORY
	layout.floor_tint = Workshops.FLOOR_TINT
	layout.haze = 1.0
	layout.neon = false
	layout.decor.append({"kind": "wainscot"})
	Workshops.windows(layout)
	# Light through the holed roof: two weak cold lamps, the north half darker.
	for at: Vector2 in [Vector2(-7.0, 2.0), Vector2(7.0, 0.0)]:
		layout.decor.append({"kind": "lamp", "at": at, "height": 2.8, "energy": 3.0, "angle": 65.0, "color": Workshops.LAMP_COLOR})
	for wet: Array in [[Vector2(-3.5, -7.5), 1.6], [Vector2(10.5, 1.0), 1.3], [Vector2(-11.0, -6.0), 1.4], [Vector2(3.0, 5.5), 1.2]]:
		layout.decor.append({"kind": "wet", "at": wet[0], "size": wet[1]})
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-4.0, 6.0), "size": 1.6, "kind": "debris", "yaw": 20.0},
		{"at": Vector2(6.5, -7.6), "size": 1.4, "kind": "debris", "yaw": 70.0},
		{"at": Vector2(11.0, 6.0), "size": 1.3, "kind": "shavings", "yaw": 10.0},
		{"at": Vector2(-11.5, -1.0), "size": 1.2, "kind": "puddle", "yaw": 0.0},
	] as Array[Dictionary]
	layout.set_meta(AMBIENCE_META, AMBIENCE)
	PropScale.grow(layout)
	return layout


## The x of the Zone's way out for `seed` (one of EXITS).
static func exit_x(seed: int) -> float:
	return EXITS[posmod(seed, EXITS.size())]


## The exit room: bare, wet, its way on in the north wall.
static func make_room() -> RoomLayout:
	var layout := PlaceRooms._base(ROOM_SIZE, ROOM_SPAWN, [Vector2(0.0, -2.0)] as Array[Vector2])
	layout.id = ROOM_ID
	layout.calm_floor = true
	layout.themes.assign([])
	PlaceRooms._kits(layout, ROOM_KITS)
	layout.doors = PackedVector2Array([Vector2(0.0, -ROOM_SIZE.y * 0.5)])
	PlaceRooms._ways(layout, [[Vector2(0.0, ROOM_SIZE.y * 0.5), EntryPoint.KIND_DOOR]])
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.floor_tint = Workshops.FLOOR_TINT
	layout.neon = false
	layout.decor.append({"kind": "wainscot"})
	layout.decor.append(EventRoom._lamp(Vector2(0.0, -0.4), "warm"))
	for wet: Array in [[Vector2(-2.0, 1.6), 1.5], [Vector2(2.6, 0.9), 1.2]]:
		layout.decor.append({"kind": "wet", "at": wet[0], "size": wet[1]})
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [{"at": Vector2(-4.0, 2.4), "size": 1.2, "kind": "debris", "yaw": 40.0}] as Array[Dictionary]
	layout.set_meta(AMBIENCE_META, AMBIENCE)
	PropScale.grow(layout)
	return layout
