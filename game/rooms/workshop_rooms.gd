## Rules §8с.12 (task 21, the critic's review of tier 2): the workshops' own
## two forms, laid as PlaceRooms lays its places (their things, ways in,
## hazards; the shaft, the fork's three doors, the mirror, the props' scale) and
## set as the workshops by Workshops.make (t2_<form>).
## - the shop hall (the workshop's path): a hall of 24 x 14 m, two rows of
##   machines across it - the machines' rows the aisles between (2.8-3.8 m), the
##   ways round them; the board of honour's portraits on its west wall; the shaft
##   by the far wall in the east.
## - the cable tunnel (the cable tunnel's path): 34 x 9 m, the hero in at its
##   west end and the doors out at its east one; the frame's columns flush with
##   its walls in turn, the cables and pipes along them, the boiler's valves and
##   a charging post in the niches; the ambush's holes in its walls.
## Between things and walls flush (under 0.5 m) or a way (2.5 m and more).
class_name WorkshopRooms
extends RefCounted

const SHOP_HALL := &"shop_hall"
const CABLE_TUNNEL := &"cable_tunnel"
## Rules §8яв.4 (task 24, the author's references assets/props/tier2/_rooms):
## the lathe-assembly hall (the workshop's path; lathe_hall_1.png) and the
## foundry (foundry_1.png).
const LATHE_HALL := &"lathe_hall"
const FOUNDRY := &"foundry"
## Rules §8яв.4 (13d95b1): the shaft room («Цех», once a tier), the sewing
## hall (sewing_hall.png; «Склад», once a tier), the workers' dormitory («Склад»).
const SHAFT_ROOM := &"shaft_room"
const SEWING_HALL := &"sewing_hall"
const DORMITORY := &"dormitory"
const IDS: Array[StringName] = [SHOP_HALL, CABLE_TUNNEL, LATHE_HALL, FOUNDRY, SHAFT_ROOM, SEWING_HALL, DORMITORY]
## The shafts not at the far wall: the shaft room's in its middle, the sewing
## hall's flush with its east wall and its rows, the dormitory's by its beds.
const SHAFTS: Dictionary[StringName, Rect2] = {
	SHAFT_ROOM: Rect2(-1.75, -2.75, 3.5, 3.5),
	SEWING_HALL: Rect2(9.0, -3.9, 3.0, 3.0),
	DORMITORY: Rect2(3.8, -8.0, 3.0, 3.0),
}
## The west edge of each one's shaft (it touches the far wall; the hall's its
## east wall too - no gap of a trap beside it).
const SHAFT_X: Dictionary[StringName, float] = {SHOP_HALL: 6.5, CABLE_TUNNEL: 8.0, LATHE_HALL: 4.0}
## Rules §8яв.5: the foundry's furnace pit in the middle of it (its shaft: the
## same body and fall, its own look), 3.6 m square.
const FURNACE_PIT := Rect2(-1.8, -3.3, 3.6, 3.6)


## A fresh layout of `id` (one of IDS); `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout: RoomLayout
	match id:
		CABLE_TUNNEL:
			layout = _cable_tunnel()
		LATHE_HALL:
			layout = _lathe_hall()
		FOUNDRY:
			layout = _foundry()
		SHAFT_ROOM:
			layout = _shaft_room()
		SEWING_HALL:
			layout = _sewing_hall()
		DORMITORY:
			layout = _dormitory()
		_:
			layout = _shop_hall()
	layout.id = id
	layout.calm_floor = true
	if id == FOUNDRY:
		layout.shaft = FURNACE_PIT
		layout.pit_look = RoomLayout.PIT_FURNACE
	elif SHAFTS.has(id):
		layout.shaft = SHAFTS[id]
	else:
		layout.shaft = Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), PlaceRooms.SHAFT_SIZE)
	layout.doors = RoomTemplates._door_places(layout)
	layout.doors = PlaceRooms._three_doors(layout)
	if mirrored:
		PlaceRooms._mirror(layout)
	PropScale.grow(layout)
	return layout


