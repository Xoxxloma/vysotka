## The rooms of task 4 made by the rule «place first, then the fight»
## (tasks/04_spaces.md): what the place is and what happened in it comes first,
## the things stand where they would in life, the traces of the event on top;
## then the fight is found among them - covers, hazards, a narrow way, the ways
## in, an open part for dodging. Copies of task 3's rooms (`_v2`); those stay.
##
## Each room lays its own things, ways in and hazards (as the corridor does):
## obstacles are things ("props:<model>[,<model>...]" kinds, ObstacleLook), the
## floor has patches of other coverings and decals, decor stands without a body.
class_name PlaceRooms
extends RefCounted

const KITCHEN := &"kitchen_v2"
const HALL := &"pillar_hall_v2"
const GALLERY := &"gallery_v2"
## The variants of the corridor (task 4, «Новые варианты коридора»).
const CORRIDOR_L := &"corridor_l"
const CORRIDOR_KITCHEN := &"corridor_kitchen"
const CORRIDOR_T := &"corridor_t"
const CORRIDORS: Array[StringName] = [CORRIDOR_L, CORRIDOR_KITCHEN, CORRIDOR_T]
## Task 6 (rules §8а.7), the rooms of the way through the ventilation; the
## net of ducts (the author's playtest of task 8: «the ventilation is the same
## wide room»; §8в.16в: a room of its own after the sound) comes first.
const VENT_DUCTS := &"vent_ducts"
const VENT_BOX := &"vent_box"
const TECH_FLOOR := &"tech_floor"
const VENTS: Array[StringName] = [VENT_DUCTS, VENT_BOX, TECH_FLOOR]
## Rules §8г.21, «паспорт места» (the author on the ventilation: «такие же двери
## - чего не может быть; трубы; пол из плитки»): what may be in a place - its
## floor (surfaces, patches), its exits (RoomLayout.EXIT_*), its railings
## (false: none at all, RoomLayout.railings, §8г.20; true when not said), ways in
## (EntryPoint kinds), its obstacles' kinds, its kits (obstacles and things of
## its walls), the models of its decor, its hazards (the layout's lists), its
## decor's kinds and decals'. test_room_passports holds every template to its
## own, plain and mirrored: nothing of another place comes in. The places of
## the flats got theirs with the islands (§8г.4); the boss's arena keeps §7а.8.
## Task 13 (§8д.5, R-68): a place's "themes" (Assemblies.THEMES) its
## assemblies are chosen of, and "also" the assemblies of other themes it takes:
## the stairs' places the flats' by a wall (prams, sledges and barricades in a
## house's corridor), the vents only the common crates by a wall - the chamber
## the wrecks too (the passport R-59 names them).
const STAIRS_ALSO: Array[String] = ["flat_barricade", "flat_kids", "flat_coats"]
const PASSPORTS: Dictionary[StringName, Dictionary] = {
	# The net of ducts: sheet steel, grates; the climbers' junk; a hole, the fans'
	# board; the Housekeeper's eye and cables with an LED strip, no screen (R-58, R-59).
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
	# R-73: the rest room (the old template "hall"): its piles are assemblies
	# of the flats and the common ones; the surroundings and the ways in laid
	# by the room's seed (EnvTargets, EntryPoints), as before.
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
	# Task 77.7: the wide corridor of tier 1 (RoomTemplates.WideCorridors, its own file).
	&"wide_corridor": RoomTemplates.WideCorridors.PASSPORT_WIDE,
}
const IDS: Array[StringName] = [KITCHEN, HALL, GALLERY, CORRIDOR_L, CORRIDOR_KITCHEN, CORRIDOR_T, VENT_DUCTS, VENT_BOX, TECH_FLOOR]
## Task 6, the arena of the boss (rules §7а.2): no room of the pool, no shaft.
const BOSS := &"boss_lobby"
## The west edge of each room's shaft (it touches the far wall).
const SHAFT_X: Dictionary[StringName, float] = {
	# Plan 26 (R-55): corridor_l's 0.3 m east - the mail's place between it and
	# the wall 2.7 m: the mail (2.34 m) against the shaft, 0.36 off the wall,
	# one spot (the mirrored room's the same); nothing narrower fits there (as
	# before: the hall's chute did not).
	KITCHEN: -11.0, HALL: 9.0, GALLERY: 12.0, CORRIDOR_L: 9.3, CORRIDOR_KITCHEN: 10.0, CORRIDOR_T: -13.0,
	VENT_BOX: 8.0, TECH_FLOOR: 9.0, VENT_DUCTS: 10.0,
}
const WALL := &"wall"
## Task 6, the rooms of the vents: a concrete duct of the ventilation (drawn as
## a column of the walls' concrete, no neon on it: those rooms are dark) and a
## row of the mains of the heating on their supports.
const DUCT := &"duct"
const MAINS := &"mains"
## The net of ducts: the steel between two ducts (PlaceRooms._carve), drawn
## cut low (ObstacleLook._duct_wall) so the ducts show from the camera.
const DUCT_WALL := &"duct_wall"
## A wall kit on a duct wall's side instead of a room's 3 m wall: lowered so
## its top (the cables' tray, WALL_KIT_TOP on a room's wall) runs just under
## the cut's edge (ObstacleLook.mass_height(), §8д.8) - the camera sees it there.
const WALL_KIT_TOP := 2.4
## The Housekeeper's eye's top on a room's wall (its bracket, upravdom_eye).
const EYE_TOP := 2.9


## How far a wall kit is lowered on a duct wall's side now (negative): its
## things `top` high on a room's wall then end just under the cut.
static func on_duct_cut(top: float = WALL_KIT_TOP) -> float:
	return ObstacleLook.mass_height() - top
const SHAFT_SIZE := Vector2(3.0, 3.0)
const SCAFFOLD := &"scaffold"


## A fresh layout of `id` (one of IDS); `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout: RoomLayout
	match id:
		KITCHEN:
			layout = _kitchen()
		HALL:
			layout = _hall()
		CORRIDOR_L:
			layout = _corridor_l()
		CORRIDOR_KITCHEN:
			layout = _corridor_kitchen()
		CORRIDOR_T:
			layout = _corridor_t()
		VENT_DUCTS:
			layout = _vent_ducts()
		VENT_BOX:
			layout = _vent_box()
		TECH_FLOOR:
			layout = _tech_floor()
		BOSS:
			layout = _boss_lobby()
		_:
			layout = _gallery()
	layout.id = id
	layout.calm_floor = true
	layout.shaft = Rect2() if id == BOSS else Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), SHAFT_SIZE)
	layout.doors = RoomTemplates._door_places(layout)
	if id != BOSS:
		# Task 6 (§8а.5): a fork opens up to three ways of the building.
		layout.doors = _three_doors(layout)
	if mirrored:
		_mirror(layout)
	# Rules §8г.1: the props as large as the knobs say now (the next room).
	PropScale.grow(layout)
	return layout


const KIT_PREFIX := "kit:"
## Rules §8г.4: what an island is (RoomLayout.islands' theme): the stoves along
## a wall as in a communal kitchen, the tables with their chairs in the middle,
## the junk in a corner, the sinks, the rows of seats, the building's work.
const ISLAND_STOVES := &"stoves"
const ISLAND_TABLES := &"tables"
const ISLAND_JUNK := &"junk"
const ISLAND_SINKS := &"sinks"
const ISLAND_SEATS := &"seats"
const ISLAND_WORKS := &"works"
## A landmark where it fell (the hall's chandelier) and what was swept against it.
const ISLAND_FALLEN := &"fallen"
## The things of an island stand this close (§8г.4: «вплотную»).
const ISLAND_GAP := 0.1
## Task 13 (§8д.3): the sizes of the places (_places) and the walls they stand
## against - the normal into the room from it.
const SMALL := Kit.SIZE_SMALL
const MEDIUM := Kit.SIZE_MEDIUM
const LARGE := Kit.SIZE_LARGE
const AT_NORTH := Vector2(0.0, 1.0)
const AT_SOUTH := Vector2(0.0, -1.0)
const AT_WEST := Vector2(1.0, 0.0)
const AT_EAST := Vector2(-1.0, 0.0)
## A doorway of a fork: half its width with its frame, the floor before it, and
## how far from a corner it stands at least.
const DOOR_HALF := 1.4
const DOOR_FRONT := 2.0
const DOOR_CORNER := 2.0


static func _base(size: Vector2, spawn: Vector2, spawns: Array[Vector2]) -> RoomLayout:
	var layout := RoomLayout.new()
	layout.size = size
	layout.player_spawn = spawn
	layout.enemy_spawns = PackedVector2Array(spawns)
	return layout


## Obstacles with their kinds and the yaw (degrees) their things are turned by.
static func _things(layout: RoomLayout, things: Array) -> void:
	var rects: Array[Rect2] = []
	var kinds: Array[StringName] = []
	var yaws: Array[float] = []
	for thing: Array in things:
		rects.append(thing[0])
		kinds.append(thing[1])
		yaws.append(float(thing[2]) if thing.size() > 2 else 0.0)
	layout.obstacles = rects
	layout.obstacle_kinds = kinds
	layout.obstacle_yaws = yaws


