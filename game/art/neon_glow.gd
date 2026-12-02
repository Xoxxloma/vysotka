## A sign, a poster or a beacon of NeonLook alive: a beacon blinks; on
## psychosis 40+ a sign or a poster of the half chosen by its seed breaks into
## a violet ripple now and then (rules §8г.19), more often at 70+.
class_name NeonGlow
extends Node3D

## A burst of violet every this many seconds (40+, 70+), this long.
const EVERY: Array[Vector2] = [Vector2.ZERO, Vector2(2.0, 5.0), Vector2(0.8, 2.2)]
const BURST_SEC := 0.18
const BLINK_HZ := 1.2

var seed: int = 0
var blink: bool = false
var word: Label3D
var picture: ShaderMaterial
var lamp: StandardMaterial3D
var _colour: Color
var _rng := RandomNumberGenerator.new()
var _wait: float = 0.0
var _burst: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	_rng.seed = seed
	if word != null:
		_colour = word.modulate


## True for the half of the signs and posters that glitch (by its seed).
func glitches() -> bool:
	return not blink and posmod(seed, 2) == 0


## True while it shows a violet burst.
func is_violet() -> bool:
	return _burst > 0.0


func _process(delta: float) -> void:
	_clock += delta
	if blink and lamp != null:
		lamp.emission_energy_multiplier = 3.0 if fmod(_clock * BLINK_HZ, 1.0) < 0.5 else 0.8
		return
	advance(delta, _level())


## Moves its glitch by `delta` at psychosis glitch `level` (0, 1: 40+, 2: 70+).
func advance(delta: float, level: int) -> void:
	if _burst > 0.0:
		_burst = maxf(_burst - delta, 0.0)
		if _burst <= 0.0:
			_show(false)
		return
	if level <= 0 or not glitches():
		return
	_wait -= delta
	if _wait <= 0.0:
		_burst = BURST_SEC
		_wait = _rng.randf_range(EVERY[level].x, EVERY[level].y)
		_show(true)


func _show(violet: bool) -> void:
	if word != null:
		word.modulate = Color(Palette.GLITCH.r * 2.0, Palette.GLITCH.g * 2.0, Palette.GLITCH.b * 2.0) if violet else _colour
		word.position.x = _rng.randf_range(-0.04, 0.04) if violet else 0.0
	if picture != null:
		picture.set_shader_parameter(&"violet", 1.0 if violet else 0.0)


func _level() -> int:
	if not is_inside_tree():
		return 0
	var loop := PsychosisLoop.of(get_tree())
	return loop.glitch_level() if loop != null else 0
