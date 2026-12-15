## A sign, a poster or a beacon of NeonLook alive: a beacon blinks; on
## psychosis 40+ a sign or a poster of the half chosen by its seed breaks into
## a ripple of static now and then (rules §8г.19; task 57, was violet), more often at 70+; at the hero's
## glitch (the drum's glitch, art bible §2: «во время сбоя у героя мониторы
## комнаты на мгновение идут фиолетовой рябью») every sign and poster at once.
class_name NeonGlow
extends Node3D

## A burst of static every this many seconds (40+, 70+), this long.
const EVERY: Array[Vector2] = [Vector2.ZERO, Vector2(2.0, 5.0), Vector2(0.8, 2.2)]
const BURST_SEC := 0.18
## The hero's glitch: all of them, this long.
const HERO_GLITCH_SEC := 0.35
const BLINK_HZ := 1.2
## A beacon's lamp lit and between: how bright.
const BLINK_ON := 1.0
const BLINK_OFF := 0.25
## How far a sign's word shakes sideways in a burst.
const SHAKE := 0.04
## Every screen of a room (the signs, the posters, the Housekeeper's terminals
## and notices) is in this group and ripples with static on the one signal of the
## hero's glitch: Events.drum_fired with Drum.OUT_GLITCH, for HERO_GLITCH_SEC.
const SCREENS_GROUP := &"room_screens"

var seed: int = 0
var blink: bool = false
## A poster's slogan.
var word: Label3D
## A sign's tubes and its halo on the wall.
var tubes: StandardMaterial3D
var halo: StandardMaterial3D
## What shakes in a burst (a sign's word, a poster's picture).
var shaking: Node3D
var picture: ShaderMaterial
var lamp: StandardMaterial3D
var _colour: Color
var _tube_colour: Color
var _halo_colour: Color
var _lamp_colour: Color
var _rest_x: float = 0.0
var _rng := RandomNumberGenerator.new()
var _wait: float = 0.0
var _burst: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	_rng.seed = seed
	if word != null:
		_colour = word.modulate
	if tubes != null:
		_tube_colour = tubes.albedo_color
	if halo != null:
		_halo_colour = halo.albedo_color
	if lamp != null:
		_lamp_colour = lamp.albedo_color
	if shaking != null:
		_rest_x = shaking.position.x
	if not blink:
		add_to_group(SCREENS_GROUP)
		Events.drum_fired.connect(_on_drum_fired)


## True for the half of the signs and posters that glitch (by its seed).
func glitches() -> bool:
	return not blink and posmod(seed, 2) == 0


## True while it shows a burst of the glitch (static, task 57).
func is_glitched() -> bool:
	return _burst > 0.0


## The hero's glitch: static now for HERO_GLITCH_SEC, whichever half it is of.
func hero_glitch() -> void:
	if blink:
		return
	_burst = maxf(_burst, HERO_GLITCH_SEC)
	_show(true)


func _process(delta: float) -> void:
	_clock += delta
	if blink and lamp != null:
		var lit := fmod(_clock * BLINK_HZ, 1.0) < 0.5
		var k := BLINK_ON if lit else BLINK_OFF
		lamp.albedo_color = Color(_lamp_colour.r * k, _lamp_colour.g * k, _lamp_colour.b * k, _lamp_colour.a)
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


func _show(glitched: bool) -> void:
	var glitch := Palette.GLITCH
	if word != null:
		word.modulate = Color(glitch.r * 2.0, glitch.g * 2.0, glitch.b * 2.0) if glitched else _colour
	if tubes != null:
		var k := _tube_colour.v / maxf(NeonLook.AMBER.v, 0.01)
		tubes.albedo_color = Color(glitch.r * k, glitch.g * k, glitch.b * k) if glitched else _tube_colour
	if halo != null:
		var h := _halo_colour.v / maxf(NeonLook.AMBER.v, 0.01)
		halo.albedo_color = Color(glitch.r * h, glitch.g * h, glitch.b * h) if glitched else _halo_colour
	if shaking != null:
		shaking.position.x = _rest_x + (_rng.randf_range(-SHAKE, SHAKE) if glitched else 0.0)
	if picture != null:
		picture.set_shader_parameter(&"glitched", 1.0 if glitched else 0.0)


func _on_drum_fired(result: Dictionary) -> void:
	if result.get("outcome", &"") == Drum.OUT_GLITCH:
		hero_glitch()


func _level() -> int:
	if not is_inside_tree():
		return 0
	var loop := PsychosisLoop.of(get_tree())
	return loop.glitch_level() if loop != null else 0