## Task 5 §1: kits that are obstacles (Kit, game/rooms/kits), after _things:
## [kit name, centre, yaw (degrees: the kit's front turned from +Z, south; 180
## faces north, -90 east, 90 west), break class (optional: the kit's own)]. Its
## obstacle is the kit's block turned by the yaw to the nearest quarter.
static func _kits(layout: RoomLayout, kits: Array) -> void:
	while layout.obstacle_kinds.size() < layout.obstacles.size():
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < layout.obstacles.size():
		layout.obstacle_yaws.append(0.0)
	while layout.obstacle_breaks.size() < layout.obstacles.size():
		layout.obstacle_breaks.append(&"")
	for kit: Array in kits:
		var name := String(kit[0])
		var centre: Vector2 = kit[1]
		var yaw := float(kit[2])
		var block := Kit.block_of(name)
		if posmod(roundi(yaw / 90.0), 2) == 1:
			block = Vector2(block.y, block.x)
		layout.obstacles.append(Rect2(centre - block * 0.5, block))
		layout.obstacle_kinds.append(StringName(KIT_PREFIX + name))
		layout.obstacle_yaws.append(yaw)
		layout.obstacle_breaks.append(StringName(kit[3]) if kit.size() > 3 else Kit.break_class_of(name))


## Rules §8г.4: an island of `theme` - rows of kits set tight (ISLAND_GAP) at
## their size now (PropScale: the island stays tight whatever the knobs).
## Each row {from, along, out, kits: [[name, yaw], ...]}: its kits one after
## another from `from` along `along` (an axis), their backs on the line through
## `from`, their depth out along `out` (the other axis, away from that line).
static func _island(layout: RoomLayout, theme: StringName, rows: Array, with: PackedInt32Array = PackedInt32Array()) -> void:
	_pad(layout)
	var members := with.duplicate()
	for row: Dictionary in rows:
		var from: Vector2 = row["from"]
		var along: Vector2 = row["along"]
		var out: Vector2 = row["out"]
		var cursor := 0.0
		for kit: Array in row["kits"]:
			var name := String(kit[0])
			var yaw := float(kit[1])
			var scale := PropScale.of_kit(name)
			var block := Kit.block_of(name)
			if posmod(roundi(yaw / 90.0), 2) == 1:
				block = Vector2(block.y, block.x)
			block *= scale
			var extent := absf(block.dot(along.abs()))
			var depth := absf(block.dot(out.abs()))
			var a := from + along * cursor
			var b := a + along * extent + out * depth
			members.append(layout.obstacles.size())
			layout.obstacles.append(Rect2(Vector2(minf(a.x, b.x), minf(a.y, b.y)), (b - a).abs()))
			layout.obstacle_kinds.append(StringName(KIT_PREFIX + name))
			layout.obstacle_yaws.append(yaw)
			layout.obstacle_breaks.append(Kit.break_class_of(name))
			layout.obstacle_scales.append(scale)
			cursor += extent + ISLAND_GAP
	layout.islands.append({"theme": theme, "members": members})


## Task 13 (§8д.3, R-68): the places of the room's assemblies, which
## Assemblies.dress sets: [rect, size (SMALL / MEDIUM / LARGE), the wall it
## stands against (AT_*; none: in the middle)]. Each keeps the ways round it
## (a touch or 2.5 m to a wall, a thing, a hole), off the doors, the ways in,
## the hazards and the shaft; one smaller than it lies flush to a side of it.
static func _places(layout: RoomLayout, places: Array) -> void:
	for place: Array in places:
		layout.places.append({"rect": place[0], "size": place[1], "wall": place[2] if place.size() > 2 else Vector2.ZERO})


## The obstacles' lists as long as the obstacles (their scales 0: not said yet).
static func _pad(layout: RoomLayout) -> void:
	while layout.obstacle_kinds.size() < layout.obstacles.size():
		layout.obstacle_kinds.append(&"junk")
	while layout.obstacle_yaws.size() < layout.obstacles.size():
		layout.obstacle_yaws.append(0.0)
	while layout.obstacle_breaks.size() < layout.obstacles.size():
		layout.obstacle_breaks.append(&"")
	while layout.obstacle_scales.size() < layout.obstacles.size():
		layout.obstacle_scales.append(0.0)


## More obstacles after _kits: [rect, kind, yaw], bearing.
static func _things_more(layout: RoomLayout, things: Array) -> void:
	for thing: Array in things:
		layout.obstacles.append(thing[0])
		layout.obstacle_kinds.append(thing[1])
		layout.obstacle_yaws.append(float(thing[2]))
		layout.obstacle_breaks.append(&"")


## Task 5 §1: kits that are no obstacles (the things of a wall, the small things
## on a floor) into the decor: [kit name, at, yaw, lift (optional)].
static func _dress(layout: RoomLayout, kits: Array) -> void:
	for kit: Array in kits:
		var item := {"kind": "kit", "kit": String(kit[0]), "at": kit[1], "yaw": float(kit[2])}
		if kit.size() > 3:
			item["lift"] = float(kit[3])
		layout.decor.append(item)


## The ways in from the world: [point on a wall, EntryPoint kind].
static func _ways(layout: RoomLayout, ways: Array) -> void:
	layout.entry_points = PackedVector2Array()
	layout.entry_kinds = []
	for way: Array in ways:
		layout.entry_points.append(way[0])
		layout.entry_kinds.append(way[1])


## The hazards as many as `env/count_max` lets, in this order (0: none, as for
## every room): [kind, point or Rect2].
static func _hazards(layout: RoomLayout, hazards: Array) -> void:
	layout.hatches = []
	layout.panels = PackedVector2Array()
	layout.pipes = PackedVector2Array()
	layout.barrels = PackedVector2Array()
	var room := roundi(EnvTargets.tuned(&"env/count_max")) - layout.drops.size()
	for hazard: Array in hazards:
		if room <= 0:
			break
		match hazard[0]:
			EnvTarget.KIND_PANEL:
				layout.panels.append(hazard[1])
			EnvTarget.KIND_PIPE:
				layout.pipes.append(hazard[1])
			EnvTarget.KIND_HATCH:
				layout.hatches.append(hazard[1])
			_:
				layout.barrels.append(hazard[1])
		room -= 1


