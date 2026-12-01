## The grate the Triple-Faced's concierge locks a third of the room off with
## (rules §7а: for 8 s). A wall of bars across the room: bodies, punches, throws
## and rivets stop at it (WORLD), the routes go round it (RoomLayout.blocks,
## RoomNav.open), and it goes with them when its time is out.
class_name BossGrate
extends Node3D

const GROUP := &"boss_grates"
const HEIGHT := 2.4
const BAR_EVERY := 0.35
const COLOR_BARS := Color(0.28, 0.29, 0.31)

## Its place on the floor (room space, the arena's frame).
var rect: Rect2 = Rect2()

var _left: float = 0.0
var _arena: Arena


## Call before add_child() under the room's geometry: a grate over `p_rect`
## (the room's frame) for `seconds`.
func setup(p_rect: Rect2, seconds: float) -> BossGrate:
	rect = p_rect
	_left = seconds
	return self


func _ready() -> void:
	name = "BossGrate"
	add_to_group(GROUP)
	position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(rect.size.x, HEIGHT, rect.size.y)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, HEIGHT * 0.5, 0.0)
	body.add_child(collision)
	add_child(body)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = COLOR_BARS
	metal.metallic = 0.6
	metal.roughness = 0.5
	var along_z := rect.size.y >= rect.size.x
	var length := rect.size.y if along_z else rect.size.x
	var count := maxi(roundi(length / BAR_EVERY), 2)
	var bars := MultiMesh.new()
	bars.transform_format = MultiMesh.TRANSFORM_3D
	var bar := BoxMesh.new()
	bar.size = Vector3(0.06, HEIGHT, 0.06)
	bar.material = metal
	bars.mesh = bar
	bars.instance_count = count + 2
	for i in count:
		var offset := -length * 0.5 + length * (float(i) + 0.5) / count
		var at := Vector3(0.0, HEIGHT * 0.5, offset) if along_z else Vector3(offset, HEIGHT * 0.5, 0.0)
		bars.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
	# Two rails along it, low and high.
	for j in 2:
		var scale := Vector3(1.0, 0.8 / HEIGHT, length / 0.06) if along_z else Vector3(length / 0.06, 0.8 / HEIGHT, 1.0)
		bars.set_instance_transform(count + j, Transform3D(Basis.IDENTITY.scaled(scale), Vector3(0.0, 0.4 + 1.5 * j, 0.0)))
	var drawn := MultiMeshInstance3D.new()
	drawn.name = "Bars"
	drawn.multimesh = bars
	add_child(drawn)
	_arena = get_tree().get_first_node_in_group(Enemy.ARENA_GROUP) as Arena
	if _arena != null and _arena.layout != null:
		_arena.layout.blocks.append(rect)
		_arena.nav.open(rect)


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()


func _exit_tree() -> void:
	if _arena != null and is_instance_valid(_arena) and _arena.layout != null:
		_arena.layout.blocks.erase(rect)
		if _arena.nav != null:
			_arena.nav.open(rect)


## Seconds it stands.
func left() -> float:
	return maxf(_left, 0.0)
