## Builds the placeholder geometry of one room from a RoomLayout: floor, four
## walls and obstacle blocks, all StaticBody3D on the `world` layer, and the open
## lift shaft: a black pit with a white-and-black edge (gold is ours: the allies') and a body on the `rail`
## layer, which holds the player always and an enemy while it walks by itself.
class_name Arena
extends Node3D

const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 1.0
## The wall nearest to the camera is a low curb so it never hides the action.
const NEAR_WALL_VISUAL_HEIGHT := 0.3
const FLOOR_THICKNESS := 1.0
## Rules §2.13 (QA's soak, 11 Dec): a point is open floor while the hero's middle
## is this far off every body of the room (a thing a dash went through, a wall):
## his body's radius (Player.BODY_RADIUS 0.4) and a hair - his body in none of
## them (QA: at 0.3 it went 0.1 m into a machine, and by a wall the push may go in).
const OPEN_FLOOR_MARGIN := 0.42
## Off the room's walls less: he stands against one (his body's radius, a hair
## of the physics' give) - past its line he is in it (the gallery's -8.2).
const OPEN_WALL_MARGIN := 0.38
## The camera's room reaches this far past a near wall with a drop along it.
const NEAR_DROP_VIEW := 3.0

## Cold grey-blue, lighter than every character by at least a tone (art bible, section 2).
const COLOR_FLOOR := Palette.FLOOR
const COLOR_WALL := Palette.WALL
const COLOR_OBSTACLE := Palette.OBSTACLE
## The two lamps at the far wall: cold light, no colour of a signal.
const COLOR_LAMP := Palette.LAMP
const COLOR_SHAFT := Color(0.0, 0.0, 0.0)
const COLOR_RAIL_WHITE := Color(0.95, 0.95, 0.95)
const COLOR_RAIL_BLACK := Color(0.03, 0.03, 0.03)
## The room is in this group: enemies ask it where the shaft is.
const GROUP := &"arena"
## The edge of the shaft: its width, its height and the length of one stripe.
const RAIL_WIDTH := 0.25
const RAIL_VISUAL_HEIGHT := 0.12
const RAIL_STRIPE := 0.5
const SHAFT_LIFT := 0.02
## The door by path, loaded once a process: door.gd -> player.gd -> this file, and a preload on that
## cycle is an empty scene if the door loads first (tools/scene_cycles.py).
const DOOR_PATH := "res://rooms/door.tscn"
static var _door_scene: PackedScene
const WALL_HOLES := preload("res://rooms/wall_holes.gd")
## Rules §8б.19 (47.4): the walls a doorway is cut through - its inward normal: [the
## wall, its turn from the wall's own frame (WALL_HOLES), along the wall by x or by -y/+y].
const CUT_WALLS: Dictionary[Vector2, Array] = {
	Vector2(0.0, 1.0): [&"WallNorth", 0.0, Vector2(1.0, 0.0)],
	Vector2(1.0, 0.0): [&"WallWest", PI * 0.5, Vector2(0.0, -1.0)],
	Vector2(-1.0, 0.0): [&"WallEast", -PI * 0.5, Vector2(0.0, 1.0)],
}

@export var layout: RoomLayout

## Pathfinding for the current layout; rebuilt by build().
var nav: RoomNav

var _geometry: Node3D
var _doors: Array[Door] = []
## The door places whose doorways are cut through the wall (_cut_doorways).
var _through: Array[Vector2] = []


func _ready() -> void:
	add_to_group(GROUP)
	if layout == null:
		layout = default_layout()
	build(layout)


## The grey test room: what the playground uses.
static func default_layout() -> RoomLayout:
	var room := RoomLayout.new()
	room.id = &"test_room"
	room.size = Vector2(24.0, 14.0)
	room.obstacles = [
		Rect2(-7.0, -2.5, 2.0, 2.0),
		Rect2(5.0, -2.5, 2.0, 2.0),
	]
	room.player_spawn = Vector2(0.0, 4.5)
	room.enemy_spawns = PackedVector2Array([
		Vector2(-4.0, -3.5), Vector2(0.0, -4.5), Vector2(4.0, -3.5),
	])
	return room


