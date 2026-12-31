## How often one body may light up with the blows it takes (design.md §8г.15): no sooner than GAP after its
## last flash and no more than MOST in any SPAN - the bound of what is safe for a photosensitive eye, so no knob. The fists'
## own pace fits in it whole; what comes faster lands with no new flash. A body has one count (Actor.flash_pace): its
## model and what guards it ask begins() at each blow. No class_name: preload("res://core/flash_pace.gd").
extends RefCounted

const MOST := 3
const SPAN := 1.0
const GAP := 0.27
const EPSILON := 0.0001

## The physics ticks each of the last MOST flashes began in: the engine's own, as many a second in a slowed world, for it
## is the eye that is spared; the oldest first.
var _began: Array[float] = []


func _init() -> void:
	_began.resize(MOST)
	_began.fill(-INF)


## A blow asks for a flash: true - it begins now, and is counted; all that light up in one tick are one flash.
func begins() -> bool:
	var now := float(Engine.get_physics_frames())
	if _began[-1] == now:
		return true
	if _since(_began[-1], now) < GAP - EPSILON or _since(_began[0], now) < SPAN - EPSILON:
		return false
	_began.pop_front()
	_began.append(now)
	return true


func _since(began: float, now: float) -> float:
	return (now - began) / Engine.physics_ticks_per_second
