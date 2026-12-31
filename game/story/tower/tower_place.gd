## A place of the house on the way up (a row of tower_places.gd): its pictures, how its light comes on, how the
## camera stands before it, its name's key. The show reads these fields and knows no place by its number.
extends RefCounted

const HOUSE := preload("res://story/tower/tower_house.gd")

## How a piece of the light comes on: a tube blinking, a lamp struck, evenly, slowly as in a theatre.
const BLINK := &"blink"
const STRIKE := &"strike"
const EVEN := &"even"
const SLOW := &"slow"
const BLINK_SEC := 0.42
const BLINK_HZ := 22.0
## A blinking tube: how bright on and off, how often off.
const BLINK_LIGHT := Vector2(0.85, 0.12)
const BLINK_OFF := 0.52
## A lamp struck: the ends of its flash and of the dip after it, and their light.
const STRUCK_SEC := Vector2(0.04, 0.09)
const STRUCK_LIGHT := Vector2(0.75, 0.45)
const EVEN_SEC := 0.25
const SLOW_SEC := 0.75
const SLOW_CURVE := 1.6
## All of its light over the pieces, seconds from the first.
const WHOLE_SEC := Vector2(0.7, 1.1)


## A piece of the light: its part of the picture (left, top, right, bottom, 0..1), its second, how it comes.
class Light:
	extends RefCounted
	var part: Vector4 = Vector4.ZERO
	var start: float = 0.0
	var how: StringName = EVEN


## Its number from the bottom.
var index: int = 0
var storey: HOUSE.Storey
var name_key: StringName = &""
## Its pictures among the house's layers: the light off, on, its windows from the street.
var dark: StringName = &""
var lit: StringName = &""
var windows: StringName = &""
var lights: Array[Light] = []
## The sound of its light: a lamp's as it comes on; for a slow one (SLOW) - the hum that grows with it.
var lamp: StringName = &""
## The sides of a piece of the light fade over this, a share of the picture's width.
var soft: float = 0.0
## The light left once he has gone up from here.
var keep: float = 0.0
## Its part of the stair's windows, metres up.
var stairs: Vector2 = Vector2.ZERO
## Its name's height from outside, metres up.
var name_up: float = 0.0
## The camera's middle before it, its zoom (px a metre), how much nearer it goes at the end.
var aim: Vector2 = Vector2.ZERO
var zoom: float = 1.0
var push: float = 0.0
## No wall for the static to eat: the sky breaks up, the searchlights part.
var open_air: bool = false


## Its pieces' light `seconds` after the first is due; `steady` - none of them flickers.
func light_levels(seconds: float, steady: bool) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for at in lights.size():
		var light := lights[at]
		var since := seconds - light.start
		out.append(0.0 if since <= 0.0 else _level(EVEN if steady and light.how != SLOW else light.how, since, at + index * 7))
	return out


## The whole of its light over the pieces.
func whole_level(seconds: float) -> float:
	return smoothstep(WHOLE_SEC.x, WHOLE_SEC.y, seconds)


static func _level(how: StringName, since: float, seed_at: int) -> float:
	match how:
		STRIKE:
			return STRUCK_LIGHT.x if since < STRUCK_SEC.x else STRUCK_LIGHT.y if since < STRUCK_SEC.y else 1.0
		BLINK:
			if since > BLINK_SEC:
				return 1.0
			return BLINK_LIGHT.x if chance(floorf(since * BLINK_HZ), seed_at) > BLINK_OFF else BLINK_LIGHT.y
		SLOW:
			return pow(clampf(since / SLOW_SEC, 0.0, 1.0), SLOW_CURVE)
	return smoothstep(0.0, EVEN_SEC, since)


## An even number 0..1 of (x, y): the same picture every time the show plays.
static func chance(x: float, y: float = 0.0) -> float:
	return fposmod(sin(x * 127.1 + y * 311.7) * 43758.5453, 1.0)