func build(new_layout: RoomLayout) -> void:
	layout = new_layout
	# Whole again: what broke stays broken only till the room ends (task 5 §3).
	layout.broken = []
	nav = RoomNav.new(layout)
	if _geometry != null:
		remove_child(_geometry)
		_geometry.queue_free()
	_geometry = Node3D.new()
	_geometry.name = "Geometry"
	add_child(_geometry)

	var half := layout.size * 0.5
	var t := WALL_THICKNESS
	_add_block("Floor", Vector3(0.0, -FLOOR_THICKNESS * 0.5, 0.0),
		Vector3(layout.size.x + t * 2.0, FLOOR_THICKNESS, layout.size.y + t * 2.0),
		COLOR_FLOOR)
	_add_block("WallNorth", Vector3(0.0, WALL_HEIGHT * 0.5, -half.y - t * 0.5),
		Vector3(layout.size.x + t * 2.0, WALL_HEIGHT, t), COLOR_WALL)
	_add_block("WallSouth", Vector3(0.0, WALL_HEIGHT * 0.5, half.y + t * 0.5),
		Vector3(layout.size.x + t * 2.0, WALL_HEIGHT, t), COLOR_WALL, NEAR_WALL_VISUAL_HEIGHT)
	_add_block("WallWest", Vector3(-half.x - t * 0.5, WALL_HEIGHT * 0.5, 0.0),
		Vector3(t, WALL_HEIGHT, layout.size.y), COLOR_WALL)
	_add_block("WallEast", Vector3(half.x + t * 0.5, WALL_HEIGHT * 0.5, 0.0),
		Vector3(t, WALL_HEIGHT, layout.size.y), COLOR_WALL)
	_cut_doorways()

	for i in layout.obstacles.size():
		var rect := layout.obstacles[i]
		var centre := rect.get_center()
		_add_block("Obstacle%d" % i, Vector3(centre.x, layout.obstacle_height * 0.5, centre.y),
			Vector3(rect.size.x, layout.obstacle_height, rect.size.y), COLOR_OBSTACLE)

	if layout.has_shaft():
		_add_shaft(layout.shaft)
	for i in layout.hero_walls.size():
		_add_hero_wall("HeroWall%d" % i, layout.hero_walls[i])
	_doors.clear()
	for point in layout.doors:
		_add_door(point)

	_add_accent_light("AccentWest", Vector3(-half.x + 1.5, 2.4, -half.y + 1.5), COLOR_LAMP)
	_add_accent_light("AccentEast", Vector3(half.x - 1.5, 2.4, -half.y + 1.5), COLOR_LAMP)
	# The switchboards, pipes and chute hatches of the room (task 2, A2.2).
	EnvTargets.build(self, _geometry)
	# The ways in from the world (rules §8, A4).
	EntryPoints.build(self, _geometry)
	# Task 105.11: tier 4's own rooms' hazards (the footlights, the chandeliers).
	PalaceRooms.build(self, _geometry)
	# Rules §8ф (task 21): the roof's own nodes.
	if layout.id == RoofRoom.ID:
		RoofRoom.build(_geometry)
	# Rules §8яе.1: the studio's stage, stands, cameras and boards.
	if layout.id == StudioRoom.ID:
		StudioRoom.build(_geometry)
	# The look of the art bible over what was just built (D-037); grey without the art.
	RoomLook.dress(self)
	# The things that break (task 5 §3, game-developer): over their looks.
	Breakables.build(self)


## The doors of this room, closed until somebody opens them, in the order of RoomLayout.doors.
func get_doors() -> Array[Door]:
	return _doors.duplicate()


## True when `world_point` is over the open lift shaft of this room.
## The ways in from the world (rules §8, A4), in the order of the layout: each
## {at: Vector3, the floor point where an enemy comes out; inward: Vector3, flat;
## wall: &"north"/&"south"/&"east"/&"west"; kind: &"door"/&"vent"/&"chute"/&"front"}.
func entry_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in EntryPoints.of(self):
		out.append(entry.as_entry())
	return out


