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
const IDS: Array[StringName] = [KITCHEN, HALL, GALLERY]
## The west edge of each room's shaft (it touches the far wall).
const SHAFT_X: Dictionary[StringName, float] = {KITCHEN: -11.0, HALL: 9.0, GALLERY: 12.0}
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
		_:
			layout = _gallery()
	layout.id = id
	layout.shaft = Rect2(Vector2(SHAFT_X[id], -layout.size.y * 0.5), SHAFT_SIZE)
	layout.doors = RoomTemplates._door_places(layout)
	if mirrored:
		_mirror(layout)
	return layout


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
## the sinks at the far wall, the tables pushed askew; the washing still hangs
## on its lines; two gas cylinders by the walls.
static func _kitchen() -> RoomLayout:
	var layout := _base(Vector2(26.0, 18.0), Vector2(2.0, 7.5), [
		Vector2(-6.0, -6.5), Vector2(4.0, -7.0), Vector2(9.0, -2.0),
		Vector2(-8.0, 2.0), Vector2(8.0, 4.5), Vector2(-1.0, 4.0),
	] as Array[Vector2])
	_things(layout, [
		# The stoves along the west and the east walls, gaps between them.
		[Rect2(-13.0, -4.0, 0.8, 1.4), &"props:stove_gas", 90.0],
		[Rect2(-13.0, -1.0, 0.8, 1.4), &"props:stove_gas", 90.0],
		[Rect2(-13.0, 1.5, 0.8, 1.4), &"props:stove_gas", 90.0],
		[Rect2(12.2, -6.0, 0.8, 1.4), &"props:stove_gas", -90.0],
		[Rect2(12.2, -2.5, 0.8, 1.4), &"props:stove_gas", -90.0],
		# Two sinks at the far wall.
		[Rect2(5.0, -9.0, 2.6, 0.8), &"props:sink_cabinet,sink_cabinet", 0.0],
		# The tables, pushed askew.
		[Rect2(-5.5, -2.5, 2.4, 1.2), &"props:table_communal,table_communal", 12.0],
		[Rect2(2.0, -5.5, 1.2, 2.4), &"props:table_communal,table_communal", -8.0],
		[Rect2(3.5, 1.5, 2.4, 1.2), &"props:table_communal,table_communal", 25.0],
		# The barricade at the door to the corridor: the landmark.
		[Rect2(-13.0, 4.3, 3.4, 2.2), &"props:fridge_old,table_communal,crate_scrap", 0.0],
	])
	layout.gas = PackedVector2Array([Vector2(-12.5, -1.8), Vector2(12.5, -3.6)])
	_hazards(layout, [
		[EnvTarget.KIND_BARREL, Vector2(-12.5, -1.8)],
		[EnvTarget.KIND_BARREL, Vector2(12.5, -3.6)],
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
	layout.floor_patches = [
		{"rect": Rect2(-9.5, -6.5, 8.0, 5.5), "surface": "linoleum"},
		{"rect": Rect2(-3.0, -3.5, 6.5, 4.0), "surface": "linoleum"},
		{"rect": Rect2(-8.0, -0.5, 5.0, 3.5), "surface": "linoleum"},
		{"rect": Rect2(9.0, 3.0, 4.0, 5.5), "surface": "concrete"},
		{"rect": Rect2(5.5, 5.0, 3.0, 2.5), "surface": "concrete"},
	] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(6.3, -7.3), "size": 2.2, "kind": "puddle", "yaw": 20.0},
		{"at": Vector2(11.0, 5.5), "size": 2.6, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-9.0, 5.2), "size": 2.0, "kind": "debris", "yaw": 70.0},
		{"at": Vector2(-1.5, -4.5), "size": 1.4, "kind": "puddle", "yaw": 140.0},
	] as Array[Dictionary]
	layout.decor = [
		{"kind": "laundry", "from": Vector2(-7.5, -7.8), "to": Vector2(-1.5, -7.8), "height": 2.1},
		{"kind": "laundry", "from": Vector2(-7.0, -6.4), "to": Vector2(-3.0, -5.6), "height": 2.0},
		{"kind": "model", "model": "rubble_pile", "at": Vector2(12.2, 6.8), "yaw": 30.0, "height": 0.6},
	] as Array[Dictionary]
	return layout