## The communal kitchen of six families. At night the madmen from the floors
## below broke in; the tenants barricaded the door to the corridor with a table
## and the fridge, but the far east wall gave way: it was broken through from
## the room next door. The stoves stand along the walls with gaps between them,
## the sinks at the far wall, the tables pushed askew; two gas cylinders by
## the walls.
static func _kitchen() -> RoomLayout:
	var layout := _base(Vector2(26.0, 18.0), Vector2(2.0, 7.5), [
		Vector2(-6.0, -6.5), Vector2(4.0, -7.0), Vector2(9.0, -2.0),
		Vector2(-8.0, 2.0), Vector2(8.0, 4.5), Vector2(-1.0, 4.0),
	] as Array[Vector2])
	_things(layout, [
		# Columns of the house's frame in the open part: two bearing covers out
		# in the open (rules 2a, §2a.7) - task 27, §5: a pair of 1.2 about the axis.
		[Rect2(5.4, -1.1, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-6.6, -1.1, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# Task 13 (§8д.3-4, R-68): the islands are assemblies now. One large place
	# where the tables stood north of the middle (about 4 x 5.6 m instead of
	# their 3.5 x 3; the fight's 3 m way to the doors out before it, rule 8;
	# the open middle beside it), a
	# medium one by the east wall where the stoves stood, one in the south-west
	# corner where the barricade was; two small ones by the near wall.
	_places(layout, [
		[Rect2(-2.8, -6.0, 5.6, 4.0), LARGE],
		[Rect2(10.1, -5.2, 2.9, 4.0), MEDIUM, AT_EAST],
		[Rect2(-13.0, 4.9, 2.9, 4.1), MEDIUM, AT_WEST],
		[Rect2(-6.0, 7.1, 2.0, 1.9), SMALL, AT_SOUTH],
		[Rect2(7.8, 7.1, 2.0, 1.9), SMALL, AT_SOUTH],
	])
	_dress(layout, [
		# Its walls: shelves and a clock; pipes along the east wall by the pipe.
		[&"wall_kitchen", Vector2(-3.9, -8.98), 0.0],
		[&"wall_kitchen", Vector2(-12.98, -1.7), -90.0],
		[&"wall_kitchen", Vector2(12.98, -3.6), 90.0],
		[&"wall_pipes", Vector2(12.95, 1.0), 90.0],
		# The breach: what came down from it lies inside.
		[&"edge_debris", Vector2(11.6, 6.6), 90.0],
		# The Housekeeper's eye over the doors out (the three layers of time).
		[&"upravdom_eye", Vector2(1.75, -8.98), 0.0],
	])
	layout.gas = PackedVector2Array([Vector2(-12.5, -1.8), Vector2(3.9, -4.3)])
	_hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-12.5, -1.8)],
		[EnvTarget.KIND_BARREL, Vector2(3.9, -4.3)],
		[EnvTarget.KIND_PANEL, Vector2(9.5, -9.0)],
		[EnvTarget.KIND_PIPE, Vector2(13.0, 1.5)],
	])
	_ways(layout, [
		[Vector2(-13.0, -5.2), EntryPoint.KIND_DOOR],
		[Vector2(13.0, -7.5), EntryPoint.KIND_DOOR],
		[Vector2(-5.0, -9.0), EntryPoint.KIND_VENT],
		# The breach into the room next door: a narrow way in.
		[Vector2(13.0, 5.5), EntryPoint.KIND_BREACH],
	])
	# §8г.3: no dark patches under the islands; the litter and the stains at
	# their edges grow them into the floor (§8г.4).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		# The stoves: water under the sink, papers and dirt along their front.
		{"at": Vector2(10.3, -0.6), "size": 1.5, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(10.4, -4.4), "size": 1.3, "kind": "newspapers", "yaw": 15.0},
		{"at": Vector2(10.2, -2.4), "size": 1.4, "kind": "debris", "yaw": 110.0},
		# The large island's edges: the papers of the night, a spill by it.
		{"at": Vector2(0.9, -1.9), "size": 1.4, "kind": "newspapers", "yaw": 25.0},
		{"at": Vector2(-3.4, -4.2), "size": 1.3, "kind": "puddle", "yaw": 140.0},
		{"at": Vector2(3.3, -6.2), "size": 1.1, "kind": "debris", "yaw": 40.0},
		# The trail of bits from the barricade into the kitchen (rules 6).
		{"at": Vector2(-10.6, 4.6), "size": 2.0, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(-8.8, 4.0), "size": 1.8, "kind": "debris", "yaw": 100.0},
		{"at": Vector2(-7.2, 3.3), "size": 1.4, "kind": "debris", "yaw": 200.0},
		{"at": Vector2(-8.6, 7.4), "size": 1.2, "kind": "newspapers", "yaw": 140.0},
		# The breach's dust; a puddle by the far wall.
		{"at": Vector2(11.0, 5.5), "size": 2.6, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(6.3, -7.3), "size": 2.2, "kind": "puddle", "yaw": 20.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "model", "model": "rubble_pile", "at": Vector2(12.2, 6.8), "yaw": 30.0, "height": 0.6},
		# A lamp over each place of an island (rule 7): by the east wall, the
		# middle (its large assembly brings a lamp of its own), the corner.
		{"kind": "lamp", "at": Vector2(11.2, -3.0), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(0.0, -4.5), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(-11.2, 7.0), "height": 2.7, "energy": 7.0, "angle": 50.0},
		# The light by the gas on the west wall.
		{"kind": "lamp", "at": Vector2(-11.8, -1.6), "height": 2.7, "energy": 5.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout


## The red corner of the floor: its meetings and its films. When it began, the
## tenants dragged the chairs to the stage and held out; the rows are thrown
## over, and the chandelier came down near the middle of the hall. Columns of
## the old building, thick and thin, stand where its frame needs them; the east
## wall has its windows.
static func _hall() -> RoomLayout:
	var layout := _base(Vector2(28.0, 20.0), Vector2(-6.0, 8.0), [
		Vector2(-6.0, -7.5), Vector2(2.5, -7.0), Vector2(11.5, -1.5),
		Vector2(-2.0, 4.5), Vector2(10.0, 7.0), Vector2(-9.5, 1.5),
	] as Array[Vector2])
	# The columns of the hall (bearing, rules 2a): each a full way of 2.5 m off
	# the next thing (§8г.2).
	_things(layout, [
		# Task 27, §5: two pairs of 1.4 about the hall's axis - the north one
		# against the rows of chairs (§8г.2: a touch), both a full way and more
		# (2.6 m) off the large place.
		[Rect2(-5.0, -6.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
		[Rect2(3.6, -6.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
		[Rect2(-6.2, 4.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
		[Rect2(4.8, 4.3, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
	])
	_kits(layout, [
		# The stage of the assembly hall against the west wall.
		[&"stage", Vector2(-12.7, -3.5), -90.0],
	])
	# The rows of seats before the stage, facing it (R-60: three rows, the short
	# side over 2.5 m). Task 13 (§8д.5): the stage and the rows are the
	# template's, no island of the generator's.
	_island(layout, ISLAND_SEATS, [
		{"from": Vector2(-8.8, -6.0), "along": Vector2(1.0, 0.0), "out": Vector2(0.0, 1.0), "kits": [
			[&"chair_row", 90.0], [&"chair_row", 90.0], [&"chair_row", 90.0],
		]},
	])
	layout.islands.clear()
	# Task 13 (§8д.3-4, R-68): the islands are assemblies now. A large place
	# east of the open middle where the chandelier came down, a medium one in
	# the south-west corner; small ones by the near wall and by the stage.
	_places(layout, [
		[Rect2(4.3, -2.3, 5.6, 4.0), LARGE],
		[Rect2(-14.0, 5.9, 2.9, 4.1), MEDIUM, AT_WEST],
		[Rect2(1.0, 8.1, 2.0, 1.9), SMALL, AT_SOUTH],
		[Rect2(-14.0, -0.5, 1.9, 2.0), SMALL, AT_WEST],
	])
	_dress(layout, [
		[&"wall_portraits", Vector2(6.6, -9.98), 0.0],
		[&"wall_stand", Vector2(-6.0, -9.98), 0.0],
		[&"electrical", Vector2(-8.0, -9.98), 0.0],
		# (On the columns' south faces, §5.)
		[&"upravdom_eye", Vector2(5.5, 5.72), 0.0],
		[&"wall_stand", Vector2(4.3, -4.88), 0.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(-12.2, 8.6), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(6.0, -8.6), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-7.6, -3.5), "height": 2.7, "energy": 5.0, "angle": 50.0},
	] as Array[Dictionary])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-8.0, -10.0)],
		[EnvTarget.KIND_PIPE, Vector2(14.0, 3.0)],
		[EnvTarget.KIND_BARREL, Vector2(-4.0, -7.0)],
	])
	_ways(layout, [
		[Vector2(-14.0, 4.0), EntryPoint.KIND_DOOR],
		[Vector2(-11.0, -10.0), EntryPoint.KIND_VENT],
		[Vector2(14.0, 6.0), EntryPoint.KIND_DOOR],
		[Vector2(8.0, 10.0), EntryPoint.KIND_FRONT],
	])
	# §8г.3: no patches under the islands; litter at their edges (§8г.4).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(6.5, -0.3), "size": 3.6, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-4.5, 6.0), "size": 1.6, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(9.0, 6.5), "size": 2.0, "kind": "debris", "yaw": 110.0},
		{"at": Vector2(-9.6, -2.5), "size": 1.6, "kind": "folders", "yaw": 30.0},
		{"at": Vector2(-9.4, -5.4), "size": 1.2, "kind": "newspapers", "yaw": 80.0},
		{"at": Vector2(-9.9, 9.0), "size": 1.2, "kind": "newspapers", "yaw": 140.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "windows", "wall": "east", "from": -9.0, "to": 0.5, "count": 4},
		{"kind": "windows", "wall": "west", "from": 6.5, "to": 8.5, "count": 1},
		{"kind": "lamp", "at": Vector2(-12.0, -3.5), "height": 2.8, "energy": 8.0, "angle": 60.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout


## The gallery: a piece of its floor went down with the brigade's scaffolding, what is
## left stands at the wall; its near side a strip fallen through to the floor below
## (31.9c, §8ял.9: no sky, no city - tier 1 a broken edge fenced off with boards
## and a tape, tier 2 a clean service trench).
static func _gallery() -> RoomLayout:
	var layout := _base(Vector2(36.0, 16.0), Vector2(0.0, 4.5), [
		Vector2(-10.5, -3.5), Vector2(-4.0, -4.5), Vector2(4.0, -3.5),
		Vector2(16.0, -2.5), Vector2(14.0, 2.5), Vector2(-15.0, 2.0),
	] as Array[Vector2])
	_things(layout, [
		# The scaffolding's two posts out in the open part: bearing covers
		# (rules 2a); task 27, §7: Soviet tubular ones, their standards 2.54 m
		# by 1.34, their deck ~2.7 by 1.3 (ScaffoldLook.span: 2.5 x 1.2 at
		# least), the ladder's room and their repair's corner beside, one rect
		# each round the same middles.
		[Rect2(-6.95, -2.65, 3.9, 1.5), SCAFFOLD, 0.0],
		[Rect2(4.65, -1.35, 3.9, 1.5), SCAFFOLD, 0.0],
	])
	# Task 13 (§8д.3-4, R-68): the islands of the works are assemblies now. A
	# large place in the west corner where the long scaffolding stood (the
	# landing after the collapse has its own), a medium one by the far wall
	# east of the doors, clear of the vent and a full way off the shaft; small
	# ones by the side walls between their ways in.
	_places(layout, [
		[Rect2(-18.0, -8.0, 5.6, 4.0), LARGE],
		[Rect2(5.0, -8.0, 4.5, 2.9), MEDIUM, AT_NORTH],
		[Rect2(-18.0, 0.0, 1.9, 2.0), SMALL, AT_WEST],
		[Rect2(16.1, -1.5, 1.9, 2.0), SMALL, AT_EAST],
	])
	_dress(layout, [
		[&"edge_debris", Vector2(-12.0, 5.2), 180.0],
		[&"edge_debris", Vector2(3.0, 5.3), 180.0],
		[&"edge_debris", Vector2(14.0, 5.2), 180.0],
		[&"pit_rebar", Vector2(-5.0, 2.85), 180.0],
		[&"pit_rebar", Vector2(9.5, 3.35), 180.0],
		[&"wall_pipes", Vector2(-11.0, -7.98), 0.0],
		[&"upravdom_eye", Vector2(-1.75, -7.98), 0.0],
	])
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(6.0, -6.8), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(9.0, 1.6), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-4.0, 1.0), "height": 2.7, "energy": 4.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.drops = [
		Rect2(-18.0, 6.0, 36.0, 2.0), Rect2(-6.5, 3.0, 3.0, 3.0), Rect2(8.5, 3.5, 2.0, 2.5),
	] as Array[Rect2]
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-7.0, -8.0)],
	])
	_ways(layout, [
		[Vector2(-18.0, -3.0), EntryPoint.KIND_DOOR],
		[Vector2(18.0, -3.5), EntryPoint.KIND_DOOR],
		[Vector2(10.2, -8.0), EntryPoint.KIND_VENT],
		[Vector2(18.0, 3.0), EntryPoint.KIND_CHUTE],
	])
	# §8г.3: no patches under the islands; litter at their edges (§8г.4).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-3.0, 5.0), "size": 2.2, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(12.0, 5.2), "size": 2.0, "kind": "debris", "yaw": 45.0},
		{"at": Vector2(-12.0, 4.0), "size": 1.8, "kind": "puddle", "yaw": 0.0},
		# The works' litter at the islands' edges.
		{"at": Vector2(-13.6, -4.4), "size": 1.3, "kind": "newspapers", "yaw": 30.0},
		{"at": Vector2(-16.6, -3.3), "size": 1.6, "kind": "debris", "yaw": 80.0},
		{"at": Vector2(8.4, -4.8), "size": 1.6, "kind": "debris", "yaw": 20.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "fallen_edge", "y": 6.0, "from": -18.0, "to": 18.0, "edge": Rect2(-18.0, 6.0, 36.0, 2.0)},
		# A work lamp of the brigade over its corner (rule 7).
		{"kind": "lamp", "at": Vector2(-16.0, -6.5), "height": 2.7, "energy": 7.0, "angle": 55.0},
	] as Array[Dictionary])
	# Rules §8г.18: the cables' amber on its far wall (R-76: the signs of task
	# 12 gone, the author turned them down).
	layout.decor.append_array([
		{"kind": "kit", "kit": "wall_cables", "at": Vector2(13.5, -7.98), "yaw": 0.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout


## An L-shaped corridor of the flats: from the hero's way in it runs north and
## turns east at the far wall, round the block of the flats it goes by. The
## ceiling slab came down at the turn: the way is narrow there, and what comes
## round the corner is not seen until it is there.
static func _corridor_l() -> RoomLayout:
	var layout := _base(Vector2(30.0, 24.0), Vector2(-10.0, 10.5), [
		Vector2(-12.0, -9.0), Vector2(0.0, -8.5), Vector2(7.5, -8.0),
		Vector2(13.5, -7.5), Vector2(-11.0, 5.0), Vector2(-8.5, 0.5),
	] as Array[Vector2])
	_things(layout, [
		# The block of the flats the corridor goes round.
		[Rect2(-7.0, -5.0, 22.0, 17.0), WALL, 0.0],
		# Task 27, §5 (R-56): the lone column at the way in (in its line, §8яи)
		# is a row of two against the block south of its door (north of it the
		# fight's 3 m by the collapse would close, rule 8): two bearing covers in
		# the open part (rules 2a), the way past them 6.8 m, a full way apart.
		[Rect2(-8.2, 3.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-8.2, 7.3, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# The collapse against the west wall at the turn: the slab that came down,
	# the corridor's own (the way narrow there), no island of the generator's.
	_kits(layout, [
		[&"collapse", Vector2(-15.0 + Kit.block_of("collapse").x * 0.5, -4.86 + Kit.block_of("collapse").y * 0.5), 0.0],
	])
	# Task 13 (§8д.3-4, R-56, R-68): the island is an assembly now - a medium
	# place against the far wall east of the doors out, where the junk and the
	# fridge were thrown out, a full way off the shaft; a small one by the west
	# wall between the collapse and the way in.
	_places(layout, [
		[Rect2(1.6, -12.0, 4.9, 2.9), MEDIUM, AT_NORTH],
		[Rect2(-15.0, 3.0, 1.9, 2.0), SMALL, AT_WEST],
		# (R-75: the corridor's own - the chute, the mail - by the far wall
		# against the shaft's edge.)
		[Rect2(12.3, -12.0, 2.7, 1.4), SMALL, AT_NORTH],
	])
	# R-75: the tenants' junk against the block of the flats in the far leg,
	# off its ways (they stay 3 m, rule 8), as many as the assemblies leave
	# covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-3.96, -5.52), "yaw": 180.0},
		{"at": Vector2(13.54, -5.52), "yaw": 180.0},
	])
	_dress(layout, [
		# What the tenants dropped as they fled round the corner (rules 6).
		[&"fled", Vector2(-12.6, 0.4), -60.0],
		# The things at the flats' doors; pipes and wires along the walls.
		# (Task 27, §5: north of the door, the columns south of it.)
		[&"threshold", Vector2(-7.4, 0.6), 90.0],
		[&"wall_pipes", Vector2(-14.95, 1.0), -90.0],
		[&"wall_pipes", Vector2(4.5, -11.98), 0.0],
		[&"wall_pipes", Vector2(3.0, -4.98), 180.0],
		[&"electrical", Vector2(-10.0, -11.98), 0.0],
		# The Housekeeper's eye on the turn.
		[&"upravdom_eye", Vector2(-14.98, -6.0), -90.0],
	])
	# A lamp left hanging over the fall of the slab (rule 7), one over each group.
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(-11.0, -2.6), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(-1.7, -10.4), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(6.8, -11.0), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-9.0, 2.5), "height": 2.7, "energy": 5.0, "angle": 50.0},
		# The critic: a stand on the block.
		{"kind": "kit", "kit": "wall_stand", "at": Vector2(-7.02, -1.5), "yaw": 90.0},
	] as Array[Dictionary])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-10.0, -12.0)],
		[EnvTarget.KIND_BARREL, Vector2(-11.0, 2.5)],
		[EnvTarget.KIND_PIPE, Vector2(15.0, -9.5)],
	])
	_ways(layout, [
		[Vector2(-15.0, 6.0), EntryPoint.KIND_DOOR],
		[Vector2(-7.0, 2.5), EntryPoint.KIND_DOOR],
		[Vector2(-6.5, -12.0), EntryPoint.KIND_VENT],
		[Vector2(15.0, -7.0), EntryPoint.KIND_DOOR],
	])
	# §8г.3: no patches under the islands.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-11.5, -1.0), "size": 3.0, "kind": "debris", "yaw": 0.0},
		# Task 5: papers the fleeing dropped before the corner.
		{"at": Vector2(-11.6, 1.6), "size": 1.3, "kind": "newspapers", "yaw": 60.0},
		{"at": Vector2(8.0, -10.5), "size": 1.6, "kind": "puddle", "yaw": 30.0},
		{"at": Vector2(6.0, -10.2), "size": 1.4, "kind": "debris", "yaw": 70.0},
	] as Array[Dictionary]
	return layout


