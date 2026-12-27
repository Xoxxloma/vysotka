## The sign of a body that takes more of everything (drum/exposed.gd): a white hook standing over its head, or a
## white-hot seam burnt across it. White is the shot's own; no red, no teal, no static. It goes out over its last
## FADE_SEC. No class_name: preload("res://drum/exposed_look.gd").
extends Node3D

enum Kind { HOOK, SEAM }

const SEAM := preload("res://drum/fx/hot_seam.gdshader")
const META := &"exposed_seam"
const SUFFIX := "Seam"
const FADE_SEC := 0.6
const WHITE := Color(1.0, 1.0, 1.0)
const RIM := Color(0.07, 0.07, 0.08)
## The hook over the head and its health bar: its middle this high over the floor, swaying a little.
const HOOK_HIGH := 2.95
const HOOK_SWAY := 0.05
const SWAY_HZ := 1.1
## A hook drawn in strokes (m): its shank, its bend, its barb; the dark rim round them.
const STROKE := 0.07
const RIM_STROKE := 0.15
const HOOK_LINE: Array[Vector2] = [
	Vector2(0.06, 0.3), Vector2(0.06, -0.06), Vector2(0.02, -0.17), Vector2(-0.08, -0.23), Vector2(-0.18, -0.19),
	Vector2(-0.23, -0.08), Vector2(-0.23, 0.05),
]
const BARB: Array[Vector2] = [Vector2(-0.23, 0.05), Vector2(-0.12, -0.05)]
const EYE: Array[Vector2] = [Vector2(-0.03, 0.3), Vector2(0.15, 0.3)]
## A body with no model of its own (a stand-in) wears the seam on a capsule.
const CAPSULE_HEIGHT := 1.9
const WARM_DEPTH := 30.0
const WARM_SEC := 0.3

static var _hook: ArrayMesh
static var _hook_material: StandardMaterial3D
static var _seam_material: ShaderMaterial
static var _warmed: bool = false

var _shells: Array[MeshInstance3D] = []
var _sign: MeshInstance3D
var _age: float = 0.0


func stand_on(body: Actor, kind: Kind) -> void:
	if kind == Kind.HOOK:
		_sign = _hook_sign()
		add_child(_sign)
		_sign.position.y = HOOK_HIGH
	else:
		_shells = _seams(body)


## `seconds` of the mark are left.
func show_left(seconds: float) -> void:
	var share := clampf(seconds / FADE_SEC, 0.0, 1.0)
	if _sign != null:
		_sign.transparency = 1.0 - share
	for shell in _shells:
		if is_instance_valid(shell):
			shell.set_instance_shader_parameter(&"left", share)


func _process(delta: float) -> void:
	if _sign != null:
		_age += delta
		_sign.position.y = HOOK_HIGH + HOOK_SWAY * sin(_age * TAU * SWAY_HZ)


## The body's shells are the model's children: they go with the sign.
func _exit_tree() -> void:
	for shell in _shells:
		if is_instance_valid(shell):
			shell.queue_free()
	_shells.clear()


func _seams(body: Actor) -> Array[MeshInstance3D]:
	var look := SkinShell.look_of(body)
	if look != null and look.has_model():
		var shells := SkinShell.over(look.model, seam_material(), META, SUFFIX)
		if not shells.is_empty():
			return shells
	var capsule := CapsuleMesh.new()
	capsule.radius = body.body_radius
	capsule.height = CAPSULE_HEIGHT
	var shell := MeshInstance3D.new()
	shell.mesh = capsule
	shell.material_override = seam_material()
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.position.y = CAPSULE_HEIGHT * 0.5
	add_child(shell)
	var out: Array[MeshInstance3D] = [shell]
	return out


static func seam_material() -> ShaderMaterial:
	if _seam_material == null:
		_seam_material = ShaderMaterial.new()
		_seam_material.shader = SEAM
	return _seam_material


static func _hook_sign() -> MeshInstance3D:
	var shown := MeshInstance3D.new()
	shown.name = "HookSign"
	shown.mesh = _hook_mesh()
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shown


## The hook flat to the camera: its dark rim, then its white over it.
static func _hook_mesh() -> ArrayMesh:
	if _hook != null:
		return _hook
	_hook_material = StandardMaterial3D.new()
	_hook_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hook_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hook_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hook_material.vertex_color_use_as_albedo = true
	_hook_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_hook_material.no_depth_test = true
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pass_of: Array in [[RIM, RIM_STROKE, 0.0], [WHITE, STROKE, 0.002]]:
		tool.set_color(pass_of[0] as Color)
		for line: Array[Vector2] in [HOOK_LINE, BARB, EYE]:
			_stroke(tool, line, (pass_of[1] as float) * 0.5, pass_of[2] as float)
	_hook = tool.commit()
	_hook.surface_set_material(0, _hook_material)
	return _hook


## `line` as a band `half` to each side, its ends and bends squared off by as much.
static func _stroke(tool: SurfaceTool, line: Array[Vector2], half: float, z: float) -> void:
	for index in line.size() - 1:
		var along := (line[index + 1] - line[index]).normalized() * half
		var aside := along.orthogonal()
		var a := line[index] - along
		var b := line[index + 1] + along
		for corner: Vector2 in [a - aside, a + aside, b + aside, a - aside, b + aside, b - aside]:
			tool.add_vertex(Vector3(corner.x, corner.y, z))


## Both signs drawn once a game under the floor.
static func warm(parent: Node) -> void:
	if _warmed or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	_warmed = true
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.global_position = Vector3.DOWN * WARM_DEPTH
	holder.add_child(_hook_sign())
	var ball := MeshInstance3D.new()
	ball.mesh = SphereMesh.new()
	ball.material_override = seam_material()
	holder.add_child(ball)
	holder.create_tween().tween_callback(holder.queue_free).set_delay(WARM_SEC)
