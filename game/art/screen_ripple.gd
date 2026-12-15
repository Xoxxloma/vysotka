## A screen of a room (the Housekeeper's terminal, a notice screen - a kit's
## thing with a screen) at the hero's glitch: art bible §2, «во время сбоя у
## героя мониторы комнаты на мгновение идут фиолетовой рябью». Put under the
## thing: it is one of NeonGlow.SCREENS_GROUP, and on the one signal of the
## hero's glitch (Events.drum_fired with Drum.OUT_GLITCH) every mesh of its
## parent wears a ripple of static (task 57; was violet) over its own look for NeonGlow.HERO_GLITCH_SEC,
## then its own overlay again. The kits are scenes with no script of their own:
## this node is all a screen needs (game-developer2's kits, task 12).
class_name ScreenRipple
extends Node

const STATIC := preload("res://art/static_look.gd")
const RIPPLE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 color : source_color = vec4(0.9, 0.93, 0.98, 1.0);
""" + STATIC.GLSL + """
void fragment() {
	float scan = step(0.5, fract(FRAGCOORD.y / 3.0 + TIME * 20.0));
	float wave = 0.5 + 0.5 * sin(FRAGCOORD.y * 0.08 + TIME * 40.0);
	float grain = static_world(static_grain(FRAGCOORD.xy * (900.0 / VIEWPORT_SIZE.y) / 2.0, TIME, 1.0), 1.0);
	ALBEDO = color.rgb * grain * (0.4 + 1.4 * scan * wave);
	ALPHA = 0.85;
}
"""

static var _material: ShaderMaterial

var _left: float = 0.0
## The meshes in the ripple and the overlays they wore before it.
var _worn: Dictionary = {}


func _ready() -> void:
	add_to_group(NeonGlow.SCREENS_GROUP)
	Events.drum_fired.connect(_on_drum_fired)
	set_process(false)


## The hero's glitch: the ripple over the parent's meshes now.
func hero_glitch() -> void:
	var parent := get_parent()
	if parent == null:
		return
	if _left <= 0.0:
		var meshes := parent.find_children("*", "MeshInstance3D", true, false)
		if parent is MeshInstance3D:
			meshes.append(parent)
		for node in meshes:
			var mesh := node as MeshInstance3D
			_worn[mesh] = mesh.material_overlay
			mesh.material_overlay = ripple_material()
	_left = NeonGlow.HERO_GLITCH_SEC
	set_process(true)


## True while its screen ripples with static.
func is_glitched() -> bool:
	return _left > 0.0


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = 0.0
	for mesh: MeshInstance3D in _worn:
		if is_instance_valid(mesh):
			mesh.material_overlay = _worn[mesh]
	_worn.clear()
	set_process(false)


func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") == Drum.OUT_GLITCH:
		hero_glitch()


## The ripple of static every screen wears (made once).
static func ripple_material() -> ShaderMaterial:
	if _material == null:
		var shader := Shader.new()
		shader.code = RIPPLE_SHADER
		_material = ShaderMaterial.new()
		_material.shader = shader
		_material.set_shader_parameter(&"color", Palette.GLITCH)
	return _material
