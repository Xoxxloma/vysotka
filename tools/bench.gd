# The frame bench (rules §8н.6, §8н.15б «Стенд кадров», task 19): one situation of
# the game, in a window (never headless, never --fixed-fps), played by the gate's
# bot for `seconds` of wall clock; every frame's time by the clock
# (Time.get_ticks_usec), written as one JSON line.
#
#   godot --audio-driver Dummy --path game --script <abs>/tools/bench.gd -- situation=horde_psy75 seed=7 seconds=60 out=<abs file.jsonl> [label=run1]
#
# Silent by default (Godot runs without sound, .claude/roles/_common.md: tools/bench.ps1 passes --audio-driver Dummy,
# its -Audio switch the sound on for the full measure); the line says which driver played ("audio").
#
# Situations: fight (a fight room), horde (the horde), horde_psy75 (the horde at
# psychosis 75: phantoms, the screen's glitches - its seed one whose room has the
# ad hologram and breakable assemblies), boss (her arena), shelter (the basement
# with the three, the hero walking round). The window full screen at the
# monitor's own size (the first start's, §8н.15б), vsync off, no frame cap.
# The author's plan 26, А7 - the worst case: worst (tier 2's horde, its waves
# all at once, one of them an elite, psychosis 75 with its phantoms, every
# chamber's effect cast in turn - CASTS, the cursed one too - the enemies' bars
# on, as the settings come) and brigade_worst (the Brigade's arena the same).
#
# Besides the frames: the engine's monitors as means and peaks - process and
# physics time, the GPU's and the CPU's render time of the main viewport, draw
# calls, objects and primitives in a frame, nodes, enemies - what eats a frame.
#
# This file names no project class (a --script runner compiles before the
# autoloads exist): the game's scripts are loaded at run time.
extends SceneTree

## Its user:// only under .logs (engineering §9.4): the runner's check.
const RUNNER := preload("res://tests/test_runner.gd")

## The run's states (RunDirector extends it), loaded where they are read: a preload
## would compile the game's scripts before its autoloads (the header's rule).
const RUN_LIVE := "res://run/run_live.gd"
const SITUATIONS := ["fight", "horde", "horde_psy75", "boss", "shelter", "workshop", "brigade", "roof", "flats", "worst", "brigade_worst", "route"]
## Plan 26, А7 (the night bot's SPIKE lines: the first loads): route - a run from
## its first frame, the shelter, the hall and the rooms by the bot, till ROUTE_END
## begins; every frame counted, each room's start with what PropPreload holds.
const ROUTE_END := "1.3"
## Plan 26, А7: the worst cases' casts, one every CAST_EVERY s in turn (&"discharge":
## a screen's discharge, §8яу.19 - the cursed chamber's blast was), all their zones
## and flights over each other.
const WORST := ["worst", "brigade_worst"]
const CASTS: Array[StringName] = [&"wave", &"arson", &"heartburst", &"chain", &"stun", &"casing", &"uppercut", &"stim", &"lunge", &"ram", &"discharge"]
const CAST_EVERY := 0.35
## The first wall seconds after the fight begins are not counted (the room's
## first frames build things once).
const WARMUP_SEC := 2.0
const PSYCHOSIS := 75.0
## The bench's own files (its user:// is APPDATA's, set by bench.ps1).
const SETTINGS_FILE := "user://bench_settings.cfg"
const META_FILE := "user://bench_meta.cfg"

var _situation := "horde"
var _casts := 0
var _cast_left := 0.0
var _elite_made := false
var _seed := 7
var _seconds := 60.0
var _out := ""
var _label := ""
var _frames: PackedFloat32Array = PackedFloat32Array()
var _monitors := {}
var _last_usec := 0
var _measuring := false
## The fight's frames counted so far (s): the fight situations count only FIGHT.
var _measured_sec := 0.0
## Rules (the lead): the hitches - a frame over HITCH_MS - each with when it came
## (s since the fight began), how long, the state, the nodes it added and the
## game's events in it.
const HITCH_MS := 50.0
var _hitches: Array = []
var _events_now: PackedStringArray = PackedStringArray()
var _state_now := ""
var _nodes_before := 0
var _started_usec := 0
var _clock_usec := 0
var _scene_usec := 0
## The enemies seen so far (instance ids): a hitch names the new ones' kinds.
var _enemies_seen := {}
## The route's rooms (place, when, PropPreload held/asked, layout) and where it is.
var _rooms: Array = []
var _place_now := ""
## The route: the hero still in the shelter this long (s) before the bot leaves.
var _stand := 0.0


