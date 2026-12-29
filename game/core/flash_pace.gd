## How often one body may light up with the blows it takes (design.md §8г.15): no sooner than GAP after its
## last flash and no more than MOST in any SPAN - the bound of what is safe for a photosensitive eye, so no knob. The fists'
## own pace fits in it whole; what comes faster lands with no new flash. Its holder ticks it by the game's time and asks
## begins() at each blow. No class_name: preload("res://core/flash_pace.gd").
extends RefCounted

const MOST := 3
const SPAN := 1.0
const GAP := 0.27
const EPSILON := 0.0001

## How long ago each of the last MOST flashes began, s; the oldest first.
var _ages: Array[float] = []


func _init() -> void:
	_ages.resize(MOST)
	_ages.fill(INF)


func tick(delta: float) -> void:
	for index in MOST:
		_ages[index] += delta


## A blow asks for a flash: true - it begins now, and is counted.
func begins() -> bool:
	if _ages.back() < GAP - EPSILON or _ages.front() < SPAN - EPSILON:
		return false
	_ages.pop_front()
	_ages.append(0.0)
	return true
