## Soak bot: plays whole runs of the real main scene, both levels, through real
## input (move, punch, dash, the drum, interact). It walks to the nearest enemy
## along the room's route, punches it, dashes out of an attack that is about to
## land and fires the drum whenever it is ready. In a cleared room it picks up a
## module that lies there, then walks into a door: the rest on even seeds, the
## fight on odd ones. On the install screen it answers through the director:
## the first empty chamber.
##
## Healed seeds: the bot is healed every tick and cannot die, so the run reaches
## its end unless something is broken (a room that never ends, a script error, a
## state that never changes); anything else is a failure. Raw seeds: no healing;
## how far the bot gets is a number about balance, not a failure.
##
## On the end screen of the last healed run it presses R and checks that the
## scene starts the same run again.
##
## Started by tools/soak.gd. Prints one line per run. The numbers are a smoke
## signal for balance, not a measure of it: the bot is no player.
extends RefCounted

const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const PULSE_ACTIONS: Array[StringName] = [&"punch", &"dash", &"drum_fire", &"interact"]
## The bot stops walking this close to its target: inside the reach of a punch.
const PUNCH_DISTANCE := 1.9
## The bot gets out of a brute's circle when this much of its telegraph is left.
const SLAM_FLEE_SEC := 0.55
## How far outside the circle it wants to be.
const SLAM_MARGIN := 0.8
## A creep winding up this close is dodged.
const CREEP_DANGER := 2.6
## Close enough to a module to press the key.
const PICKUP_DISTANCE := 1.0
const TICK := 1.0 / 60.0
## The bot is as wide as the player's body, so wherever the player can stand a route starts.
const BODY_RADIUS := 0.42
## A waypoint nearer than this is where the bot stands already.
const WAYPOINT_SKIP := 0.2
## A direction key is held when the step has at least this share along its axis.
const AXIS_PRESS := 0.22
const CHAMBERS := 6
## The bot lines up this far in front of a door before it walks in: along the
## wall it would pass through the doorway beside the one it wants.
const DOOR_LINE_UP := 3.0
const DOOR_LANE := 0.7

var _tree: SceneTree
var _room_limit_sec: float = 180.0
var _failures: PackedStringArray = []
var _runs_won: int = 0
var _rooms_total: int = 0
var _dashes: int = 0
var _punches: int = 0
var _restarts: int = 0
## Counters of the run in progress.
var _hits: int = 0
var _shots: Dictionary[StringName, int] = {}
var _resolved: Dictionary[StringName, int] = {}
var _doors: Dictionary[StringName, int] = {}
var _doors_total: Dictionary[StringName, int] = {}
var _shots_total: int = 0
var _pickups_total: int = 0
## Instance id of a brute -> game seconds it has been telegraphing its slam.
var _telegraphs: Dictionary[int, float] = {}


## Plays one run per seed: `raw_seeds` without healing first, then `seeds` healed.
## True when every healed run was won and the input was exercised.
func run(tree: SceneTree, seeds: Array[int], raw_seeds: Array[int], room_limit_sec: float) -> bool:
	_tree = tree
	_room_limit_sec = room_limit_sec
	Events.player_hit.connect(_on_player_hit)
	Events.player_dashed.connect(_on_player_dashed)
	Events.player_swung.connect(_on_player_swung)
	Events.drum_fired.connect(_on_drum_fired)
	Events.module_resolved.connect(_on_module_resolved)
	Events.door_taken.connect(_on_door_taken)
	var main_script: GDScript = load("res://main.gd")
	var main_scene: PackedScene = load("res://main.tscn")
	var order: Array[int] = []
	order.append_array(raw_seeds)
	order.append_array(seeds)
	for index in order.size():
		var run_seed := order[index]
		var healed := index >= raw_seeds.size()
		main_script.set(&"pending_seed", run_seed)
		var scene := main_scene.instantiate()
		tree.root.add_child(scene)
		tree.current_scene = scene
		await _play(scene, run_seed, healed)
		_release_all()
		if index == order.size() - 1 and healed and _failures.is_empty():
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
	Events.drum_fired.disconnect(_on_drum_fired)
	Events.module_resolved.disconnect(_on_module_resolved)
	Events.door_taken.disconnect(_on_door_taken)
	if _failures.is_empty() and _runs_won != seeds.size():
		_failures.append("%d healed runs won, expected %d" % [_runs_won, seeds.size()])
	if _failures.is_empty() and (_punches == 0 or _dashes == 0 or _shots_total == 0):
		_failures.append("the input was not exercised: %d punches, %d dashes, %d drum shots" % [_punches, _dashes, _shots_total])
	if _failures.is_empty() and not seeds.is_empty() and _restarts != 1:
		_failures.append("the restart from the end screen was not exercised")
	if _failures.is_empty() and not seeds.is_empty() and _doors_total.get(Door.KIND_NEXT, 0) == 0:
		_failures.append("no door was walked through")
	if _failures.is_empty():
		print("SOAK DONE healed=%d raw=%d runs_won=%d rooms=%d punches=%d dashes=%d shots=%d pickups=%d rests=%d restarts=%d" % [
			seeds.size(), raw_seeds.size(), _runs_won, _rooms_total, _punches, _dashes, _shots_total,
			_pickups_total, _doors_total.get(Door.KIND_REST, 0), _restarts,
		])
		return true
	for failure in _failures:
		printerr("FAIL soak: ", failure)
	print("SOAK FAILED %d problem(s)" % _failures.size())
	return false


