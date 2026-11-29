## Soak bot: plays whole runs of the real main scene through real input (move,
## melee, shoot, dash) and takes random implants. A loudspeaker that calls for
## reinforcements is shot when the bot has a round and a line to it. On a big
## floor it walks from hall to hall and wakes the groups. On a level it fights
## whoever is awake, then goes for the implant cases and the carriers, then
## leaves: by lift, or through the weak slab on the runs that take the hole.
## It cannot die (it is healed every tick), so every run reaches the end unless
## something is broken: a floor that never ends, a script error, a state that
## never changes.
##
## Started by tools/soak.gd. Prints one line per floor (game seconds to finish,
## hits the bot took). The numbers are a smoke signal for balance, not a measure
## of it: the bot is no player.
extends RefCounted

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const PULSE_ACTIONS: Array[StringName] = [&"melee", &"shoot", &"dash"]
const MELEE_DISTANCE := 1.9
const SHOOT_MIN_DISTANCE := 3.5
const DASH_EVERY_SEC := 1.7
## How far in front of its wall the bot checks the line to a loudspeaker.
const SPEAKER_CLEARANCE := 0.9
const TUNING_SOURCE := &"soak"
## The bot clears a floor in seconds, long before the designed first call. The
## hunt is sped up for it, so calls, shots at loudspeakers and reinforcements
## happen on every floor of the soak.
const HUNT_FILL_SEC := 2.0
const HUNT_CALL_SEC := 1.5
## What each run of a soak plays, in turn: every kind of run stays covered.
enum Mode { LEVELS_LIFT, LEVELS_HOLE, BIG_FLOORS, ARENAS }
const MODES: Array[Mode] = [Mode.LEVELS_LIFT, Mode.LEVELS_HOLE, Mode.BIG_FLOORS, Mode.ARENAS]
const MODE_NAMES: Dictionary[Mode, String] = {
	Mode.LEVELS_LIFT: "levels, leaving by lift",
	Mode.LEVELS_HOLE: "levels, leaving through the hole where there is one",
	Mode.BIG_FLOORS: "big floors",
	Mode.ARENAS: "arenas with the hunt",
}
const MODE_SOURCE := &"soak_mode"
const TICK := 1.0 / 60.0
## The bot waits for the lift this far in front of its doors and rides this far inside.
const LIFT_WAIT_STEP := 1.5
const LIFT_RIDE_STEP := 1.3
## It shoots a weak slab from no farther than this.
const SLAB_RANGE := 6.0
## Close enough to a point the bot walks to.
const ARRIVED := 0.4
## The bot is as wide as the player's body, so wherever the player can stand a route starts.
## With the wider default agent a player pressed to a wall stands "inside" it for the
## route finder, is sent back to the middle of the cell and steps there and back for ever.
const BODY_RADIUS := 0.42
## A waypoint nearer than this is where the bot stands already.
const WAYPOINT_SKIP := 0.2
## A direction key is held when the step has at least this share along its axis.
const AXIS_PRESS := 0.22

var _tree: SceneTree
var _floor_limit_sec: float = 150.0
var _failures: PackedStringArray = []
var _floors_cleared: int = 0
var _floors_expected: int = 0
var _hits_this_floor: int = 0
var _hits_total: int = 0
var _calls_stopped: int = 0
var _calls_missed: int = 0
var _exits_by_lift: int = 0
var _exits_by_hole: int = 0
var _implants_from_cases: int = 0
var _use_hole: bool = false


