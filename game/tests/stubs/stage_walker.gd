## A hero who beats one group of the orchestra and will not leave it: he stands within a fist's reach of its stand, sees
## a red so long after it shows, steps the shortest way out of all he sees - along the stand if he can, off it if he must
## - and comes back. A dash, the hero's own, only when his feet will not do. He goes by the stage's grid; the blows are the fight's own.
extends RefCounted

const STAGE := preload("res://tests/stubs/conductor_stage.gd")
const GRID := preload("res://tests/stubs/stage_grid.gd")
const BLOWS := preload("res://enemies/conductor_blows.gd")
const CLOCK := preload("res://enemies/conductor_clock.gd")
const REACTION := 0.3
## A fist reaches a stand's edge from so far (m).
const FIST := 1.3
const PUNCH_EVERY := 0.3
const FAR := 14.0
## Nobody walks to the inch: each way of his has so much to spare (m).
const SPARE := 0.4
## A dash is on for longer than this (s): begun so late it takes him through the blow.
const IN_TIME := 0.08
## A beat may come so much sooner by the ticks (s).
const TICKS := 0.035

var stage: STAGE
var grid: GRID
## The seconds he has played, those he stood by the stand in all and at the longest, the dashes he spent.
var time: float = 0.0
var by_stand_sec: float = 0.0
var longest_stay: float = 0.0
var dashes: int = 0
## The spots by the stand.
var _by_stand: PackedInt32Array
var _group: StringName
var _at: Vector3
var _stay: float = 0.0
var _path := PackedInt32Array()
var _seen: Dictionary[BLOWS.Blow, float] = {}
var _planned: Array[BLOWS.Blow] = []
var _planned_at: int = -1
var _dashing: bool = false
## His way is to be found anew.
var _is_lost: bool = false
var _punch: float = 0.0


func _init(p_stage: STAGE) -> void:
	stage = p_stage
	grid = GRID.new(stage.arena.layout.bounds(), stage.him.steps.blocks, stage.him.global_position, stage.him.body_radius)


## He goes for `group`, from the place `from` by it if he is told one.
func take(group: StringName, from: Vector3 = Vector3.INF) -> void:
	_group = group
	var section := stage.sections[group]
	_by_stand = grid.where(func(at: Vector3) -> bool: return section.reach_to(at) <= FIST)
	_at = from if from.is_finite() else grid.place(_by_stand[roundi(_by_stand.size() * 0.5)])
	stage.hero.global_position = _at


## He keeps to the place `near` and beats nobody.
func take_place(near: Vector3) -> void:
	_group = &""
	_by_stand = grid.where(func(at: Vector3) -> bool: return Flat.distance(at, near) <= FIST)
	_at = grid.place(_by_stand[roundi(_by_stand.size() * 0.5)])
	stage.hero.global_position = _at


## One tick of the fight before its own.
func tick(delta: float) -> void:
	time += delta
	if _dashing:
		_dashing = stage.hero.is_dashing()
		_at = stage.hero.global_position
		_is_lost = true
	_look(delta)
	_dash_through()
	if not _dashing:
		_walk(delta)
		stage.hero.global_position = _at
	if _group == &"":
		return
	_punch -= delta
	var section := stage.sections[_group]
	var near := section.reach_to(_at) <= FIST
	_stay = _stay + delta if near else 0.0
	if _stay > longest_stay:
		longest_stay = _stay
	by_stand_sec += delta if near else 0.0
	if _punch <= 0.0 and near and not section.is_broken():
		_punch = PUNCH_EVERY
		section.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_MELEE, stage.hero))


## What he sees now; a new red, or one gone - a new way.
func _look(delta: float) -> void:
	var now: Array[BLOWS.Blow] = []
	for blow in stage.him.blows.under_way():
		if blow.red == null or blow.is_past(_at):
			continue
		_seen[blow] = _seen.get(blow, 0.0) + delta
		if _seen[blow] >= REACTION:
			now.append(blow)
	# A band of a wave goes on under his way: he goes from it beat by beat.
	var beat := stage.him.clock.count
	var goes := beat != _planned_at and now.any(func(blow: BLOWS.Blow) -> bool: return blow.is_rolling())
	if not _dashing and (_is_lost or goes or now != _planned):
		_is_lost = false
		_planned_at = beat
		_planned = now
		_plan(now)


