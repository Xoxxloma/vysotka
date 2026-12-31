## A full-screen discharge (ModuleEffects.discharge_screen, §3а «Ощущение выстрела»): static at the screen's
## edges for EDGE_SEC and a short warp with two grey ghosts for WARP_SEC - static is the glitch's look (art
## bible §2). Scaled by the settings' screen glitches (§8яб.3, §8н.4): off for the photosensitive.
class_name CursedFlash
extends CanvasLayer

const EDGE_SEC := 0.25
const WARP_SEC := 0.3
## The static's white (its light grain; its black Palette.GLITCH_DEEP).
const COLOR_EDGE := Palette.GLITCH
const STATIC := preload("res://art/static_look.gd")
## The discharge whose flash it is: it joins its group.
const DISCHARGE := preload("res://drum/screen_discharge.gd")

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float edge = 0.0;
uniform float warp = 0.0;
uniform float clock = 0.0;
uniform vec4 edge_color : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform vec4 edge_dark : source_color = vec4(0.025, 0.03, 0.045, 1.0);
""" + STATIC.GLSL + """
void fragment() {
	vec2 uv = SCREEN_UV;
	float wave = sin(uv.y * 38.0 + clock * 40.0) * 0.007 * warp;
	vec2 shift = vec2(0.009 * warp, 0.0);
	vec3 colour = texture(screen_texture, uv + vec2(wave, 0.0)).rgb;
	// Two grey ghosts of the frame, to the left and to the right: no colour of
	// their own, never red or blue (art bible, §2).
	float left = dot(texture(screen_texture, uv + vec2(wave, 0.0) + shift).rgb, vec3(0.333));
	float right = dot(texture(screen_texture, uv + vec2(wave, 0.0) - shift).rgb, vec3(0.333));
	vec3 ghost = vec3(max(left * 0.85, right));
	colour = mix(colour, max(colour, ghost), 0.6 * warp);
	vec2 away = abs(uv - 0.5) * 2.0;
	float rim = smoothstep(0.55, 1.0, max(away.x, away.y));
	// Task 57: the edges a flash of the static (black and white grain, torn rows).
	vec2 at = FRAGCOORD.xy * (900.0 * SCREEN_PIXEL_SIZE.y);
	float n = static_hash(vec3(floor(at / 2.0), floor(clock * 30.0)));
	float row = step(0.988, static_hash(vec3(floor(at.y / 2.0), floor(clock * 30.0), 3.0)));
	vec3 grain = mix(edge_dark.rgb, edge_color.rgb, n);
	colour = mix(colour, grain, rim * edge * 0.85);
	colour = mix(colour, edge_color.rgb, row * edge * 0.7);
	COLOR = vec4(colour, 1.0);
}
"""

var _rect: ColorRect
var _material: ShaderMaterial
var _edge_left: float = 0.0
var _warp_left: float = 0.0
var _clock: float = 0.0
## The strength the flash was fired at (glitch_scale()), at most 1.
var _scale: float = 1.0


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var shader := Shader.new()
	shader.code = SHADER
	_material = ShaderMaterial.new()
	_material.shader = shader
	_material.set_shader_parameter(&"edge_color", COLOR_EDGE)
	_material.set_shader_parameter(&"edge_dark", Palette.GLITCH_DEEP)
	_rect = ColorRect.new()
	_rect.name = "Warp"
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	_rect.visible = false
	add_child(_rect)
	add_to_group(DISCHARGE.SCREEN_FLASH)


func _process(delta: float) -> void:
	advance(delta)


## Moves the flash on by `delta` seconds (real time: a hit-stop must not hold it).
func advance(delta: float) -> void:
	if _edge_left <= 0.0 and _warp_left <= 0.0:
		return
	_edge_left = maxf(_edge_left - delta, 0.0)
	_warp_left = maxf(_warp_left - delta, 0.0)
	_clock += delta
	_show()


## The flash now, as of a discharge - at the glitches' strength; none with them off.
func flash() -> void:
	_scale = minf(glitch_scale(), 1.0)
	if _scale <= 0.0:
		_edge_left = 0.0
		_warp_left = 0.0
		_show()
		return
	_edge_left = EDGE_SEC
	_warp_left = WARP_SEC
	_clock = 0.0
	_show()


## The screen's glitches of the settings (§8н.4): 1 «полные», 0.5 «слабые», 0 «выкл».
static func glitch_scale() -> float:
	return Psychosis.screen_glitch()


func is_flashing() -> bool:
	return _rect.visible


## How strong the edge's static and the warp are now, 0..1 (times the glitches' strength).
func edge_strength() -> float:
	return _edge_left / EDGE_SEC * _scale


func warp_strength() -> float:
	return _warp_left / WARP_SEC * _scale


func _show() -> void:
	_rect.visible = _edge_left > 0.0 or _warp_left > 0.0
	_material.set_shader_parameter(&"edge", edge_strength())
	_material.set_shader_parameter(&"warp", warp_strength())
	_material.set_shader_parameter(&"clock", _clock)