## Plays one run per seed. True when every run was won and every floor was counted.
func run(tree: SceneTree, seeds: Array[int], floor_limit_sec: float) -> bool:
	_tree = tree
	_floor_limit_sec = floor_limit_sec
	Events.player_hit.connect(_on_player_hit)
	Events.exit_taken.connect(_on_exit_taken)
	Tuning.add_modifier(TUNING_SOURCE, &"hunt/fill_time", Tuning.Op.SET, HUNT_FILL_SEC)
	Tuning.add_modifier(TUNING_SOURCE, &"hunt/call_duration", Tuning.Op.SET, HUNT_CALL_SEC)
	var main_script: GDScript = load("res://main.gd")
	var main_scene: PackedScene = load("res://main.tscn")
	var modes_played: Array[Mode] = []
	for index in seeds.size():
		var run_seed := seeds[index]
		var mode := MODES[index % MODES.size()]
		modes_played.append(mode)
		var levels := mode == Mode.LEVELS_LIFT or mode == Mode.LEVELS_HOLE
		_use_hole = mode == Mode.LEVELS_HOLE
		Tuning.add_modifier(MODE_SOURCE, RunState.LEVELS_KEY, Tuning.Op.SET, 1.0 if levels else 0.0)
		Tuning.add_modifier(MODE_SOURCE, RunState.BIG_FLOORS_KEY, Tuning.Op.SET, 0.0 if mode == Mode.ARENAS else 1.0)
		print("seed %d plays %s" % [run_seed, MODE_NAMES[mode]])
		main_script.set(&"pending_seed", run_seed)
		var scene := main_scene.instantiate()
		tree.root.add_child(scene)
		tree.current_scene = scene
		await _play(scene, run_seed)
		_release_all()
		Engine.time_scale = 1.0
		tree.paused = false
		scene.queue_free()
		await tree.process_frame
		await tree.process_frame
	Events.player_hit.disconnect(_on_player_hit)
	Events.exit_taken.disconnect(_on_exit_taken)
	Tuning.remove_modifiers(TUNING_SOURCE)
	Tuning.remove_modifiers(MODE_SOURCE)
	if _failures.is_empty() and modes_played.has(Mode.ARENAS) and (_calls_stopped == 0 or _calls_missed == 0):
		_failures.append("the hunt was not exercised: %d calls stopped, %d missed" % [_calls_stopped, _calls_missed])
	if _failures.is_empty() and _floors_cleared != _floors_expected:
		_failures.append("%d floors finished, expected %d" % [_floors_cleared, _floors_expected])
	if _failures.is_empty() and modes_played.has(Mode.LEVELS_LIFT) and (_exits_by_lift == 0 or _implants_from_cases == 0):
		_failures.append("the levels were not exercised: %d lift rides, %d implants from cases" % [
			_exits_by_lift, _implants_from_cases,
		])
	if _failures.is_empty() and modes_played.has(Mode.LEVELS_HOLE) and _exits_by_hole == 0:
		_failures.append("no floor was left through the hole")
	if _failures.is_empty():
		print("SOAK DONE seeds=%d floors=%d hits_taken=%d calls_stopped=%d calls_missed=%d lift=%d hole=%d cases=%d" % [
			seeds.size(), _floors_cleared, _hits_total, _calls_stopped, _calls_missed,
			_exits_by_lift, _exits_by_hole, _implants_from_cases,
		])
		return true
	for failure in _failures:
		printerr("FAIL soak: ", failure)
	print("SOAK FAILED %d problem(s)" % _failures.size())
	return false


func _on_player_hit(_hit: HitInfo) -> void:
	_hits_this_floor += 1
	_hits_total += 1


func _on_exit_taken(kind: StringName) -> void:
	if kind == ExitSpot.HOLE:
		_exits_by_hole += 1
	else:
		_exits_by_lift += 1


