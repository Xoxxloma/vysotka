## Base of the level acceptance tests (QA, stage 9). The real res://main.tscn with
## run/levels on: an assembled floor the player leaves through the lift or
## through a hole in the floor; implants come from carriers.
## Rules: docs/features/levels/design.md.
extends "res://tests/qa/snitch_case.gd"

const OPEN := ExitDirector.LiftState.OPEN
const IDLE := ExitDirector.LiftState.IDLE
const WAITING := ExitDirector.LiftState.WAITING
const CLOSING := ExitDirector.LiftState.CLOSING
const VICTORY := RunDirector.State.VICTORY
const DEAD := RunDirector.State.DEAD
## A place well inside the cabin, metres behind the door line.
const IN_CABIN := -1.3
## How far ahead on the route the walking player steers, metres.
const WALK_AHEAD := 0.7

var exits: ExitDirector
## What the game said through Events, in order: "called:<wait>", "opened:<riding>",
## "left", "cargo:<count>", "slab", "taken:<kind>", "carrier", "case", "case_taken",
## "said:<text>", "floor:<number>", "state:<state>".
var log: Array[String] = []

## walk_to() kills whoever stands in the way of the walking player when this is
## set, and counts them in walk_kills.
var walk_clears: bool = false
var walk_kills: int = 0
## Enemies kept on a floor point (see pin()).
var pins: Dictionary[Enemy, Vector3] = {}

var _level_watched: bool = false


func levels() -> bool:
	return true


## Starts a run of levels on the given floor (50 unless told otherwise).
func start_level(run_seed: int = 7, floor_number: int = RunPlanner.FIRST_FLOOR) -> bool:
	watch_level()
	watch_hunt()
	if not await start_run(run_seed):
		return false
	if not director.run.is_levels:
		failures.append("arrangement: the run is not a run of levels")
		return false
	if floor_number != RunPlanner.FIRST_FLOOR:
		# The way the command line does it (floor=NN). What floor 50 said is forgotten.
		log.clear()
		journal.clear()
		hunt_log.clear()
		director.begin(run_seed, floor_number)
		await physics_frames(3)
		find_snitch()
	if plan().number != floor_number:
		failures.append("arrangement: asked for floor %d, the run is on floor %d" % [floor_number, plan().number])
		return false
	return true


func bind() -> bool:
	if not super.bind():
		return false
	exits = _first_child_of_type(main, "ExitDirector") as ExitDirector
	if exits == null:
		failures.append("run scene is missing the exit director")
		return false
	if not director.floor_started.is_connected(_on_floor_started):
		listen(director.floor_started, _on_floor_started)
		listen(director.state_changed, _on_state_changed)
	return true


func cleanup() -> void:
	# A test that ends in the middle of a choice must not leave the next one frozen.
	if tree != null:
		tree.paused = false
	log.clear()
	pins.clear()
	walk_clears = false
	walk_kills = 0
	_level_watched = false
	exits = null
	super.cleanup()


func watch_level() -> void:
	if _level_watched:
		return
	_level_watched = true
	listen(Events.exit_lift_called, func(_lift: Node3D, wait_sec: float) -> void: log.append("called:%s" % wait_sec))
	listen(Events.exit_lift_opened, func(_lift: Node3D, riding: int) -> void: log.append("opened:%d" % riding))
	listen(Events.exit_lift_left, func(_lift: Node3D) -> void: log.append("left"))
	listen(Events.exit_cargo_changed, func(count: int) -> void: log.append("cargo:%d" % count))
	listen(Events.exit_slab_broken, func(_slab: Node3D) -> void: log.append("slab"))
	listen(Events.exit_taken, func(kind: StringName) -> void: log.append("taken:%s" % kind))
	listen(Events.carrier_died, func(_enemy: Node3D, _at: Vector3) -> void: log.append("carrier"))
	listen(Events.implant_case_dropped, func(_case: Node3D) -> void: log.append("case"))
	listen(Events.implant_case_taken, func(_case: Node3D) -> void: log.append("case_taken"))
	listen(Events.house_said, func(text: String) -> void: log.append("said:%s" % text))


## How many entries of the log begin with `prefix`.
func logged(prefix: String) -> int:
	var count := 0
	for entry in log:
		if entry.begins_with(prefix):
			count += 1
	return count


# --- the floor ----------------------------------------------------------------------

## Index of the place with this title, -1 when the floor has none.
func hall_named(title: String) -> int:
	var all := halls()
	for index in all.size():
		if all[index].title == title:
			return index
	return -1


