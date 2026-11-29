## Soak bot: plays whole runs of the real main scene through real input (move,
## punch, dash). It walks to the nearest enemy along the room's route, punches it
## and dashes out of an attack that is about to land. It cannot die (it is healed
## every tick), so every run reaches the end unless something is broken: a room
## that never ends, a script error, a state that never changes. On the end screen
## of the last run it presses R and checks that the scene starts the same run again.
##
## Started by tools/soak.gd. Prints one line per run (game seconds to finish,
## hits the bot took, kills). The numbers are a smoke signal for balance, not a
## measure of it: the bot is no player.
extends RefCounted

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const PULSE_ACTIONS: Array[StringName] = [&"punch", &"dash"]
## The bot stops walking this close to its target: inside the reach of a punch.
const PUNCH_DISTANCE := 1.9
## The bot gets out of a brute's circle when this much of its telegraph is left.
const SLAM_FLEE_SEC := 0.55
## How far outside the circle it wants to be.
const SLAM_MARGIN := 0.8
## A creep winding up this close is dodged.
const CREEP_DANGER := 2.6
const TICK := 1.0 / 60.0
## The bot is as wide as the player's body, so wherever the player can stand a route starts.
const BODY_RADIUS := 0.42
## A waypoint nearer than this is where the bot stands already.
const WAYPOINT_SKIP := 0.2
## A direction key is held when the step has at least this share along its axis.
const AXIS_PRESS := 0.22

var _tree: SceneTree
var _room_limit_sec: float = 90.0
var _failures: PackedStringArray = []
var _runs_won: int = 0
var _hits_this_run: int = 0
var _hits_total: int = 0
var _dashes: int = 0
var _punches: int = 0
var _restarts: int = 0
## Instance id of a brute -> game seconds it has been telegraphing its slam.
var _telegraphs: Dictionary[int, float] = {}


## Plays one run per seed. True when every run was won.
func run(tree: SceneTree, seeds: Array[int], room_limit_sec: float) -> bool:
	_tree = tree
	_room_limit_sec = room_limit_sec
	Events.player_hit.connect(_on_player_hit)
	Events.player_dashed.connect(_on_player_dashed)
	Events.player_swung.connect(_on_player_swung)
	var main_script: GDScript = load("res://main.gd")
	var main_scene: PackedScene = load("res://main.tscn")
	for index in seeds.size():
		var run_seed := seeds[index]
		main_script.set(&"pending_seed", run_seed)
		var scene := main_scene.instantiate()
		tree.root.add_child(scene)
		tree.current_scene = scene
		await _play(scene, run_seed)
		_release_all()
		if index == seeds.size() - 1 and _failures.is_empty():
			scene = await _restart_from_end_screen(scene, run_seed)
		Engine.time_scale = 1.0
		tree.paused = false
		if is_instance_valid(scene):
			scene.queue_free()
		await tree.process_frame
		await tree.process_frame
	Events.player_hit.disconnect(_on_player_hit)
	Events.player_dashed.disconnect(_on_player_dashed)
	Events.player_swung.disconnect(_on_player_swung)
	if _failures.is_empty() and _runs_won != seeds.size():
		_failures.append("%d runs won, expected %d" % [_runs_won, seeds.size()])
	if _failures.is_empty() and (_punches == 0 or _dashes == 0):
		_failures.append("the input was not exercised: %d punches, %d dashes" % [_punches, _dashes])
	if _failures.is_empty() and _restarts != 1:
		_failures.append("the restart from the end screen was not exercised")
	if _failures.is_empty():
		print("SOAK DONE seeds=%d runs_won=%d hits_taken=%d punches=%d dashes=%d restarts=%d" % [
			seeds.size(), _runs_won, _hits_total, _punches, _dashes, _restarts,
		])
		return true
	for failure in _failures:
		printerr("FAIL soak: ", failure)
	print("SOAK FAILED %d problem(s)" % _failures.size())
	return false


func _on_player_hit(_hit: HitInfo) -> void:
	_hits_this_run += 1
	_hits_total += 1


func _on_player_dashed() -> void:
	_dashes += 1


func _on_player_swung() -> void:
	_punches += 1