func _on_player_hit(_hit: HitInfo) -> void:
	_hits += 1


func _on_player_dashed() -> void:
	_dashes += 1


func _on_player_swung() -> void:
	_punches += 1


func _on_drum_fired(result: Dictionary) -> void:
	var outcome: StringName = result.get("outcome", &"")
	_shots[outcome] = _shots.get(outcome, 0) + 1
	_shots_total += 1


func _on_module_resolved(_id: StringName, action: StringName, _chamber: int) -> void:
	_resolved[action] = _resolved.get(action, 0) + 1
	_pickups_total += 1


func _on_door_taken(kind: StringName) -> void:
	_doors[kind] = _doors.get(kind, 0) + 1
	_doors_total[kind] = _doors_total.get(kind, 0) + 1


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
	elif director.state != RunDirector.State.FIGHT or director.run.level != 1 or director.run.room != 1:
		_failures.append("seed %d: the scene reloaded by R is not in the first fight" % run_seed)
	else:
		_restarts += 1
		print("seed %d: R on the end screen started the same run again" % run_seed)
	return fresh


func _play(scene: Node, run_seed: int, healed: bool) -> void:
	var director: RunDirector = scene.get(&"director")
	var player: Node3D = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	var arena: Arena = scene.get(&"arena")
	var drum: DrumController = scene.get(&"drum")
	var health := player.get_node(^"Health") as Health
	var mode := "healed" if healed else "raw"
	var run_time := 0.0
	var room_time := 0.0
	var longest := 0.0
	var longest_room := ""
	var rooms_done := 0
	var place := "%d.%d" % [director.run.level, director.run.room]
	var frame := 0
	var outcome := ""
	_hits = 0
	_shots = {}
	_resolved = {}
	_doors = {}
	_telegraphs.clear()

	while outcome == "":
		await _tree.physics_frame
		frame += 1
		if healed:
			health.heal(1000.0)
		var now := "%d.%d" % [director.run.level, director.run.room]
		if now != place:
			rooms_done += 1
			if room_time > longest:
				longest = room_time
				longest_room = place
			place = now
			room_time = 0.0
			_telegraphs.clear()
		var step := TICK * Engine.time_scale
		match director.state:
			RunDirector.State.FIGHT:
				run_time += step
				room_time += step
				_fight(frame, step, player, waves, arena, drum)
			RunDirector.State.CLEARED:
				room_time += step
				_leave(frame, player, arena, director, run_seed)
			RunDirector.State.INSTALL:
				_release_all()
				_answer_install(director, drum)
			RunDirector.State.VICTORY:
				rooms_done += 1
				outcome = "victory"
			RunDirector.State.DEAD:
				outcome = "died in %s" % place
			_:
				_release_all()
		if outcome == "" and room_time > _room_limit_sec:
			_failures.append("seed %d (%s): room %s (%s) not finished in %d s, state %s; alive: %s" % [
				run_seed, mode, place, director.room_info().get("layout", "?"), int(_room_limit_sec),
				RunDirector.State.find_key(director.state), _describe_enemies(waves, player),
			])
			outcome = "stuck in %s" % place
	if room_time > longest:
		longest = room_time
		longest_room = place
	_rooms_total += rooms_done
	if outcome == "victory" and healed:
		_runs_won += 1
	elif healed and not outcome.begins_with("stuck"):
		_failures.append("seed %d: the healed bot %s" % [run_seed, outcome])
	print("seed %d (%s): %s, rooms %d/12, fight time %.0f s, longest room %s %.0f s, hits taken %d, hp left %d, kills %d, shots %d %s, modules %s, doors %s, scrap %d" % [
		run_seed, mode, outcome, rooms_done, run_time, longest_room, longest, _hits, roundi(health.hp),
		director.run.kills, _sum(_shots), _shots, _resolved, _doors, director.run.scrap,
	])


