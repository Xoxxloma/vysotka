## Rules §8н.8 (task 19): a death's screen - bands of static and the frame
## breaking up, the language of the break at 100 (the glitch's black-and-white
## static, task 57; was violet), about NOISE_SEC,
## then dark; with the setting «сбои экрана: выкл» (§8н.15б) a plain fade to
## dark instead. Over everything (its layer high); play() returns when dark.
class_name DeathNoise
extends CanvasLayer

const NOISE_SEC := 1.5
const FADE_SEC := 0.6
const LAYER := 90

const CODE := """
shader_type canvas_item;
uniform vec4 tint : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform float amount = 0.0;
uniform float dark = 0.0;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
float hash(float n) { return fract(sin(n) * 43758.5453); }
void fragment() {
	float band = floor(SCREEN_UV.y * 36.0);
	float t = floor(TIME * 24.0);
	float on = step(1.0 - amount * 0.85, hash(band * 7.13 + t));
	vec2 uv = SCREEN_UV + vec2((hash(band + t * 3.1) - 0.5) * 0.12 * amount * on, 0.0);
	vec3 frame = texture(screen, uv).rgb;
	float grain = hash(dot(floor(FRAGCOORD.xy / 3.0), vec2(12.9898, 78.233)) + t);
	vec3 colour = mix(frame, tint.rgb * grain, on * amount);
	colour = mix(colour, vec3(0.0), dark);
	COLOR = vec4(colour, 1.0);
}
"""

static var _shader: Shader

var rect: ColorRect
var material: ShaderMaterial
var _playing: bool = false
## True when the last play() was a plain fade (glitches off).
var faded_only: bool = false


func _ready() -> void:
	layer = LAYER
	name = "DeathNoise"
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	material = ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter(&"tint", Palette.GLITCH)
	rect = ColorRect.new()
	rect.name = "Noise"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = material
	rect.visible = false
	add_child(rect)
	process_mode = Node.PROCESS_MODE_ALWAYS


## True while it plays.
func is_playing() -> bool:
	return _playing


## The noise (or the fade) over NOISE_SEC, then dark; returns once dark.
func play() -> void:
	_playing = true
	faded_only = Settings.glitches() == Settings.GLITCH_OFF
	rect.visible = true
	material.set_shader_parameter(&"amount", 0.0)
	material.set_shader_parameter(&"dark", 0.0)
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_IDLE)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	if faded_only:
		tween.tween_method(_set_dark, 0.0, 1.0, NOISE_SEC)
	else:
		tween.tween_method(_set_amount, 0.0, 1.0, NOISE_SEC * 0.6)
		tween.tween_method(_set_dark, 0.0, 1.0, NOISE_SEC * 0.4)
	await tween.finished
	_playing = false


## Dark till lift(): the shelter is built under it.
func lift() -> void:
	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_method(_set_dark, 1.0, 0.0, FADE_SEC)
	await tween.finished
	rect.visible = false


func _set_amount(value: float) -> void:
	material.set_shader_parameter(&"amount", value)


func _set_dark(value: float) -> void:
	material.set_shader_parameter(&"dark", value)
