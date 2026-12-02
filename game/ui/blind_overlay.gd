## The dark screen of the blindness glitch: covers its whole rect for as long as
## Events.blind_requested asks. A request during the dark keeps the longer of
## the two times. Put it above the world and below the HUD, on the full screen.
## Rules: docs/features/drum-brawl/design.md, section 6.
##
## Rules §8в.16г (the eye's pass, task 10): `glitch/blind_alpha` dark (0.85),
## not near black, and the hero with his spot shows through - a soft hole round
## him (HOLE_METRES), so a cursed shot (some ten a tier) never loses him; the
## enemies stay all but unseen.
class_name BlindOverlay
extends ColorRect

## Near black with the violet of a glitch in it (its alpha the knob's).
const COLOR_DARK := Color(0.06, 0.02, 0.1, 0.97)
const ALPHA_KEY := &"glitch/blind_alpha"
const ALPHA_DEFAULT := 0.85
## The hole round the hero: this many metres round his middle clear, as many
## more soft.
const HOLE_METRES := 1.3
const SOFT_METRES := 0.5
const HERO_GROUP := &"player"
const SHADER_CODE := """
shader_type canvas_item;
uniform vec2 rect_size = vec2(1.0);
uniform vec2 hole = vec2(-10000.0);
uniform float radius = 0.0;
uniform float soft = 1.0;
void fragment() {
	float d = distance(UV * rect_size, hole);
	COLOR.a *= smoothstep(radius, radius + soft, d);
}
"""

static var _shader: Shader

var _left: float = 0.0
var _material: ShaderMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color(COLOR_DARK, ALPHA_DEFAULT)
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = _shader
	material = _material


func _ready() -> void:
	Tuning.f(ALPHA_KEY, ALPHA_DEFAULT)
	Events.blind_requested.connect(blind)


func _process(delta: float) -> void:
	advance(delta)
	if visible:
		_follow_hero()


## Darkens the screen for `seconds`.
func blind(seconds: float) -> void:
	_left = maxf(_left, seconds)
	visible = _left > 0.0
	color = Color(COLOR_DARK, clampf(Tuning.f(ALPHA_KEY, ALPHA_DEFAULT), 0.0, 1.0))
	if visible:
		_follow_hero()


## Moves the timer by `delta` seconds.
func advance(delta: float) -> void:
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	if _left <= 0.0:
		visible = false


func is_blind() -> bool:
	return _left > 0.0


func time_left() -> float:
	return _left


## The hole on screen now: {at (px in the rect), radius (px)}; radius 0 with no hero seen.
func hole() -> Dictionary:
	return {"at": _material.get_shader_parameter(&"hole"), "radius": float(_material.get_shader_parameter(&"radius"))}


## The hole over the hero: where the camera sees his middle, metres made pixels there.
func _follow_hero() -> void:
	_material.set_shader_parameter(&"rect_size", size)
	var hero := get_tree().get_first_node_in_group(HERO_GROUP) as Node3D if is_inside_tree() else null
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if hero == null or camera == null or camera.is_position_behind(hero.global_position):
		_material.set_shader_parameter(&"radius", 0.0)
		_material.set_shader_parameter(&"hole", Vector2(-10000.0, -10000.0))
		return
	var middle := hero.global_position + Vector3.UP * 0.8
	var at := camera.unproject_position(middle)
	var aside := camera.unproject_position(middle + camera.global_basis.x)
	var per_metre := at.distance_to(aside)
	# The viewport's pixels into the rect's (the HUD may be scaled).
	var scale := size / get_viewport().get_visible_rect().size if get_viewport().get_visible_rect().size.x > 0.0 else Vector2.ONE
	_material.set_shader_parameter(&"hole", at * scale - get_global_rect().position)
	_material.set_shader_parameter(&"radius", HOLE_METRES * per_metre * scale.x)
	_material.set_shader_parameter(&"soft", SOFT_METRES * per_metre * scale.x)
