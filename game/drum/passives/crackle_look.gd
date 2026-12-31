## Small lightning running over a thing (rules §8яяг): short broken lines round a body or a fist, drawn anew every
## TICK_SEC, facing the camera. On an enemy (over()) it goes as his stun does; on a fist its owner frees it. No class_name:
## preload("res://drum/passives/crackle_look.gd").
extends MeshInstance3D

const SELF := preload("res://drum/passives/crackle_look.gd")
const NODE_NAME := "FxCrackle"
const TICK_SEC := 0.05
## A line's pieces; how far each strays, a share of the radius.
const PIECES := 5
const STRAY := 0.55
## The body's lines: how many, out of its radius so far, from the floor up to here, their width (m).
const BODY_LINES := 4
const BODY_OUT := 0.12
const BODY_TOP := 1.75
const BODY_WIDTH := 0.05
## The dark rim under a line: white alone is lost on a light floor.
const RIM := Color(0.02, 0.02, 0.03, 0.8)

var lines: int = BODY_LINES
var radius: float = 0.5
var top: float = BODY_TOP
var width: float = BODY_WIDTH
## The rim's width past the line, metres on each side; 0 - none.
var rim: float = 0.0
var color: Color = ChamberFx.SPARK
## The enemy it runs over while he is stunned, this many seconds at most; null - its owner's own thing.
var _body: Enemy
var _left: float = 0.0
var _tick_left: float = 0.0
var _lines_mesh := ImmediateMesh.new()

static var _material: StandardMaterial3D


## Over `body` while he is stunned, `seconds` at most; one already on him runs on for as long.
static func over(body: Enemy, seconds: float) -> void:
	var on := body.get_node_or_null(NODE_NAME) as SELF
	if on == null:
		on = SELF.new()
		on.name = NODE_NAME
		body.add_child(on)
	on.run_over(body, seconds)


## It runs over `body` it hangs on from now, `seconds` at most.
func run_over(body: Enemy, seconds: float) -> void:
	_body = body
	radius = body.body_radius + BODY_OUT
	_left = maxf(_left, seconds)


func _init() -> void:
	mesh = _lines_mesh
	material_override = material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


## One for all (engineering §11.1): the line's colour is its vertices'.
static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.vertex_color_use_as_albedo = true
	return _material


func _process(delta: float) -> void:
	if _body != null:
		_left -= delta
		if _left <= 0.0 or not _body.is_stunned():
			queue_free()
			return
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left = TICK_SEC
		_draw()


func _draw() -> void:
	_lines_mesh.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var view := global_basis.inverse() * camera.global_basis.z
	var run: Array[PackedVector3Array] = []
	for line in lines:
		run.append(_line(line))
	_lines_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if rim > 0.0:
		for points in run:
			_ribbon(points, view, width + rim * 2.0, RIM)
	for points in run:
		_ribbon(points, view, width, color)
	_lines_mesh.surface_end()


## A line's points; each line begins in its own part of the circle, so that so many of them are seen apart.
func _line(index: int) -> PackedVector3Array:
	var angle := (index + randf()) / lines * TAU
	var height := randf_range(0.1, 0.8) * top
	var points := PackedVector3Array([_spot(angle, height)])
	for piece in PIECES:
		angle += randf_range(0.15, 0.6)
		height = clampf(height + randf_range(-0.2, 0.2) * top, 0.0, top)
		points.append(_spot(angle, height))
	return points


## A point near the thing's side at `angle`, `height` up.
func _spot(angle: float, height: float) -> Vector3:
	var out := radius * (1.0 + randf_range(-STRAY, STRAY) * 0.5)
	return Vector3(cos(angle) * out, height, sin(angle) * out)


func _ribbon(points: PackedVector3Array, view: Vector3, wide: float, tint: Color) -> void:
	for index in points.size() - 1:
		var from := points[index]
		var to := points[index + 1]
		var side := (to - from).cross(view).normalized() * wide * 0.5
		for corner: Vector3 in [from + side, from - side, to - side, from + side, to - side, to + side]:
			_lines_mesh.surface_set_color(tint)
			_lines_mesh.surface_add_vertex(corner)
