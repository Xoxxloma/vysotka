## Rules §8ям.7 (task 31.12, «Уплотнение»): the small rooms - a decree's places,
## about 40 % less floor than the ordinary rooms of their place, made by the rule
## of task 4 as PlaceRooms' («place first, then the fight»): a fight room as
## any (the lift shaft at the far wall, three doors out, 4-6 ways in, covers, a
## narrow way, 2-4 hazards, its places for the assemblies), held by the same
## tests as every template (RoomTemplates.IDS, FIGHT_IDS). Tier 2 takes the same
## forms as the workshops (t2_<id>, Workshops.make). Only the decree lays them
## (run/decrees/crowding.gd, places(): BY_PATH, tier 2 BY_PATH_T2): no path's pool has them.
## - small_kitchen (the flats'): a communal kitchen of a smaller floor - the
##   tables' island north of the middle, the stoves by the east wall, the
##   barricade's corner by the west one; two columns of the frame.
## - small_landing (the stairs'): a stair landing - the lift's hall (26 x 15:
##   the stairs' rooms are long ones) with a
##   half-wall of the old stairwell across its middle (the narrow way past its
##   ends), the tenants' junk by the walls, two columns.
## - small_shop (31.12b, 65c1800: tier 2's «Цех» - its halls 395 m² on the mean,
##   the landing no smaller): a repair shop of 20 x 12, the bench's island north
##   of the middle, a pair of columns, the machines' places by the walls; doors
##   in the side walls (the tenants'), the front door in the near one, the vent
##   in the far one. Laid as the workshops only (t2_small_shop).
extends RefCounted

const KITCHEN := &"small_kitchen"
const LANDING := &"small_landing"
const SHOP := &"small_shop"
const IDS: Array[StringName] = [KITCHEN, LANDING, SHOP]
## The crowding's place by the path on tier 1.
const BY_PATH: Dictionary[StringName, Array] = {
	RoomTemplates.PATH_FLATS: [KITCHEN],
	RoomTemplates.PATH_STAIRS: [LANDING],
}
## On tier 2 (as the workshops, T2_PREFIX): «Склад» (the flats' path, 548 m² on
## the mean) the kitchen, «Цех» (the stairs', 395) the shop - 40 % under its own
## path's on its tier (65c1800).
const BY_PATH_T2: Dictionary[StringName, Array] = {
	RoomTemplates.PATH_FLATS: [KITCHEN],
	RoomTemplates.PATH_STAIRS: [SHOP],
}
## The west edge of each room's shaft (it touches the far wall): R-55, a way
## off the side wall, clear of the doors.
const SHAFT_X: Dictionary[StringName, float] = {KITCHEN: -8.0, LANDING: 8.4, SHOP: -8.0}
## §8г.21: what may be in each (as their big places': the kitchen's, the corridors').
const PASSPORTS: Dictionary[StringName, Dictionary] = {
	KITCHEN: {
		"themes": [Assemblies.KITCHEN, Assemblies.FLATS, Assemblies.COMMON],
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": [],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_FRONT],
		"obstacles": [RoomTemplates.PILLAR],
		"kits": ["upravdom_eye", "wall_kitchen", "wall_pipes"],
		"models": ["rubble_pile"],
		"hazards": ["panels", "pipes", "barrels"],
		"decor": ["kit", "model", "lamp"],
		"decals": ["puddle", "newspapers", "debris"],
	},
	LANDING: {
		"themes": [Assemblies.HALL, Assemblies.COMMON], "also": PlaceRooms.STAIRS_ALSO,
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": [],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_FRONT],
		"obstacles": [PlaceRooms.WALL, RoomTemplates.PILLAR],
		"kits": ["electrical", "upravdom_eye", "wall_pipes", "wall_stand"],
		"models": [],
		"hazards": ["panels", "barrels"],
		"decor": ["kit", "lamp"],
		"decals": ["debris", "newspapers", "puddle"],
	},
	SHOP: {
		"themes": [Assemblies.HALL, Assemblies.COMMON],
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": [],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_FRONT],
		"obstacles": [RoomTemplates.PILLAR],
		"kits": ["electrical", "upravdom_eye", "wall_pipes", "wall_stand"],
		"models": [],
		"hazards": ["panels", "pipes", "barrels"],
		"decor": ["kit", "lamp"],
		"decals": ["debris", "puddle"],
	},
}


static func passport(id: StringName) -> Dictionary:
	return PASSPORTS[id] if PASSPORTS.has(id) else RoomTemplates.WideCorridors.passport(id)