static func _shop_hall() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(24.0, 14.0), Vector2(0.0, 5.6), [
		Vector2(-10.0, -5.6), Vector2(-1.0, -5.4), Vector2(5.5, -5.2),
		Vector2(1.5, 0.0), Vector2(-9.5, 5.6), Vector2(9.0, 5.0),
	] as Array[Vector2])
	PlaceRooms._things(layout, [])
	# The two rows of machines across the hall: their aisles 2.8 m between the
	# rows and 3.8 m between the machines of a row, the ways round them 3.4 m+.
	PlaceRooms._kits(layout, [
		[&"shop_machine_row", Vector2(-6.5, -2.4), 0.0],
		[&"shop_machine_row", Vector2(1.5, -2.4), 0.0],
		[&"shop_machine_row", Vector2(-2.5, 2.2), 180.0],
		[&"shop_machine_row", Vector2(5.5, 2.2), 180.0],
		# What they take apart: a heap in the open west, one against the east wall
		# (covers that break, R-75).
		[&"scrap_pile", Vector2(-8.5, 2.2), 0.0],
		[&"scrap_pile", Vector2(11.35, -0.3), 90.0],
	])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-1.75, -6.98), 0.0],
		[&"electrical", Vector2(5.0, -6.98), 0.0],
		[&"wall_cables", Vector2(-7.5, -6.98), 0.0],
		# The board of honour on the west wall.
		[&"wall_portraits", Vector2(-11.98, -1.0), -90.0],
		[&"wall_pipes", Vector2(11.95, 4.0), 90.0],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(12.0, -2.8)],
		[EnvTarget.KIND_PIPE, Vector2(-12.0, -4.6)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-9.5, -7.0), EntryPoint.KIND_VENT],
		[Vector2(-12.0, 4.6), EntryPoint.KIND_BREACH],
		[Vector2(12.0, 4.6), EntryPoint.KIND_DOOR],
		[Vector2(4.5, -7.0), EntryPoint.KIND_VENT],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-2.5, -0.1), "size": 2.0, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(6.5, -0.2), "size": 1.6, "kind": "puddle", "yaw": 70.0},
		{"at": Vector2(-8.0, -5.2), "size": 1.8, "kind": "debris", "yaw": 140.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(-6.5, -2.4), "height": 2.8, "energy": 6.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(5.5, 2.2), "height": 2.8, "energy": 6.0, "angle": 55.0},
		{"kind": "lamp", "at": Vector2(0.5, -5.4), "height": 2.8, "energy": 5.0, "angle": 55.0},
	] as Array[Dictionary])
	# The aisles' lines (§8с.12): along the aisle between the rows and along
	# the ways north and south of them.
	for z: float in [-0.95, 0.75, -4.0, 3.75]:
		layout.decor.append({"kind": "aisle_line", "from": Vector2(-11.0, z), "to": Vector2(11.0, z)})
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.neon = false
	return layout