## A corridor with a way out into a kitchen: the corridor of the flats along the
## west wall, the kitchen of its end through two doorways in their wall. The
## tenants fell back from the corridor into the kitchen; there is room to fall
## back, from the narrow to the open and back again.
static func _corridor_kitchen() -> RoomLayout:
	var layout := _base(Vector2(30.0, 20.0), Vector2(-12.0, 7.5), [
		Vector2(-12.0, -7.0), Vector2(-12.0, 0.0), Vector2(0.0, -5.5),
		Vector2(9.0, 6.5), Vector2(12.0, 0.0), Vector2(-3.0, 5.5),
	] as Array[Vector2])
	_things(layout, [
		# The wall between the corridor and the kitchen, two doorways in it.
		[Rect2(-9.0, -10.0, 1.0, 3.5), WALL, 0.0],
		[Rect2(-9.0, -3.0, 1.0, 5.5), WALL, 0.0],
		[Rect2(-9.0, 6.0, 1.0, 4.0), WALL, 0.0],
	])
	# Task 13 (§8д.3-4, R-56, R-68): the islands are assemblies now - a medium
	# place against the far wall where the families' stoves stood, between the
	# gas and the pipe; a small one by the near wall in the south-east corner
	# where the sinks were, clear of the chute.
	_places(layout, [
		[Rect2(-1.0, -10.0, 4.9, 2.9), MEDIUM, AT_NORTH],
		[Rect2(10.5, 8.1, 2.0, 1.9), SMALL, AT_SOUTH],
	])
	# R-75: the families' junk against the kitchen's side of the wall between
	# its doorways and by the near wall, as many as the assemblies leave covers
	# that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-7.48, -0.96), "yaw": -90.0},
		{"at": Vector2(3.04, 9.48), "yaw": 180.0},
	])
	# A column of the frame in the kitchen's open part: bearing (rules 2a).
	# The kitchen's columns out in the open: two bearing covers (§2a.7).
	_things_more(layout, [
		# (Task 27, §5: a pair of 1.2 about the room's axis z = 0.)
		[Rect2(5.4, -3.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(5.4, 2.4, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	_dress(layout, [
		# In the corridor: coat racks and shoes, the things at a flat's door.
		[&"hangers", Vector2(-14.6, 0.8), -90.0],
		[&"hangers", Vector2(-14.6, 6.2), -90.0],
		[&"threshold", Vector2(-14.6, -7.9), -90.0],
		[&"electrical", Vector2(-14.98, -1.5), -90.0],
		[&"wall_kitchen", Vector2(8.5, -9.98), 0.0],
		# The Housekeeper's eye in the corridor (R-76: where his terminals were;
		# the three layers of time).
		[&"upravdom_eye", Vector2(-14.98, -4.0), -90.0],
	])
	layout.gas = PackedVector2Array([Vector2(-2.2, -9.5)])
	_hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-2.2, -9.5)],
		[EnvTarget.KIND_PANEL, Vector2(-15.0, -1.5)],
		[EnvTarget.KIND_PIPE, Vector2(6.5, -10.0)],
	])
	_ways(layout, [
		[Vector2(-15.0, -6.0), EntryPoint.KIND_DOOR],
		[Vector2(-15.0, 3.5), EntryPoint.KIND_DOOR],
		[Vector2(-5.0, -10.0), EntryPoint.KIND_VENT],
		# (Task 6: off the place of a third way out.)
		[Vector2(15.0, 7.5), EntryPoint.KIND_CHUTE],
	])
	# §8г.3: no patches under the islands.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(3.0, -7.5), "size": 1.8, "kind": "puddle", "yaw": 0.0},
		{"at": Vector2(-12.0, 2.0), "size": 2.2, "kind": "debris", "yaw": 80.0},
		# Task 5: papers under the dinner table.
		{"at": Vector2(11.5, 8.0), "size": 1.2, "kind": "newspapers", "yaw": 15.0},
		{"at": Vector2(0.2, -7.4), "size": 1.3, "kind": "debris", "yaw": 50.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		# A lamp over the dinner table (rules 7: the light over a group), one over each group.
		{"kind": "lamp", "at": Vector2(5.0, 1.0), "height": 2.6, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(1.2, -8.6), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-13.8, 3.5), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(12.5, 8.8), "height": 2.7, "energy": 6.0, "angle": 50.0},
	] as Array[Dictionary])
	return layout