func _plan(blows: Array[BLOWS.Blow]) -> void:
	var clock := stage.him.clock
	var beat_sec := CLOCK.BEAT / clock.lead.pace
	var speed := Tuning.f(&"player/speed", 7.0)
	var beats: Array[int] = []
	for blow in blows:
		for beat in blow.beats():
			if beat > clock.count and not beats.has(beat):
				beats.append(beat)
	beats.sort()
	var free := grid.where(func(_place: Vector3) -> bool: return true)
	for index in range(beats.size() - 1, -1, -1):
		var areas: Array[BlowArea] = []
		for blow in blows:
			if blow.beats().has(beats[index]):
				areas.append(blow.red_at(beats[index]))
		var walk := INF if index == beats.size() - 1 else (beats[index + 1] - beats[index]) * beat_sec * speed - SPARE
		free = grid.free_of(areas, free, walk)
	var here := grid.nearest(_at)
	var ways := grid.ways_from(here, FAR)
	var most := INF if beats.is_empty() else maxf((beats[0] - clock.position()) * beat_sec - TICKS, 0.0) * speed
	var able := Array(free).filter(func(cell: int) -> bool: return ways[cell] <= most)
	if able.is_empty() and _dash_out(here, free, most - Tuning.f(&"player/dash_duration", 0.2) * speed):
		return
	if able.is_empty():
		able = Array(free).filter(func(cell: int) -> bool: return not _by_stand.has(cell))
	var by_stand := able.filter(func(cell: int) -> bool: return _by_stand.has(cell))
	var best := here
	var least := INF
	for cell: int in (by_stand if not by_stand.is_empty() else able):
		if ways[cell] < least:
			least = ways[cell]
			best = cell
	_path = grid.path(here, best, FAR)
	_path.insert(0, here)


## Still in a red that strikes in a moment: he dashes as it does, to where the next one will not be.
func _dash_through() -> void:
	var clock := stage.him.clock
	var beat_sec := CLOCK.BEAT / clock.lead.pace
	var over := _planned.filter(func(blow: BLOWS.Blow) -> bool:
		return blow.area.has(_at) and (blow.strikes - clock.position()) * beat_sec < IN_TIME)
	if _dashing or over.is_empty() or stage.hero.get_dash_charges() == 0:
		return
	var here := grid.nearest(_at)
	var best := -1
	var least := INF
	for landing in grid.landings(here):
		var red := _planned.filter(func(blow: BLOWS.Blow) -> bool: return not over.has(blow) and blow.area.has(grid.place(landing))).size()
		if red < least:
			least = red
			best = landing
	if best >= 0:
		stage.hero.control_enabled = true
		_dashing = stage.hero.dash_toward(grid.place(best) - grid.place(here))
		dashes += int(_dashing)


## A dash to where he walks to one of `free` from in `metres` more, the nearest; false - there is none, or none is ready.
func _dash_out(here: int, free: PackedInt32Array, metres: float) -> bool:
	if stage.hero.get_dash_charges() == 0 or metres < 0.0:
		return false
	var left := minf(metres, FAR)
	var ways := grid.ways_to(free, left)
	var best := -1
	for landing in grid.landings(here):
		if ways[landing] <= left and (best < 0 or ways[landing] < ways[best]):
			best = landing
	if best < 0:
		return false
	stage.hero.control_enabled = true
	_dashing = stage.hero.dash_toward(grid.place(best) - grid.place(here))
	dashes += int(_dashing)
	return _dashing


func _walk(delta: float) -> void:
	var metres := delta * Tuning.f(&"player/speed", 7.0)
	while metres > 0.0 and not _path.is_empty():
		var next := grid.place(_path[0])
		var far := Flat.distance(_at, next)
		_at = _at.move_toward(next, metres)
		metres -= far
		if metres >= 0.0:
			_path.remove_at(0)