func _play(scene: Node, run_seed: int) -> void:
	var director: RunDirector = scene.get(&"director")
	var player: Node3D = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	var arena: Arena = scene.get(&"arena")
	var loadout: Node = scene.get(&"loadout")
	var hunt: Node = scene.get(&"hunt")
	var exits: ExitDirector = scene.get(&"exits")
	var picks := RandomNumberGenerator.new()
	picks.seed = run_seed
	var levels := director.run.is_levels
	var floor_time := 0.0
	var frame := 0
	var floor_plan := director.run.current()
	_floors_expected += director.run.floors.size()
	_hits_this_floor = 0

	while true:
		await _tree.physics_frame
		frame += 1
		var health := player.get_node(^"Health") as Health
		health.heal(1000.0)

		match director.state:
			RunDirector.State.FIGHT:
				if director.run.current() != floor_plan:
					# A level ends by an exit, with no choice in between: count it here.
					if levels:
						_report_floor(run_seed, floor_plan, director, floor_time, hunt)
					floor_plan = director.run.current()
					floor_time = 0.0
					_hits_this_floor = 0
				floor_time += TICK * Engine.time_scale
				if levels:
					_play_level(frame, player, waves, arena, loadout, hunt, exits)
				else:
					_fight(frame, player, waves, arena, loadout, hunt, _nearest_enemy(player, waves, true))
				if floor_time > _floor_limit_sec:
					_failures.append("seed %d: floor %s not finished in %d s; alive: %s" % [
						run_seed, director.run.current().describe(), int(_floor_limit_sec),
						_describe_enemies(waves, player),
					])
					return
			RunDirector.State.CHOOSING:
				_release_all()
				if levels:
					_implants_from_cases += 1
				else:
					_report_floor(run_seed, floor_plan, director, floor_time, hunt)
				var offer := director.current_offer()
				if not director.choose_index(picks.randi() % offer.size()):
					_failures.append("seed %d: could not take an implant on floor %d" % [run_seed, floor_plan.number])
					return
			RunDirector.State.VICTORY:
				_report_floor(run_seed, floor_plan, director, floor_time, hunt)
				print("seed %d: victory, implants: %s" % [run_seed, ", ".join(PackedStringArray(director.run.owned))])
				return
			RunDirector.State.DEAD:
				_failures.append("seed %d: the bot died on floor %d although it is healed every tick" % [run_seed, floor_plan.number])
				return
			_:
				pass


## One tick on a level: fight whoever is awake; with nobody awake, go where the
## floor has something to give, and then leave.
func _play_level(
	frame: int, player: Node3D, waves: WaveDirector, arena: Arena, loadout: Node, hunt: Node,
	exits: ExitDirector
) -> void:
	var awake := _nearest_enemy(player, waves, false)
	if awake != null:
		_fight(frame, player, waves, arena, loadout, hunt, awake)
		return
	_set_action(&"melee", false)
	_set_action(&"dash", false)
	var gun: Node = loadout.get(&"gun")
	var ammo := int(gun.get(&"ammo")) if gun != null else 0

	# What a carrier left behind, then the carriers themselves.
	var case := _nearest_in_group(player, ImplantCase.GROUP)
	if case != null:
		_set_action(&"shoot", false)
		_walk_to(player, arena, case.global_position)
		return
	var carrier := _nearest_in_group(player, &"carriers")
	if carrier != null:
		_set_action(&"shoot", false)
		_walk_to(player, arena, carrier.global_position)
		return

	var slab: Node3D = null
	if _use_hole:
		for candidate in exits.get_slabs():
			slab = candidate
	if slab != null:
		_leave_through(frame, player, waves, arena, slab, ammo)
		return
	_set_action(&"shoot", false)
	if exits.has_lift():
		_leave_by_lift(player, arena, exits)
	else:
		_release_all()


func _leave_by_lift(player: Node3D, arena: Arena, exits: ExitDirector) -> void:
	var spot: ExitSpot = null
	for candidate in arena.layout.exits:
		if candidate.kind == ExitSpot.LIFT:
			spot = candidate
	var is_open := exits.lift_state == ExitDirector.LiftState.OPEN or exits.lift_state == ExitDirector.LiftState.CLOSING
	var point := spot.position + spot.facing * (-LIFT_RIDE_STEP if is_open else LIFT_WAIT_STEP)
	var goal := arena.to_global(Vector3(point.x, 0.0, point.y))
	if is_open:
		# The cabin is behind the doors, which the route finder knows nothing about: walk straight in.
		var front := spot.position + spot.facing * LIFT_WAIT_STEP
		var front_world := arena.to_global(Vector3(front.x, 0.0, front.y))
		var local := arena.to_local(player.global_position)
		var offset := Vector2(local.x, local.z) - spot.position
		var out := offset.dot(spot.facing)
		var aside := absf(offset.dot(Vector2(-spot.facing.y, spot.facing.x)))
		if out > DOOR_REACH or aside > DOOR_ASIDE:
			_walk_to(player, arena, front_world)
		else:
			_aim(player, goal - player.global_position)
			_set_move(goal - player.global_position)
		return
	_walk_to(player, arena, goal)