func _initialize() -> void:
	if RUNNER.refuses_user_dir(self):
		return
	for argument in OS.get_cmdline_user_args():
		var parts := argument.split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"situation":
				_situation = parts[1]
			"seed":
				_seed = int(parts[1])
			"seconds":
				_seconds = float(parts[1])
			"out":
				_out = parts[1]
			"label":
				_label = parts[1]
			"stand":
				_stand = float(parts[1])
	if not SITUATIONS.has(_situation):
		printerr("BENCH FAILED: no situation %s (%s)" % [_situation, SITUATIONS])
		quit(2)
		return
	# A watchdog: the run never outlives its minutes.
	create_timer(_seconds + 240.0, true, false, true).timeout.connect(func() -> void:
		printerr("BENCH FAILED: watchdog")
		quit(3))
	await process_frame
	var settings := root.get_node("Settings")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_FILE))
	settings.set(&"path", SETTINGS_FILE)
	settings.call(&"reload")
	settings.call(&"set_flash_seen", true)
	settings.call(&"set_vsync", false)
	settings.call(&"set_fps_cap", 0)
	settings.call(&"set_window_mode", 1)
	settings.call(&"apply_screen")
	var meta_store := load("res://core/save/meta_store.gd") as GDScript
	meta_store.set(&"path", META_FILE)
	meta_store.call(&"new_game")
	var tuning := root.get_node("Tuning")
	for key: StringName in _knobs():
		tuning.call(&"set_value", key, _knobs()[key])
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var events := root.get_node("Events")
	for info: Dictionary in events.get_signal_list():
		var signal_name: String = info["name"]
		if signal_name == "psychosis_changed" or signal_name == "armor_changed":
			continue
		events.connect(signal_name, _on_event.bind(signal_name))
	(load("res://main.gd") as GDScript).set(&"pending_seed", _seed)
	var scene: Node = (load("res://main.tscn") as PackedScene).instantiate()
	scene.child_entered_tree.connect(func(node: Node) -> void:
		if node.name == "RunLog":
			node.set(&"directory", ""))
	root.add_child(scene)
	current_scene = scene
	await _play(scene)
	_write()
	quit(0)


