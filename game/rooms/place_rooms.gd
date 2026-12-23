## Rooms made by «place first, then the fight»: the place and its event come first, things stand where they would
## in life; the fight is found among them. Each room lays its own things, ways in and hazards: obstacles are things
## ("props:<model>" kinds, ObstacleLook), the floor has patches and decals, decor stands without a body.
class_name PlaceRooms
extends PlaceKit

## The places by families, laid with the kit (PlaceRooms extends it: other rooms lay theirs with it too).
const FLAT_PLACES := preload("res://rooms/place_flats.gd")
const CORRIDOR_PLACES := preload("res://rooms/place_corridors.gd")
const VENT_PLACES := preload("res://rooms/place_vents.gd")

const KITCHEN := &"kitchen_v2"
const HALL := &"pillar_hall_v2"
const GALLERY := &"gallery_v2"
## The variants of the corridor.
const CORRIDOR_L := &"corridor_l"
const CORRIDOR_KITCHEN := &"corridor_kitchen"
const CORRIDOR_T := &"corridor_t"
const CORRIDORS: Array[StringName] = [CORRIDOR_L, CORRIDOR_KITCHEN, CORRIDOR_T]
## The rooms of the way through the ventilation (§8а.7); the net of ducts is a room of its own (§8в.16в).
const VENT_DUCTS := &"vent_ducts"
const VENT_BOX := &"vent_box"
const TECH_FLOOR := &"tech_floor"
const VENTS: Array[StringName] = [VENT_DUCTS, VENT_BOX, TECH_FLOOR]
## Rules §8г.21, the place's passport: what may be in a place - its floor (surfaces, patches), exits
## (RoomLayout.EXIT_*), railings (false: none, §8г.20; true when not said), ways in (EntryPoint kinds), obstacle
## kinds, kits, decor models, hazards, decor and decal kinds. test_room_passports holds every template to its own,
## plain and mirrored. The flats' places got theirs with the islands (§8г.4); the boss's arena keeps §7а.8.
## A place's "themes" (Assemblies.THEMES, §8д.5) choose its assemblies, "also" names assemblies of other themes it
## takes: the stairs take the flats' by a wall, the vents only the common crates (the chamber the wrecks too).
const STAIRS_ALSO: Array[String] = ["flat_barricade", "flat_kids", "flat_coats"]
const PASSPORTS: Dictionary[StringName, Dictionary] = {
	# The net of ducts: sheet steel, grates; the climbers' junk; a hole, the fans' board; the Housekeeper's eye
	# and cables with an LED strip, no screen.
	VENT_DUCTS: {
		"themes": [Assemblies.VENT], "also": ["junk_crates"],
		"surfaces": [RoomLayout.SURFACE_DUCT], "patches": [],
		"exits": RoomLayout.EXIT_GRATE, "railings": false, "ways": [EntryPoint.KIND_VENT, EntryPoint.KIND_BREACH],
		"obstacles": [DUCT_WALL, DUCT, &"kit:junk"],
		"kits": ["junk", "upravdom_eye", "wall_cables"],
		"models": [],
		"hazards": ["panels", "hatches"],
		"decor": ["kit", "duct_ribs", "lamp"],
		"decals": ["puddle", "debris"],
	},
	# The chamber of the floor's ducts: bare concrete, the ducts, the frame's
	# columns; the guides' camp an assembly (vent_guides_camp), their junk.
	VENT_BOX: {
		"themes": [Assemblies.VENT], "also": ["junk_crates", "junk_wrecks"],
		"surfaces": [RoomLayout.SURFACE_CONCRETE], "patches": [],
		"exits": RoomLayout.EXIT_GRATE, "railings": false, "ways": [EntryPoint.KIND_VENT, EntryPoint.KIND_BREACH],
		"obstacles": [DUCT, RoomTemplates.PILLAR, &"kit:junk"],
		"kits": ["junk", "electrical", "upravdom_eye", "wall_cables"],
		"models": [],
		"hazards": ["panels", "barrels"],
		"decor": ["kit", "model", "lamp"],
		"decals": ["puddle", "debris"],
	},
	# The technical floor: concrete, the mains (the only pipes of the way), the
	# ventilation's casing, the pump room's board and the Housekeeper's terminal.
	TECH_FLOOR: {
		"themes": [Assemblies.TECH, Assemblies.COMMON],
		"surfaces": [RoomLayout.SURFACE_CONCRETE], "patches": [],
		"exits": RoomLayout.EXIT_GRATE, "railings": false, "ways": [EntryPoint.KIND_VENT, EntryPoint.KIND_BREACH],
		"obstacles": [MAINS, DUCT, &"kit:junk", &"kit:dive_seat"],
		"kits": ["junk", "dive_seat", "wall_pipes", "electrical", "upravdom_eye", "wall_cables", "wall_pipes_run", "wall_pipes_top"],
		"models": ["mattress", "bucket"],
		"hazards": ["panels", "pipes", "barrels"],
		"decor": ["kit", "model", "lamp"],
		"decals": ["puddle", "debris"],
	},
	# The flats (§8г.21 with the islands): the tiles, the flats' doors, their islands.
	KITCHEN: {
		"themes": [Assemblies.KITCHEN, Assemblies.FLATS, Assemblies.COMMON],
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": ["concrete", "linoleum", "parquet"],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_BREACH],
		"obstacles": [RoomTemplates.PILLAR],
		"kits": ["edge_debris", "upravdom_eye", "wall_kitchen", "wall_pipes", "wall_pipes_run", "wall_shelf_high", "wall_pipes_top"],
		"models": ["rubble_pile"],
		"hazards": ["panels", "pipes", "barrels"],
		"decor": ["kit", "model", "lamp"],
		"decals": ["puddle", "newspapers", "debris"],
	},
	HALL: {
		"themes": [Assemblies.FLATS, Assemblies.COMMON],
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": ["concrete", "linoleum", "parquet"],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_FRONT],
		"obstacles": [RoomTemplates.PILLAR, &"kit:stage", &"kit:chair_row"],
		"kits": ["chair_row", "electrical", "stage", "upravdom_eye", "wall_portraits", "wall_stand", "wall_pipes_run", "wall_pipes_top"],
		"models": [],
		"hazards": ["panels", "pipes", "barrels"],
		"decor": ["kit", "lamp", "windows"],
		"decals": ["debris", "puddle", "folders", "newspapers"],
	},
	GALLERY: {
		"themes": [Assemblies.HALL, Assemblies.COMMON], "also": STAIRS_ALSO,
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": ["concrete", "linoleum", "parquet"],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_CHUTE],
		"obstacles": [SCAFFOLD],
		"kits": ["edge_debris", "pit_rebar", "upravdom_eye", "wall_pipes", "wall_cables", "wall_stand", "wall_pipes_run", "wall_pipes_top"],
		"models": [],
		"hazards": ["panels"],
		"decor": ["kit", "lamp", "fallen_edge"],
		"decals": ["debris", "puddle", "newspapers"],
	},
	CORRIDOR_L: {
		"themes": [Assemblies.HALL, Assemblies.COMMON], "also": STAIRS_ALSO,
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": ["concrete", "linoleum", "parquet"],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT],
		"obstacles": [WALL, RoomTemplates.PILLAR, &"kit:collapse", &"kit:junk"],
		"kits": ["collapse", "electrical", "fled", "junk", "threshold", "upravdom_eye", "wall_pipes", "wall_stand", "wall_pipes_run", "wall_shelf_high", "wall_pipes_top"],
		"models": [],
		"hazards": ["panels", "pipes", "barrels"],
		"decor": ["kit", "lamp"],
		"decals": ["debris", "newspapers", "puddle"],
	},
	CORRIDOR_KITCHEN: {
		"themes": [Assemblies.KITCHEN, Assemblies.HALL, Assemblies.COMMON],
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": ["concrete", "linoleum", "parquet"],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_CHUTE],
		"obstacles": [WALL, RoomTemplates.PILLAR, &"kit:junk"],
		"kits": ["electrical", "hangers", "junk", "threshold", "upravdom_eye", "wall_kitchen", "wall_pipes", "wall_pipes_run", "wall_shelf_high", "wall_pipes_top"],
		"models": [],
		"hazards": ["panels", "pipes", "barrels"],
		"decor": ["kit", "lamp"],
		"decals": ["puddle", "debris", "newspapers"],
	},
	CORRIDOR_T: {
		"themes": [Assemblies.HALL, Assemblies.COMMON], "also": STAIRS_ALSO,
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": ["concrete", "linoleum", "parquet"],
		"exits": RoomLayout.EXIT_DOOR, "ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT],
		"obstacles": [WALL, RoomTemplates.PILLAR, &"kit:junk"],
		"kits": ["edge_debris", "electrical", "junk", "threshold", "upravdom_eye", "wall_pipes", "wall_stand", "wall_pipes_run", "wall_shelf_high", "wall_pipes_top"],
		"models": [],
		"hazards": ["panels", "barrels"],
		"decor": ["kit", "lamp", "railing"],
		"decals": ["debris", "newspapers", "puddle"],
	},
	# The rest room: its piles are assemblies of the flats and the common ones; the surroundings and the ways in
	# laid by the room's seed (EnvTargets, EntryPoints).
	RoomTemplates.TIER_REST: {
		"themes": RoomTemplates.REST_THEMES,
		"surfaces": [RoomLayout.SURFACE_TILES], "patches": [],
		"exits": RoomLayout.EXIT_DOOR,
		"ways": [EntryPoint.KIND_DOOR, EntryPoint.KIND_VENT, EntryPoint.KIND_FRONT, EntryPoint.KIND_CHUTE, EntryPoint.KIND_BREACH],
		"obstacles": [],
		"kits": ["upravdom_eye"],
		"models": [],
		"hazards": ["panels", "pipes", "hatches", "barrels"],
		"decor": ["kit"],
		"decals": [],
	},
	# The wide corridor of tier 1 (RoomTemplates.WideCorridors, its own file).
	&"wide_corridor": RoomTemplates.WideCorridors.PASSPORT_WIDE,
}
const IDS: Array[StringName] = [KITCHEN, HALL, GALLERY, CORRIDOR_L, CORRIDOR_KITCHEN, CORRIDOR_T, VENT_DUCTS, VENT_BOX, TECH_FLOOR]
## The arena of the boss (rules §7а.2): no room of the pool, no shaft.
const BOSS := &"boss_lobby"
## The west edge of each room's shaft (it touches the far wall).
const SHAFT_X: Dictionary[StringName, float] = {
	# corridor_l's shaft 0.3 m east: the mail (2.34 m) fits between it and the wall, 0.36 off the wall, one spot
	# (the mirrored room's the same); nothing narrower fits there.
	KITCHEN: -11.0, HALL: 9.0, GALLERY: 12.0, CORRIDOR_L: 9.3, CORRIDOR_KITCHEN: 10.0, CORRIDOR_T: -13.0,
	VENT_BOX: 8.0, TECH_FLOOR: 9.0, VENT_DUCTS: 10.0,
}


