## The mark of the one who answers for the room («Ответственное лицо», rules §8яэ.3): the decree's sign, the
## Housekeeper's amber on a dark disc in its rim, over his health bar and through the walls; it leaps as he is named and beats at
## every blow he answers for. He is off the screen: the same mark pressed to its edge (art/edge_pointer.gd), an arrow at its
## rim toward him. Three materials of the health bars' kind (StunMark), made as the room's decree begins - a
## naming compiles nothing (engineering §11.1). No class_name: preload it.
extends Node3D

const DECREE_LOOK := preload("res://rooms/decree_look.gd")
const EDGE_POINTER := preload("res://art/edge_pointer.gd")
const ENEMY_LINE := preload("res://art/enemy_line.gd")
const DECREE := &"duty"
const BACK := Color(0.03, 0.03, 0.04)
## The disc's radius and the sign's side, metres.
const RADIUS := 0.5
const SIGN := 0.68
## The amber rim's width.
const RIM := 0.05
const SIDES := 32
## Its middle over the top of his bar (a guard's word stands between them, Guards.word_height); over a body with none.
const OVER_BAR := 0.85
const PLAIN_HEIGHT := 2.6
## Over the enemies' red line, under the hero's; its parts one over another by their order (SORT and up).
const PRIORITY := ENEMY_LINE.LINE_PRIORITY
const SORT := 100.0
## By the screen's edge: the disc's radius, the arrow's tip from its middle and the air past it, shares of the screen's
## height; the depth it is drawn at, before the room (m).
const EDGE_RADIUS := 0.036
const EDGE_REACH := 0.056
const EDGE_AIR := 0.008
const EDGE_DEPTH := 8.0
## The arrow of a disc of RADIUS: its foot and its tip from the middle, half its foot's width (m).
const ARROW_FOOT := 0.56
const ARROW_TIP := RADIUS * EDGE_REACH / EDGE_RADIUS
const ARROW_HALF := 0.2
## The leap of a naming and the beat of a blow: from this big to its size, over this long (s).
const NAMED := Vector2(2.0, 0.3)
const BEAT := Vector2(1.3, 0.16)

var _body: Actor
var _edge: EDGE_POINTER
var _arrow: MeshInstance3D
var _from: float = 1.0
var _sec: float = 1.0
var _left: float = 0.0


func _ready() -> void:
	top_level = true
	process_priority = 1  # After the camera: pressed to the edge of the frame as it is drawn.
	_edge = EDGE_POINTER.new(get_tree())
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false
	add_child(_part("Rim", _disc(RADIUS), _material(DECREE_LOOK.AMBER, null)))
	add_child(_part("Back", _disc(RADIUS - RIM), _material(BACK, null)))
	var plate := QuadMesh.new()
	plate.size = Vector2.ONE * SIGN
	add_child(_part("Sign", plate, _material(DECREE_LOOK.AMBER, DECREE_LOOK.icon(DECREE))))
	_arrow = _part("Arrow", _wedge(), _material(DECREE_LOOK.AMBER, null))
	_arrow.visible = false
	add_child(_arrow)
	for index in get_child_count():
		(get_child(index) as MeshInstance3D).sorting_offset = SORT + float(index)


## Over `body` from now on, with a leap.
func stand_over(body: Actor) -> void:
	_body = body
	visible = true
	_leap(NAMED)
	_place()


## Nobody answers.
func leave() -> void:
	_body = null
	visible = false


## A blow he answered for: one beat.
func answer() -> void:
	if visible and _left <= 0.0:
		_leap(BEAT)


func _process(delta: float) -> void:
	if not visible:
		return
	_left = maxf(_left - delta, 0.0)
	if not is_instance_valid(_body) or not _body.is_inside_tree():
		leave()
		return
	_place()


func _leap(way: Vector2) -> void:
	_from = way.x
	_sec = way.y
	_left = way.y


func _place() -> void:
	var enemy := _body as Enemy
	var height := EnemyHealthBar.top_over(enemy) + OVER_BAR if enemy != null else PLAIN_HEIGHT
	var camera := get_viewport().get_camera_3d()
	var facing := camera.global_basis.orthonormalized() if camera != null else Basis(Vector3.RIGHT, -PI * 0.25)
	var size := lerpf(1.0, _from, _left / _sec)
	var at := _body.global_position + Vector3.UP * height
	var tall := get_viewport().get_visible_rect().size.y
	var spot := _edge.place(camera, at, tall * (EDGE_REACH + EDGE_AIR)) if camera != null else EDGE_POINTER.NOWHERE
	_arrow.visible = spot != EDGE_POINTER.NOWHERE
	if _arrow.visible:
		at = camera.project_position(spot, EDGE_DEPTH)
		var per_metre := camera.unproject_position(at + facing.x).distance_to(spot)
		size *= tall * EDGE_RADIUS / (RADIUS * per_metre)
		# The screen's y goes down, the mark's up.
		_arrow.rotation.z = -(_edge.aim - spot).angle()
	global_transform = Transform3D(facing.scaled(Vector3.ONE * size), at)


static func _part(part_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return part


static func _material(color: Color, picture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.render_priority = PRIORITY
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	material.albedo_texture = picture
	return material


## The arrow in the mark's plane, its tip to +X.
static func _wedge() -> ArrayMesh:
	return _flat(PackedVector3Array([Vector3(ARROW_FOOT, ARROW_HALF, 0.0), Vector3(ARROW_TIP, 0.0, 0.0), Vector3(ARROW_FOOT, -ARROW_HALF, 0.0)]))


## A flat disc in its XY plane (+Z its face).
static func _disc(radius: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	for side in SIDES:
		for angle: float in [TAU * float(side) / SIDES, TAU * float(side + 1) / SIDES]:
			verts.append(Vector3(cos(angle), sin(angle), 0.0) * radius)
		verts.append(Vector3.ZERO)
	return _flat(verts)


## The triangles `verts` as a mesh facing +Z.
static func _flat(verts: PackedVector3Array) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.BACK)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
