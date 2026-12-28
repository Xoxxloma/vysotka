## Builds the placeholder geometry of one room from a RoomLayout: floor, walls and obstacle blocks on the
## `world` layer, doors, ways in, pits and the open lift shaft (a black pit with a white-and-black edge, gold
## is the allies', and a `rail` body that holds the player always and an enemy while it walks by itself).
## The frame it builds on - metrics, layout, routes, the questions to the room - is ArenaFrame (§1.1 sublayers).
class_name Arena
extends ArenaFrame

## The room that stood is about to be rebuilt into another: what was left in it by others goes now.
signal rebuilding

## Cold grey-blue, lighter than every character by at least a tone (art bible, section 2).
const COLOR_FLOOR := Palette.FLOOR
const COLOR_WALL := Palette.WALL
const COLOR_OBSTACLE := Palette.OBSTACLE
## The two lamps at the far wall: cold light, no colour of a signal.
const COLOR_LAMP := Palette.LAMP
const COLOR_SHAFT := Color(0.0, 0.0, 0.0)
## The edge of the shaft: its width and its height (the stripe's length: ArenaFrame.RAIL_STRIPE).
const RAIL_WIDTH := 0.25
const RAIL_VISUAL_HEIGHT := 0.12
const SHAFT_LIFT := 0.02
## The door by path, loaded once a process: door.gd -> player.gd -> this file, and a preload on that
## cycle is an empty scene if the door loads first (tools/scene_cycles.py).
const DOOR_PATH := "res://rooms/door.tscn"
static var _door_scene: PackedScene
const WALL_HOLES := preload("res://rooms/wall_holes.gd")
## §8б.19: the walls a doorway is cut through, by its inward normal: [the wall, its turn from the wall's own
## frame (WALL_HOLES), along the wall by x or by -y/+y].
const CUT_WALLS: Dictionary[Vector2, Array] = {
	Vector2(0.0, 1.0): [&"WallNorth", 0.0, Vector2(1.0, 0.0)],
	Vector2(1.0, 0.0): [&"WallWest", PI * 0.5, Vector2(0.0, -1.0)],
	Vector2(-1.0, 0.0): [&"WallEast", -PI * 0.5, Vector2(0.0, 1.0)],
}

var _doors: Array[Door] = []
## The door places whose doorways are cut through the wall (_cut_doorways).
var _through: Array[Vector2] = []


func _ready() -> void:
	add_to_group(Groups.ARENA)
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
	rebuilding.emit()
	layout = new_layout
	# Whole again: what broke stays broken only till the room ends.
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
	# The switchboards, pipes and chute hatches of the room.
	EnvTargets.build(self, _geometry)
	# The ways in from the world (§8). Tier 2's are workshops' doors (its ducts' keep theirs); a tier's dress may
	# have them clean too (tier4.md §1.0: no worn iron in the palace).
	EntryPoint.build_all(self, _geometry, RoomLook.enabled and (not ClassicPlan.door_text(layout, 0).is_empty() or TierDress.of(layout).clean_ways_in()))
	# The room's things that are nodes of their own, by kind (RoomLayout.things, RoomThings): the auditorium's
	# footlights and chandeliers, the roof's gap, the studio's stage.
	RoomThings.build(layout, _geometry)
	# The look of the art bible over what was just built; grey without the art.
	RoomLook.dress(self, get_doors())
	# The things that break: over their looks.
	Breakables.build(self)


## What lies in the room now and goes with it: the room's own node, built anew each room; the arena while none is built.
func room_node() -> Node3D:
	return _geometry if _geometry != null else self


## The doors of this room, closed until somebody opens them, in the order of RoomLayout.doors.
func get_doors() -> Array[Door]:
	return _doors.duplicate()


## The ways in from the world (§8), in the order of the layout: each
## {at: Vector3, the floor point where an enemy comes out; inward: Vector3, flat;
## wall: &"north"/&"south"/&"east"/&"west"; kind: &"door"/&"vent"/&"chute"/&"front"}.
func entry_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in EntryPoint.all_of(self):
		out.append(entry.as_entry())
	return out


## The `index`-th way in lights up and sounds for `seconds`: an enemy is coming.
func announce_entry(index: int, seconds: float) -> void:
	var entries := EntryPoint.all_of(self)
	if index >= 0 and index < entries.size():
		entries[index].announce(seconds)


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


## §8б.19: a room whose doors are a flat's (RoomLayout.EXIT_DOOR) has its doorways cut through the look of its
## far and side walls, so an open door shows the way beyond (DoorLook); the bodies stay whole, the near wall
## is a curb.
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
	if layout.exit_look == RoomLayout.EXIT_ENTRANCE:
		door.opening = RoomLayout.ENTRY_SIZES[RoomLayout.ENTRY_DOOR].x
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