## The `index`-th way in lights up and sounds for `seconds`: an enemy is coming.
func announce_entry(index: int, seconds: float) -> void:
	var entries := EntryPoints.of(self)
	if index >= 0 and index < entries.size():
		entries[index].announce(seconds)


func shaft_at(world_point: Vector3) -> bool:
	if layout == null or not layout.has_shaft():
		return false
	var local := to_local(world_point)
	return layout.shaft.has_point(Vector2(local.x, local.z))


## Where the hero goes back to off a pit's edge (Player): `safe` (his last point
## clear of every pit) while it is still clear of them by `radius`; once a pit
## opened there since (31.11e, the critic's T0: a «Капремонт» section fell under
## it, each fall put him back over the pit, 276 644 times) the open floor nearest
## it by the nav; the spawn with no safe point (INF). §2.13 (QA's soak, 11 Dec):
## nor in a body - a dash through a thing at a pit's edge wrote its point inside
## it, the fall put him there and the push out wedged him in the wall (the
## gallery's landing) - the open floor nearest it then too.
func safe_back(safe: Vector3, radius: float) -> Vector3:
	var shut := false
	if safe != Vector3.INF:
		shut = over_pit(safe, radius) or not open_floor(safe)
	if safe == Vector3.INF or (nav == null and shut):
		var spawn := to_global(Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
		return Vector3(spawn.x, 0.0, spawn.z)
	if shut:
		var open := nav.nearest_open(Vector2(safe.x, safe.z))
		return Vector3(open.x, 0.0, open.y)
	return Vector3(safe.x, 0.0, safe.z)


## Rules §2.13: true when `world_point` is on the room's open floor - the hero's
## body in none of its things by OPEN_FLOOR_MARGIN (a thing a dash goes through, a
## column; a broken thing none), not past its walls (OPEN_WALL_MARGIN). The
## hero's safe point only there (Player).
func open_floor(world_point: Vector3) -> bool:
	if layout == null:
		return true
	var local := to_local(world_point)
	var at := Vector2(local.x, local.z)
	if not layout.bounds().grow(-OPEN_WALL_MARGIN).has_point(at):
		return false
	for index in layout.obstacles.size():
		if layout.obstacles[index].grow(OPEN_FLOOR_MARGIN).has_point(at) and not layout.is_broken(index):
			return false
	return true


## True when `world_point` is over a pit of the room (the shaft, a chute
## hatch, the gallery's edge and pits), or within `margin` of one.
func over_pit(world_point: Vector3, margin: float = 0.0) -> bool:
	if layout == null:
		return false
	var local := to_local(world_point)
	var at := Vector2(local.x, local.z)
	if layout.has_shaft() and layout.shaft.grow(margin).has_point(at):
		return true
	for rect in layout.hatches:
		if rect.grow(margin).has_point(at):
			return true
	for rect in layout.drops:
		if rect.grow(margin).has_point(at):
			return true
	return false


## True when `world_point` is over a drop of the room (the gallery's edge, a pit).
func drop_at(world_point: Vector3) -> bool:
	if layout == null:
		return false
	var local := to_local(world_point)
	for rect in layout.drops:
		if rect.has_point(Vector2(local.x, local.z)):
			return true
	return false


## The shaft of this room in world coordinates (x = world X, y = world Z); no area when there is none.
func get_shaft() -> Rect2:
	if layout == null or not layout.has_shaft():
		return Rect2()
	var corner := to_global(Vector3(layout.shaft.position.x, 0.0, layout.shaft.position.y))
	return Rect2(Vector2(corner.x, corner.z), layout.shaft.size)


## Inner playable rectangle on XZ (x = world X, y = world Z).
func get_bounds() -> Rect2:
	return layout.bounds()


## What the camera may show of the room (Stage.camera_bounds() of it): the room,
## and NEAR_DROP_VIEW more past its near wall when a drop runs along that wall
## (the gallery's edge): with the hero at the edge, the strip of it and he stay
## above the panel of the interface at the bottom (the lead, after 8e2385e).
func get_view_bounds() -> Rect2:
	var room := get_bounds()
	for drop in layout.drops:
		if drop.end.y >= room.end.y - 0.01:
			room.size.y += NEAR_DROP_VIEW
			break
	return room


func get_player_spawn() -> Vector3:
	return to_global(Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))


