## The cursed chamber fired (rules §3а «Ощущение выстрела»): a violet flash at the
## edges of the screen for EDGE_SEC and a short warp of the screen for WARP_SEC
## (a wave, and a violet and a white ghost of the frame shifted aside — no red or
## blue fringe), before the glitch takes over.
## Violet: the colour of a glitch (art bible, §2). Nothing is drawn otherwise.
## Rules §8яб.3 (the lead's reading for game-developer2): it obeys the screen's
## glitches of the settings (§8н.4, `psychosis/screen_glitch`) - «полные» (1) as
## it was, «слабые» (0.5) half as strong, «выкл» (0) none: no warp, no flicker
## (the cursed shot's still violet frame is PsychosisLoop.tear's). An
## accessibility setting: the photosensitive turn it off.
class_name CursedFlash
extends CanvasLayer

const EDGE_SEC := 0.25
const WARP_SEC := 0.3
const COLOR_EDGE := Palette.GLITCH

const SHADER := """
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
uniform float edge = 0.0;
uniform float warp = 0.0;
uniform float clock = 0.0;
uniform vec4 edge_color : source_color = vec4(0.66, 0.36, 1.0, 1.0);
void fragment() {
	vec2 uv = SCREEN_UV;
	float wave = sin(uv.y * 38.0 + clock * 40.0) * 0.007 * warp;
	vec2 shift = vec2(0.009 * warp, 0.0);
	vec3 colour = texture(screen_texture, uv + vec2(wave, 0.0)).rgb;
	// Two ghosts of the frame, a violet one to the left and a white one to the
	// right: fringes of the glitch's colours, never red or blue (art bible, §2).
	float left = dot(texture(screen_texture, uv + vec2(wave, 0.0) + shift).rgb, vec3(0.333));
	float right = dot(texture(screen_texture, uv + vec2(wave, 0.0) - shift).rgb, vec3(0.333));
	vec3 ghost = max(left * edge_color.rgb, vec3(right));
	colour = mix(colour, max(colour, ghost), 0.6 * warp);
	vec2 away = abs(uv - 0.5) * 2.0;
	float rim = smoothstep(0.55, 1.0, max(away.x, away.y));
	colour = mix(colour, edge_color.rgb, rim * edge * 0.85);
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
	_rect = ColorRect.new()
	_rect.name = "Warp"
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = _material
	_rect.visible = false
	add_child(_rect)
	Events.drum_fired.connect(_on_drum_fired)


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


## The flash now, as from the cursed chamber - at the glitches' strength; none
## with them off.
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
	return maxf(Tuning.f(&"psychosis/screen_glitch", PsychosisLoop.TUNING[&"psychosis/screen_glitch"]), 0.0)


func is_flashing() -> bool:
	return _rect.visible


## How strong the violet edge and the warp are now, 0..1 (times the glitches' strength).
func edge_strength() -> float:
	return _edge_left / EDGE_SEC * _scale


func warp_strength() -> float:
	return _warp_left / WARP_SEC * _scale


func _show() -> void:
	_rect.visible = _edge_left > 0.0 or _warp_left > 0.0
	_material.set_shader_parameter(&"edge", edge_strength())
	_material.set_shader_parameter(&"warp", warp_strength())
	_material.set_shader_parameter(&"clock", _clock)


func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") == Drum.OUT_GLITCH:
		flash()