## A T crossing of two corridors at the stairwell: the corridor of the hero's
## way in meets the one along the far wall; at its east end the well of the
## stairs is open - nobody walks in, a push sends one down - and the enemies come
## from the corridors and from the stairs above and below.
static func _corridor_t() -> RoomLayout:
	var layout := _base(Vector2(30.0, 22.0), Vector2(0.0, 9.0), [
		Vector2(-7.0, -5.5), Vector2(-3.0, -7.5), Vector2(4.0, -6.5),
		Vector2(0.0, 3.0), Vector2(0.5, -2.0), Vector2(13.5, -5.0),
	] as Array[Vector2])
	_things(layout, [
		# The blocks of the flats on both sides of the corridor of the way in.
		# §8г.2: the stem 4 m wide - a narrow way, and the fight's 3 m.
		# (Task 27, §5: their faces at the crossing 0.2 m south - the fight's 3 m
		# past the columns of 1.2, rule 8.)
		[Rect2(-15.0, -3.8, 13.0, 14.8), WALL, 0.0],
		[Rect2(2.0, -3.8, 13.0, 14.8), WALL, 0.0],
		# A column before each island at the crossing: a cover that stays
		# (rules 2a), its middle out in the open part (§2a.7), set against the
		# island (§8г.2: the way round it full).
		# (Task 27, §5: a pair of 1.2 about the axis, against the places; the
		# way past them 3.1 m, rule 8 and R-56.)
		[Rect2(-7.2, -8.1, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(6.0, -8.1, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# Task 13 (§8д.3-4, R-56, R-68): the islands of junk by the far wall either
	# side of the doors out are assemblies now, a column before each - a medium
	# place each: the west one against the shaft's edge and clear of the third
	# door's place at x -3.5 (§8а.5, Q-35: its front and the 0.3 round a place),
	# the east one clear of the vent and a full way off the stairwell (the way
	# to the vent by the pit stays 3 m).
	_places(layout, [
		[Rect2(-9.9, -11.0, 4.6, 2.9), MEDIUM, AT_NORTH],
		[Rect2(5.0, -11.0, 3.5, 2.9), MEDIUM, AT_NORTH],
	])
	# R-75: the junk against the west block at the crossing's end, when the
	# assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-13.96, -4.32), "yaw": 180.0},
	])
	_dress(layout, [
		# The things at the flats' doors; the switchboard on the corner.
		[&"threshold", Vector2(1.6, 4.3), 90.0],
		[&"threshold", Vector2(-14.6, -9.4), -90.0],
		[&"threshold", Vector2(14.6, -4.6), 90.0],
		[&"electrical", Vector2(-1.98, 5.0), -90.0],
		# Pipes and wires along the blocks' faces; rubbish at the stairs.
		[&"wall_pipes", Vector2(-9.0, -3.78), 180.0],
		[&"wall_pipes", Vector2(-1.5, -10.98), 0.0],
		[&"edge_debris", Vector2(10.0, -8.6), 90.0],
		# The Housekeeper's eye over the crossing.
		[&"upravdom_eye", Vector2(-1.75, -10.98), 0.0],
	])
	# The railing at the stairwell (task 5: the stairs fenced, rubbish on them).
	layout.decor.append({"kind": "railing", "y": -7.4, "from": 11.0, "to": 15.0})
	# A lamp over the crossing (rule 7), one over each group.
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(0.0, -7.0), "height": 2.7, "energy": 7.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(1.0, 4.3), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-7.6, -9.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(6.0, -9.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
		# The critic: a stand on the blocks, mid-frame.
		{"kind": "kit", "kit": "wall_stand", "at": Vector2(1.98, -1.0), "yaw": 90.0},
	] as Array[Dictionary])
	# The well of the stairs: a drop at the east end of the far corridor - against
	# the wall (plan 26, A3: 0.5 m off it the pocket between held a shock-worker
	# pressed into the wall, the run stuck; R-55's gaps).
	layout.drops = [Rect2(11.0, -11.0, 4.0, 3.5)] as Array[Rect2]
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-2.0, 5.0)],
		[EnvTarget.KIND_BARREL, Vector2(-8.5, -7.0)],
	])
	_ways(layout, [
		[Vector2(-15.0, -6.25), EntryPoint.KIND_DOOR],  # 70.1 (§8яи): y -7.5 met the shaft - one way of four held the heavies
		[Vector2(15.0, -5.5), EntryPoint.KIND_DOOR],
		[Vector2(9.75, -11.0), EntryPoint.KIND_VENT],  # 70.1: x 9 met the junk's place; now three hold them
		[Vector2(2.0, 6.0), EntryPoint.KIND_DOOR],
	])
	# §8г.3: no patches under the islands.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(9.5, -6.0), "size": 2.4, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-8.0, -8.2), "size": 1.3, "kind": "newspapers", "yaw": 40.0},
		{"at": Vector2(6.0, -7.4), "size": 1.4, "kind": "debris", "yaw": 120.0},
		# Task 5: papers by a flat's door.
		{"at": Vector2(1.0, 3.4), "size": 1.1, "kind": "newspapers", "yaw": 100.0},
		{"at": Vector2(-1.0, 1.0), "size": 1.5, "kind": "puddle", "yaw": 0.0},
	] as Array[Dictionary]
	return layout


