## Rules §8ян.3, task 33.2 (the author's playtest of build task-31d, 9 December: «хилеры, которые
## статичные: если в течение n времени в их радиусе никого нет — они
## телепортируются ближе к драке»; the lead's numbers): a fused whose aura has
## held no one for `fused/regroup_sec` 4 s sinks into the floor (`fused/regroup_sink`
## 0.4 s, a red flash: AuraLook.burst, small) and grows out again (as long, a
## flash) at the spot by a machine (along its lines, Workshops.fused_lines) or by a
## wall (as Workforce.wall_spots finds them) nearest the hero from which his aura
## holds an enemy - never nearer the hero than `fused/regroup_hero_min` 5 m, never
## on a body; once in `fused/regroup_every` 8 s at most. Under way he is not hit,
## his aura is out and he does not strike. No such spot: he stays and looks again
## RETRY later. `fused/regroup_sec` 0: never.
extends RefCounted

## His spots along a machine's line this far apart (m).
const LINE_STEP := 1.0
## How deep he goes (m); the flashes' reach (m).
const SINK_DEPTH := 2.2
const FLASH_RADIUS := 2.0
## A body on the spot: nearer than the two radii and this (m).
const BODY_GAP := 0.2
## No spot found: he looks again this much later (s).
const RETRY := 0.5

enum Phase { NONE, DOWN, UP }

## Times he grew out at a new spot (tests, the run's log, the soak bot).
var moves: int = 0
var _fused: Fused
var _phase: Phase = Phase.NONE
var _lonely: float = 0.0
var _wait: float = 0.0
var _left: float = 0.0
var _to: Vector3 = Vector3.ZERO
var _spots_of: RoomLayout
var _spots := PackedVector2Array()


func _init(fused: Fused) -> void:
	_fused = fused


## True while he is under way (down, moved, up).
func moving() -> bool:
	return _phase != Phase.NONE


## Seconds his aura has held no one (0 while it holds one or is out).
func lonely() -> float:
	return _lonely


## One step of his; true while he is under way - nothing else of his acts then.
func tick(delta: float) -> bool:
	_wait = maxf(_wait - delta, 0.0)
	if _phase != Phase.NONE:
		_step(delta)
		return true
	var after := _fused.tune(&"fused/regroup_sec")
	if after <= 0.0 or not _fused.has_aura() or not _fused.aura_members.is_empty():
		_lonely = 0.0
		return false
	_lonely += delta
	if _lonely < after or _wait > 0.0:
		return false
	var spot := pick()
	if not spot.is_finite():
		_lonely = after - RETRY
		return false
	_begin(spot)
	return true


## Where he would grow out now (world), Vector3.INF for nowhere.
func pick() -> Vector3:
	var arena := _fused.get_tree().get_first_node_in_group(Groups.ARENA) as Arena
	if arena == null or arena.layout == null or not _fused.has_live_target():
		return Vector3.INF
	var hero := _fused.target.global_position
	var keep := _fused.tune(&"fused/regroup_hero_min")
	var reach := _fused.aura_radius()
	var others: Array[Enemy] = []
	for node: Node in _fused.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Enemy
		if other != null and other != _fused and other.health != null and not other.health.is_dead():
			others.append(other)
	var best := Vector3.INF
	var best_distance := INF
	for local in spots(arena.layout):
		var at := arena.to_global(Vector3(local.x, 0.0, local.y))
		var distance := Enemy.flat_distance(at, hero)
		if distance < keep or distance >= best_distance:
			continue
		if Enemy.flat_distance(at, _fused.global_position) < LINE_STEP:
			continue
		var held := false
		var taken := false
		for other in others:
			var apart := Enemy.flat_distance(other.global_position, at)
			if apart < other.body_radius + _fused.body_radius + BODY_GAP:
				taken = true
				break
			held = held or (apart <= reach and other._takes_space())
		if held and not taken:
			best = at
			best_distance = distance
	return best


