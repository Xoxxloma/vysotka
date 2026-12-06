# One soak run of many (rules §8ю.1, task 21, idea 14), driven by tools/soak_many.ps1:
# one seed a process. The soak bot (game/tests/soak/soak_bot.gd) plays the run to its end
# (both tiers, the roof when there is one); a watcher beside it writes, at each new room,
# the static memory and the tree's node count, and ends the run as stuck after `stuck`
# seconds of game time in a room with no progress (no hit or kill of an enemy, no wave, no
# door, no pickup, no change of the run's state or room).
#
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/soak_many.gd -- seed=7 [runs=2] [raw] [stuck=60] [tune=key:value,...] [nofight] [shots=<dir>]
#
# seed:  the run's seed; the bot is healed every tick (it goes to the run's end) unless `raw`.
# runs:  the seed's runs one after another in this process (2): the first loads what the
#        rooms need (a warm-up, hundreds of MB), a leak shows in the later ones.
# stuck: seconds of game time with no progress in a room before the run is called stuck.
# tune:  knobs set before the run, as key:value pairs (tools/soak.gd's).
# nofight: task 26's A4 - every enemy falls as it comes in; the bot only walks the rooms.
# shots: a windowed run (no --headless): a frame of each place a problem was found at, here.
#
# Lines: "ROOM seed=… n=… place=<tier>.<room> …" at each room, "END …" or "STUCK …" once,
# then the bot's own lines ("SOAK DONE …" / "SOAK FAILED …"). Task 26 (A3-A4), with
# game/tests/qa/qa_room_audit.gd in the tree: "ROOMCHECK … what=… at=… by=<body>" - the room
# as built half a second in (a door's floor or route blocked, a door not reached or only
# over a belt or a press, a spawn, a way in, a fused's spot or a choice's thing inside a
# body); "HEROCHECK" / "ENEMYCHECK" - the hero or an enemy inside a body (checked twice a
# second, an enemy twice running); "FRAMES … max_ms p99_ms over16" - a room's frame times
# past its first second (the CPU's when headless), its first second's worst apart.
# Exit: 0 - the bot's SOAK DONE; 1 - SOAK FAILED; 3 - stuck.
#
# This file must not name project classes: a --script main loop is compiled before the
# autoloads exist (tools/soak.gd). The bot and the run's nodes are reached by name.
extends SceneTree

const EXIT_STUCK := 3
## QA's audit of each room as built (task 26, A3-A4): its doors, spawns, routes.
const AUDIT := "res://tests/qa/qa_room_audit.gd"
## The rooms with a fight (TierPlan's and the boss's): their enemies' spawns and ways in checked.
const FOUGHT: Array[String] = ["skirmish", "fight", "horde", "elite", "boss"]