func get_enemy_spawns() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for point in layout.enemy_spawns:
		out.append(to_global(Vector3(point.x, 0.0, point.y)))
	return out


## Task 5 §3: the `index`-th obstacle broken (game-developer's Breakables calls
## it as it breaks): its body leaves WORLD (bodies, punches, throws, a charge and
## rivets go through), the routes go over it, Events.obstacle_broken. Once: again,
## nothing; a bearing one (RoomLayout.BREAK_BEARING) never breaks.
func break_obstacle(index: int) -> void:
	if layout == null or index < 0 or index >= layout.obstacles.size():
		return
	if layout.is_broken(index) or layout.obstacle_break(index) == RoomLayout.BREAK_BEARING:
		return
	layout.set_broken(index)
	var body := _geometry.get_node_or_null(NodePath("Obstacle%d" % index)) as CollisionObject3D
	if body != null:
		body.collision_layer = 0
	nav.open(layout.obstacles[index])
	Events.obstacle_broken.emit(index, layout.obstacle_break(index))


## `visual_height` < 0 draws the full collision box; otherwise the mesh is a curb of that height.
func _add_block(
	block_name: String, centre: Vector3, size: Vector3, color: Color, visual_height: float = -1.0
) -> void:
	var body := StaticBody3D.new()
	body.name = block_name
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = centre
	_geometry.add_child(body)

	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

	var mesh := BoxMesh.new()
	var mesh_instance := MeshInstance3D.new()
	if visual_height < 0.0:
		mesh.size = size
	else:
		mesh.size = Vector3(size.x, visual_height, size.z)
		mesh_instance.position.y = -size.y * 0.5 + visual_height * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	mesh.material = material
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)