## A fresh layout of `id` (one of IDS); `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout: RoomLayout
	match id:
		KITCHEN:
			layout = FLAT_PLACES.kitchen()
		HALL:
			layout = FLAT_PLACES.hall()
		CORRIDOR_L:
			layout = CORRIDOR_PLACES.corridor_l()
		CORRIDOR_KITCHEN:
			layout = CORRIDOR_PLACES.corridor_kitchen()
		CORRIDOR_T:
			layout = CORRIDOR_PLACES.corridor_t()
		VENT_DUCTS:
			layout = VENT_PLACES.vent_ducts()
		VENT_BOX:
			layout = VENT_PLACES.vent_box()
		TECH_FLOOR:
			layout = VENT_PLACES.tech_floor()
		BOSS:
			layout = FLAT_PLACES.boss_lobby()
		_:
			layout = FLAT_PLACES.gallery()
	layout.id = id
	layout.calm_floor = true
	layout.shaft = Rect2() if id == BOSS else Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), SHAFT_SIZE)
	layout.doors = PlaceKit.door_places(layout)
	if id != BOSS:
		# §8а.5: a fork opens up to three ways of the building.
		layout.doors = three_doors(layout)
	if mirrored:
		mirror(layout)
	# Rules §8г.1: the props as large as the knobs say now (the next room).
	PropScale.grow(layout)
	return layout


## The passport of place `id` (§8г.21); {} for one that has none yet.
static func passport(id: StringName) -> Dictionary:
	# Rules §8ям.7: the crowding's small rooms and the wide corridors keep their own (SmallRooms).
	return PASSPORTS[id] if PASSPORTS.has(id) else RoomTemplates.SmallRooms.passport(id)
