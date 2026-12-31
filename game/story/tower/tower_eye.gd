## The camera of the show between the tiers: one move from the street up to the tier he leaves and on to the next,
## straightening on the way. look() at a second of the show; what stands off the wall's plane is placed by at().
extends RefCounted

const PLACE := preload("res://story/tower/tower_place.gd")

## Px of the 1600 x 900 screen the image lies behind the lens.
const FOCUS := 900.0
## The first stand: how far, how high, how high it looks (metres); how fast it drifts nearer.
const AWAY := 60.0
const HEIGHT := 3.0
const LOOK_UP := 22.6
const DRIFT := 1.32
## Before the tier he leaves: the middle off the axis and under its ceiling, the zoom (px a metre).
const LEFT_AIM := -3.4
const LEFT_UNDER := 1.2
const LEFT_ZOOM := 36.0
## The seconds of the moves: up, the turn to the wall, the way in, on to the next tier, the slow push after.
const RISE := Vector2(0.85, 2.75)
const TURN := Vector2(0.95, 3.1)
const NEAR := Vector2(0.8, 3.1)
const NEXT := Vector2(2.75, 3.95)
const PUSH := Vector2(3.6, 6.8)
const LEAST_AWAY := 2.0

## The screen (px of the game's canvas) and the pictures' height of a metre.
var screen: Vector2 = Vector2(1600.0, 900.0)
var up: float = 1.0
## Where it stands: off the axis, up, metres from the wall, its tilt up (radians).
var x: float = 0.0
var height: float = HEIGHT
var away: float = AWAY
var tilt: float = 0.0


## At second `t` of the way `from` -> `to`.
func look(from: PLACE, to: PLACE, t: float) -> void:
	var next := smoothstep(NEXT.x, NEXT.y, t)
	var aim := Vector2(LEFT_AIM, from.storey.ceiling - LEFT_UNDER).lerp(to.aim, next)
	var zoom := lerpf(LEFT_ZOOM, to.zoom, next) * (1.0 + to.push * smoothstep(PUSH.x, PUSH.y, t))
	var turn := smoothstep(TURN.x, TURN.y, t)
	x = aim.x * turn
	height = lerpf(HEIGHT, aim.y, smoothstep(RISE.x, RISE.y, t))
	var start := maxf(AWAY - DRIFT * t, LEAST_AWAY)
	away = exp(lerpf(log(start), log(FOCUS / zoom), smoothstep(NEAR.x, NEAR.y, t)))
	tilt = atan2((lerpf(LOOK_UP, aim.y, turn) - height) * up, away)


## A point of the wall's plane (metres) on the screen (px) and the px of a metre there (z).
func at(point: Vector2) -> Vector3:
	var rise := (point.y - height) * up
	var scale := FOCUS / maxf(rise * sin(tilt) + away * cos(tilt), LEAST_AWAY)
	return Vector3(
		screen.x * 0.5 + (point.x - x) * scale, screen.y * 0.5 - (rise * cos(tilt) - away * sin(tilt)) * scale, scale
	)


## Metres of the wall in a px of the screen, straight before it.
func metres_of_px() -> float:
	return away / FOCUS


func field_of_view() -> float:
	return rad_to_deg(2.0 * atan(screen.y * 0.5 / FOCUS))
