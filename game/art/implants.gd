## The implants made as meshes of their own on a neighbour's body (tools/models/chip_keeper.py, deputy.py), told by their
## names on any model: «…Light» - cold neutral white lights, «…Screen» - a lit screen of its own picture, «…Glass» -
## a clear glass with lines running on it (prompt_glass.gdshader), «Holo…» - a part of him that is a hologram (holo_body.gdshader). No class_name: preload("res://art/implants.gd").
extends RefCounted

const HOLO_SHADER := preload("res://art/holo_body.gdshader")
const GLASS_SHADER := preload("res://art/prompt_glass.gdshader")
const GLASS_SUFFIX := "Glass"
const HOLO_PREFIX := "Holo"
## The hologram that keeps his own picture under its lines.
const HOLO_PICTURED := "HoloFace"
const LIGHT_SUFFIX := "Light"
const SCREEN_SUFFIX := "Screen"
## A screen's picture over its own white: lit, its shades kept.
const SCREEN_ENERGY := 1.1
## The copy of a failing part beside it while it breaks (m).
const GHOST_ASIDE := 0.11
## His half face breaks the same way, calmer: his eye and his mouth stay read.
const PICTURED_FAULT: Dictionary[StringName, Variant] = {
	&"pictured": true, &"white": 1.1, &"white_share": 0.3, &"black_share": 0.04, &"clear_solid": 0.5, &"grain_broken": 0.14, &"jump": 0.0,
	&"gone": 0.0, &"crumble": 0.02,
}
const LIGHT_COLOR := Color(1.0, 1.0, 1.0)
const LIGHT_ENERGY := 1.6

static var _light: StandardMaterial3D
static var _glass: ShaderMaterial
static var _holo: ShaderMaterial
static var _warmed: bool = false


## The lights and the holograms under `root` in their own paint, no toon and no shadow of theirs.
## How badly the signal fails is the screen glitches' setting (off: a still shape).
static func paint(root: Node3D) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if String(mesh.name).ends_with(LIGHT_SUFFIX):
			mesh.material_override = light_material()
		elif String(mesh.name).ends_with(SCREEN_SUFFIX):
			mesh.material_override = _screen(mesh)
		elif String(mesh.name).ends_with(GLASS_SUFFIX):
			mesh.material_override = glass_material()
		elif String(mesh.name).begins_with(HOLO_PREFIX):
			mesh.material_override = _pictured(mesh) if String(mesh.name) == HOLO_PICTURED else holo_material()
		else:
			continue
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func light_material() -> StandardMaterial3D:
	if _light == null:
		_light = StandardMaterial3D.new()
		_light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_light.albedo_color = LIGHT_COLOR * LIGHT_ENERGY
	return _light


## `mesh`'s own picture lit by itself, the same from any side of the room's lamps.
static func _screen(mesh: MeshInstance3D) -> StandardMaterial3D:
	var own := mesh.mesh.surface_get_material(0) as BaseMaterial3D
	var screen := StandardMaterial3D.new()
	screen.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	screen.albedo_color = LIGHT_COLOR * SCREEN_ENERGY
	if own != null:
		screen.albedo_texture = own.albedo_texture
	return screen


static func glass_material() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = GLASS_SHADER
	return _glass


static func holo_material() -> ShaderMaterial:
	if _holo == null:
		_holo = ShaderMaterial.new()
		_holo.shader = HOLO_SHADER
		var ghost := _holo.duplicate() as ShaderMaterial
		ghost.set_shader_parameter(&"ghost", GHOST_ASIDE)
		_holo.next_pass = ghost
	for each: ShaderMaterial in [_holo, _holo.next_pass]:
		each.set_shader_parameter(&"power", _power())
	return _holo


static func _power() -> float:
	return clampf(Psychosis.screen_glitch(), 0.0, 1.0)


## The hologram keeping `mesh`'s own picture under its lines.
static func _pictured(mesh: MeshInstance3D) -> ShaderMaterial:
	var own := mesh.mesh.surface_get_material(0) as BaseMaterial3D
	if own == null or own.albedo_texture == null:
		return holo_material()
	var face := ShaderMaterial.new()
	face.shader = HOLO_SHADER
	face.set_shader_parameter(&"picture", own.albedo_texture)
	for key in PICTURED_FAULT:
		face.set_shader_parameter(key, PICTURED_FAULT[key])
	face.set_shader_parameter(&"power", _power())
	return face


## Engineering §11: their shaders made once a game, each drawn a moment on a small quad at `at` (under the floor of
## a fighting room's build).
static func warm(parent: Node, at: Vector3) -> void:
	if _warmed or parent == null or not parent.is_inside_tree():
		return
	_warmed = true
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.05, 0.05)
	quad.add_uv2 = true
	for paint_of: ShaderMaterial in [holo_material(), glass_material()]:
		var shown := MeshInstance3D.new()
		shown.name = "ImplantWarm"
		shown.mesh = quad
		shown.material_override = paint_of
		shown.top_level = true
		parent.add_child(shown)
		shown.global_position = at + Vector3(0.0, -4.0, 0.0)
		parent.get_tree().create_timer(0.2, true, false, true).timeout.connect(shown.queue_free)
