## Base of the big floor acceptance tests (QA, stage 7). The real res://main.tscn
## with run/big_floors on: a floor of four halls, a group of enemies asleep in
## each hall but the one the player starts in.
## Rules: docs/features/big-floor/design.md.
extends "res://tests/qa/run_case.gd"

const FIGHT := RunDirector.State.FIGHT
const CHOOSING := RunDirector.State.CHOOSING
## How close to a waypoint the walking player has to come, metres.
const WALK_REACH := 0.35
const WALK_TICK_LIMIT := 1800

## "woken:<hall>" and "cleared:<hall>", in the order the wave director said them.
var journal: Array[String] = []
var player_hits: Array[HitInfo] = []
## Halls the player stood in during walk_to() calls (hall index -> true).
var visited: Dictionary[int, bool] = {}

## Free width of the doorway the last doorway() call looked at, metres (0 when walled up).
var doorway_width: float = 0.0

var _watching: bool = false


func big_floors() -> bool:
	return true


func bind() -> bool:
	if not super.bind():
		return false
	if not _watching:
		_watching = true
		listen(Events.player_hit, func(hit: HitInfo) -> void: player_hits.append(hit))
	# The wave director is new after every restart.
	if not waves.garrison_woken.is_connected(_on_woken):
		listen(waves.garrison_woken, _on_woken)
		listen(waves.garrison_cleared, _on_cleared)
	return true


func cleanup() -> void:
	journal.clear()
	player_hits.clear()
	visited.clear()
	_watching = false
	super.cleanup()


func said(prefix: String) -> int:
	var count := 0
	for entry in journal:
		if entry.begins_with(prefix):
			count += 1
	return count


# --- the floor ----------------------------------------------------------------------

func plan() -> FloorPlan:
	return director.run.current()


func halls() -> Array[RoomHall]:
	return arena.layout.halls


func start_hall() -> int:
	return plan().start_hall


## Index of the hall a world point lies in, -1 for a wall or a doorway.
func hall_at(world: Vector3) -> int:
	var local := arena.to_local(world)
	var all := halls()
	for index in all.size():
		if all[index].rect.has_point(Vector2(local.x, local.z)):
			return index
	return -1


func hall_centre(index: int) -> Vector3:
	var centre := halls()[index].rect.get_center()
	return arena.to_global(Vector3(centre.x, 0.0, centre.y))


## Halls that share a wall with `index` (2 x 2 grid: one to the side, one above or below).
func neighbours(index: int) -> Array[int]:
	return [index ^ 1, index ^ 2]


func diagonal(index: int) -> int:
	return index ^ 3


## Living enemies of one hall's group.
func group(index: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for node in waves.get_garrison_enemies(index):
		if is_instance_valid(node) and node is Enemy:
			out.append(node)
	return out


func is_asleep(index: int) -> bool:
	if waves.is_garrison_awake(index):
		return false
	for enemy in group(index):
		if not enemy.is_dormant():
			return false
	return true


func kill_group(index: int) -> int:
	var killed := 0
	for enemy in group(index):
		enemy.health.invulnerable = false
		if kill(enemy):
			killed += 1
	return killed


func kill_all() -> int:
	var killed := 0
	for enemy in enemies():
		enemy.health.invulnerable = false
		if kill(enemy):
			killed += 1
	return killed


## The middle of the doorway between two neighbouring halls, or Vector3.INF when
## it is walled up. Found on the floor itself: the free stretch of the wall line.
func doorway(first: int, second: int) -> Vector3:
	var a := halls()[first].rect
	var b := halls()[second].rect
	var layout := arena.layout
	var free: Array[Vector2] = []
	if is_equal_approx(a.position.y, b.position.y):
		# Side by side: the wall runs along Z at x = 0.
		var z := a.position.y + 0.25
		while z < a.end.y:
			if layout.is_free(Vector2(0.0, z), 0.2):
				free.append(Vector2(0.0, z))
			z += 0.25
	else:
		var x := a.position.x + 0.25
		while x < a.end.x:
			if layout.is_free(Vector2(x, 0.0), 0.2):
				free.append(Vector2(x, 0.0))
			x += 0.25
	doorway_width = 0.0
	if free.is_empty():
		return Vector3.INF
	# The probe is a circle of 0.2 m, so it stops 0.2 m short of each side.
	doorway_width = free[0].distance_to(free[free.size() - 1]) + 0.4
	var middle := (free[0] + free[free.size() - 1]) * 0.5
	return arena.to_global(Vector3(middle.x, 0.0, middle.y))


# --- the player -----------------------------------------------------------------------

## Walks the player to a floor point with the movement keys, along the room's
## own route. The player is healed on the way when `safe`. False when it did not arrive.
func walk_to(goal: Vector3, safe: bool = true) -> bool:
	var route := arena.nav.find_path(player.global_position, goal)
	if route.is_empty():
		failures.append("no route from %s to %s" % [_point_text(player.global_position), _point_text(goal)])
		return false
	var index := 0
	for tick in WALK_TICK_LIMIT:
		while index < route.size() and flat(route[index]).distance_to(flat(player.global_position)) <= WALK_REACH:
			index += 1
		if index >= route.size():
			release_all()
			return true
		var step := route[index] - player.global_position
		_hold(&"move_left", step.x < -0.15)
		_hold(&"move_right", step.x > 0.15)
		_hold(&"move_up", step.z < -0.15)
		_hold(&"move_down", step.z > 0.15)
		if safe:
			player.health.heal(99.0)
		await physics_frames(1)
		var hall := hall_at(player.global_position)
		if hall >= 0:
			visited[hall] = true
	release_all()
	failures.append("the player did not walk from %s to %s in %d ticks (stopped at %s)" % [
		_point_text(route[0]), _point_text(goal), WALK_TICK_LIMIT, _point_text(player.global_position),
	])
	return false


## Steps the game until `condition` is true; with `safe` the player is healed every tick.
func wait_for(condition: Callable, limit_ticks: int, safe: bool = true) -> bool:
	for tick in limit_ticks:
		if condition.call():
			return true
		if safe and is_instance_valid(player):
			player.health.heal(99.0)
		await physics_frames(1)
	return bool(condition.call())


func _hold(action: StringName, down: bool) -> void:
	if down:
		if not _held.get(action, false):
			press(action)
	else:
		release(action)


func _on_woken(index: int) -> void:
	journal.append("woken:%d" % index)


func _on_cleared(index: int) -> void:
	journal.append("cleared:%d" % index)