## Rules §8б.19 (task 47.4, the author: «двери… просто чёрные дыры»): a room whose
## doors are a flat's (RoomLayout.EXIT_DOOR) has its doorways cut through the look
## of its far and side walls - an open door shows the way beyond it (DoorLook); the
## walls' bodies stay whole. The near wall is a curb: nothing to cut.
func _cut_doorways() -> void:
	_through.clear()
	if layout.exit_look != RoomLayout.EXIT_DOOR:
		return
	for normal: Vector2 in CUT_WALLS:
		var holes: Array[Vector2] = []
		for point in layout.doors:
			if layout.inward_normal(point).is_equal_approx(normal):
				holes.append(Vector2(point.dot(CUT_WALLS[normal][2]), Door.WIDTH))
				_through.append(point)
		var wall := _geometry.get_node_or_null(NodePath(String(CUT_WALLS[normal][0])))
		if holes.is_empty() or wall == null:
			continue
		var size := ((wall.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
		var shown := wall.get_child(1) as MeshInstance3D
		var material := (shown.mesh as BoxMesh).material
		var along_x := is_zero_approx(CUT_WALLS[normal][1])
		shown.mesh = WALL_HOLES.mesh(size if along_x else Vector3(size.z, size.y, size.x), holes, Door.HEIGHT)
		shown.mesh.surface_set_material(0, material)
		shown.rotation.y = CUT_WALLS[normal][1]


## A closed door on the inner face of the wall under `point`, looking into the room.
func _add_door(point: Vector2) -> void:
	var normal := layout.inward_normal(point)
	if normal == Vector2.ZERO:
		push_error("Arena: the door place %s of `%s` is not on a wall" % [point, layout.id])
		return
	if _door_scene == null:
		_door_scene = load(DOOR_PATH) as PackedScene
	var door: Door = _door_scene.instantiate()
	# §8яп.2: the room's own sign for this door (EventRoom's), before its _ready builds it.
	var signs: Array = layout.get_meta(Door.SIGNS_META, [])
	if _doors.size() < signs.size():
		door.sign_spot = signs[_doors.size()][0]
		door.sign_width = signs[_doors.size()][1]
		door.sign_font = signs[_doors.size()][2]
	door.name = "Door%d" % _doors.size()
	door.through = _through.has(point)
	door.position = Vector3(point.x, 0.0, point.y)
	# Its +Z looks into the room.
	door.rotation.y = atan2(normal.x, normal.y)
	_geometry.add_child(door)
	_doors.append(door)


## The pit, its striped edge and the body that keeps walkers out.
## Rules §8ф.2: a wall the hero alone bumps into (Layers.EDGE), unseen.
func _add_hero_wall(wall_name: String, rect: Rect2) -> void:
	var body := StaticBody3D.new()
	body.name = wall_name
	body.collision_layer = Layers.EDGE
	body.collision_mask = 0
	var centre := rect.get_center()
	body.position = Vector3(centre.x, WALL_HEIGHT * 0.5, centre.y)
	_geometry.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, WALL_HEIGHT, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)


func _add_shaft(rect: Rect2) -> void:
	var centre := rect.get_center()
	var body := StaticBody3D.new()
	body.name = "Shaft"
	body.collision_layer = Layers.RAIL
	body.collision_mask = 0
	body.position = Vector3(centre.x, WALL_HEIGHT * 0.5, centre.y)
	_geometry.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, WALL_HEIGHT, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)

	var pit_mesh := PlaneMesh.new()
	pit_mesh.size = rect.size
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = COLOR_SHAFT
	pit_mesh.material = black
	var pit := MeshInstance3D.new()
	pit.name = "Pit"
	pit.mesh = pit_mesh
	pit.position = Vector3(0.0, -WALL_HEIGHT * 0.5 + SHAFT_LIFT, 0.0)
	body.add_child(pit)

	# Stripes along the four sides, white and black in turn.
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = COLOR_RAIL_WHITE
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = COLOR_RAIL_BLACK
	var rail := Node3D.new()
	rail.name = "Rail"
	rail.position = Vector3(0.0, -WALL_HEIGHT * 0.5, 0.0)
	body.add_child(rail)
	var half := rect.size * 0.5
	var count_x := maxi(roundi(rect.size.x / RAIL_STRIPE), 1)
	var count_z := maxi(roundi(rect.size.y / RAIL_STRIPE), 1)
	for side: float in [-1.0, 1.0]:
		for i in count_x:
			var stripe := BoxMesh.new()
			stripe.size = Vector3(rect.size.x / count_x, RAIL_VISUAL_HEIGHT, RAIL_WIDTH)
			stripe.material = white if i % 2 == 0 else dark
			var piece := MeshInstance3D.new()
			piece.mesh = stripe
			piece.position = Vector3(-half.x + (float(i) + 0.5) * rect.size.x / count_x, RAIL_VISUAL_HEIGHT * 0.5, side * (half.y - RAIL_WIDTH * 0.5))
			rail.add_child(piece)
		for i in count_z:
			var stripe := BoxMesh.new()
			stripe.size = Vector3(RAIL_WIDTH, RAIL_VISUAL_HEIGHT, rect.size.y / count_z)
			stripe.material = dark if i % 2 == 0 else white
			var piece := MeshInstance3D.new()
			piece.mesh = stripe
			piece.position = Vector3(side * (half.x - RAIL_WIDTH * 0.5), RAIL_VISUAL_HEIGHT * 0.5, -half.y + (float(i) + 0.5) * rect.size.y / count_z)
			rail.add_child(piece)


func _add_accent_light(light_name: String, at: Vector3, color: Color) -> void:
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = at
	light.light_color = color
	light.light_energy = 1.6
	light.omni_range = 11.0
	_geometry.add_child(light)