func _sum(counts: Dictionary[StringName, int]) -> int:
	var total := 0
	for key in counts:
		total += counts[key]
	return total


func _fight(
	frame: int, step: float, player: Node3D, waves: WaveDirector, arena: Arena, drum: DrumController
) -> void:
	_set_action(&"interact", false)
	# The drum whenever it is ready: pressed on even frames, so every press is a new press.
	var drum_ready := drum != null and drum.is_enabled() and drum.combat_active and drum.is_ready()
	_set_action(&"drum_fire", drum_ready and frame % 2 == 0)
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
		_set_move(Vector3.ZERO)
		_set_action(&"punch", false)
		return
	var to_target := _flat(target.global_position - player.global_position)
	var distance := to_target.length()
	_aim(player, to_target)
	# Walk along the room's route; stand still once the fists reach.
	var move := Vector3.ZERO
	if distance > PUNCH_DISTANCE:
		move = _next_step(player, _route(arena, player.global_position, target.global_position))
	_set_move(move)
	_set_action(&"punch", frame % 2 == 0 and distance <= PUNCH_DISTANCE + 0.3)


## A cleared room: the module that lies there first, then a door.
func _leave(frame: int, player: Node3D, arena: Arena, director: RunDirector, run_seed: int) -> void:
	_set_action(&"punch", false)
	_set_action(&"dash", false)
	_set_action(&"drum_fire", false)
	var pickups := director.get_pickups()
	if not pickups.is_empty():
		var pickup := pickups[0]
		var to_pickup := _flat(pickup.global_position - player.global_position)
		if to_pickup.length() > PICKUP_DISTANCE:
			_walk_to(player, arena, pickup.global_position)
			_set_action(&"interact", false)
		else:
			_set_move(Vector3.ZERO)
			_set_action(&"interact", frame % 2 == 0)
		return
	_set_action(&"interact", false)
	var door := _pick_door(arena, run_seed)
	if door == null:
		_set_move(Vector3.ZERO)
		return
	var inward := door.global_basis.z
	var from_door := _flat(player.global_position - door.global_position)
	var aside := absf(from_door.dot(door.global_basis.x))
	if aside > DOOR_LANE:
		_walk_to(player, arena, door.global_position + inward * DOOR_LINE_UP)
	else:
		# In front of the doorway: straight into it.
		_aim(player, -inward)
		_set_move(-from_door)


## The rest on even seeds, the fight on odd ones; otherwise the door there is.
func _pick_door(arena: Arena, run_seed: int) -> Door:
	var wanted := Door.KIND_REST if run_seed % 2 == 0 else Door.KIND_FIGHT
	var any: Door = null
	for door in arena.get_doors():
		if not door.is_open():
			continue
		if door.kind == wanted:
			return door
		if any == null:
			any = door
	return any


## The install screen, answered through the director: the first empty chamber,
## and when there is none the module goes to scrap.
func _answer_install(director: RunDirector, drum: DrumController) -> void:
	var id := director.offered_module()
	if drum != null:
		for chamber in CHAMBERS:
			if drum.drum.module_at(chamber) == ModuleDb.NONE and drum.can_install(chamber, id):
				if director.install(chamber):
					return
	director.scrap()


func _walk_to(player: Node3D, arena: Arena, goal: Vector3) -> void:
	var move := _next_step(player, _route(arena, player.global_position, goal))
	if move == Vector3.ZERO:
		move = _flat(goal - player.global_position)
	_aim(player, move)
	_set_move(move)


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