## The crowding's places on `path` of `tier` (tier 2's with T2_PREFIX); none on
## a path without one (the vents).
static func places(path: StringName, tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var workshops := Tiers.def(tier).workshop_rooms
	for id: StringName in (BY_PATH_T2 if workshops else BY_PATH).get(path, []):
		out.append(StringName(RoomTemplates.T2_PREFIX + String(id)) if workshops else id)
	return out


## A fresh layout of `id` (one of IDS); `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout: RoomLayout
	match id:
		LANDING:
			layout = _landing()
		SHOP:
			layout = _shop()
		_:
			layout = _kitchen()
	layout.id = id
	layout.calm_floor = true
	layout.shaft = Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), PlaceRooms.SHAFT_SIZE)
	layout.doors = RoomTemplates._door_places(layout)
	layout.doors = PlaceRooms._three_doors(layout)
	if mirrored:
		PlaceRooms._mirror(layout)
	PropScale.grow(layout)
	return layout


## The kitchen, 20 x 14 (the big one's 26 x 18: 280 m² of 468).
static func _kitchen() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(20.0, 14.0), Vector2(1.5, 5.0), [
		Vector2(-2.4, -5.4), Vector2(5.0, -5.2), Vector2(5.8, -2.4),
		Vector2(-7.2, 1.2), Vector2(6.2, 3.2), Vector2(-2.0, 2.6),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		# Two columns of the house's frame in the open part: bearing covers.
		[Rect2(4.4, 0.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-5.6, 0.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# The tables' island north of the middle (3.4 m of way to the doors out
	# before it), the stoves by the east wall, the barricade's corner by the west
	# one, a small one by the near wall.
	PlaceRooms._places(layout, [
		[Rect2(-2.6, -3.6, 5.2, 3.2), PlaceRooms.LARGE],
		[Rect2(7.1, -4.4, 2.9, 3.4), PlaceRooms.MEDIUM, PlaceRooms.AT_EAST],
		[Rect2(-10.0, 2.6, 2.9, 3.6), PlaceRooms.MEDIUM, PlaceRooms.AT_WEST],
		[Rect2(5.4, 5.1, 2.0, 1.9), PlaceRooms.SMALL, PlaceRooms.AT_SOUTH],
	])
	PlaceRooms._dress(layout, [
		[&"wall_kitchen", Vector2(-9.98, -4.2), -90.0],
		[&"wall_pipes", Vector2(9.95, 1.6), 90.0],
		[&"upravdom_eye", Vector2(1.75, -6.98), 0.0],
	])
	layout.gas = PackedVector2Array([Vector2(-8.6, -1.4)])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-8.6, -1.4)],
		[EnvTarget.KIND_PANEL, Vector2(-10.0, 0.6)],
		[EnvTarget.KIND_PIPE, Vector2(10.0, 2.0)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-10.0, -2.8), EntryPoint.KIND_DOOR],
		[Vector2(10.0, 4.6), EntryPoint.KIND_DOOR],
		[Vector2(-3.6, -7.0), EntryPoint.KIND_VENT],
		# The flat's front door on the near wall.
		[Vector2(-4.6, 7.0), EntryPoint.KIND_FRONT],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(7.6, -0.2), "size": 1.4, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(6.8, -3.4), "size": 1.2, "kind": "newspapers", "yaw": 15.0},
		{"at": Vector2(0.6, -0.1), "size": 1.3, "kind": "newspapers", "yaw": 25.0},
		{"at": Vector2(-2.9, -2.6), "size": 1.2, "kind": "puddle", "yaw": 140.0},
		{"at": Vector2(-7.9, 2.2), "size": 1.8, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(-6.2, 4.4), "size": 1.4, "kind": "debris", "yaw": 200.0},
		{"at": Vector2(-4.6, 5.9), "size": 2.2, "kind": "debris", "yaw": 0.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "model", "model": "rubble_pile", "at": Vector2(-3.2, 6.2), "yaw": 30.0, "height": 0.6},
		{"kind": "lamp", "at": Vector2(8.4, -2.8), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(0.0, -2.0), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(-8.4, 4.4), "height": 2.7, "energy": 7.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout


## The landing, 26 x 15 (the stairs' rooms are long ones - 390 m² of their
## 652 on the mean): the lift's hall of a stairwell; a half-wall of the old
## stairs across its middle, the ways past its ends narrow (task 5, rule 8).
static func _landing() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(26.0, 15.0), Vector2(-1.5, 5.6), [
		Vector2(-8.0, -5.2), Vector2(2.4, -4.6), Vector2(5.2, -3.0),
		Vector2(-10.0, 0.8), Vector2(9.0, 3.6), Vector2(2.0, 2.2),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		# The old stairwell's half-wall across the middle: a cover, the narrow ways at its ends.
		[Rect2(-4.0, -1.8, 7.0, 0.6), PlaceRooms.WALL, 0.0],
		# Two columns of the frame, a pair about the room's axis (task 27, §5: 1.2 m).
		[Rect2(-6.6, 1.4, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(5.4, 1.4, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# The tenants' junk by the walls: a medium place by the west wall, one by
	# the east wall, small ones by the near wall.
	PlaceRooms._places(layout, [
		[Rect2(-13.0, 1.6, 2.9, 3.6), PlaceRooms.MEDIUM, PlaceRooms.AT_WEST],
		[Rect2(10.1, -2.6, 2.9, 3.4), PlaceRooms.MEDIUM, PlaceRooms.AT_EAST],
		[Rect2(-7.4, 5.6, 2.0, 1.9), PlaceRooms.SMALL, PlaceRooms.AT_SOUTH],
		[Rect2(3.6, 5.6, 2.0, 1.9), PlaceRooms.SMALL, PlaceRooms.AT_SOUTH],
	])
	PlaceRooms._dress(layout, [
		[&"wall_stand", Vector2(-12.98, -3.8), -90.0],
		[&"wall_pipes", Vector2(12.95, 2.6), 90.0],
		[&"electrical", Vector2(-10.6, -7.48), 0.0],
		[&"upravdom_eye", Vector2(-1.75, -7.48), 0.0],
	])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(5.6, -5.0)],
		[EnvTarget.KIND_PANEL, Vector2(13.0, -3.4)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-13.0, -1.0), EntryPoint.KIND_DOOR],
		[Vector2(13.0, 4.6), EntryPoint.KIND_DOOR],
		[Vector2(-7.2, -7.5), EntryPoint.KIND_VENT],
		[Vector2(0.6, 7.5), EntryPoint.KIND_FRONT],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-0.6, -0.6), "size": 1.6, "kind": "debris", "yaw": 20.0},
		{"at": Vector2(4.2, -2.4), "size": 1.3, "kind": "newspapers", "yaw": 70.0},
		{"at": Vector2(-10.4, 3.4), "size": 1.4, "kind": "puddle", "yaw": 110.0},
		{"at": Vector2(9.2, -3.2), "size": 1.2, "kind": "debris", "yaw": 160.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(-11.4, 3.4), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(0.0, -4.0), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(11.4, -0.9), "height": 2.7, "energy": 7.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout


## The shop, 20 x 12 (240 m², 0.61 of tier 2's «Цех» halls): the kitchen's
## plan two metres shallower - the shaft at the far wall's west end, the
## bench's island north of the middle (2.9 m of way to the doors out before
## it), a pair of columns south of it, the machines' places by the east and
## west walls and the near one (R-55: each a touch or a way off the walls, the
## shaft and the columns, or past a corner); doors in the side walls, the
## front door in the near one, the vent in the far one - each walked 4 m in
## clear for the widest body.
static func _shop() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(20.0, 12.0), Vector2(1.5, 4.0), [
		Vector2(-2.4, -4.4), Vector2(4.6, -4.4), Vector2(5.8, -1.8),
		Vector2(-7.0, 1.0), Vector2(7.6, 1.4), Vector2(-3.6, 2.6),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		# Two columns of the frame, a pair about the room's axis (task 27, §5: 1.2 m).
		[Rect2(-5.6, 0.4, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(4.4, 0.4, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# The bench's island north of the middle, the machines' places by the east
	# wall, in the south-west corner and by the near wall.
	PlaceRooms._places(layout, [
		[Rect2(-2.6, -2.9, 5.2, 3.2), PlaceRooms.LARGE],
		[Rect2(7.1, -3.5, 2.9, 3.4), PlaceRooms.MEDIUM, PlaceRooms.AT_EAST],
		[Rect2(-10.0, 2.6, 2.9, 3.4), PlaceRooms.MEDIUM, PlaceRooms.AT_WEST],
		[Rect2(5.4, 4.1, 2.0, 1.9), PlaceRooms.SMALL, PlaceRooms.AT_SOUTH],
	])
	PlaceRooms._dress(layout, [
		[&"wall_stand", Vector2(-9.98, -4.2), -90.0],
		[&"wall_pipes", Vector2(9.95, 0.4), 90.0],
		[&"upravdom_eye", Vector2(1.75, -5.98), 0.0],
	])
	layout.gas = PackedVector2Array([Vector2(-8.6, -0.4)])
	PlaceRooms._hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-8.6, -0.4)],
		[EnvTarget.KIND_PANEL, Vector2(-10.0, 1.2)],
		[EnvTarget.KIND_PIPE, Vector2(10.0, 0.6)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-10.0, -1.8), EntryPoint.KIND_DOOR],
		[Vector2(10.0, 2.6), EntryPoint.KIND_DOOR],
		[Vector2(-3.6, -6.0), EntryPoint.KIND_VENT],
		# The shop's front door on the near wall (task 4: the near wall's way).
		[Vector2(-2.0, 6.0), EntryPoint.KIND_FRONT],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(7.4, 0.8), "size": 1.4, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(0.6, 1.2), "size": 1.3, "kind": "debris", "yaw": 25.0},
		{"at": Vector2(-7.6, 1.8), "size": 1.6, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(-0.4, 4.8), "size": 1.8, "kind": "debris", "yaw": 0.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(8.4, -2.4), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(0.0, -1.6), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(-8.4, 3.8), "height": 2.7, "energy": 7.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout
