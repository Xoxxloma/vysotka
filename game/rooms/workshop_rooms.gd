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
const IDS: Array[StringName] = [SHOP_HALL, CABLE_TUNNEL]
## The west edge of each one's shaft (it touches the far wall; the hall's its
## east wall too - no gap of a trap beside it).
const SHAFT_X: Dictionary[StringName, float] = {SHOP_HALL: 6.5, CABLE_TUNNEL: 8.0}


## A fresh layout of `id` (one of IDS); `mirrored` flips it left-right.
static func make(id: StringName, mirrored: bool = false) -> RoomLayout:
	var layout: RoomLayout = _cable_tunnel() if id == CABLE_TUNNEL else _shop_hall()
	layout.id = id
	layout.calm_floor = true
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
		[Rect2(-11.0, -4.5, 1.0, 1.0), RoomTemplates.PILLAR, 0.0],
		[Rect2(-3.0, -4.5, 1.0, 1.0), RoomTemplates.PILLAR, 0.0],
		[Rect2(13.5, -4.5, 1.0, 1.0), RoomTemplates.PILLAR, 0.0],
		[Rect2(-7.0, 3.5, 1.0, 1.0), RoomTemplates.PILLAR, 0.0],
		[Rect2(1.0, 3.5, 1.0, 1.0), RoomTemplates.PILLAR, 0.0],
		[Rect2(9.0, 3.5, 1.0, 1.0), RoomTemplates.PILLAR, 0.0],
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


## The hazards as PlaceRooms._hazards lays them (env/count_max of them).
static func _hazards(layout: RoomLayout, hazards: Array) -> void:
	PlaceRooms._hazards(layout, hazards)