## The ventilation of the house as it is (the author's playtest of task 8, the
## polish backlog «Вентиляция — не тесная», §8а.6-7): a net of sheet-steel
## ducts 4 m wide under the floors, not a hall. Up from the hero's chamber the
## spine runs to the crossroads and on to the collector along the far wall;
## the side ducts close two rings round it - away from a crowd round and
## round, never into a dead end. Two branches meet at the crossroads.
## The chambers of the net: the hero's by the near wall and the crossroads are
## the open places to dodge in (§2); in the riser's by the far wall the lift
## shaft is open and the floor broke through in its corner (a hole to throw
## into). The bottom's people climb the house inside the ducts: they come out
## of the grates along the ducts, close to whoever is in them (the ambush,
## §8а.6), and through the side walls they broke. A board of the fans in the
## riser's chamber; no pipes in a duct, the ways out its grates (§8г.20). Cold
## and dim: four weak lamps. Every way at least 3.6 m with its covers (the
## navigation's 3.2 m); a wall either flush or 1.6 m off.
static func _vent_ducts() -> RoomLayout:
	var layout := _base(Vector2(30.0, 22.0), Vector2(0.0, 9.0), [
		Vector2(-11.0, -8.5), Vector2(-4.0, -9.0), Vector2(11.0, 3.0),
		Vector2(-11.0, 3.0), Vector2(6.0, 0.0), Vector2(-6.0, 0.0),
	] as Array[Vector2])
	# The chambers: the hero's at the near wall, the crossroads, the riser's
	# (the shaft against its walls, SHAFT_X) - open to the collector's spine
	# (task 13, R-68: the net's medium assembly stands at its far wall, and in
	# a duct 4 m wide one 2 m deep would leave a gap of a trap before it).
	var chambers: Array[Rect2] = [Rect2(-3.0, 5.0, 6.0, 6.0), Rect2(-3.0, -3.0, 6.0, 6.0), Rect2(6.0, -11.0, 7.0, 7.0), Rect2(-2.0, -7.5, 8.0, 3.5)]
	# The ducts: the south, the west and the east ones, the collector along the
	# far wall; the spine up to it; the crossroads' two branches.
	var ducts: Array[Rect2] = [
		Rect2(-13.0, 5.4, 26.0, 4.0),
		Rect2(-13.0, -11.0, 4.0, 20.4),
		Rect2(9.0, -11.0, 4.0, 20.4),
		Rect2(-13.0, -11.0, 26.0, 4.0),
		Rect2(-2.0, -7.0, 4.0, 12.0),
		Rect2(3.0, -2.0, 6.0, 4.0),
		Rect2(-9.0, -2.0, 6.0, 4.0),
	]
	var floors: Array[Rect2] = []
	floors.append_array(chambers)
	floors.append_array(ducts)
	var things: Array = []
	for block in _carve(Rect2(-layout.size * 0.5, layout.size), floors):
		things.append([block, DUCT_WALL, 0.0])
	things.append_array([
		# A box of the ducts' joint along the south duct (3.6 m left).
		[Rect2(-6.0, 9.0, 2.0, 0.4), DUCT, 0.0],
	])
	_things(layout, things)
	# Task 13 (§8д.3, §8д.8, R-68): what the climbers dragged in is assemblies
	# now, all at walls and off the ring (the widest's way round stays, task
	# 10) - one medium place at the riser's chamber's far wall against the
	# shaft's edge, a small one at the collector's far wall by the west duct.
	_places(layout, [
		# (Plan 26, R-55: against the shaft's edge, 0.45 off the chamber's west
		# wall - no pocket by the shaft; it was 0.42 off it.)
		[Rect2(6.45, -11.0, 3.4, 2.1), MEDIUM, AT_NORTH],
		[Rect2(-10.55, -11.0, 2.0, 1.5), SMALL, AT_NORTH],
	])
	# R-75: the climbers' junk off the ring - against the riser's chamber's
	# south mass, against the collector's west mass - as many as the
	# assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(3.04, -4.52), "yaw": 180.0},
		{"at": Vector2(-4.96, -7.52), "yaw": 180.0},
	])
	_dress(layout, [
		# The Housekeeper's eye over the east duct (§8г.20: no pipes in a duct,
		# no screen of the house's notices - R-59).
		# On the mass's face, lowered under its cut (Q-30): its bracket's top
		# is EYE_TOP on a room's wall.
		[&"upravdom_eye", Vector2(12.98, -6.0), 90.0, on_duct_cut(EYE_TOP)],
		# The future (§8г.20, R-58): bundles of cables with an amber LED strip.
		# The lead after the eye pass (r07): under a room's ceiling the camera
		# never saw them - along the cut edges of the duct walls' sides that
		# face it, by the west branch and by the south duct (clear of its grate).
		[&"wall_cables", Vector2(-6.0, -1.98), 0.0, on_duct_cut()],
		[&"wall_cables", Vector2(7.3, 5.42), 0.0, on_duct_cut()],
	])
	# The lead: a duct reads as a tunnel - the joints of its segments across
	# every way, none in a chamber or where two ways cross.
	for duct in ducts:
		var skip: Array[Rect2] = []
		skip.append_array(chambers)
		for other in ducts:
			if other != duct and other.intersects(duct) and (other.size.x >= other.size.y) != (duct.size.x >= duct.size.y):
				skip.append(other)
		layout.decor.append({"kind": "duct_ribs", "rect": duct, "skip": skip})
	layout.decor.append_array([
		# Cold and dim: a lamp over each chamber, one in the collector.
		{"kind": "lamp", "at": Vector2(0.0, 7.6), "height": 2.6, "energy": 4.0, "angle": 55.0, "color": "cold"},
		{"kind": "lamp", "at": Vector2(0.0, 0.0), "height": 2.6, "energy": 4.0, "angle": 55.0, "color": "cold"},
		{"kind": "lamp", "at": Vector2(8.6, -7.2), "height": 2.6, "energy": 4.0, "angle": 55.0, "color": "cold"},
		{"kind": "lamp", "at": Vector2(-8.0, -9.0), "height": 2.6, "energy": 3.0, "angle": 50.0, "color": "cold"},
	] as Array[Dictionary])
	_hazards(layout, [
		# The floor of the duct broke through in the riser's chamber (a hole, as a
		# hatch), in its corner against two walls.
		# Off the west mass by a full way (its beacon's post stands at its
		# corner - Q-30: on the mass's edge its cap stood over the cut; no gap of
		# 0.5-1.6 m to trap the bot), against the chamber's south mass.
		[EnvTarget.KIND_HATCH, Rect2(7.7, -5.5, 1.5, 1.5)],
		# On the collector's far wall at its west end (Q-30: on a mass's face it
		# and its beacon stood over the cut; task 13: the riser's chamber's far
		# wall holds the net's medium assembly).
		[EnvTarget.KIND_PANEL, Vector2(-11.0, -11.0)],
	])
	_ways(layout, [
		# A grate of the far wall; the grates of the ducts' far sides, two near
		# the hero's chamber, one in the east branch (§8 task 4: a way in facing
		# the near wall is a vent); the side walls broken through.
		[Vector2(-7.0, -11.0), EntryPoint.KIND_VENT],
		[Vector2(-4.5, 5.4), EntryPoint.KIND_VENT],
		[Vector2(4.5, 5.4), EntryPoint.KIND_VENT],
		[Vector2(6.0, -2.0), EntryPoint.KIND_VENT],
		[Vector2(-13.0, -4.0), EntryPoint.KIND_BREACH],
		[Vector2(13.0, 3.0), EntryPoint.KIND_BREACH],
	])
	# The lead: no coverings in a duct - its steel and its grates; condensate dripping.
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-11.0, -2.0), "size": 1.4, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(5.0, 7.4), "size": 1.2, "kind": "puddle", "yaw": 70.0},
	] as Array[Dictionary]
	layout.neon = false
	layout.surface = RoomLayout.SURFACE_DUCT
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.railings = false
	return layout


## The passport of place `id` (§8г.21); {} for one that has none yet.
static func passport(id: StringName) -> Dictionary:
	# Rules §8ям.7: the crowding's small rooms keep their own (SmallRooms; 77.7 the wide corridors theirs).
	return PASSPORTS[id] if PASSPORTS.has(id) else RoomTemplates.SmallRooms.passport(id)


## The solid of a room laid as its ways (the net of ducts): what of `room` none
## of `floors` covers, cut into rectangles - the rows of the grid of their
## edges, a row's spans joined with the same spans of the row above. The same
## rectangles in the same order every time.
static func _carve(room: Rect2, floors: Array[Rect2]) -> Array[Rect2]:
	var xs: Array[float] = [room.position.x, room.end.x]
	var ys: Array[float] = [room.position.y, room.end.y]
	for way in floors:
		for x: float in [way.position.x, way.end.x]:
			if x > room.position.x and x < room.end.x and not xs.has(x):
				xs.append(x)
		for y: float in [way.position.y, way.end.y]:
			if y > room.position.y and y < room.end.y and not ys.has(y):
				ys.append(y)
	xs.sort()
	ys.sort()
	var out: Array[Rect2] = []
	var growing: Dictionary = {}
	for j in ys.size() - 1:
		var middle_y := (ys[j] + ys[j + 1]) * 0.5
		var spans: Array[Vector2] = []
		var i := 0
		while i < xs.size() - 1:
			if _covered(Vector2((xs[i] + xs[i + 1]) * 0.5, middle_y), floors):
				i += 1
				continue
			var start := xs[i]
			while i < xs.size() - 1 and not _covered(Vector2((xs[i] + xs[i + 1]) * 0.5, middle_y), floors):
				i += 1
			spans.append(Vector2(start, xs[i]))
		var next: Dictionary = {}
		for span in spans:
			if growing.has(span):
				var block: Rect2 = growing[span]
				block.size.y = ys[j + 1] - block.position.y
				next[span] = block
			else:
				next[span] = Rect2(span.x, ys[j], span.y - span.x, ys[j + 1] - ys[j])
		for span: Vector2 in growing:
			if not next.has(span):
				out.append(growing[span])
		growing = next
	for span: Vector2 in growing:
		out.append(growing[span])
	return out


static func _covered(point: Vector2, floors: Array[Rect2]) -> bool:
	for way in floors:
		if way.has_point(point):
			return true
	return false


## Task 6 (rules §8а.7), the way through the ventilation, «place first»: the
## ventilation chamber of the floor. The concrete ducts of the house, a man's
## height, come together here at the riser by the far wall - its hatch torn off,
## the dark of the floors below in it (the open shaft). The ducts run off the
## collector along the floor towards the flats; the people of the bottom cut
## holes into them and go up the house inside - out of those holes the ambush
## comes, in the middle of the room, not at its walls. By the riser the guides
## made their camp: an immersion chair plugged into the cable they stripped off
## the trunk (the future), a mattress and crates of scrap; the Housekeeper's eye
## watches the crossing. Narrow (3.6 m between the ducts) and dark: three weak
## lamps. No pipes, the ways out the ducts' grates (§8г.20).
static func _vent_box() -> RoomLayout:
	var layout := _base(Vector2(26.0, 20.0), Vector2(0.0, 8.0), [
		Vector2(-9.5, -7.5), Vector2(0.0, -6.5), Vector2(10.0, -4.5),
		Vector2(-8.5, 0.5), Vector2(9.5, 2.0), Vector2(-4.0, 1.0),
	] as Array[Vector2])
	_things(layout, [
		# The ducts: west, the collector in the middle, east; the south-west one.
		[Rect2(-13.0, -4.6, 7.4, 1.2), DUCT, 0.0],
		[Rect2(-2.0, -4.6, 4.0, 2.8), DUCT, 0.0],
		[Rect2(5.6, -2.4, 7.4, 1.2), DUCT, 0.0],
		[Rect2(-13.0, 2.6, 6.0, 1.2), DUCT, 0.0],
		# Columns of the frame in the open south part: bearing (rules 2a).
		# (Task 27, §5: a pair of 1.2 about the axis, corner to corner with the camp's place.)
		[Rect2(-4.8, 4.7, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(3.6, 4.7, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# Task 13 (§8д.3, R-59, R-68): the guides' camp and what they dragged out of
	# the ducts are assemblies now - one large place in the south-east corner
	# (the camp: by the riser the doors and the shaft leave no room without a
	# gap of a trap), one medium by the west wall between the ducts.
	_places(layout, [
		[Rect2(7.4, 6.0, 5.6, 4.0), LARGE],
		[Rect2(-13.0, -3.3, 2.9, 3.4), MEDIUM, AT_WEST],
	])
	# R-75: what the guides dragged out of the ducts, against the west duct and
	# the east one, as many as the assemblies leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-7.4, -5.12), "yaw": 180.0},
		{"at": Vector2(11.96, -0.68), "yaw": 0.0},
	])
	_dress(layout, [
		# The fans' power (§8г.20: no pipes in the ducts' chamber).
		[&"electrical", Vector2(6.8, -9.98), 0.0],
		# R-58: cables with an amber LED strip along the far wall.
		[&"wall_cables", Vector2(-6.0, -9.98), 0.0],
		# The Housekeeper's eye over the crossing (R-59: no screen of notices here).
		[&"upravdom_eye", Vector2(-12.98, -1.5), -90.0],
	])
	layout.decor.append_array([
		# Dark: a lamp over the riser, one over the crossing, one by the way in.
		{"kind": "lamp", "at": Vector2(4.6, -6.2), "height": 2.6, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-4.0, -0.5), "height": 2.7, "energy": 3.5, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(1.0, 6.5), "height": 2.7, "energy": 3.5, "angle": 50.0},
	] as Array[Dictionary])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(13.0, -5.0)],
		# The guides' fire by their camp.
		[EnvTarget.KIND_BARREL, Vector2(7.0, 1.5)],
	])
	_ways(layout, [
		[Vector2(-9.5, -10.0), EntryPoint.KIND_VENT],
		# The holes cut into the ducts: the ambush, in the middle of the room.
		[Vector2(-9.5, -3.4), EntryPoint.KIND_VENT],
		[Vector2(8.5, -1.2), EntryPoint.KIND_VENT],
		[Vector2(-13.0, 6.5), EntryPoint.KIND_BREACH],
		[Vector2(13.0, 4.5), EntryPoint.KIND_BREACH],
	])
	# §8г.20: the bare concrete itself, no patches (they read as tiles).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		# Condensate dripping from the ducts; what came down the riser.
		{"at": Vector2(-3.5, -2.8), "size": 1.6, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(9.0, -6.0), "size": 2.4, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-9.0, 5.5), "size": 2.0, "kind": "debris", "yaw": 70.0},
	] as Array[Dictionary]
	layout.neon = false
	# The polish backlog (the author): bare concrete with stains, not the kitchens' tiles.
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.railings = false
	return layout


