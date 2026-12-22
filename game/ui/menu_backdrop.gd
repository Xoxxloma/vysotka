## The main menu's key art, alive (ui/menu_backdrop.gdshader): flickering neon, windows, searchlights, rain,
## a slow camera push and a short static ripple once in RIPPLE_EVERY; the settings calm the neon and the
## ripple. Fills the screen with its aspect kept. Pictures and masks: tools/art/menu_keyart.py.
extends TextureRect

const ART := "res://art/ui/main_menu/keyart.png"
const MASKS := "res://art/ui/main_menu/keyart_masks.png"
const BEAMS := "res://art/ui/main_menu/keyart_beams.png"
const SHADER := preload("res://ui/menu_backdrop.gdshader")
## The searchlights' feet and the drones' tail lights, px of the art (the tool's BEAMS).
const BEAM_FEET: PackedVector2Array = [Vector2(398.0, 720.0), Vector2(918.0, 642.0), Vector2(1745.0, 606.0)]
const HOVER_LIGHTS: PackedVector2Array = [Vector2(1815.0, 364.0), Vector2(1912.0, 499.0), Vector2(1908.0, 589.0)]
## A ripple once in this many seconds (the range), this long, this strong when weak.
const RIPPLE_EVERY := Vector2(20.0, 40.0)
const RIPPLE_SEC := 0.45
const WEAK := 0.5

var _material: ShaderMaterial
var _time := 0.0
var _ripple_at := -100.0
var _next_ripple := 0.0
var _ripples := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "MenuBackdrop"
	texture = load(ART) as Texture2D
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	var masks := load(MASKS) as Texture2D
	var beams := load(BEAMS) as Texture2D
	_material.set_shader_parameter(&"masks", masks)
	_material.set_shader_parameter(&"mask_ids", masks)
	_material.set_shader_parameter(&"beams", beams)
	_material.set_shader_parameter(&"beam_ids", beams)
	_material.set_shader_parameter(&"art_size", Vector2(texture.get_size()) if texture != null else Vector2(1920.0, 1080.0))
	_material.set_shader_parameter(&"beam_feet", BEAM_FEET)
	_material.set_shader_parameter(&"hover_lights", HOVER_LIGHTS)
	_material.set_shader_parameter(&"ripple_sec", RIPPLE_SEC)
	material = _material
	_rng.randomize()
	_next_ripple = _rng.randf_range(RIPPLE_EVERY.x, RIPPLE_EVERY.y)
	advance(0.0)


func _process(delta: float) -> void:
	advance(delta)


## The clock on by `seconds`: the shader's time, the settings read, a ripple when due.
func advance(seconds: float) -> void:
	_time += seconds
	var glitches := int(Settings.glitches())
	if glitches != Settings.GLITCH_OFF and _time >= _next_ripple:
		_ripple_at = _time
		_ripples += 1
		_next_ripple = _time + _rng.randf_range(RIPPLE_EVERY.x, RIPPLE_EVERY.y)
	var strength := 0.0
	if glitches != Settings.GLITCH_OFF:
		strength = WEAK if glitches == Settings.GLITCH_WEAK else 1.0
	_material.set_shader_parameter(&"t", _time)
	_material.set_shader_parameter(&"flicker", 1.0 if Settings.flicker() else 0.0)
	_material.set_shader_parameter(&"ripple_age", _time - _ripple_at)
	_material.set_shader_parameter(&"ripple_strength", strength)


## The neon's flicker on now (the shader's `flicker`).
func is_flickering() -> bool:
	return float(_material.get_shader_parameter(&"flicker")) > 0.5


## The ripples begun so far; one on now (within RIPPLE_SEC, shown).
func ripples() -> int:
	return _ripples


func is_rippling() -> bool:
	return float(_material.get_shader_parameter(&"ripple_strength")) > 0.0 and _time - _ripple_at < RIPPLE_SEC