## Index of the first place of this kind (RoomHall.LIFT, STAIRS, ...), -1 for none.
func hall_of_kind(kind: StringName) -> int:
	var all := halls()
	for index in all.size():
		if all[index].kind == kind:
			return index
	return -1


func carriers() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for enemy in enemies():
		if enemy.has_method(&"is_carrier") and enemy.call(&"is_carrier"):
			out.append(enemy)
	return out


func cases() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in tree.get_nodes_in_group(&"implant_cases"):
		if node is Node3D and is_instance_valid(node) and not node.is_queued_for_deletion():
			out.append(node)
	return out


## The map the floor was built from, north row first, one symbol for 2 x 2 m.
func level_rows() -> PackedStringArray:
	return LevelDb.find(plan().level_id).rows


## The middle of a tile of the map, in the world.
func cell_point(column: int, row: int) -> Vector3:
	var size := arena.layout.size
	return arena.to_global(Vector3(-size.x * 0.5 + column * 2.0 + 1.0, 0.0, -size.y * 0.5 + row * 2.0 + 1.0))


## Opens the choice of an implant the way a player does it: the carrier of place
## `hall` is dead, the player stands on its case. False when no choice opened.
func open_choice(hall: int) -> bool:
	var carrier: Enemy = null
	for enemy in group(hall):
		if enemy.has_method(&"is_carrier") and enemy.call(&"is_carrier"):
			carrier = enemy
	if carrier == null:
		failures.append("arrangement: place %d has no living carrier" % hall)
		return false
	carrier.health.invulnerable = false
	kill(carrier)
	await physics_frames(2)
	if cases().is_empty():
		failures.append("arrangement: the carrier left no case")
		return false
	await put_player(cases()[0].global_position)
	if not await wait_for(func() -> bool: return director.state == CHOOSING, ticks_for(2.0)):
		failures.append("arrangement: standing on the case did not open the choice")
		return false
	return true


## The wave director numbers the groups without the empty places; the tests speak
## in places. -1: nobody lives in this place.
func garrison_of(hall: int) -> int:
	var groups := plan().groups
	if hall < 0 or hall >= groups.size() or groups[hall].is_empty():
		return -1
	var index := 0
	for other in hall:
		if not groups[other].is_empty():
			index += 1
	return index


func hall_of_garrison(garrison: int) -> int:
	for hall in halls().size():
		if garrison_of(hall) == garrison:
			return hall
	return -1