## From this near in front of the doors, and this near to their middle, the bot walks straight into the cabin.
const DOOR_REACH := 2.5
const DOOR_ASIDE := 1.2


## A whole slab is shot from a few metres; a broken one is walked into. With an
## empty gun the bot goes and wakes somebody: a swing loads a round.
func _leave_through(
	frame: int, player: Node3D, waves: WaveDirector, arena: Arena, slab: Node3D, ammo: int
) -> void:
	if slab.call(&"is_broken"):
		_set_action(&"shoot", false)
		_aim(player, slab.global_position - player.global_position)
		if arena.nav.is_walkable_line(player.global_position, slab.global_position):
			_set_move(slab.global_position - player.global_position)
		else:
			_walk_to(player, arena, slab.global_position)
		return
	if ammo <= 0:
		_set_action(&"shoot", false)
		var sleeper := _nearest_enemy(player, waves, true)
		if sleeper != null:
			_walk_to(player, arena, sleeper.global_position)
		return
	var to_slab := _flat(slab.global_position - player.global_position)
	var in_range := to_slab.length() <= SLAB_RANGE and to_slab.length() > 1.5 \
		and arena.nav.is_walkable_line(player.global_position, slab.global_position)
	if in_range:
		_set_move(Vector3.ZERO)
		_aim(player, to_slab)
		_set_action(&"shoot", frame % 2 == 0)
	else:
		_set_action(&"shoot", false)
		if to_slab.length() <= 1.5:
			# Standing on it: step back the way the room allows.
			_set_move(-to_slab if to_slab.length() > 0.05 else Vector3.RIGHT)
		else:
			_walk_to(player, arena, slab.global_position)


func _walk_to(player: Node3D, arena: Arena, goal: Vector3) -> void:
	var move := Vector3.ZERO
	if _flat(goal - player.global_position).length() > ARRIVED:
		move = _next_step(player, _route(arena, player.global_position, goal))
	_aim(player, move)
	_set_move(move)


## Which way to walk along a route: towards its first waypoint that is not underfoot.
func _next_step(player: Node3D, path: PackedVector3Array) -> Vector3:
	for index in path.size():
		var step := _flat(path[index] - player.global_position)
		if step.length() > WAYPOINT_SKIP or index == path.size() - 1:
			return step
	return Vector3.ZERO


func _route(arena: Arena, from: Vector3, to: Vector3) -> PackedVector3Array:
	return arena.nav.with_radius(BODY_RADIUS).find_path(from, to)


func _aim(player: Node3D, direction: Vector3) -> void:
	var flat := _flat(direction)
	if flat.length() > 0.01 and player.has_method(&"set_aim_override"):
		player.call(&"set_aim_override", flat.normalized())


func _nearest_in_group(player: Node3D, group: StringName) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for node: Node in _tree.get_nodes_in_group(group):
		var node_3d := node as Node3D
		if node_3d == null or not node_3d.is_inside_tree() or node_3d.is_queued_for_deletion():
			continue
		var health := node_3d.get_node_or_null(^"Health") as Health
		if health != null and health.is_dead():
			continue
		var distance := node_3d.global_position.distance_squared_to(player.global_position)
		if distance < best_distance:
			best_distance = distance
			best = node_3d
	return best


func _fight(
	frame: int, player: Node3D, _waves: WaveDirector, arena: Arena, loadout: Node, hunt: Node,
	target: Node3D
) -> void:
	if target == null:
		_release_all()
		return
	var to_target := target.global_position - player.global_position
	to_target.y = 0.0
	var distance := to_target.length()
	var gun: Node = loadout.get(&"gun")
	var has_ammo: bool = gun != null and int(gun.get(&"ammo")) > 0
	# A calling loudspeaker comes before the enemies: aim at it instead.
	var speaker := _speaker_to_shoot(player, arena, hunt) if has_ammo else null
	var aim := to_target
	if speaker != null:
		aim = speaker.global_position - player.global_position
		aim.y = 0.0
	if aim.length() > 0.01 and player.has_method(&"set_aim_override"):
		player.call(&"set_aim_override", aim.normalized())

	# Walk along the room's route; stand still once in melee range.
	var move := Vector3.ZERO
	if distance > MELEE_DISTANCE:
		move = _next_step(player, _route(arena, player.global_position, target.global_position))
	_set_move(move)

	# Pulse: pressed on even frames, released on odd ones, so every press is a new press.
	var down := frame % 2 == 0
	_set_action(&"melee", down and speaker == null and distance <= MELEE_DISTANCE + 0.4)
	var clear_shot := arena.nav.is_walkable_line(player.global_position, target.global_position)
	var shoot_enemy := has_ammo and clear_shot and distance >= SHOOT_MIN_DISTANCE
	_set_action(&"shoot", down and (speaker != null or shoot_enemy))
	var dash_period := int(DASH_EVERY_SEC * 60.0)
	_set_action(&"dash", frame % dash_period == 0)