static func _cable_tunnel() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(34.0, 9.0), Vector2(-15.5, 0.0), [
		Vector2(-4.0, -1.5), Vector2(3.0, 2.0), Vector2(8.0, 1.5),
		Vector2(12.0, -0.5), Vector2(-8.0, 1.5), Vector2(15.0, 2.5),
	] as Array[Vector2])
	# The frame's columns flush with the walls in turn: the niches between them.
	PlaceRooms._things(layout, [
		# (Task 27, §4: three pairs of 1.2 against both walls, §5 - the six of 1.0
		# in turn were of two sides; the west ones a full way off the scrap, the
		# east north one against the shaft's edge.)
		[Rect2(-14.2, -4.5, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-14.2, 3.3, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-5.1, -4.5, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-5.1, 3.3, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(6.55, -4.5, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(6.55, 3.3, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	# In the niches: the boiler's valves north, a charging post south; covers
	# that break in the open (R-75).
	PlaceRooms._kits(layout, [
		[&"boiler_valves", Vector2(-6.5, -4.0), 0.0],
		[&"charge_post", Vector2(-2.5, 4.0), 180.0],
		[&"store_crates", Vector2(4.0, 0.0), 0.0],
		[&"scrap_pile", Vector2(-11.5, 0.0), 0.0],
	])
	PlaceRooms._dress(layout, [
		[&"wall_cables", Vector2(-14.0, -4.48), 0.0],
		[&"wall_cables", Vector2(4.0, -4.48), 0.0],
		[&"upravdom_eye", Vector2(16.98, 2.4), 90.0],
		[&"electrical", Vector2(16.98, -2.0), 90.0],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PIPE, Vector2(6.0, -4.5)],
		[EnvTarget.KIND_PANEL, Vector2(-13.0, 4.5)],
	])
	PlaceRooms._ways(layout, [
		# The ambush's holes in the walls, along the tunnel.
		[Vector2(-0.5, -4.5), EntryPoint.KIND_VENT],
		[Vector2(5.0, 4.5), EntryPoint.KIND_VENT],
		[Vector2(12.0, 4.5), EntryPoint.KIND_BREACH],
		[Vector2(-9.0, 4.5), EntryPoint.KIND_BREACH],
		[Vector2(11.8, -4.5), EntryPoint.KIND_VENT],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-4.5, 0.5), "size": 1.8, "kind": "puddle", "yaw": 10.0},
		{"at": Vector2(9.5, -0.6), "size": 2.0, "kind": "debris", "yaw": 80.0},
	] as Array[Dictionary]
	layout.decor.append_array([
		{"kind": "lamp", "at": Vector2(-12.0, 0.0), "height": 2.6, "energy": 4.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(-2.0, 0.0), "height": 2.6, "energy": 4.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(7.0, 1.0), "height": 2.6, "energy": 4.0, "angle": 50.0},
		{"kind": "lamp", "at": Vector2(14.0, 0.0), "height": 2.6, "energy": 4.0, "angle": 50.0},
	] as Array[Dictionary])
	for z: float in [-2.3, 2.3]:
		layout.decor.append({"kind": "aisle_line", "from": Vector2(-16.0, z), "to": Vector2(16.0, z)})
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.railings = false
	layout.neon = false
	return layout


## Rules §8яв.4 (task 24; lathe_hall_1.png): the lathe-assembly hall, 24 x 18 m
## - the assembly line down its middle (two sections, a way across between them
## and round its ends: the fight goes round it), the CNC lathes along both side
## walls flush with them (2.5 m between them: ways), the shaft at the far wall,
## the loudspeaker on the east wall; the trusses and the crane over the far wall
## are the workshops' halls' (Workshops.redress). The Brigade's arena wears this
## look (AssemblyHall).
## Task 27, §4: the lathe hall's columns' north ends (z) and its stand-ins' middles.
## (Not by the north lathes: there 2.4 m off the shaft - no full way.)
const LATHE_COLUMNS: Array[float] = [-3.3, 2.4]
const LATHE_STUBS: Array[float] = [-2.7, 1.5, 3.1, 4.7]


static func _lathe_hall() -> RoomLayout:
	# (The north-east enemies' mark back at x 8.8: 19fa244 moved it 1.2 m in from a
	# north column since gone - it stood 0.6 m off the shaft's edge, x 4-7.)
	var layout := PlaceRooms._base(Vector2(24.0, 18.0), Vector2(-3.0, 7.6), [
		Vector2(-6.0, -7.6), Vector2(8.8, -7.0), Vector2(-6.5, 1.2),
		Vector2(6.5, 1.2), Vector2(-8.0, 6.8), Vector2(8.0, 6.8),
	] as Array[Vector2])
	# Task 27, §4 (the critic after a09953c, the lead: «колонны рядами вплотную к
	# боковым стенам, центр свободен», as on lathe_hall_1.png): the hall's columns
	# (§5) against the side walls' mass - each against a lathe's inner side at its
	# north end (the lathes stand against the walls): a grid of 2 x 2, 5.7 m apart.
	var columns: Array = []
	for z: float in LATHE_COLUMNS:
		columns.append([Rect2(-10.6, z, 1.2, 1.2), RoomTemplates.PILLAR, 0.0])
		columns.append([Rect2(9.4, z, 1.2, 1.2), RoomTemplates.PILLAR, 0.0])
	PlaceRooms._things(layout, columns)
	var kits: Array = [
		[&"assembly_line", Vector2(0.0, -4.2), 90.0],
		[&"assembly_line", Vector2(0.0, 3.0), 90.0],
	]
	for z: float in [-7.4, -1.7, 4.0]:
		kits.append([&"cnc_lathe", Vector2(-11.3, z), -90.0])
		kits.append([&"cnc_lathe", Vector2(11.3, z), 90.0])
	# Task 27, §4 (the critic): the grey stand-ins of the lathes in rows along the
	# yellow walkways either side of the line - a full way (2.5 m) off it, the
	# walkway down the middle of that way, the line's way across kept; the north
	# piece one stand-in long, a full way off the shaft. Models of the author's
	# batch take their place (docs/levels/tier2.md: the grey stand-ins).
	for z: float in LATHE_STUBS:
		kits.append([&"machine_stub", Vector2(-3.8, z), -90.0])
		kits.append([&"machine_stub", Vector2(3.8, z), 90.0])
	# Tier 2's props, batch A (docs/levels/tier2.md #11): a mesh bin of blanks by a
	# lathe - flush with its inner side and its column's south face (one mass with
	# them, R-55), off the niches between the lathes (their hazards), one a side.
	kits.append([&"parts_bin", Vector2(-10.1, -1.6), -90.0])
	kits.append([&"parts_bin", Vector2(10.1, 4.1), 90.0])
	# Tier 2's props, batch B (docs/levels/tier2.md 2.1; the stand-ins above the
	# broken lathe, No. 2): against the south wall east of the way in one row flush
	# - the broken forklift (No. 14), the blanks' rack (No. 12), the workbench (No.
	# 10), a hand cart (No. 13); a pallet of parts (No. 15) west of the way in. R-55
	# (Assemblies.keeps_the_ways: flush or 2.5 m - the deep ones 2.5 m off the
	# stand-ins), off the marks (1.3 m and more), each way in's line clear for the
	# elite (r 0.9: the soak bot's audit found the rack in the east door's line).
	kits.append([&"forklift_broken", Vector2(0.7, 8.425), 180.0])
	kits.append([&"blank_rack", Vector2(3.0, 8.6), 180.0])
	kits.append([&"workbench", Vector2(4.4, 8.6), 180.0])
	kits.append([&"hand_cart", Vector2(6.05, 8.375), 180.0])
	kits.append([&"parts_pallet", Vector2(-6.4, 8.35), 0.0])
	PlaceRooms._kits(layout, kits)
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-2.5, -8.98), 0.0],
		[&"electrical", Vector2(-6.5, -8.98), 0.0],
		[&"wall_cables", Vector2(1.5, -8.98), 0.0],
		# (Task 27, §4: on a column - docs/levels/tier2.md, the Housekeeper's.)
		[&"loudspeaker", Vector2(5.98, -2.9), 90.0],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(12.0, -4.55)],
		[EnvTarget.KIND_PIPE, Vector2(-12.0, 1.15)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-12.0, -4.55), EntryPoint.KIND_BREACH],
		[Vector2(-9.0, -9.0), EntryPoint.KIND_VENT],
		[Vector2(12.0, 7.4), EntryPoint.KIND_DOOR],
		[Vector2(-12.0, 7.4), EntryPoint.KIND_BREACH],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-4.0, -1.0), "size": 1.8, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(5.5, 5.0), "size": 2.0, "kind": "debris", "yaw": 110.0},
		{"at": Vector2(-7.5, -6.5), "size": 1.6, "kind": "debris", "yaw": 60.0},
		{"at": Vector2(3.5, -6.0), "size": 1.4, "kind": "puddle", "yaw": 150.0},
	] as Array[Dictionary]
	_cold_lamps(layout, [Vector2(-5.5, -4.0), Vector2(5.5, -3.0), Vector2(-5.5, 4.0), Vector2(5.5, 4.0)])
	# The walkways (§8яв.6): along the line both sides, before the lathes.
	for x: float in [-1.9, 1.9]:
		layout.decor.append({"kind": "aisle_line", "from": Vector2(x, -8.0), "to": Vector2(x, 6.4)})
	for x: float in [-9.6, 9.6]:
		layout.decor.append({"kind": "aisle_line", "from": Vector2(x, -8.4), "to": Vector2(x, 8.4)})
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.neon = false
	return layout