## Living enemies of the group of a place.
func group(index: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var garrison := garrison_of(index)
	if garrison < 0:
		return out
	for node in waves.get_garrison_enemies(garrison):
		if is_instance_valid(node) and node is Enemy:
			out.append(node)
	return out


func is_asleep(index: int) -> bool:
	var garrison := garrison_of(index)
	if garrison < 0:
		return true
	if waves.is_garrison_awake(garrison):
		return false
	for enemy in group(index):
		if not enemy.is_dormant():
			return false
	return true


## Places whose group is awake.
func awake_halls() -> Array[int]:
	var out: Array[int] = []
	for hall in halls().size():
		if garrison_of(hall) >= 0 and not is_asleep(hall):
			out.append(hall)
	return out


## Walks the player to a floor point with the movement keys. The keys give eight
## directions, so the player steers at a point a little ahead on the route and
## keeps to it within a few decimetres: doorways here are 4 m, not 5.
func walk_to(goal: Vector3, safe: bool = true) -> bool:
	var route := arena.nav.find_path(player.global_position, goal)
	if route.is_empty():
		failures.append("no route from %s to %s" % [_point_text(player.global_position), _point_text(goal)])
		return false
	var from := flat(player.global_position)
	var index := 0
	var floors_seen := logged("floor:")
	var stood_at := flat(player.global_position)
	for tick in WALK_TICK_LIMIT * 2:
		var at := flat(player.global_position)
		# A crowd in a doorway stops a walker; a player would cut his way through.
		if walk_clears and tick % 45 == 44:
			if at.distance_to(stood_at) < 0.5:
				for enemy in enemies():
					if flat(enemy.global_position).distance_to(at) < 3.0:
						enemy.health.invulnerable = false
						if kill(enemy):
							walk_kills += 1
			stood_at = at
		while index < route.size() and flat(route[index]).distance_to(at) <= WALK_REACH:
			from = flat(route[index])
			index += 1
		# A case on the way pauses the game, an exit ends the floor: the walk is over.
		if index >= route.size() or director.state != FIGHT or logged("floor:") != floors_seen:
			release_all()
			return true
		var to := flat(route[index])
		var along := to - from
		var carrot := to
		if along.length() > 0.01:
			var done := clampf((at - from).dot(along.normalized()) + WALK_AHEAD, 0.0, along.length())
			carrot = from + along.normalized() * done
		var step := carrot - at
		# The nearest of the eight directions the keys can give.
		var lean := 0.4142
		_hold(&"move_left", step.x < -0.05 and absf(step.x) > absf(step.y) * lean)
		_hold(&"move_right", step.x > 0.05 and absf(step.x) > absf(step.y) * lean)
		_hold(&"move_up", step.y < -0.05 and absf(step.y) > absf(step.x) * lean)
		_hold(&"move_down", step.y > 0.05 and absf(step.y) > absf(step.x) * lean)
		if safe:
			player.health.heal(99.0)
		await physics_frames(1)
		var hall := hall_at(player.global_position)
		if hall >= 0:
			visited[hall] = true
	release_all()
	failures.append("the player did not walk to %s in %d ticks (stopped at %s, next waypoint %s)" % [
		_point_text(goal), WALK_TICK_LIMIT * 2, _point_text(player.global_position),
		_point_text(route[mini(index, route.size() - 1)]),
	])
	return false


func _on_woken(index: int) -> void:
	journal.append("woken:%d" % hall_of_garrison(index))


func _on_cleared(index: int) -> void:
	journal.append("cleared:%d" % hall_of_garrison(index))


# --- the lift -----------------------------------------------------------------------

func lift() -> Node3D:
	return exits.get_lift()


func lift_spot() -> ExitSpot:
	for spot in arena.layout.exits:
		if spot.kind == ExitSpot.LIFT:
			return spot
	return null


func hole_spots() -> Array[ExitSpot]:
	var out: Array[ExitSpot] = []
	for spot in arena.layout.exits:
		if spot.kind == ExitSpot.HOLE:
			out.append(spot)
	return out


## The floor point `out` metres in front of the lift doors (negative: inside the
## cabin) and `across` metres along the doorway from its middle.
func door_point(out: float, across: float = 0.0) -> Vector3:
	var spot := lift_spot()
	var side := Vector2(-spot.facing.y, spot.facing.x)
	var at := spot.position + spot.facing * out + side * across
	return arena.to_global(Vector3(at.x, 0.0, at.y))


## Where a world point lies relative to the doors: x along the doorway, y out of the cabin.
func from_doors(world: Vector3) -> Vector2:
	var spot := lift_spot()
	var local := arena.to_local(world)
	var offset := Vector2(local.x, local.z) - spot.position
	return Vector2(offset.dot(Vector2(-spot.facing.y, spot.facing.x)), offset.dot(spot.facing))


## Puts the player on a floor point at once.
func put_player(world: Vector3) -> void:
	await place_player(world.x, world.z)


## The movement key that walks into the cabin, by the way the lift faces.
func key_in() -> StringName:
	var facing := lift_spot().facing
	if absf(facing.x) > absf(facing.y):
		return &"move_left" if facing.x > 0.0 else &"move_right"
	return &"move_up" if facing.y > 0.0 else &"move_down"


func key_out() -> StringName:
	match key_in():
		&"move_left":
			return &"move_right"
		&"move_right":
			return &"move_left"
		&"move_up":
			return &"move_down"
	return &"move_up"


## Keeps an enemy on a floor point: wait_for() puts it back every tick.
func pin(enemy: Enemy, world: Vector3) -> void:
	pins[enemy] = world
	put_enemy(enemy, world)


func unpin(enemy: Enemy) -> void:
	pins.erase(enemy)


## Kills everybody but one enemy that is asleep, and returns it. The group it is
## taken from must be a group of one: killing its neighbours would wake it.
func lone_sleeper() -> Enemy:
	var chosen: Enemy = null
	for hall in halls().size():
		var members := group(hall)
		if members.size() == 1 and is_asleep(hall):
			chosen = members[0]
			break
	if chosen == null:
		failures.append("arrangement: the floor has no group of one that is asleep")
		return null
	for enemy in enemies():
		if enemy != chosen:
			enemy.health.invulnerable = false
			kill(enemy)
	await physics_frames(2)
	if not chosen.is_dormant():
		failures.append("arrangement: the kept enemy woke up")
		return null
	return chosen


## Steps the game until `condition` is true; with `safe` the player is healed
## every tick. Pinned enemies are put back on their points every tick.
func wait_for(condition: Callable, limit_ticks: int, safe: bool = true) -> bool:
	for tick in limit_ticks:
		if condition.call():
			return true
		if safe and is_instance_valid(player):
			player.health.heal(99.0)
		for enemy: Enemy in pins.keys():
			if is_instance_valid(enemy) and not enemy.health.is_dead():
				put_enemy(enemy, pins[enemy])
			else:
				pins.erase(enemy)
		await physics_frames(1)
	return bool(condition.call())


## Lets the game run for a time with nothing to wait for.
func idle(duration_sec: float, safe: bool = true) -> void:
	await wait_for(func() -> bool: return false, ticks_for(duration_sec), safe)


## Puts an enemy on a floor point at once.
func put_enemy(enemy: Enemy, world: Vector3) -> void:
	enemy.global_position = Vector3(world.x, enemy.global_position.y, world.z)
	enemy.velocity = Vector3.ZERO
	enemy.reset_physics_interpolation()


## A free point of the lift hall at least `away` metres from the doors, the
## nearest such point. Vector3.INF when the hall has none.
func lift_hall_point(away: float = 7.0) -> Vector3:
	var rect := halls()[hall_of_kind(RoomHall.LIFT)].rect
	var best := Vector3.INF
	var x := rect.position.x + 1.0
	while x < rect.end.x:
		var z := rect.position.y + 1.0
		while z < rect.end.y:
			var point := arena.to_global(Vector3(x, 0.0, z))
			var gap := from_doors(point).length()
			if gap > away and arena.layout.is_free(Vector2(x, z), 0.8) and (best == Vector3.INF or gap < from_doors(best).length()):
				best = point
			z += 1.0
		x += 1.0
	return best


## The last point of the way from the start of the floor to the lift that lies
## outside the lift hall: where the player stands before he walks in.
func before_lift_hall() -> Vector3:
	var hall := hall_of_kind(RoomHall.LIFT)
	var route := arena.nav.find_path(arena.get_player_spawn(), door_point(1.5))
	var outside := arena.get_player_spawn()
	for point in route:
		var local := arena.to_local(point)
		if halls()[hall].rect.grow(1.5).has_point(Vector2(local.x, local.z)):
			break
		outside = point
	return outside


## True when a world point is in the cabin or on the threshold of the lift.
func on_threshold(world: Vector3) -> bool:
	var at := from_doors(world)
	return (absf(at.x) <= ExitDirector.DOOR_WIDTH * 0.5 + ExitDirector.THRESHOLD_MARGIN
		and at.y >= -ExitDirector.CABIN_DEPTH and at.y <= ExitDirector.THRESHOLD_DEPTH)


## Enemies that belong to no group of the floor: they came by lift or through the hole.
func newcomers() -> Array[Enemy]:
	var out: Array[Enemy] = []
	var residents: Dictionary[Enemy, bool] = {}
	for hall in halls().size():
		for enemy in group(hall):
			residents[enemy] = true
	for enemy in enemies():
		if not residents.has(enemy):
			out.append(enemy)
	return out


## The kinds of a list of enemies, sorted: ["Heavy", "Raider", ...].
func kinds_of(list: Array[Enemy]) -> Array[String]:
	var out: Array[String] = []
	for enemy in list:
		out.append(kind_of(enemy))
	out.sort()
	return out


## Wakes the group of a place without the player going there: one of its
## fighters is scratched.
func wake_group(hall: int) -> void:
	for enemy in group(hall):
		enemy.hurtbox.take_hit(HitInfo.make(0.01, HitInfo.KIND_BULLET, player))
		break
	await physics_frames(2)


## Kills every living enemy that is not in `keep`.
func kill_all_but(keep: Array[Enemy]) -> void:
	for enemy in enemies():
		if not keep.has(enemy):
			enemy.health.invulnerable = false
			kill(enemy)
	await physics_frames(2)


## Steps the game until the lift is in `state`.
func wait_lift(state: ExitDirector.LiftState, limit_ticks: int) -> bool:
	return await wait_for(func() -> bool: return exits.lift_state == state, limit_ticks)


## Calls the lift from in front of its doors and waits until they are open.
func call_and_open() -> bool:
	await put_player(door_point(1.5))
	if not await wait_lift(WAITING, 10):
		failures.append("arrangement: the lift was not called (state %s)" % exits.lift_state)
		return false
	if not await wait_lift(OPEN, ticks_for(plan_wait() + 1.0)):
		failures.append("arrangement: the lift did not open (state %s)" % exits.lift_state)
		return false
	return true


## Seconds the lift of this floor takes to arrive.
func plan_wait() -> float:
	return plan().lift_wait if plan().lift_wait >= 0.0 else tuned(&"exit/lift_wait")


func _on_floor_started(floor_plan: FloorPlan) -> void:
	log.append("floor:%d" % floor_plan.number)


func _on_state_changed(state: RunDirector.State) -> void:
	log.append("state:%d" % state)
