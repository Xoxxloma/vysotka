## Whether a hero on the Conductor's stage has a way out of the blows he sees, by the stage's grid: on his feet, with a
## dash as soon as he has one, or with a dash through the first of them as it strikes.
extends RefCounted

const GRID := preload("res://tests/stubs/stage_grid.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")

var grid: GRID
var clock: CLOCK


func _init(p_grid: GRID, p_clock: CLOCK) -> void:
	grid = p_grid
	clock = p_clock


## From `at`, his dash ready in `rest` s, out of all of `blows`.
func is_open(at: Vector3, rest: float, blows: Array[BLOWS.Blow]) -> bool:
	var beats: Array[int] = []
	for blow in blows:
		if not beats.has(blow.strikes):
			beats.append(blow.strikes)
	if beats.is_empty():
		return true
	beats.sort()
	var beat_sec := CLOCK.BEAT / clock.lead.pace
	var speed := Tuning.f(&"player/speed", 7.0)
	var dash := Tuning.f(&"player/dash_duration", 0.2)
	var free := PackedInt32Array()
	var after := free
	for index in range(beats.size() - 1, -1, -1):
		var areas: Array[BlowArea] = []
		for blow in blows:
			if blow.strikes == beats[index]:
				areas.append(blow.area)
		var walk := (beats[index + 1] - beats[index]) * beat_sec * speed if index + 1 < beats.size() else INF
		after = free
		free = grid.free_of(areas, free, walk)
	var here := grid.nearest(at)
	var left := (beats[0] - clock.position()) * beat_sec
	if grid.farthest(free, PackedInt32Array([here]), maxf(left, 0.0) * speed + GRID.CELL).y < 0.0:
		return true
	if rest + dash <= left:
		var ways := grid.ways_to(free, (left - rest - dash) * speed + GRID.CELL)
		if Array(grid.landings(here)).any(func(landing: int) -> bool: return ways[landing] < INF):
			return true
	if rest > left:
		return false
	if beats.size() == 1:
		return true
	var on := grid.ways_to(after, ((beats[1] - beats[0]) * beat_sec - dash * 0.5) * speed + GRID.CELL)
	return Array(grid.landings(here)).any(func(landing: int) -> bool: return on[landing] < INF)