## Rules §8яв.4-5 (task 24; foundry_1.png): the foundry, 24 x 18 m - the furnace
## pit in its middle (the room's shaft, WorkshopRooms.FURNACE_PIT) under the
## ladle on its hoist, the cupola against the far wall, the moulds along the
## west wall, the oil barrels, the slag; the press is laid as the workshops'
## machines are (Workshops.lay).
static func _foundry() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(24.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-8.0, -7.6), Vector2(5.6, -7.0), Vector2(-8.6, 0.5),
		Vector2(8.5, 0.0), Vector2(-6.5, 6.0), Vector2(6.0, 6.5),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		# Task 27, §4: the hall's columns (§5) - a grid of two pairs either side of the pit.
		[Rect2(-7.20, -3.70, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(6.00, -3.70, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-7.20, 2.50, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(6.00, 2.50, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	PlaceRooms._kits(layout, [
		[&"cupola", Vector2(10.8, -7.8), 0.0],
		[&"mould_row", Vector2(-11.45, -4.0), -90.0],
		[&"mould_row", Vector2(-11.45, 1.7), -90.0],
		[&"slag_heap", Vector2(4.0, -8.2), 0.0],
		[&"slag_heap", Vector2(-8.2, 8.2), 0.0],
		[&"oil_barrels", Vector2(11.3, 3.5), 0.0],
		# Tier 2's props, batch A (docs/levels/tier2.md 1.2, #19: «у края - два
		# робота-разливщика»): their bases flush with the pit's west and east edges
		# (their blocks the bases only), their arms over the pit beside the ladle -
		# one by its north half, one by its south; the pit's edge between them free
		# for the knocked to fall.
		[&"pouring_robot", Vector2(-2.4, -2.6), -90.0],
		[&"pouring_robot", Vector2(2.4, -0.4), 90.0],
		# Tier 2's props, batch C (docs/levels/tier2.md 2.2): the furnace's control
		# panel (No. 27) on the east wall flush with the cupola's south face (off the
		# north vent); the refractory bricks (No. 26) against the far wall flush with
		# the slag; the ingot moulds (No. 21) on the east wall flush with the oil
		# barrels and the ingots' pallet (No. 22) south of them; the foundry's tools
		# on their rack (No. 25) between the moulds on the west wall (R-55: flush or
		# 2.5 m).
		[&"furnace_panel", Vector2(11.55, -5.8), 90.0],
		[&"brick_stack", Vector2(2.55, -8.35), 0.0],
		[&"ingot_moulds", Vector2(11.6, 1.7), 90.0],
		[&"ingot_pallet", Vector2(11.45, 4.75), 0.0],
		[&"foundry_tools", Vector2(-11.75, -1.15), -90.0],
	])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-3.5, -8.98), 0.0],
		[&"electrical", Vector2(-8.5, -8.98), 0.0],
		[&"wall_pipes", Vector2(11.95, -2.0), 90.0],
		[&"loudspeaker", Vector2(-11.98, -0.85), -90.0],
		# The ladle over the pit on its hoist (decor: it hangs, no body).
		[&"ladle_hoist", FURNACE_PIT.get_center(), 0.0, 1.0],
		# Batch C (No. 24): the chain hoist on its jib over the south moulds.
		[&"chain_hoist", Vector2(-11.98, 1.7), -90.0],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(12.0, -3.5)],
		[EnvTarget.KIND_PIPE, Vector2(-12.0, 6.0)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-5.5, -9.0), EntryPoint.KIND_VENT],
		[Vector2(7.2, -9.0), EntryPoint.KIND_VENT],
		[Vector2(12.0, 7.0), EntryPoint.KIND_DOOR],
		[Vector2(-12.0, 4.8), EntryPoint.KIND_BREACH],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-4.5, 3.5), "size": 2.0, "kind": "debris", "yaw": 30.0},
		{"at": Vector2(5.5, -4.0), "size": 1.8, "kind": "puddle", "yaw": 80.0},
		{"at": Vector2(3.0, 5.5), "size": 1.6, "kind": "puddle", "yaw": 140.0},
	] as Array[Dictionary]
	_cold_lamps(layout, [Vector2(-6.0, -5.0), Vector2(6.0, -3.0), Vector2(-6.0, 4.0), Vector2(6.0, 4.0)])
	# The walkways round the pit, 1.6 m out (§8яв.6), and along the side walls.
	var ring := FURNACE_PIT.grow(1.6)
	var corners: Array[Vector2] = [ring.position, Vector2(ring.end.x, ring.position.y), ring.end, Vector2(ring.position.x, ring.end.y)]
	for i in 4:
		layout.decor.append({"kind": "aisle_line", "from": corners[i], "to": corners[(i + 1) % 4]})
	for x: float in [-9.6, 9.6]:
		layout.decor.append({"kind": "aisle_line", "from": Vector2(x, -5.8), "to": Vector2(x, 8.4)})
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.neon = false
	return layout