## The loudspeaker that is calling for reinforcements, when the bot has a line to it.
func _speaker_to_shoot(player: Node3D, arena: Arena, hunt: Node) -> Node3D:
	if hunt == null or not hunt.has_method(&"calling_speaker"):
		return null
	var speaker: Node3D = hunt.call(&"calling_speaker")
	if speaker == null:
		return null
	var in_front := speaker.global_position - speaker.global_basis.z * SPEAKER_CLEARANCE
	if not arena.nav.is_walkable_line(player.global_position, in_front):
		return null
	return speaker


## The nearest enemy that fights. With none and `or_idle`, the nearest one of any
## kind: on a big floor that is a sleeping group, and walking up to it wakes it.
func _nearest_enemy(player: Node3D, waves: WaveDirector, or_idle: bool) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	var best_idle: Node3D = null
	var best_idle_distance := INF
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var distance := enemy.global_position.distance_squared_to(player.global_position)
		if enemy.has_method(&"is_active") and not enemy.call(&"is_active"):
			if distance < best_idle_distance:
				best_idle_distance = distance
				best_idle = enemy
			continue
		if distance < best_distance:
			best_distance = distance
			best = enemy
	if best != null or not or_idle:
		return best
	return best_idle


func _set_move(direction: Vector3) -> void:
	var flat := Vector2(direction.x, direction.z)
	if flat.length() > 0.05:
		flat = flat.normalized()
	else:
		flat = Vector2.ZERO
	# A low threshold: a step that is mostly along one axis still leans to the
	# side it needs, so the bot slides off a corner and does not push into it.
	_set_action(&"move_left", flat.x < -AXIS_PRESS)
	_set_action(&"move_right", flat.x > AXIS_PRESS)
	_set_action(&"move_up", flat.y < -AXIS_PRESS)
	_set_action(&"move_down", flat.y > AXIS_PRESS)


func _set_action(action: StringName, pressed: bool) -> void:
	if pressed:
		if not Input.is_action_pressed(action):
			Input.action_press(action)
	elif Input.is_action_pressed(action):
		Input.action_release(action)


func _release_all() -> void:
	for action in MOVE_ACTIONS + PULSE_ACTIONS:
		if Input.is_action_pressed(action):
			Input.action_release(action)


func _report_floor(
	run_seed: int, plan: FloorPlan, director: RunDirector, floor_time: float, hunt: Node
) -> void:
	_floors_cleared += 1
	var owned := director.run.owned.size()
	var stopped := 0
	var missed := 0
	# On a level the hunt has already started the next floor from zero.
	if hunt != null and not plan.is_level():
		stopped = int(hunt.get(&"calls_interrupted"))
		missed = int(hunt.get(&"calls_completed"))
	_calls_stopped += stopped
	_calls_missed += missed
	print("seed %d floor %s: %.1f s, hits taken %d, implants %d, calls stopped %d, missed %d" % [
		run_seed, plan.describe(), floor_time, _hits_this_floor, owned, stopped, missed,
	])


func _describe_enemies(waves: WaveDirector, player: Node3D) -> String:
	var parts := PackedStringArray()
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var state: Variant = enemy.get(&"state")
		parts.append("%s at %s (%.1f m from the player, state %s)" % [
			enemy.name, enemy.global_position.snappedf(0.1),
			enemy.global_position.distance_to(player.global_position), state,
		])
	return "; ".join(parts) if not parts.is_empty() else "none"


static func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0.0, vector.z)