## Presses R on the end screen of a finished run. The scene must reload itself and
## start a run with the same seed. Returns the scene that is current afterwards.
func _restart_from_end_screen(scene: Node, run_seed: int) -> Node:
	for pressed: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = &"drum_spin"
		event.pressed = pressed
		Input.parse_input_event(event)
		await _tree.process_frame
	for i in 10:
		if _tree.current_scene != null and _tree.current_scene != scene:
			break
		await _tree.process_frame
	var fresh := _tree.current_scene
	if fresh == null or fresh == scene:
		_failures.append("seed %d: R on the end screen did not reload the scene" % run_seed)
		return scene if is_instance_valid(scene) else null
	var director: RunDirector = fresh.get(&"director")
	if director == null or director.run == null or director.run.run_seed != run_seed:
		_failures.append("seed %d: the scene reloaded by R does not run the same seed" % run_seed)
	elif director.state != RunDirector.State.FIGHT:
		_failures.append("seed %d: the scene reloaded by R is not in a fight" % run_seed)
	else:
		_restarts += 1
		print("seed %d: R on the end screen started the same run again" % run_seed)
	return fresh


func _play(scene: Node, run_seed: int) -> void:
	var director: RunDirector = scene.get(&"director")
	var player: Node3D = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	var arena: Arena = scene.get(&"arena")
	var health := player.get_node(^"Health") as Health
	var room_time := 0.0
	var frame := 0
	_hits_this_run = 0
	_telegraphs.clear()

	while true:
		await _tree.physics_frame
		frame += 1
		health.heal(1000.0)
		match director.state:
			RunDirector.State.FIGHT:
				var step := TICK * Engine.time_scale
				room_time += step
				_fight(frame, step, player, waves, arena)
				if room_time > _room_limit_sec:
					_failures.append("seed %d: room %s not finished in %d s; alive: %s" % [
						run_seed, director.room_info().get("layout", "?"), int(_room_limit_sec),
						_describe_enemies(waves, player),
					])
					return
			RunDirector.State.VICTORY:
				_runs_won += 1
				print("seed %d: victory in room %s, %.1f s, hits taken %d, kills %d" % [
					run_seed, director.room_info().get("layout", "?"), room_time, _hits_this_run,
					director.run.kills,
				])
				return
			RunDirector.State.DEAD:
				_failures.append("seed %d: the bot died although it is healed every tick" % run_seed)
				return
			_:
				_release_all()


func _fight(frame: int, step: float, player: Node3D, waves: WaveDirector, arena: Arena) -> void:
	var away := _danger(step, player, waves)
	if away != Vector3.ZERO:
		# Out of the blow first: run from it and dash.
		_aim(player, away)
		_set_move(away)
		_set_action(&"punch", false)
		_set_action(&"dash", frame % 2 == 0)
		return
	_set_action(&"dash", false)
	var target := _nearest_enemy(player, waves)
	if target == null:
		_release_all()
		return
	var to_target := _flat(target.global_position - player.global_position)
	var distance := to_target.length()
	_aim(player, to_target)
	# Walk along the room's route; stand still once the fists reach.
	var move := Vector3.ZERO
	if distance > PUNCH_DISTANCE:
		move = _next_step(player, _route(arena, player.global_position, target.global_position))
	_set_move(move)
	# Pulse: pressed on even frames, released on odd ones, so every press is a new press.
	_set_action(&"punch", frame % 2 == 0 and distance <= PUNCH_DISTANCE + 0.3)


## Which way to get out of an attack that is about to land; zero when there is none.
func _danger(step: float, player: Node3D, waves: WaveDirector) -> Vector3:
	var away := Vector3.ZERO
	for enemy in waves.get_enemies():
		if not is_instance_valid(enemy):
			continue
		var offset := _flat(player.global_position - enemy.global_position)
		var brute := enemy as Brute
		if brute != null:
			if brute.state != Brute.State.TELEGRAPH:
				_telegraphs.erase(brute.get_instance_id())
				continue
			var shown: float = _telegraphs.get(brute.get_instance_id(), 0.0) + step
			_telegraphs[brute.get_instance_id()] = shown
			var left := brute.tune(&"brute/telegraph") - shown
			var from_centre := _flat(player.global_position - brute.slam_centre())
			if left <= SLAM_FLEE_SEC and from_centre.length() < brute.tune(&"brute/slam_radius") + SLAM_MARGIN:
				away += from_centre.normalized() if from_centre.length() > 0.05 else Vector3.BACK
			continue
		var creep := enemy as Creep
		if creep != null and creep.state == Creep.State.WINDUP and offset.length() < CREEP_DANGER:
			# Sideways: the lunge goes straight along the line it was aimed on.
			var aside := Vector3(-offset.z, 0.0, offset.x)
			away += aside.normalized() if aside.length() > 0.05 else Vector3.RIGHT
	for known: int in _telegraphs.keys():
		if not is_instance_id_valid(known):
			_telegraphs.erase(known)
	return away.normalized() if away.length() > 0.05 else Vector3.ZERO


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


## The nearest enemy that is past its spawn mark; with none, the nearest one of any kind.
func _nearest_enemy(player: Node3D, waves: WaveDirector) -> Node3D:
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
	return best if best != null else best_idle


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
