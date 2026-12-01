## A phantom of psychosis (rules §8в.12): a real enemy - it strikes, takes
## damage, dies and counts in its wave - whose body glows violet (psychosis'
## colour) round its red spot, eyes and outline, which stay an enemy's. Through
## a breakdown (PsychosisLoop.breaking) it does not glow: as the real ones.
##
## The glow is a rim over the model itself: each of its meshes drawn once more,
## skinned to the same skeleton, adding violet brightest at the edges; a light
## on the floor round it. A creep with no model (no art) wears a shell over its
## capsule instead. It rides under the enemy of phantom_creep.tscn and
## phantom_shooter.tscn (the creep's and the shooter's scenes, this node more),
## so the waves and the boss's whistle bring it as a scene of theirs.
class_name Phantom
extends Node3D

## On the enemy: it is a phantom (is_phantom).
const META := &"phantom"
## On a mesh of the rim: none of the model's own.
const RIM_META := &"phantom_rim"
const GROUP := &"phantoms"
const SCENE_CREEP := "res://enemies/phantom_creep.tscn"
const SCENE_SHOOTER := "res://enemies/phantom_shooter.tscn"
## Frames to wait for the model before the capsule's shell stands in.
const MODEL_WAIT_FRAMES := 20
const SHELL_GROW := 0.06
const SHELL_HEIGHT := 1.9
const SHELL_Y := 0.95
const LIGHT_Y := 1.0
const LIGHT_RANGE := 1.6
const LIGHT_ENERGY := 0.45
const SHADER_CODE := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 glow : source_color = vec4(0.66, 0.36, 1.0, 1.0);
uniform float fill = 0.12;
uniform float edge = 1.4;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = glow.rgb * (fill + rim * edge);
}
"""

static var _shader: Shader

var _material: ShaderMaterial
var _rims: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _glowing: bool = true
var _dead: bool = false
var _waited: int = 0


## True for an enemy that is a phantom.
static func is_phantom(enemy: Node) -> bool:
	return enemy != null and enemy.has_meta(META)


## The scene of a phantom: the shooter's (`shooter`) or the creep's.
static func scene(shooter: bool) -> PackedScene:
	return load(SCENE_SHOOTER if shooter else SCENE_CREEP) as PackedScene


func _enter_tree() -> void:
	var enemy := get_parent()
	if enemy != null:
		enemy.set_meta(META, true)
	add_to_group(GROUP)


func _ready() -> void:
	name = "Phantom"
	_material = ShaderMaterial.new()
	_material.shader = _glow_shader()
	_material.set_shader_parameter(&"glow", Palette.GLITCH)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.light_color = Palette.GLITCH
	_light.omni_range = LIGHT_RANGE
	_light.light_energy = LIGHT_ENERGY
	_light.shadow_enabled = false
	_light.position = Vector3(0.0, LIGHT_Y, 0.0)
	add_child(_light)
	var health := get_parent().get_node_or_null(^"Health") as Health if get_parent() != null else null
	if health != null:
		health.died.connect(_on_died)
	_dress()


func _process(_delta: float) -> void:
	if _rims.is_empty() and _waited < MODEL_WAIT_FRAMES:
		_waited += 1
		_dress()
		if _rims.is_empty() and _waited >= MODEL_WAIT_FRAMES:
			_add_shell()
	_show(not _dead and not PsychosisLoop.breaking(get_tree()))


## True while its body glows (alive, not in a breakdown).
func is_glowing() -> bool:
	return _glowing


## The meshes of its glow (the model's rims, or the capsule's shell).
func rims() -> Array[MeshInstance3D]:
	return _rims.filter(func(rim: MeshInstance3D) -> bool: return is_instance_valid(rim))


## The model's meshes drawn once more in the glow, each beside its own.
func _dress() -> void:
	var look := _look()
	if look == null or not look.has_model():
		return
	for node in look.model.find_children("*", "MeshInstance3D", true, false):
		var source := node as MeshInstance3D
		if source.mesh == null or source.has_meta(RIM_META) or source.get_parent() == null:
			continue
		var rim := MeshInstance3D.new()
		rim.name = "%sPhantomRim" % source.name
		rim.set_meta(RIM_META, true)
		rim.mesh = source.mesh
		rim.skin = source.skin
		rim.layers = source.layers
		rim.custom_aabb = source.custom_aabb
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rim.material_override = _material
		source.get_parent().add_child(rim)
		rim.transform = source.transform
		var bones := source.get_node_or_null(source.skeleton)
		rim.skeleton = rim.get_path_to(bones) if bones != null else NodePath()
		_rims.append(rim)


## No model: a shell over the capsule.
func _add_shell() -> void:
	var radius := 0.4
	var enemy := get_parent() as Enemy
	if enemy != null:
		radius = enemy.body_radius
	var capsule := CapsuleMesh.new()
	capsule.radius = radius + SHELL_GROW
	capsule.height = SHELL_HEIGHT
	var shell := MeshInstance3D.new()
	shell.name = "Shell"
	shell.set_meta(RIM_META, true)
	shell.mesh = capsule
	shell.material_override = _material
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.position = Vector3(0.0, SHELL_Y, 0.0)
	add_child(shell)
	_rims.append(shell)


## The look of the enemy (CharacterVisual), null without one.
func _look() -> CharacterVisual:
	var enemy := get_parent()
	if enemy == null:
		return null
	for node in enemy.find_children("*", "Node3D", true, false):
		if node is CharacterVisual:
			return node as CharacterVisual
	return null


func _show(on: bool) -> void:
	_glowing = on
	for rim in _rims:
		if not is_instance_valid(rim):
			continue
		rim.visible = on
		# The toon switch (F-key) dresses every mesh of a model: the rim keeps its own.
		if rim.material_override != _material:
			rim.material_override = _material
	if _light != null:
		_light.visible = on


func _on_died(_hit: HitInfo) -> void:
	_dead = true
	_show(false)


static func _glow_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	return _shader