## Rules §8яв.4 (13d95b1, «Цех», once a tier): the shaft room, 20 x 16 m - the
## lift's shaft in its middle (its edge as the lift shaft's, ShaftLook), the
## cage hanging in it, the winches at the far wall, the cable trunks on the side
## walls; the fight round the shaft.
static func _shaft_room() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(20.0, 16.0), Vector2(0.0, 6.6), [
		Vector2(-6.0, -4.5), Vector2(6.0, -4.5), Vector2(-7.0, 1.5),
		Vector2(7.0, 1.5), Vector2(-5.0, 5.5), Vector2(5.0, 5.5),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		# Task 27, §4: the hall's columns (§5) - a grid of two pairs round the shaft.
		[Rect2(-6.10, -3.30, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(4.90, -3.30, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(-6.10, 2.10, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(4.90, 2.10, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	PlaceRooms._kits(layout, [
		[&"winch", Vector2(-6.0, -7.4), 0.0],
		[&"winch", Vector2(6.0, -7.4), 0.0],
		[&"cable_trunks", Vector2(-9.65, 2.0), -90.0],
		[&"cable_trunks", Vector2(9.65, -2.0), 90.0],
	])
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-2.5, -7.98), 0.0],
		[&"electrical", Vector2(9.98, 4.5), 90.0],
		[&"wall_cables", Vector2(-9.98, -4.5), -90.0],
		[&"loudspeaker", Vector2(-9.98, 5.0), -90.0],
		# The cage in the shaft, its floor under the edge.
		[&"lift_cage", SHAFTS[SHAFT_ROOM].get_center(), 0.0, -1.4],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(10.0, -4.5)],
		[EnvTarget.KIND_PIPE, Vector2(-10.0, -1.2)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-10.0, 0.4), EntryPoint.KIND_BREACH],
		[Vector2(3.0, -8.0), EntryPoint.KIND_VENT],
		[Vector2(10.0, 4.5), EntryPoint.KIND_DOOR],
		[Vector2(-10.0, 5.6), EntryPoint.KIND_BREACH],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-4.0, 2.5), "size": 1.8, "kind": "debris", "yaw": 40.0},
		{"at": Vector2(4.5, -2.0), "size": 1.6, "kind": "puddle", "yaw": 100.0},
	] as Array[Dictionary]
	_cold_lamps(layout, [Vector2(-5.0, -3.0), Vector2(5.0, -3.0), Vector2(-5.0, 3.5), Vector2(5.0, 3.5)])
	var ring := SHAFTS[SHAFT_ROOM].grow(1.4)
	var corners: Array[Vector2] = [ring.position, Vector2(ring.end.x, ring.position.y), ring.end, Vector2(ring.position.x, ring.end.y)]
	for i in 4:
		layout.decor.append({"kind": "aisle_line", "from": corners[i], "to": corners[(i + 1) % 4]})
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.neon = false
	return layout