## The red corner of the floor: its meetings and its films. When it began, the
## tenants dragged the chairs to the stage and held out; the rows are thrown
## over, and the chandelier came down near the middle of the hall. Columns of
## the old building, thick and thin, stand where its frame needs them; the east
## wall has its windows.
static func _hall() -> RoomLayout:
	var layout := _base(Vector2(28.0, 20.0), Vector2(-6.0, 8.0), [
		Vector2(-6.0, -7.5), Vector2(4.0, -7.0), Vector2(10.5, -1.0),
		Vector2(-2.0, 4.5), Vector2(10.0, 7.0), Vector2(-9.0, -0.5),
	] as Array[Vector2])
	_things(layout, [
		# The stage along the west wall.
		[Rect2(-14.0, -6.0, 3.0, 8.0), &"props:tribune", 90.0],
		# The rows of chairs, thrown over.
		[Rect2(-7.5, -3.5, 4.0, 0.9), &"props:chairs_row_fallen", 8.0],
		[Rect2(-8.0, 1.5, 4.0, 0.9), &"props:chairs_row_fallen", -10.0],
		[Rect2(3.0, 3.5, 4.0, 0.9), &"props:chairs_row_fallen", 15.0],
		# The columns, thick and thin, off any grid.
		[Rect2(-2.2, -7.2, 1.4, 1.4), RoomTemplates.PILLAR, 0.0],
		[Rect2(5.5, -5.6, 2.2, 2.2), RoomTemplates.PILLAR, 0.0],
		[Rect2(8.5, 2.5, 1.6, 1.6), RoomTemplates.PILLAR, 0.0],
		[Rect2(-10.0, 5.0, 1.8, 1.8), RoomTemplates.PILLAR, 0.0],
		# The chandelier on the floor: the landmark and a cover.
		[Rect2(3.5, -1.5, 2.6, 2.6), &"props:chandelier_fallen", 20.0],
	])
	_hazards(layout, [
		[EnvTarget.KIND_PANEL, Vector2(-8.0, -10.0)],
		[EnvTarget.KIND_PIPE, Vector2(14.0, 3.0)],
		[EnvTarget.KIND_BARREL, Vector2(-7.5, -6.5)],
	])
	_ways(layout, [
		[Vector2(-14.0, 4.0), EntryPoint.KIND_DOOR],
		[Vector2(-11.0, -10.0), EntryPoint.KIND_VENT],
		[Vector2(14.0, 6.0), EntryPoint.KIND_DOOR],
		[Vector2(8.0, 10.0), EntryPoint.KIND_FRONT],
	])
	layout.floor_patches = [
		{"rect": Rect2(-10.5, -8.5, 9.0, 7.0), "surface": "parquet"},
		{"rect": Rect2(-1.0, -6.0, 9.5, 6.5), "surface": "parquet"},
		{"rect": Rect2(-9.0, 0.5, 7.5, 4.0), "surface": "parquet"},
		{"rect": Rect2(6.0, 5.0, 5.0, 4.0), "surface": "concrete"},
	] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(4.8, -0.2), "size": 3.6, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(-4.5, 6.0), "size": 1.6, "kind": "puddle", "yaw": 60.0},
		{"at": Vector2(9.0, 6.5), "size": 2.0, "kind": "debris", "yaw": 110.0},
	] as Array[Dictionary]
	layout.decor = [
		{"kind": "windows", "wall": "east", "from": -9.0, "to": 0.5, "count": 4},
	] as Array[Dictionary]
	return layout


## The open gallery along the façade over the city. The railing had rusted
## through and broke when the repair brigade fell back along it; a piece of the
## floor went down with their scaffolding, what is left of it stands at the
## wall. The city's light comes up from below the edge.
static func _gallery() -> RoomLayout:
	var layout := _base(Vector2(36.0, 16.0), Vector2(0.0, 4.5), [
		Vector2(-12.0, -3.5), Vector2(-4.0, -4.5), Vector2(4.0, -3.5),
		Vector2(16.0, -2.5), Vector2(14.0, 2.5), Vector2(-15.0, 2.0),
	] as Array[Vector2])
	_things(layout, [
		# The scaffolding at the wall: covers, and niches between its bays.
		[Rect2(-15.0, -8.0, 6.0, 1.6), SCAFFOLD, 0.0],
		[Rect2(3.5, -8.0, 5.0, 1.6), SCAFFOLD, 0.0],
		# Crates of the brigade by the pits: narrow ways along the drop.
		[Rect2(-8.5, 0.5, 2.0, 1.5), &"props:crate_scrap,cardboard_stack", 10.0],
		[Rect2(8.0, 1.0, 2.0, 1.4), &"props:crate_scrap", -15.0],
	])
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
	layout.floor_patches = [
		{"rect": Rect2(-16.0, 1.5, 8.0, 4.5), "surface": "concrete"},
		{"rect": Rect2(-2.5, 2.0, 9.5, 4.0), "surface": "concrete"},
		{"rect": Rect2(11.0, -1.0, 6.0, 7.0), "surface": "concrete"},
	] as Array[Dictionary]
	layout.decals = [
		{"at": Vector2(-3.0, 5.0), "size": 2.2, "kind": "debris", "yaw": 0.0},
		{"at": Vector2(12.0, 5.2), "size": 2.0, "kind": "debris", "yaw": 45.0},
		{"at": Vector2(-12.0, 4.0), "size": 1.8, "kind": "puddle", "yaw": 0.0},
	] as Array[Dictionary]
	layout.decor = [
		{"kind": "railing", "y": 6.0, "from": -18.0, "to": 18.0},
		{"kind": "outside_light", "y": 8.8, "from": -16.0, "to": 16.0},
	] as Array[Dictionary]
	return layout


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
		if item.get("kind") == "laundry":
			copy["from"] = Vector2(-(item["from"] as Vector2).x, (item["from"] as Vector2).y)
			copy["to"] = Vector2(-(item["to"] as Vector2).x, (item["to"] as Vector2).y)
		elif item.get("kind") == "railing" or item.get("kind") == "outside_light":
			copy["from"] = -float(item["to"])
			copy["to"] = -float(item["from"])
		elif item.get("kind") == "windows":
			copy["wall"] = "west" if item["wall"] == "east" else ("east" if item["wall"] == "west" else item["wall"])
		if copy.has("yaw"):
			copy["yaw"] = -float(copy["yaw"])
		decor.append(copy)
	layout.decor = decor


static func _flip_rect(rect: Rect2) -> Rect2:
	return Rect2(-rect.end.x, rect.position.y, rect.size.x, rect.size.y)


static func _flipped(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point in points:
		out.append(Vector2(-point.x, point.y))
	return out