## Watches the run of the current scene: a line per room, its end, being stuck.
class Watcher:
	extends Node

	signal stuck

	var seed_value: int = 0
	var stuck_sec: float = 60.0
	## The runs of the seed in this process, one after another (the bot's: a scene each).
	var runs: int = 1
	## Task 26 (A3-A4): QA's room audit (game/tests/qa/qa_room_audit.gd), loaded by path.
	var audit: Script = null
	## A4: no fight - every enemy that comes in falls at once (the bot only walks the rooms).
	var no_fight: bool = false
	## A folder for a frame of each place a problem was found at (a windowed run only).
	var shots: String = ""
	var _run: int = 1
	## The arena's layout last audited; the frames left till the new one is (its props in).
	var _audited: Object = null
	var _audit_in: int = -1
	## The runtime checks' pace (frames), the enemies seen inside a body once (twice - said).
	var _check_in: int = 0
	var _inside_once: Dictionary = {}
	var _said: Dictionary = {}
	## The room's frame times (ms, the CPU's: headless draws nothing) and its first frames'.
	var _frames: PackedFloat32Array = PackedFloat32Array()
	var _frame_place: String = ""
	var _last_usec: int = 0
	var _shot_places: Dictionary = {}
	## The scene of a run that has ended: the next run's is waited for.
	var _old_scene: Node = null
	var _scene: Node = null
	var _director: Node = null
	var _place: String = ""
	var _rooms: int = 0
	var _time: float = 0.0
	var _since: float = 0.0
	var _top_tier: int = 0
	var _done: bool = false
	var _last_why: String = "start"

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		var events := get_tree().root.get_node_or_null(^"Events")
		if events == null:
			push_warning("soak_many: no Events autoload - progress only by rooms and states")
			return
		for name: StringName in [&"enemy_died", &"enemy_hit", &"wave_started", &"door_taken", &"module_resolved", &"boss_fell"]:
			_listen(events, name)

	## Connects `node`'s signal `name` (any number of arguments) to the progress.
	func _listen(node: Object, name: StringName) -> void:
		if not node.has_signal(name):
			return
		var count := 0
		for info: Dictionary in node.get_signal_list():
			if info["name"] == name:
				count = (info["args"] as Array).size()
		var progress := _progress.bind(String(name))
		node.connect(name, progress.unbind(count) if count > 0 else progress)

	func _progress(why: String) -> void:
		_since = 0.0
		_last_why = why

	func _state_name() -> String:
		var states: Variant = _director.get_script().get_script_constant_map().get("State", {})
		var state: Variant = _director.get(&"state")
		if states is Dictionary and state != null:
			var key: Variant = (states as Dictionary).find_key(int(state))
			if key != null:
				return String(key)
		return str(state)

	## A problem found: a line (once per what and place), a frame in a windowed run.
	func _say(kind: String, place: String, what: String, at: Vector3, by: String) -> void:
		var key := "%d|%s|%s|%s" % [_run, place, what, by]
		if _said.has(key):
			return
		_said[key] = true
		var template: Variant = _scene.get(&"arena").get(&"layout").get(&"id") if _scene != null and _scene.get(&"arena") != null else "?"
		print("%s seed=%d run=%d place=%s room=%s what=%s at=(%.1f,%.1f) by=%s t=%.1f" % [
			kind, seed_value, _run, place, str(template), what, at.x, at.z, by, _time,
		])
		_shoot(place, what)

	## The frame of a place, once (a windowed run: headless has no picture).
	func _shoot(place: String, what: String) -> void:
		if shots.is_empty() or DisplayServer.get_name() == "headless":
			return
		var key := "%d|%s" % [_run, place]
		if _shot_places.has(key):
			return
		_shot_places[key] = true
		await RenderingServer.frame_post_draw
		var image := get_viewport().get_texture().get_image()
		if image == null:
			return
		var file := shots.path_join("seed%d_run%d_%s_%s.png" % [seed_value, _run, place.replace(".", "-"), what])
		image.save_png(file)
		print("SHOT %s" % file)

	## The room's audit as built, its runtime checks (the hero, the enemies inside a
	## body), A4's no fight, the frame times. Each physics frame.
	func _room_checks(place: String) -> void:
		var arena: Variant = _scene.get(&"arena") if _scene != null else null
		if arena == null or not is_instance_valid(arena) or audit == null:
			return
		var layout: Variant = arena.get(&"layout")
		if layout != _audited:
			_audited = layout
			# Its props and breakables in: half a second (PropPreload's threads).
			_audit_in = 30
		if _audit_in > 0:
			_audit_in -= 1
			if _audit_in == 0:
				var type := str(_director.call(&"room_type")) if _director != null and _director.has_method(&"room_type") else ""
				for problem: Dictionary in audit.call(&"room", arena, FOUGHT.has(type)):
					_say("ROOMCHECK", place, problem["what"], problem["at"], problem["by"])
		var waves: Variant = _scene.get(&"waves")
		if no_fight and waves is Object and (waves as Object).has_method(&"get_enemies"):
			for enemy: Node in (waves as Object).call(&"get_enemies"):
				if is_instance_valid(enemy) and enemy.has_method(&"is_active") and enemy.call(&"is_active"):
					audit.call(&"fell", enemy, _scene.get(&"player"))
		_check_in -= 1
		if _check_in > 0:
			return
		_check_in = 30
		var player: Variant = _scene.get(&"player")
		if player is Node3D and is_instance_valid(player):
			var by: String = audit.call(&"body_at", arena, (player as Node3D).global_position, 0.2, 1 << 0)
			if not by.is_empty():
				_say("HEROCHECK", place, "hero_inside", (player as Node3D).global_position, by)
		if waves is Object and (waves as Object).has_method(&"get_enemies"):
			for enemy: Node in (waves as Object).call(&"get_enemies"):
				if not (enemy is Node3D) or not is_instance_valid(enemy):
					continue
				var at := (enemy as Node3D).global_position
				var by: String = audit.call(&"body_at", arena, at, 0.2, 1 << 0)
				var id := enemy.get_instance_id()
				if by.is_empty():
					_inside_once.erase(id)
				elif _inside_once.has(id):
					_say("ENEMYCHECK", place, "enemy_inside_%s" % str(enemy.get(&"role")), at, by)
				else:
					_inside_once[id] = true

	func _check_rewards() -> void:
		if _scene == null or not is_instance_valid(_scene) or _director == null:
			return
		var arena: Variant = _scene.get(&"arena")
		if arena == null:
			return
		for problem: Dictionary in audit.call(&"points", arena, audit.call(&"rewards_of", _director), "reward_blocked"):
			_say("ROOMCHECK", _place, problem["what"], problem["at"], problem["by"])

	## The room's frame times said as it ends: the worst, the 99th percentile, the frames
	## over 16.7 ms - past its first second (the loads of the room are its own line).
	func _frame_line(next_place: String) -> void:
		if not _frame_place.is_empty() and _frames.size() > 0:
			var all := _frames.duplicate()
			var settled := _frames.slice(mini(60, _frames.size()))
			var worst_first := 0.0
			for i in mini(60, all.size()):
				worst_first = maxf(worst_first, all[i])
			settled.sort()
			var worst := settled[settled.size() - 1] if settled.size() > 0 else 0.0
			var p99 := settled[int(floor(0.99 * float(settled.size() - 1)))] if settled.size() > 0 else 0.0
			var over := 0
			for value in settled:
				if value > 16.7:
					over += 1
			print("FRAMES seed=%d run=%d place=%s frames=%d first_s_max_ms=%.1f max_ms=%.1f p99_ms=%.1f over16=%d" % [
				seed_value, _run, _frame_place, all.size(), worst_first, worst, p99, over,
			])
		_frames = PackedFloat32Array()
		_frame_place = next_place

	func _physics_process(delta: float) -> void:
		if _done:
			return
		var scene := get_tree().current_scene
		if _old_scene != null:
			if scene == _old_scene or scene == null or not is_instance_valid(scene):
				# The next run's scene not yet in: not a hang either.
				_since += delta
				if _since >= stuck_sec:
					_done = true
					print("STUCK seed=%d run=%d place=- state=no-run t=%.1f no run started in %.0f s" % [seed_value, _run, _time, _since])
					stuck.emit()
				return
			_old_scene = null
		if scene != _scene:
			_scene = scene
			_director = scene.get(&"director") if scene != null else null
			if _director != null:
				_listen(_director, &"state_changed")
				_listen(_director, &"room_started")
				# The things of a choice: where they lie (a frame later - in the tree by then).
				if audit != null and _director.has_signal(&"rewards_offered"):
					_director.connect(&"rewards_offered", func(_kinds: Array, _amounts: Array) -> void: _check_rewards.call_deferred())
		var run: Variant = _director.get(&"run") if _director != null and is_instance_valid(_director) else null
		if run == null:
			# No run (the bot failed to start one, a script error): stuck too, not a hang.
			_since += delta
			if _since >= stuck_sec:
				_done = true
				print("STUCK seed=%d run=%d place=- state=no-run t=%.1f no run started in %.0f s" % [seed_value, _run, _time, _since])
				stuck.emit()
			return
		_time += delta
		_since += delta
		var place := "%d.%d" % [int(run.get(&"level")), int(run.get(&"room"))]
		# The frame's cost: the wall time since the last physics frame (headless runs them back to
		# back - each the whole step of the game; windowed with its drawing).
		var usec := Time.get_ticks_usec()
		if _last_usec > 0:
			_frames.append(float(usec - _last_usec) / 1000.0)
		_last_usec = usec
		_room_checks(place)
		if place != _place:
			_frame_line(place)
			_place = place
			_rooms += 1
			_since = 0.0
			_last_why = "room"
			_top_tier = maxi(_top_tier, int(run.get(&"level")))
			var type: Variant = _director.call(&"room_type") if _director.has_method(&"room_type") else ""
			print("ROOM seed=%d run=%d n=%d place=%s type=%s t=%.1f static_mb=%.2f nodes=%d objects=%d resources=%d" % [
				seed_value, _run, _rooms, place, str(type), _time, OS.get_static_memory_usage() / 1048576.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_COUNT)),
				int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)),
			])
		var state := _state_name()
		if state == "VICTORY" or state == "DEAD":
			_frame_line("")
			_audited = null
			print("END seed=%d run=%d outcome=%s rooms=%d tiers=%d place=%s t=%.1f static_mb=%.2f nodes=%d" % [
				seed_value, _run, "victory" if state == "VICTORY" else "death", _rooms, _top_tier, place, _time,
				OS.get_static_memory_usage() / 1048576.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			])
			if _run >= runs:
				_done = true
				return
			# The next run of the seed: counted anew from its own first room.
			_run += 1
			_old_scene = _scene
			_place = ""
			_rooms = 0
			_time = 0.0
			_since = 0.0
			_top_tier = 0
			_last_why = "next run"
			return
		if _since >= stuck_sec:
			_done = true
			var player: Variant = _scene.get(&"player")
			var at := (player as Node3D).global_position.snappedf(0.1) if player is Node3D else Vector3.ZERO
			var waves: Variant = _scene.get(&"waves")
			var alive := 0
			if waves is Object and (waves as Object).has_method(&"get_enemies"):
				alive = ((waves as Object).call(&"get_enemies") as Array).size()
			print("STUCK seed=%d run=%d place=%s state=%s t=%.1f no progress %.0f s (last: %s) player=%s alive=%d" % [
				seed_value, _run, place, state, _time, _since, _last_why, at, alive,
			])
			stuck.emit()