## Rules §8яв.4 (sewing_hall.png; «Склад», once a tier), the critic's 98c19c0:
## the sewing hall, 24 x 18 m - three rows of the CNC sewing machines across it,
## each in three tables of 4 m: the lanes 2.6 m between the rows, the ways
## across them 2.75 m between the tables (every 4 m: no corridor a welder at its
## end holds); the overalls' racks and the mannequins at the far wall, the
## cutting table and the cloth rolls at the near one; the shaft flush with the
## east wall and the rows. No hazards of its own (Workshops.lay leaves it).
static func _sewing_hall() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(24.0, 18.0), Vector2(0.0, 7.6), [
		Vector2(-6.75, -2.3), Vector2(0.0, -2.3), Vector2(-6.75, 1.5),
		Vector2(6.75, 1.5), Vector2(-1.5, -6.5), Vector2(6.5, -6.5),
	] as Array[Vector2])
	PlaceRooms._things(layout, [
		# Task 27, §4: the hall's columns (§5) - a pair against its side walls by
		# the far one (free ones would stand in the ways across the rows; a
		# second pair finds no full way between the rows and the tables).
		[Rect2(-12.00, -7.95, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(10.80, -7.95, 1.2, 1.2), RoomTemplates.PILLAR, 0.0],
	])
	var kits: Array = []
	for z: float in [-4.2, -0.4, 3.4]:
		for x: float in [-6.75, 0.0, 6.75]:
			# Tier-2 props, batch B (tier2.md §6, No. 29): two of the nine rows with
			# their middle machine tipped over, its cloth on the floor (the same block).
			var fallen := Vector2(x, z) in [Vector2(-6.75, 3.4), Vector2(6.75, -0.4)]
			kits.append([&"sewing_row_fallen" if fallen else &"sewing_row", Vector2(x, z), 0.0])
	kits.append_array([
		[&"overall_rack", Vector2(-10.8, -8.7), 0.0],
		[&"overall_rack", Vector2(10.8, -8.7), 0.0],
		[&"mannequins", Vector2(4.6, -8.7), 0.0],
		[&"cutting_table", Vector2(-10.5, 8.3), 180.0],
		[&"cloth_rolls", Vector2(11.1, 8.55), 180.0],
		# Tier-2 props, batch C (tier2.md No. 37, No. 36): the steam ironing press
		# flush with the cutting table at the near wall, a basket of scraps flush
		# with it and one with the cloth rolls (R-55: flush with their neighbours).
		[&"steam_press", Vector2(-8.3, 8.45), 180.0],
		[&"scrap_basket", Vector2(-7.25, 8.65), 180.0],
		[&"scrap_basket", Vector2(9.85, 8.65), 180.0],
	])
	PlaceRooms._kits(layout, kits)
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-6.0, -8.98), 0.0],
		[&"wall_cables", Vector2(1.5, -8.98), 0.0],
		[&"electrical", Vector2(-11.98, -6.5), -90.0],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-12.0, 5.5)],
		[EnvTarget.KIND_PIPE, Vector2(12.0, 5.5)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-12.0, -2.3), EntryPoint.KIND_BREACH],
		[Vector2(-12.0, 1.5), EntryPoint.KIND_VENT],
		[Vector2(12.0, 1.5), EntryPoint.KIND_DOOR],
		[Vector2(6.8, -9.0), EntryPoint.KIND_VENT],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-3.4, -2.3), "size": 1.6, "kind": "debris", "yaw": 15.0},
		{"at": Vector2(3.4, 1.5), "size": 1.4, "kind": "debris", "yaw": 95.0},
	] as Array[Dictionary]
	_cold_lamps(layout, [Vector2(-6.75, -2.3), Vector2(6.75, -2.3), Vector2(-3.4, 1.5), Vector2(3.4, 1.5), Vector2(0.0, -6.5)])
	for z: float in [-2.3, 1.5]:
		layout.decor.append({"kind": "aisle_line", "from": Vector2(-11.0, z), "to": Vector2(8.5, z)})
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.neon = false
	return layout