## The knobs of the situation (set before the run, as F1 would).
func _knobs() -> Dictionary:
	var knobs := {&"story/intro": 0.0}
	match _situation:
		"fight":
			knobs.merge({&"run/basement": 0.0, &"tier/skirmishes": 0.0, &"tier/fights": 1.0, &"tier/hordes": 0.0, &"tier/elites": 0.0})
		"horde", "horde_psy75":
			knobs.merge({&"run/basement": 0.0, &"tier/skirmishes": 0.0, &"tier/fights": 0.0, &"tier/hordes": 1.0, &"tier/elites": 0.0})
		"boss":
			knobs.merge({&"run/basement": 0.0, &"run/start_at_boss": 1.0})
		"shelter":
			knobs.merge({&"run/basement": 1.0})
		# game-developer2's perf pass of task 21's content (the lead): tier 2's
		# fight (the workshops' haze), the Brigade's, the roof's (its city), a
		# fight of tier 1 (its corridors' background flats: by the seed).
		"workshop":
			knobs.merge({&"run/basement": 0.0, &"run/start_tier": 2.0, &"run/roof": 0.0, &"tier/skirmishes": 0.0, &"tier/fights": 1.0, &"tier/hordes": 0.0, &"tier/elites": 0.0, &"tier/event_rooms": 0.0})
		"brigade":
			knobs.merge({&"run/basement": 0.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0, &"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"run/roof": 0.0})
		"roof":
			knobs.merge({&"run/basement": 0.0, &"run/start_tier": 3.0, &"run/roof": 1.0, &"roof/intro": 0.0})
		"flats":
			knobs.merge({&"run/basement": 0.0, &"tier/skirmishes": 1.0, &"tier/fights": 0.0, &"tier/hordes": 0.0, &"tier/elites": 0.0})
		# Plan 26, А7: tier 2's horde, every wave of it at once (the next one as soon
		# as any share is left alive).
		"worst":
			knobs.merge({&"run/basement": 0.0, &"run/start_tier": 2.0, &"run/roof": 0.0, &"tier/skirmishes": 0.0, &"tier/fights": 0.0,
				&"tier/hordes": 1.0, &"tier/elites": 0.0, &"tier/event_rooms": 0.0, &"wave/next_at_alive_share": 1.0,
				# Tough enough to last the measure under every chamber's cast.
				&"t2/enemy_hp": 20.0})
		"brigade_worst":
			knobs.merge({&"run/basement": 0.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0, &"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"run/roof": 0.0})
		"route":
			# The game's own start (the shelter, the hall), no comic's page to wait on.
			knobs.merge({&"story/comics": 0.0})
	return knobs


func _play(scene: Node) -> void:
	var director: Node = scene.get(&"director")
	var player: Node3D = scene.get(&"player")
	var waves: Node = scene.get(&"waves")
	var arena: Node = scene.get(&"arena")
	var drum: Node = scene.get(&"drum")
	var health: Node = player.get_node(^"Health")
	var bot: Object = (load("res://tests/soak/soak_bot.gd") as GDScript).new()
	bot.set(&"_tree", self)
	# The run's offers (a module's install, its circle) answered as the bot answers them.
	bot.call(&"_listen_to_offers", director)
	var states: Dictionary = (load(RUN_LIVE) as GDScript).get_script_constant_map()["State"]
	if _situation == "route":
		await _play_route(director, player, waves, arena, drum, health, bot, states)
		bot.call(&"_release_all")
		_monitors["fight_sec"] = snappedf(_measured_sec, 0.1)
		return
	var fighting := _situation != "shelter"
	var started := -1
	var frame := 0
	var walk := 0.0
	while true:
		await physics_frame
		frame += 1
		health.call(&"heal", 1000.0)
		if (_situation == "horde_psy75" or WORST.has(_situation)) and drum.call(&"psychosis_total") != PSYCHOSIS:
			drum.call(&"set_psychosis_total", PSYCHOSIS)
		var state := String(states.find_key(director.get(&"state")))
		if fighting and state == "FIGHT":
			if started < 0:
				started = Time.get_ticks_msec()
			if WORST.has(_situation):
				_worsen(waves)
			bot.call(&"_fight", frame, 1.0 / 60.0, player, waves, arena, drum)
		elif fighting and state == "INSTALL":
			bot.call(&"_release_all")
			bot.call(&"_answer_install", director, drum)
		elif fighting and (state == "CLEARED" or state == "HALL") and started < 0:
			# The new situations begin on a tier's stairs: out by the bot's way to a door.
			bot.call(&"_leave", frame, player, arena, director, _seed)
		elif fighting and state == "CHOOSE":
			bot.call(&"_release_all")
			_choose(director)
		elif not fighting:
			if started < 0:
				started = Time.get_ticks_msec()
			# Round and round the basement's middle: a walk, the camera following.
			walk += 1.0 / 60.0
			var dir := Vector2(cos(walk * 0.8), sin(walk * 0.8))
			_press(&"move_right", dir.x > 0.3)
			_press(&"move_left", dir.x < -0.3)
			_press(&"move_down", dir.y > 0.3)
			_press(&"move_up", dir.y < -0.3)
		else:
			bot.call(&"_release_all")
		_state_now = state
		if started >= 0:
			var since := float(Time.get_ticks_msec() - started) / 1000.0
			if since >= WARMUP_SEC and not _measuring and (state == "FIGHT" or not fighting):
				_measuring = true
				_last_usec = Time.get_ticks_usec()
				_started_usec = Time.get_ticks_usec()
				_nodes_before = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
			if _measuring and fighting and state != "FIGHT":
				# The fight over (cleared, won): what follows is no fight.
				break
			if _measured_sec >= _seconds:
				break
		if frame > 60 * 60 * 6:
			printerr("BENCH: the situation never began (state %s)" % state)
			break
	_measuring = false
	_monitors["fight_sec"] = snappedf(_measured_sec, 0.1)
	_monitors["casts"] = _casts
	bot.call(&"_release_all")
	_monitors["fight_state_at_end"] = String(states.find_key(director.get(&"state")))
	_monitors["layout"] = str(director.call(&"room_info").get(&"layout"))
	_monitors["holograms"] = get_nodes_in_group(&"hologram").size() + _count_class(scene, "Hologram")
	_monitors["breakables"] = get_nodes_in_group(&"breakables").size() + get_nodes_in_group(&"breakable").size()


## Plan 26, А7: the route - the run from its first frame by the bot (the shelter
## and the hall left by their doors, the fights fought, the shop skipped, the
## first card taken) till ROUTE_END begins or `seconds` are counted.
func _play_route(director: Node, player: Node3D, waves: Node, arena: Node, drum: Node, health: Node, bot: Object, states: Dictionary) -> void:
	var preloads := load("res://run/prop_preload.gd") as GDScript
	_measuring = true
	_last_usec = Time.get_ticks_usec()
	_started_usec = _last_usec
	var frame := 0
	var place := ""
	while true:
		await physics_frame
		frame += 1
		health.call(&"heal", 1000.0)
		var run: Object = director.get(&"run")
		var now := "%d.%d" % [int(run.get(&"level")), int(run.get(&"room"))]
		if now != place:
			place = now
			_rooms.append({
				"place": place, "t": snappedf(float(Time.get_ticks_usec() - _scene_usec) / 1000000.0, 0.01),
				"preload": "%d/%d" % [int(preloads.call(&"held")), int(preloads.call(&"asked"))],
				"layout": str(director.call(&"room_info").get(&"layout")),
			})
		_place_now = place
		if place == ROUTE_END:
			break
		var state := String(states.find_key(director.get(&"state")))
		_state_now = state
		match state:
			"FIGHT":
				bot.call(&"_fight", frame, 1.0 / 60.0, player, waves, arena, drum)
			"INSTALL":
				bot.call(&"_release_all")
				bot.call(&"_answer_install", director, drum)
			"CLEARED", "HALL", "BASEMENT":
				# The shelter's first `stand` seconds: the hero still, as a player
				# looking round (the shelter's warm-up while he stands, А7).
				if state == "BASEMENT" and frame < int(_stand * 60.0):
					bot.call(&"_release_all")
				else:
					bot.call(&"_leave", frame, player, arena, director, _seed)
			"PREPARE":
				bot.call(&"_release_all")
				director.get(&"services").get(&"purchases").call(&"skip_shop")
			"CHOOSE":
				bot.call(&"_release_all")
				_choose(director)
			_:
				bot.call(&"_release_all")
		if _measured_sec >= _seconds or frame > 60 * 60 * 10:
			printerr("BENCH: the route not done in time (%s, %s)" % [place, state])
			break
	_measuring = false


## A choice of cards (§8б.13, §8б.7) by the rewards' service: the first upgrade, the
## augmentations to scrap (the storekeeper's exchange, with no «В ЛОМ», left).
func _choose(director: Node) -> void:
	var rewards: Object = director.get(&"services").get(&"rewards")
	var offered: Array = rewards.call(&"offered_upgrades")
	if not offered.is_empty():
		rewards.call(&"take_upgrade", offered[0])
	var augments: Array = rewards.call(&"offered_augments")
	if not augments.is_empty() and not rewards.call(&"scrap_augments"):
		rewards.call(&"leave_augments")


## Plan 26, А7: the worst case's frame - one enemy made an elite once, a chamber
## cast every CAST_EVERY s in turn.
func _worsen(waves: Node) -> void:
	# The Brigade's arena: its own five, no elite of theirs.
	if not _elite_made and _situation == "worst":
		# An elite of the room's own kind (made so before it enters, as the game
		# does), on the nav's open floor by the first one.
		var enemies: Array = waves.call(&"get_enemies")
		var first: Node3D = enemies[0] if not enemies.is_empty() else null
		if first != null and is_instance_valid(first) and first.has_method(&"make_elite") and not first.scene_file_path.is_empty():
			var elite: Node3D = (load(first.scene_file_path) as PackedScene).instantiate()
			var nav: Object = first.get(&"nav")
			elite.call(&"setup", first.get(&"target"), nav)
			elite.call(&"make_elite")
			var at := Vector2(first.position.x, first.position.z)
			if nav != null:
				at = nav.call(&"nearest_open", at)
			elite.position = Vector3(at.x, 0.0, at.y)
			first.get_parent().add_child(elite)
			waves.call(&"adopt", elite)
			_elite_made = true
	_cast_left -= 1.0 / 60.0
	var effects := get_first_node_in_group(&"module_effects")
	if _cast_left > 0.0 or effects == null:
		return
	_cast_left = CAST_EVERY
	var id: StringName = CASTS[_casts % CASTS.size()]
	_casts += 1
	if id == &"discharge":
		effects.call(&"discharge_screen", 80.0, &"bench")
	else:
		effects.call(&"cast", id)


func _press(action: StringName, on: bool) -> void:
	if on and not Input.is_action_pressed(action):
		Input.action_press(action)
	elif not on and Input.is_action_pressed(action):
		Input.action_release(action)


func _count_class(node: Node, name: String) -> int:
	var count := 0
	for child in node.find_children("*", "", true, false):
		var script := child.get_script() as Script
		if script != null and script.get_global_name() == name:
			count += 1
	return count


func _process(_delta: float) -> bool:
	# The hitches' journal from the scene's first frame (the rooms' builds behind
	# their fade too); the frames counted only while measuring.
	var now := Time.get_ticks_usec()
	if _clock_usec == 0:
		_clock_usec = now
		_scene_usec = now
		return false
	var ms := float(now - _clock_usec) / 1000.0
	_clock_usec = now
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var new_kinds := PackedStringArray()
	for enemy in get_nodes_in_group(&"enemies"):
		var id := enemy.get_instance_id()
		if not _enemies_seen.has(id):
			_enemies_seen[id] = true
			var script := enemy.get_script() as Script
			new_kinds.append("%s/%s" % [script.get_global_name() if script != null else enemy.get_class(), str(enemy.get(&"role"))])
	if ms > HITCH_MS:
		_hitches.append({
			"t": snappedf(float(now - _scene_usec) / 1000000.0, 0.01), "ms": snappedf(ms, 0.1),
			"state": _state_now, "place": _place_now, "counted": _measuring, "nodes_added": nodes - _nodes_before,
			"enemies": get_nodes_in_group(&"enemies").size(), "events": ",".join(_events_now),
			"new": ",".join(new_kinds),
		})
	_events_now = PackedStringArray()
	_nodes_before = nodes
	if not _measuring:
		return false
	ms = float(now - _last_usec) / 1000.0
	_frames.append(ms)
	_measured_sec += ms / 1000.0
	_last_usec = now
	_sample(&"process_ms", Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
	_sample(&"physics_ms", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	var rid := root.get_viewport_rid()
	_sample(&"gpu_ms", RenderingServer.viewport_get_measured_render_time_gpu(rid))
	_sample(&"render_cpu_ms", RenderingServer.viewport_get_measured_render_time_cpu(rid))
	_sample(&"draw_calls", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_sample(&"objects", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))
	_sample(&"primitives", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	_sample(&"nodes", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_sample(&"enemies", get_nodes_in_group(&"enemies").size())
	_sample(&"phantoms", get_nodes_in_group(&"phantoms").size())
	return false


## An event of the game in the frame (the hitches' journal).
func _on_event(...args: Array) -> void:
	var event_name: String = args[args.size() - 1]
	if not _events_now.has(event_name):
		_events_now.append(event_name)


## A monitor's sum, peak and count (means and peaks in the line).
func _sample(key: StringName, value: float) -> void:
	var entry: Array = _monitors.get(key, [0.0, 0.0, 0])
	entry[0] += value
	entry[1] = maxf(entry[1], value)
	entry[2] += 1
	_monitors[key] = entry


func _write() -> void:
	var sorted := _frames.duplicate()
	sorted.sort()
	var count := sorted.size()
	var total := 0.0
	for ms in sorted:
		total += ms
	var line := {
		"situation": _situation, "seed": _seed, "label": _label, "seconds": _seconds,
		"window": "%dx%d" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y],
		# Its sound (tools/bench.ps1: Dummy - none - unless -Audio): the sound takes the processor too.
		"audio": AudioServer.get_driver_name(),
		"frames": count,
	}
	if count > 0:
		var worst := maxi(count / 100, 1)
		var worst_total := 0.0
		for i in worst:
			worst_total += sorted[count - 1 - i]
		line["avg_fps"] = snappedf(1000.0 * count / total, 0.1)
		line["low1_fps"] = snappedf(1000.0 * worst / worst_total, 0.1)
		line["p50_ms"] = snappedf(sorted[count / 2], 0.01)
		line["p95_ms"] = snappedf(sorted[mini(int(count * 0.95), count - 1)], 0.01)
		line["p99_ms"] = snappedf(sorted[mini(int(count * 0.99), count - 1)], 0.01)
		line["max_ms"] = snappedf(sorted[count - 1], 0.01)
	for key in _monitors:
		var value: Variant = _monitors[key]
		if value is Array:
			line[String(key) + "_avg"] = snappedf(value[0] / maxf(value[2], 1.0), 0.01)
			line[String(key) + "_max"] = snappedf(value[1], 0.01)
		else:
			line[String(key)] = value
	line["hitches"] = _hitches
	if not _rooms.is_empty():
		line["rooms"] = _rooms
	var text := JSON.stringify(line)
	print("BENCH ", text)
	if not _out.is_empty():
		var file := FileAccess.open(_out, FileAccess.READ_WRITE if FileAccess.file_exists(_out) else FileAccess.WRITE)
		if file != null:
			file.seek_end()
			file.store_line(text)