## Task 6 (rules §8а.7), the way through the ventilation, «place first»: the
## technical floor between two floors of flats. Low and close, the mains of the
## heating and the water run over its floor in rows on their supports, the ways
## between them. The riser's well by the far wall is open. The ventilation runs
## up through the middle in a concrete casing - the ambush drops out of it,
## close to whoever comes in. The main by the west wall burst: steam. The pump
## room's board on the east wall. The bottom sleeps here by the warm pipes - its
## beds of rags against them; one of them lies in
## an immersion chair plugged into the house's cable (the future); the
## Housekeeper's terminal on the wall. Dark: three weak lamps. The only pipes
## of the way are here; its ways out the ducts' grates, the pump room's wall
## broken through (§8г.20).
static func _tech_floor() -> RoomLayout:
	var layout := _base(Vector2(28.0, 18.0), Vector2(0.0, 7.5), [
		Vector2(-6.6, -6.8), Vector2(3.0, -7.5), Vector2(-8.0, -2.5),
		Vector2(8.5, -2.5), Vector2(-12.5, 4.6), Vector2(9.5, 2.0),
	] as Array[Vector2])
	_things(layout, [
		# The rows of the mains on their supports, staggered: the ways between.
		[Rect2(-14.0, -5.5, 10.5, 1.0), MAINS, 0.0],
		[Rect2(0.0, -5.5, 6.0, 1.0), MAINS, 0.0],
		[Rect2(-11.5, -0.5, 6.5, 1.0), MAINS, 0.0],
		[Rect2(5.0, -0.5, 6.5, 1.0), MAINS, 0.0],
		[Rect2(6.0, 4.0, 8.0, 1.0), MAINS, 0.0],
		# The casing of the ventilation through the middle.
		[Rect2(-1.4, -0.6, 2.8, 1.2), DUCT, 0.0],
	])
	_kits(layout, [
		# The immersion chair plugged into the cable (the future), against the
		# near wall (§8г.1: grown, it would leave a trap of 1.5 m to it).
		[&"dive_seat", Vector2(-9.5, 8.25), 180.0],
	])
	# Task 13 (§8д.3, §8г.20, R-68): the pump room is an assembly now, at the
	# far wall in its west corner (its story is on its wall, the Housekeeper's
	# terminal over it); the beds of the bottom against the warm pipes give
	# their places to a medium one under the west main (between the rows of
	# the mains, 3.5-4 m apart, anything would narrow the fight's 3 m ways or
	# leave a gap of a trap).
	_places(layout, [
		[Rect2(-13.55, -9.0, 5.6, 3.12), LARGE, AT_NORTH],
		# (A way of 3 m left to the west breach, rule 8.)
		[Rect2(-10.9, 0.5, 4.5, 2.9), MEDIUM, AT_NORTH],
	])
	# R-75: the beds of the bottom by the near wall either side of the way in
	# (the ways between the mains stay 3 m, rule 8), as many as the assemblies
	# leave covers that break short of two.
	layout.spare_junk.assign([
		{"at": Vector2(-2.96, 8.48), "yaw": 180.0},
		{"at": Vector2(3.04, 8.48), "yaw": 180.0},
	])
	_dress(layout, [
		[&"wall_pipes", Vector2(-13.98, -7.5), -90.0],
		[&"wall_pipes", Vector2(-1.0, -8.98), 0.0],
		[&"electrical", Vector2(13.98, 1.8), 90.0],
		# R-58: cables with an amber LED strip by the casing's wall.
		[&"wall_cables", Vector2(6.0, -8.98), 0.0],
		# The Housekeeper's eye by the pump room's door (R-76: where his
		# terminal was; the three layers of time).
		[&"upravdom_eye", Vector2(13.98, -6.0), 90.0],
	])
	layout.decor.append_array([
		{"kind": "model", "model": "mattress", "at": Vector2(-3.0, -3.0), "yaw": 5.0, "height": 0.25},
		{"kind": "model", "model": "bucket", "at": Vector2(-12.0, -3.2), "yaw": 0.0, "height": 0.4},
		# Dark: a lamp over the chair, one in the middle, one by the pump room.
		{"kind": "lamp", "at": Vector2(-9.5, 7.0), "height": 2.4, "energy": 4.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(2.5, -2.5), "height": 2.4, "energy": 3.5, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(11.0, -4.0), "height": 2.4, "energy": 4.0, "angle": 50.0},
	] as Array[Dictionary])
	_hazards(layout, [
		[EnvTarget.KIND_PIPE, Vector2(-14.0, -7.5)],
		[EnvTarget.KIND_PANEL, Vector2(14.0, 1.8)],
		[EnvTarget.KIND_BARREL, Vector2(-6.5, 6.0)],
	])
	_ways(layout, [
		# (Task 13: east of the pump room's place.)
		[Vector2(-6.2, -9.0), EntryPoint.KIND_VENT],
		# Out of the casing in the middle: the ambush.
		[Vector2(0.0, 0.6), EntryPoint.KIND_VENT],
		[Vector2(-14.0, 2.5), EntryPoint.KIND_BREACH],
		# §8г.20: no flat's door here - the pump room's wall broken through.
		[Vector2(14.0, -2.5), EntryPoint.KIND_BREACH],
	])
	# §8г.20: the bare concrete itself, no patches (they read as tiles).
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		# The water of the burst main.
		{"at": Vector2(-11.0, -7.0), "size": 2.6, "kind": "puddle", "yaw": 0.0},
		{"at": Vector2(4.0, -3.0), "size": 1.4, "kind": "puddle", "yaw": 40.0},
		{"at": Vector2(9.5, 6.5), "size": 2.0, "kind": "debris", "yaw": 30.0},
	] as Array[Dictionary]
	layout.neon = false
	# The polish backlog (the author): bare concrete with stains, not the kitchens' tiles.
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.railings = false
	return layout