## Rules §8яв.4 («Склад»): the workers' dormitory, 22 x 16 m - tier 1's beds
## along both side walls (2.5 m between them), the overalls' rack and the shaft
## at the far wall, the lockers, the helmets' shelf and the batteries' rack at
## the near one; its middle open.
static func _dormitory() -> RoomLayout:
	var layout := PlaceRooms._base(Vector2(22.0, 16.0), Vector2(0.0, 6.6), [
		Vector2(-5.0, -4.0), Vector2(5.0, -3.0), Vector2(-6.0, 2.0),
		Vector2(6.0, 2.0), Vector2(-3.0, 5.0), Vector2(4.0, 5.0),
	] as Array[Vector2])
	PlaceRooms._things(layout, [])
	var kits: Array = []
	for z: float in [-6.7, -1.6, 3.5]:
		# Tier-2 props, batch A: the workers' bunk beds (bunk_bed: basement_bed's block, tier 1's own kept).
		kits.append([&"bunk_bed", Vector2(-10.15, z), -90.0])
		kits.append([&"bunk_bed", Vector2(10.15, z), 90.0])
	kits.append_array([
		[&"overall_rack", Vector2(-8.1, -7.7), 0.0],
		[&"lockers", Vector2(-5.4, 7.7), 180.0],
		[&"lockers", Vector2(5.4, 7.7), 180.0],
		[&"helmet_shelf", Vector2(-10.2, 7.75), 180.0],
		[&"battery_rack", Vector2(10.2, 7.7), 180.0],
	])
	PlaceRooms._kits(layout, kits)
	PlaceRooms._dress(layout, [
		[&"upravdom_eye", Vector2(-1.8, -7.98), 0.0],
		[&"wall_cables", Vector2(1.5, -7.98), 0.0],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(11.0, 6.1)],
		[EnvTarget.KIND_PIPE, Vector2(-11.0, 6.1)],
	])
	PlaceRooms._ways(layout, [
		[Vector2(-11.0, -4.15), EntryPoint.KIND_BREACH],
		[Vector2(-11.0, 0.95), EntryPoint.KIND_VENT],
		[Vector2(11.0, 0.95), EntryPoint.KIND_DOOR],
		[Vector2(11.0, -4.15), EntryPoint.KIND_BREACH],
	])
	layout.floor_patches = [] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-2.5, -1.0), "size": 1.6, "kind": "debris", "yaw": 60.0},
		{"at": Vector2(3.0, 3.0), "size": 1.4, "kind": "puddle", "yaw": 20.0},
	] as Array[Dictionary]
	_cold_lamps(layout, [Vector2(-5.0, -3.0), Vector2(5.0, -2.0), Vector2(-5.0, 3.0), Vector2(5.0, 3.0)])
	for x: float in [-7.6, 7.6]:
		layout.decor.append({"kind": "aisle_line", "from": Vector2(x, -4.6), "to": Vector2(x, 6.0)})
	layout.surface = RoomLayout.SURFACE_CONCRETE
	layout.neon = false
	return layout


## Rules §8яв.6 (task 24): the workshops' lamps under the trusses - cold white,
## hard, in pools on the floor.
static func _cold_lamps(layout: RoomLayout, spots: Array[Vector2]) -> void:
	for at in spots:
		layout.decor.append({"kind": "lamp", "at": at, "height": 3.0, "energy": 5.5, "angle": 58.0, "color": "cold"})


## The hazards as PlaceRooms._hazards lays them (env/count_max of them).
static func _hazards(layout: RoomLayout, hazards: Array) -> void:
	PlaceRooms._hazards(layout, hazards)
