# One soak run of many (rules §8ю.1, task 21, idea 14), driven by tools/soak_many.ps1:
# one seed a process. The soak bot (game/tests/soak/soak_bot.gd) plays the run to its end
# (both tiers, the roof when there is one); a watcher beside it writes, at each new room,
# the static memory and the tree's node count, and ends the run as stuck after `stuck`
# seconds of game time in a room with no progress (no hit or kill of an enemy, no wave, no
# door, no pickup, no change of the run's state or room).
#
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/soak_many.gd -- seed=7 [runs=2] [raw] [stuck=60] [tune=key:value,...]
#
# seed:  the run's seed; the bot is healed every tick (it goes to the run's end) unless `raw`.
# runs:  the seed's runs one after another in this process (2): the first loads what the
#        rooms need (a warm-up, hundreds of MB), a leak shows in the later ones.
# stuck: seconds of game time with no progress in a room before the run is called stuck.
# tune:  knobs set before the run, as key:value pairs (tools/soak.gd's).
#
# Lines: "ROOM seed=… n=… place=<tier>.<room> …" at each room, "END …" or "STUCK …" once,
# then the bot's own lines ("SOAK DONE …" / "SOAK FAILED …").
# Exit: 0 - the bot's SOAK DONE; 1 - SOAK FAILED; 3 - stuck.
#
# This file must not name project classes: a --script main loop is compiled before the
# autoloads exist (tools/soak.gd). The bot and the run's nodes are reached by name.
extends SceneTree

const EXIT_STUCK := 3


## Watches the run of the current scene: a line per room, its end, being stuck.
class Watcher:
	extends Node

	signal stuck

	var seed_value: int = 0
	var stuck_sec: float = 60.0
	## The runs of the seed in this process, one after another (the bot's: a scene each).
	var runs: int = 1
	var _run: int = 1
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
		if place != _place:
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
	var tuned: Dictionary[StringName, float] = {}
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("seed="):
			run_seed = int(argument.trim_prefix("seed="))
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
