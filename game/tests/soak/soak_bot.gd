## Soak bot: plays whole runs of the real main scene through real input (move,
## melee, shoot, dash) and takes random implants. A loudspeaker that calls for
## reinforcements is shot when the bot has a round and a line to it. On a big
## floor it walks from hall to hall and wakes the groups. It cannot die (it is healed
## every tick), so every run reaches the end unless something is broken: a floor
## that never clears, a script error, a state that never changes.
##
## Started by tools/soak.gd. Prints one line per floor (game seconds to clear,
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
## The last seed of a soak plays the first design (one arena with waves, where the
## hunt lives); the others play big floors. Both stay covered by one soak.
const ARENA_SOURCE := &"soak_arena"
const TICK := 1.0 / 60.0

var _tree: SceneTree
var _floor_limit_sec: float = 150.0
var _failures: PackedStringArray = []
var _floors_cleared: int = 0
var _hits_this_floor: int = 0
var _hits_total: int = 0
var _calls_stopped: int = 0
var _calls_missed: int = 0


## Plays one run per seed. True when every run was won and every floor was counted.
func run(tree: SceneTree, seeds: Array[int], floor_limit_sec: float) -> bool:
	_tree = tree
	_floor_limit_sec = floor_limit_sec
	Events.player_hit.connect(_on_player_hit)
	Tuning.add_modifier(TUNING_SOURCE, &"hunt/fill_time", Tuning.Op.SET, HUNT_FILL_SEC)
	Tuning.add_modifier(TUNING_SOURCE, &"hunt/call_duration", Tuning.Op.SET, HUNT_CALL_SEC)
	var main_script: GDScript = load("res://main.gd")
	var main_scene: PackedScene = load("res://main.tscn")
	for index in seeds.size():
		var run_seed := seeds[index]
		var arenas := index == seeds.size() - 1
		Tuning.add_modifier(ARENA_SOURCE, RunState.BIG_FLOORS_KEY, Tuning.Op.SET, 0.0 if arenas else 1.0)
		print("seed %d plays %s" % [run_seed, "arenas with the hunt" if arenas else "big floors"])
		main_script.set(&"pending_seed", run_seed)
		var scene := main_scene.instantiate()
		tree.root.add_child(scene)
		tree.current_scene = scene
		await _play(scene, run_seed)
		_release_all()
		Engine.time_scale = 1.0
		scene.queue_free()
		await tree.process_frame
		await tree.process_frame
	Events.player_hit.disconnect(_on_player_hit)
	Tuning.remove_modifiers(TUNING_SOURCE)
	Tuning.remove_modifiers(ARENA_SOURCE)
	if _failures.is_empty() and (_calls_stopped == 0 or _calls_missed == 0):
		_failures.append("the hunt was not exercised: %d calls stopped, %d missed" % [_calls_stopped, _calls_missed])
	var expected_floors := seeds.size() * RunPlanner.floor_count()
	if _failures.is_empty() and _floors_cleared != expected_floors:
		_failures.append("%d floors cleared, expected %d" % [_floors_cleared, expected_floors])
	if _failures.is_empty():
		print("SOAK DONE seeds=%d floors=%d hits_taken=%d calls_stopped=%d calls_missed=%d" % [
			seeds.size(), _floors_cleared, _hits_total, _calls_stopped, _calls_missed,
		])
		return true
	for failure in _failures:
		printerr("FAIL soak: ", failure)
	print("SOAK FAILED %d problem(s)" % _failures.size())
	return false


func _on_player_hit(_hit: HitInfo) -> void:
	_hits_this_floor += 1
	_hits_total += 1


func _play(scene: Node, run_seed: int) -> void:
	var director: RunDirector = scene.get(&"director")
	var player: Node3D = scene.get(&"player")
	var waves: WaveDirector = scene.get(&"waves")
	var arena: Arena = scene.get(&"arena")
	var loadout: Node = scene.get(&"loadout")
	var hunt: Node = scene.get(&"hunt")
	var picks := RandomNumberGenerator.new()
	picks.seed = run_seed
	var floor_time := 0.0
	var frame := 0
	var floor_number := director.run.current().number
	_hits_this_floor = 0

	while true:
		await _tree.physics_frame
		frame += 1
		var health := player.get_node(^"Health") as Health
		health.heal(1000.0)

		match director.state:
			RunDirector.State.FIGHT:
				if director.run.current().number != floor_number:
					floor_number = director.run.current().number
					floor_time = 0.0
					_hits_this_floor = 0
				floor_time += TICK * Engine.time_scale
				_fight(frame, player, waves, arena, loadout, hunt)
				if floor_time > _floor_limit_sec:
					_failures.append("seed %d: floor %s not cleared in %d s; alive: %s" % [
						run_seed, director.run.current().describe(), int(_floor_limit_sec),
						_describe_enemies(waves, player),
					])
					return
			RunDirector.State.CHOOSING:
				_release_all()
				_report_floor(run_seed, director, floor_time, hunt)
				var offer := director.current_offer()
				if not director.choose_index(picks.randi() % offer.size()):
					_failures.append("seed %d: could not take an implant on floor %d" % [run_seed, floor_number])
					return
			RunDirector.State.VICTORY:
				_report_floor(run_seed, director, floor_time, hunt)
				print("seed %d: victory, implants: %s" % [run_seed, ", ".join(PackedStringArray(director.run.owned))])
				return
			RunDirector.State.DEAD:
				_failures.append("seed %d: the bot died on floor %d although it is healed every tick" % [run_seed, floor_number])
				return
			_:
				pass


func _fight(
	frame: int, player: Node3D, waves: WaveDirector, arena: Arena, loadout: Node, hunt: Node
) -> void:
	var target := _nearest_enemy(player, waves)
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
		var path := arena.nav.find_path(player.global_position, target.global_position)
		if not path.is_empty():
			move = path[0] - player.global_position
			move.y = 0.0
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


## The nearest enemy that fights. With none, the nearest one of any kind: on a
## big floor that is a sleeping group, and walking up to it wakes it.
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
	_set_action(&"move_left", flat.x < -0.35)
	_set_action(&"move_right", flat.x > 0.35)
	_set_action(&"move_up", flat.y < -0.35)
	_set_action(&"move_down", flat.y > 0.35)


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


func _report_floor(run_seed: int, director: RunDirector, floor_time: float, hunt: Node) -> void:
	_floors_cleared += 1
	var owned := director.run.owned.size()
	var stopped := 0
	var missed := 0
	if hunt != null:
		stopped = int(hunt.get(&"calls_interrupted"))
		missed = int(hunt.get(&"calls_completed"))
	_calls_stopped += stopped
	_calls_missed += missed
	print("seed %d floor %s: %.1f s, hits taken %d, implants %d, calls stopped %d, missed %d" % [
		run_seed, director.run.current().describe(), floor_time, _hits_this_floor, owned, stopped, missed,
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
