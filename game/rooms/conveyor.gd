## Rules §8с.5 with §8с.12 (task 21, idea 3): the belt of the workshops - a
## strip of the floor `rect` (the room's XZ) that carries along `along`
## whatever stands on it at t2/belt_speed (4 m/s): the hero, the enemies, a
## creep thrown down on it. It hurts nobody. The hero's dash over it is a dash
## as on the floor (not carried); a body in the air (thrown) or held is not
## carried; the things lying in a room never lie on it (RoomLayout.on_machine).
## Of primitives: a flat box, rollers at its ends and slats that run along it,
## rails along its sides - the house's grey, no signal colour; §8яв.6а (task 24,
## the author's art bible): its rails yellow and black in stripes, muted, never
## glowing (the workshops' markings, ShaftLook.MARKINGS_GROUP).
class_name Conveyor
extends Node3D

const GROUP := &"conveyors"
## Its top over the floor (a body on it stands on the floor: the belt is drawn,
## not climbed), its slats' step and size, its rails.
const TOP := 0.05
const SLAT_STEP := 0.5
const SLAT_DEPTH := 0.12
const RAIL := 0.1
const ROLLER := 0.22
const COLOR_BELT := Color(0.16, 0.16, 0.17)
const COLOR_SLAT := Color(0.42, 0.42, 0.44)
const COLOR_RAIL := Color(0.34, 0.35, 0.37)
const RAIL_STRIPE := 0.5

## The strip in the room's XZ and the way it runs (a unit along x or z).
var rect: Rect2 = Rect2()
var along: Vector2 = Vector2.RIGHT

var _slats: Array[MeshInstance3D] = []
var _shift: float = 0.0


func setup(p_rect: Rect2, p_along: Vector2) -> Conveyor:
	rect = p_rect
	along = p_along.normalized() if p_along.length_squared() > 0.0001 else Vector2.RIGHT
	return self


static func speed() -> float:
	return Tiers.tuned(&"t2/belt_speed")


func _ready() -> void:
	add_to_group(GROUP)
	name = "Conveyor%d" % get_index()
	position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	_build()


## The length of the strip along its way, its width across.
func length() -> float:
	return absf(rect.size.x) if absf(along.x) > 0.5 else absf(rect.size.y)


func width() -> float:
	return absf(rect.size.y) if absf(along.x) > 0.5 else absf(rect.size.x)


## True when `world_point` stands on the strip.
func carries_at(world_point: Vector3) -> bool:
	var parent := get_parent() as Node3D
	var local := parent.to_local(world_point) if parent != null else world_point
	return rect.has_point(Vector2(local.x, local.z))


## The way it carries, in the world.
func direction() -> Vector3:
	var parent := get_parent() as Node3D
	var way := Vector3(along.x, 0.0, along.y)
	return (parent.global_basis * way).normalized() if parent != null else way


func _physics_process(delta: float) -> void:
	_shift = fposmod(_shift + speed() * delta, SLAT_STEP)
	_move_slats()
	if not is_inside_tree():
		return
	var step := direction() * speed() * delta
	for node in get_tree().get_nodes_in_group(&"player"):
		_carry(node as CharacterBody3D, step)
	for node in get_tree().get_nodes_in_group(Enemy.GROUP):
		_carry(node as CharacterBody3D, step)


## `body` on the strip goes `step` along, by its own collisions: the hero not
## while he dashes (§8с.5: a dash over it is as over the floor), an enemy not
## while thrown or held, nobody dead.
func _carry(body: CharacterBody3D, step: Vector3) -> void:
	if body == null or not body.is_inside_tree() or not carries_at(body.global_position):
		return
	if body.has_method(&"is_dashing") and body.call(&"is_dashing"):
		return
	var enemy := body as Enemy
	if enemy != null and (enemy.is_thrown() or enemy.is_held() or enemy.health == null or enemy.health.is_dead()):
		return
	var health := body.get_node_or_null(^"Health") as Health
	if health != null and health.is_dead():
		return
	body.move_and_collide(step)


func _build() -> void:
	var size := Vector3(absf(rect.size.x), TOP, absf(rect.size.y))
	add_child(_box("Belt", size, Vector3(0.0, TOP * 0.5, 0.0), COLOR_BELT))
	var across := Vector3(-along.y, 0.0, along.x)
	var way := Vector3(along.x, 0.0, along.y)
	var half_length := length() * 0.5
	var half_width := width() * 0.5
	# The rails along both sides: yellow and black stripes (§8яв.6а).
	var stripes := maxi(roundi(length() / RAIL_STRIPE), 2)
	var piece := length() / stripes
	for side: float in [-1.0, 1.0]:
		for index in stripes:
			var rail_size := way.abs() * piece + across.abs() * RAIL + Vector3(0.0, TOP + 0.06, 0.0)
			var at := way * (-half_length + (float(index) + 0.5) * piece) + across * side * (half_width - RAIL * 0.5) + Vector3(0.0, (TOP + 0.06) * 0.5, 0.0)
			var rail := _box("Rail", rail_size, at, ShaftLook.MARK_YELLOW if index % 2 == 0 else ShaftLook.MARK_BLACK)
			rail.add_to_group(ShaftLook.MARKINGS_GROUP)
			add_child(rail)
	# The rollers at its two ends, across it.
	for end: float in [-1.0, 1.0]:
		var roller := MeshInstance3D.new()
		roller.name = "Roller"
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = ROLLER * 0.5
		cylinder.bottom_radius = ROLLER * 0.5
		cylinder.height = width()
		cylinder.material = _material(COLOR_RAIL)
		roller.mesh = cylinder
		roller.position = way * end * (half_length - ROLLER * 0.5) + Vector3(0.0, ROLLER * 0.5 - 0.04, 0.0)
		# A cylinder stands along y: laid across the strip (along z for a strip
		# along x - turned about x; along x for one along z - about z).
		roller.basis = Basis(Vector3.RIGHT if absf(along.x) > 0.5 else Vector3.FORWARD, PI * 0.5)
		roller.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(roller)
	# The slats that run along it, its way told by their moving.
	var count := maxi(floori(length() / SLAT_STEP), 1)
	for index in count:
		var slat := _box("Slat", across.abs() * (width() - RAIL * 2.0 - 0.04) + way.abs() * SLAT_DEPTH + Vector3(0.0, 0.012, 0.0), Vector3.ZERO, COLOR_SLAT)
		add_child(slat)
		_slats.append(slat)
	_move_slats()


func _move_slats() -> void:
	var way := Vector3(along.x, 0.0, along.y)
	var half_length := length() * 0.5
	for index in _slats.size():
		var at := fposmod(float(index) * SLAT_STEP + _shift, length() - SLAT_DEPTH) - half_length + SLAT_DEPTH * 0.5
		_slats[index].position = way * at + Vector3(0.0, TOP + 0.006, 0.0)


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material


static func _box(box_name: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _material(color)
	var box := MeshInstance3D.new()
	box.name = box_name
	box.mesh = mesh
	box.position = at
	box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return box