## His spots in `layout` (local): along the lines by its machines, by its walls.
func spots(layout: RoomLayout) -> PackedVector2Array:
	if _spots_of == layout:
		return _spots
	_spots_of = layout
	_spots = PackedVector2Array()
	var lines := Workshops.fused_lines(layout)
	for index in range(0, lines.size() - 1, 2):
		var steps := maxi(int(lines[index].distance_to(lines[index + 1]) / LINE_STEP), 1)
		for step in steps + 1:
			var at := lines[index].lerp(lines[index + 1], float(step) / steps)
			if layout.is_free(at, Workshops.FUSED_CLEAR) and _clear_of_ways(layout, at):
				_spots.append(at)
	var room := layout.bounds().grow(-Workforce.WALL_OFF)
	var x := room.position.x
	while x <= room.end.x:
		for at: Vector2 in [Vector2(x, room.position.y), Vector2(x, room.end.y)]:
			if Workshops._fused_fits(layout, at):
				_spots.append(at)
		x += Workforce.WALL_STEP
	var z := room.position.y + Workforce.WALL_STEP
	while z < room.end.y:
		for at: Vector2 in [Vector2(room.position.x, z), Vector2(room.end.x, z)]:
			if Workshops._fused_fits(layout, at):
				_spots.append(at)
		z += Workforce.WALL_STEP
	return _spots


## Off the doors and the ways in as the generator keeps him (Workshops).
static func _clear_of_ways(layout: RoomLayout, at: Vector2) -> bool:
	for door in layout.doors:
		if door.distance_to(at) < Workshops.FUSED_FROM_DOOR:
			return false
	for point in layout.entry_points:
		if point.distance_to(at) < Workshops.FUSED_FROM_ENTRY:
			return false
	return true


## Switched off under way (his room's last wave down): up where he is, at once.
func cancel() -> void:
	if _phase == Phase.NONE:
		return
	_phase = Phase.NONE
	_sunk(0.0)
	_fused.health.invulnerable = false


func _begin(spot: Vector3) -> void:
	_phase = Phase.DOWN
	_left = _sink()
	Events.sfx.emit(&"fused_regroup", _fused.global_position)  # Task 47.7, No. 78.
	_to = spot
	_lonely = 0.0
	_wait = _fused.tune(&"fused/regroup_every")
	_fused._interrupt()
	_fused.health.invulnerable = true
	_flash(_fused.global_position)


func _step(delta: float) -> void:
	_left -= delta
	var done := clampf(1.0 - _left / _sink(), 0.0, 1.0)
	if _phase == Phase.DOWN:
		_sunk(done)
		if _left > 0.0:
			return
		# The spot taken while he went down: the next one; none - back up where he was.
		if _taken(_to):
			_to = pick()
		if _to.is_finite():
			# Rooted (Enemy.rooted): no move of his own after - he stands on the spot itself.
			_fused.global_position = Vector3(_to.x, _fused.global_position.y, _to.z)
			moves += 1
			if _fused.has_live_target():
				_fused.face(_fused.direction_to_target())
		_flash(_fused.global_position)
		_phase = Phase.UP
		_left = _sink()
		return
	_sunk(1.0 - done)
	if _left > 0.0:
		return
	_sunk(0.0)
	_phase = Phase.NONE
	_fused.health.invulnerable = false


func _taken(at: Vector3) -> bool:
	if not at.is_finite():
		return true
	for node: Node in _fused.get_tree().get_nodes_in_group(Groups.ENEMIES):
		var other := node as Enemy
		if other == null or other == _fused or other.health == null or other.health.is_dead():
			continue
		if Enemy.flat_distance(other.global_position, at) < other.body_radius + _fused.body_radius + BODY_GAP:
			return true
	return false


## His look `share` of SINK_DEPTH under the floor.
func _sunk(share: float) -> void:
	if _fused.visual != null:
		_fused.visual.position.y = -SINK_DEPTH * share


func _sink() -> float:
	return maxf(_fused.tune(&"fused/regroup_sink"), 0.05)


func _flash(at: Vector3) -> void:
	var room := _fused.get_parent()
	if room != null:
		AuraLook.burst(room, at, FLASH_RADIUS)