## Task 6, the arena of the boss, the Triple-Faced (rules §7а.2), «place first»:
## the common kitchen of the landing at the top of the tier, the lobby of the
## floor. The flats open on it from both sides - their doors are where the
## tenants come in when the concierge calls; the families' stoves and their gas
## cylinders along the walls; the switchboard of the landing on the east wall;
## the concierge's desk by the rubbish chute at the far wall - the chute she goes
## down at the end. The middle is free: the fight is round her.
## Task 7 («Арена»): the floor gave way by the west wall (a drop: the hero falls,
## creeps are thrown in, as into the shaft of §2); the columns of the frame
## stand round the middle (her charge of the general cleaning crashes into
## them); the switchboard is only the landing's (she touches nothing of the
## arena, principle 4).
static func _boss_lobby() -> RoomLayout:
	var layout := _base(Vector2(26.0, 20.0), Vector2(0.0, 8.5), [
		Vector2(0.0, -3.5), Vector2(-6.0, -5.5), Vector2(6.0, -5.5),
	] as Array[Vector2])
	_things(layout, [
		# The columns of the frame round the middle: bearing (her charge crashes into them).
		[Rect2(-6.6, -3.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(5.4, -3.6, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(5.4, 4.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		# Task 27, §5: the fourth of the frame - a grid of two pairs (corner to
		# corner with the floor that gave way).
		[Rect2(-6.6, 4.0, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	_kits(layout, [
		# The families' stoves along the walls; one with the holo TV: the future.
		[&"family_corner", Vector2(-10.2, -9.65), 0.0],
		[&"family_corner", Vector2(-6.4, -9.65), 0.0],
		[&"family_corner_tv", Vector2(10.4, -9.65), 0.0],
		[&"family_corner", Vector2(-12.65, 0.0), -90.0],
		[&"family_corner", Vector2(12.65, 2.0), 90.0],
		[&"sink", Vector2(-12.65, 7.8), -90.0],
		[&"sink", Vector2(12.65, 7.8), 90.0],
		# The concierge's desk by the chute, flush with the far wall (task 21: its
		# gap of 0.4 m to the wall caught the soak bot on the way to the door out
		# when the run goes on to tier 2, rules §8с.1).
		# (Plan 26, R-55: 1.65 m off the chute - 1.15 was a pocket; the chute
		# stays open to a throw from the west.)
		[&"dining_table", Vector2(2.5, -9.4), 0.0, &"bearing"],
		# Junk by the near curb.
		[&"junk", Vector2(-9.0, 9.6), 180.0],
		[&"junk", Vector2(9.0, 9.6), 180.0],
	])
	# The rubbish chute at the far wall: the finale; not one of the hazards
	# env/count_max counts, it is always there.
	layout.hatches = [Rect2(5.0, -10.0, 2.4, 1.4)] as Array[Rect2]
	layout.gas = PackedVector2Array([Vector2(-12.4, -7.6), Vector2(12.4, -7.6)])
	# Task 7: where the floor gave way by the west wall - a hazard of the hero's.
	layout.drops = [Rect2(-10.0, 0.6, 3.2, 2.8)] as Array[Rect2]
	_hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-12.4, -7.6)],
		[EnvTarget.KIND_BARREL, Vector2(12.4, -7.6)],
	])
	layout.hatches = [Rect2(5.0, -10.0, 2.4, 1.4)] as Array[Rect2]
	_ways(layout, [
		# The doors of the flats on both sides: the tenants.
		[Vector2(-13.0, -4.0), EntryPoint.KIND_DOOR],
		[Vector2(-13.0, 4.0), EntryPoint.KIND_DOOR],
		[Vector2(13.0, -4.0), EntryPoint.KIND_DOOR],
		[Vector2(13.0, 4.0), EntryPoint.KIND_DOOR],
	])
	layout.floor_patches = [
		{"rect": Rect2(-7.0, -6.0, 14.0, 11.0), "surface": "linoleum"},
		{"rect": Rect2(-12.5, -9.5, 6.0, 5.0), "surface": "concrete"},
		{"rect": Rect2(7.0, 4.0, 5.5, 5.0), "surface": "concrete"},
	] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-11.2, 7.4), "size": 1.6, "kind": "puddle", "yaw": 30.0},
		{"at": Vector2(11.4, 7.2), "size": 1.4, "kind": "puddle", "yaw": 120.0},
		{"at": Vector2(5.0, -7.6), "size": 2.0, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(2.2, -7.4), "size": 1.4, "kind": "newspapers", "yaw": 40.0},
	] as Array[Dictionary]
	_dress(layout, [
		[&"upravdom_eye", Vector2(-1.75, -9.98), 0.0],
		[&"wall_kitchen", Vector2(-8.3, -9.98), 0.0],
		[&"electrical", Vector2(12.98, 0.0), 90.0],
		[&"threshold", Vector2(-12.6, -5.8), -90.0],
		[&"threshold", Vector2(12.6, 5.8), 90.0],
		# The rebar and the broken slab round the hole in the floor.
		[&"pit_rebar", Vector2(-8.4, 0.45), 180.0],
		[&"edge_debris", Vector2(-6.4, 2.0), -90.0],
	])
	layout.decor.append_array([
		# The light: over the middle where she fights, over the groups and the chute.
		{"kind": "lamp", "at": Vector2(0.0, -1.0), "height": 2.8, "energy": 9.0, "angle": 70.0},
		{"kind": "lamp", "at": Vector2(5.0, -8.4), "height": 2.7, "energy": 7.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-8.3, -8.4), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(10.4, -8.4), "height": 2.7, "energy": 6.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-11.8, 3.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(11.8, 4.8), "height": 2.7, "energy": 5.0, "angle": 50.0},
	] as Array[Dictionary])
	layout.neon = false
	return layout


## Task 6 (§8а.5): the door places of a room of the tier's pool - its two of
## RoomTemplates and a third where a doorway fits: on the same wall first, the
## spot nearest its middle that keeps clear of the shaft, of the things by the
## wall, of the ways in and the hazards on it and DOOR_STEP from the other doors;
## on a side wall when the far one is full.
static func _three_doors(layout: RoomLayout) -> PackedVector2Array:
	var doors := layout.doors.duplicate()
	if doors.is_empty():
		return doors
	var half := layout.size * 0.5
	var walls: Array[Vector2] = [layout.inward_normal(doors[0])]
	for normal: Vector2 in [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]:
		# Not the wall of the way in (the near one).
		var spawn_side := Vector2(signf(layout.player_spawn.x), 0.0) if absf(layout.player_spawn.x) > absf(layout.player_spawn.y) else Vector2(0.0, signf(layout.player_spawn.y))
		if not walls.has(normal) and normal != -spawn_side:
			walls.append(normal)
	for normal in walls:
		var along := Vector2(normal.y, -normal.x).abs()
		var reach := (half.x if along.x > 0.5 else half.y) - DOOR_CORNER
		var wall_point := -normal * Vector2(half.x, half.y)
		var best := Vector2.INF
		var offset := 0.0
		while offset <= reach:
			for sign: float in [1.0, -1.0]:
				var at := wall_point + along * offset * sign
				if best == Vector2.INF and _door_fits(layout, at, normal, doors):
					best = at
			offset += 0.5
		if best != Vector2.INF:
			doors.append(best)
			return doors
	return doors


static func _door_fits(layout: RoomLayout, at: Vector2, normal: Vector2, doors: PackedVector2Array) -> bool:
	for other in doors:
		if other.distance_to(at) < RoomTemplates.DOOR_STEP:
			return false
	var along := Vector2(normal.y, -normal.x).abs()
	var front := Rect2(at - along * DOOR_HALF, Vector2.ZERO).expand(at + along * DOOR_HALF + normal * DOOR_FRONT).expand(at - along * DOOR_HALF + normal * DOOR_FRONT)
	if layout.has_shaft() and layout.shaft.grow(0.8).intersects(front):
		return false
	for rect in layout.obstacles:
		if rect.grow(0.3).intersects(front):
			return false
	# Task 13: nor before the places of its assemblies (set after the doors).
	for place in layout.places:
		if (place["rect"] as Rect2).grow(0.3).intersects(front):
			return false
	for drop in layout.drops:
		if drop.intersects(front):
			return false
	for hatch in layout.hatches:
		if hatch.grow(0.5).intersects(front):
			return false
	for point in layout.entry_points + layout.panels + layout.pipes:
		if point.distance_to(at) < DOOR_HALF + 1.0:
			return false
	return true


## RoomTemplates' mirror, and what is laid here with it.
static func _mirror(layout: RoomLayout) -> void:
	RoomTemplates._mirror(layout)
	var yaws: Array[float] = []
	for yaw in layout.obstacle_yaws:
		yaws.append(-yaw)
	layout.obstacle_yaws = yaws
	var hatches: Array[Rect2] = []
	for rect in layout.hatches:
		hatches.append(_flip_rect(rect))
	layout.hatches = hatches
	layout.panels = _flipped(layout.panels)
	layout.pipes = _flipped(layout.pipes)
	layout.barrels = _flipped(layout.barrels)
	layout.entry_points = _flipped(layout.entry_points)
	var patches: Array[Dictionary] = []
	for patch in layout.floor_patches:
		var copy := patch.duplicate()
		copy["rect"] = _flip_rect(patch["rect"])
		patches.append(copy)
	layout.floor_patches = patches
	var decals: Array[Dictionary] = []
	for decal in layout.decals:
		var copy := decal.duplicate()
		copy["at"] = Vector2(-(decal["at"] as Vector2).x, (decal["at"] as Vector2).y)
		copy["yaw"] = -float(decal.get("yaw", 0.0))
		decals.append(copy)
	layout.decals = decals
	var decor: Array[Dictionary] = []
	for item in layout.decor:
		var copy := item.duplicate()
		for key: String in ["at", "from_point", "to_point"]:
			if copy.has(key):
				copy[key] = Vector2(-(copy[key] as Vector2).x, (copy[key] as Vector2).y)
		if item.get("kind") == "railing" or item.get("kind") == "fallen_edge":
			copy["from"] = -float(item["to"])
			copy["to"] = -float(item["from"])
			if item.has("edge"): copy["edge"] = _flip_rect(item["edge"])
		elif item.get("kind") == "aisle_line":
			# Task 24: a walkway's ends are points (the old ones lay symmetric).
			copy["from"] = Vector2(-(item["from"] as Vector2).x, (item["from"] as Vector2).y)
			copy["to"] = Vector2(-(item["to"] as Vector2).x, (item["to"] as Vector2).y)
		elif item.get("kind") == "windows":
			copy["wall"] = "west" if item["wall"] == "east" else ("east" if item["wall"] == "west" else item["wall"])
		if copy.has("yaw"):
			copy["yaw"] = -float(copy["yaw"])
		if copy.has("edge"):
			copy["edge"] = _flip_rect(item["edge"])
		if copy.has("rect"):
			copy["rect"] = _flip_rect(item["rect"])
		if copy.has("skip"):
			var skip: Array[Rect2] = []
			for rect: Rect2 in item["skip"]:
				skip.append(_flip_rect(rect))
			copy["skip"] = skip
		decor.append(copy)
	layout.decor = decor


static func _flip_rect(rect: Rect2) -> Rect2:
	return Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y)


static func _flipped(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(Vector2(-point.x, point.y))
	return out