func _initialize() -> void:
	var run_seed := 1
	var raw := false
	var stuck_sec := 60.0
	var runs := 2
	var no_fight := false
	var shots := ""
	var tuned: Dictionary[StringName, float] = {}
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("seed="):
			run_seed = int(argument.trim_prefix("seed="))
		elif argument == "nofight":
			no_fight = true
		elif argument.begins_with("shots="):
			shots = argument.trim_prefix("shots=")
			DirAccess.make_dir_recursive_absolute(shots)
		elif argument.begins_with("runs="):
			runs = maxi(int(argument.trim_prefix("runs=")), 1)
		elif argument == "raw":
			raw = true
		elif argument.begins_with("stuck="):
			stuck_sec = float(argument.trim_prefix("stuck="))
		elif argument.begins_with("tune="):
			for pair in argument.trim_prefix("tune=").split(",", false):
				var parts := pair.split(":")
				if parts.size() != 2 or not parts[1].is_valid_float():
					printerr("FAIL soak_many: `%s` is not key:value" % pair)
					print("SOAK FAILED 1 problem(s)")
					quit(1)
					return
				tuned[StringName(parts[0])] = float(parts[1])
	await process_frame
	var bot_script := load("res://tests/soak/soak_bot.gd") as GDScript
	if bot_script == null or not bot_script.can_instantiate():
		printerr("FAIL soak_many: cannot load the bot script")
		print("SOAK FAILED 1 problem(s)")
		quit(1)
		return
	var watcher := Watcher.new()
	watcher.name = "SoakWatcher"
	watcher.seed_value = run_seed
	watcher.stuck_sec = stuck_sec
	watcher.runs = runs
	watcher.no_fight = no_fight
	watcher.shots = shots
	# Task 26 (A3-A4): QA's room audit, when the tree has it (an older export has not).
	if ResourceLoader.exists(AUDIT):
		watcher.audit = load(AUDIT) as Script
	if watcher.audit == null:
		print("soak_many: no room audit (%s) - rooms not checked" % AUDIT)
	elif no_fight:
		print("soak_many: no fight - every enemy falls as it comes in (A4)")
	root.add_child(watcher)
	watcher.stuck.connect(func() -> void: quit(EXIT_STUCK))
	var bot: Object = bot_script.new()
	# The seed `runs` times in a row: the first run loads what the rooms need, the next
	# ones show what memory and nodes do once it is loaded (a leak, not a warm-up).
	var healed: Array[int] = []
	var raws: Array[int] = []
	for i in runs:
		if raw:
			raws.append(run_seed)
		else:
			healed.append(run_seed)
	# The bot's own limit of a room far off: the watcher's no-progress decides stuck.
	var ok: bool = await bot.call(&"run", self, healed, raws, 36000.0, tuned)
	quit(0 if ok else 1)
