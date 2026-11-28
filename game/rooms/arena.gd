## Builds the placeholder geometry of one room from a RoomLayout:
## floor, four walls and obstacle blocks, all StaticBody3D on the `world` layer.
class_name Arena
extends Node3D

const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 1.0
## The wall nearest to the camera is a low curb so it never hides the action.
const NEAR_WALL_VISUAL_HEIGHT := 0.3
const FLOOR_THICKNESS := 1.0

const COLOR_FLOOR := Color(0.11, 0.12, 0.15)
const COLOR_WALL := Color(0.19, 0.2, 0.26)
const COLOR_OBSTACLE := Color(0.24, 0.25, 0.33)
const COLOR_ACCENT_A := Color(1.0, 0.15, 0.6)
const COLOR_ACCENT_B := Color(0.1, 0.9, 1.0)

@export var layout: RoomLayout

## Pathfinding for the current layout; rebuilt by build().
var nav: RoomNav

var _geometry: Node3D


func _ready() -> void:
	if layout == null:
		layout = default_layout()
	build(layout)


## The grey test room of stage 1.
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
		Vector3(layout.size.x + t * 2.0, FLOOR_THICKNESS, layout.size.y + t * 2.0), COLOR_FLOOR)
	_add_block("WallNorth", Vector3(0.0, WALL_HEIGHT * 0.5, -half.y - t * 0.5),
		Vector3(layout.size.x + t * 2.0, WALL_HEIGHT, t), COLOR_WALL)
	_add_block("WallSouth", Vector3(0.0, WALL_HEIGHT * 0.5, half.y + t * 0.5),
		Vector3(layout.size.x + t * 2.0, WALL_HEIGHT, t), COLOR_WALL, NEAR_WALL_VISUAL_HEIGHT)
	_add_block("WallWest", Vector3(-half.x - t * 0.5, WALL_HEIGHT * 0.5, 0.0),
		Vector3(t, WALL_HEIGHT, layout.size.y), COLOR_WALL)
	_add_block("WallEast", Vector3(half.x + t * 0.5, WALL_HEIGHT * 0.5, 0.0),
		Vector3(t, WALL_HEIGHT, layout.size.y), COLOR_WALL)

	for i in layout.obstacles.size():
		var rect := layout.obstacles[i]
		var centre := rect.get_center()
		_add_block("Obstacle%d" % i, Vector3(centre.x, layout.obstacle_height * 0.5, centre.y),
			Vector3(rect.size.x, layout.obstacle_height, rect.size.y), COLOR_OBSTACLE,
			layout.obstacle_visual_height)

	if layout.halls.is_empty():
		_add_accent_light("AccentWest", Vector3(-half.x + 1.5, 2.4, -half.y + 1.5), COLOR_ACCENT_A)
		_add_accent_light("AccentEast", Vector3(half.x - 1.5, 2.4, -half.y + 1.5), COLOR_ACCENT_B)
		return
	# A big floor: every hall gets its own pair, the colours swap from hall to hall
	# so two neighbours never look the same.
	for index in layout.halls.size():
		var rect := layout.halls[index].rect
		var first := COLOR_ACCENT_A if index % 2 == 0 else COLOR_ACCENT_B
		var second := COLOR_ACCENT_B if index % 2 == 0 else COLOR_ACCENT_A
		_add_accent_light("Accent%dWest" % index,
			Vector3(rect.position.x + 1.5, 2.4, rect.position.y + 1.5), first)
		_add_accent_light("Accent%dEast" % index,
			Vector3(rect.end.x - 1.5, 2.4, rect.position.y + 1.5), second)


## Inner playable rectangle on XZ (x = world X, y = world Z).
func get_bounds() -> Rect2:
	return layout.bounds()


func get_player_spawn() -> Vector3:
	return to_global(Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))


func get_enemy_spawns() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for point in layout.enemy_spawns:
		out.append(to_global(Vector3(point.x, 0.0, point.y)))
	return out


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


func _add_accent_light(light_name: String, at: Vector3, color: Color) -> void:
	var light := OmniLight3D.new()
	light.name = light_name
	light.position = at
	light.light_color = color
	light.light_energy = 3.0
	light.omni_range = 11.0
	_geometry.add_child(light)
