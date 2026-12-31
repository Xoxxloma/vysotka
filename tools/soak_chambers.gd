# One soak run with a chosen chamber (rules §8яяг, task 125), its record to a file: what tools/soak_chambers.py runs
# many of. The bot - game/tests/soak/soak_bot_chambers.gd; a probe beside it samples each tick of the fights.
#
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/soak_chambers.gd -- seed=1 chamber=rail out=<file.json>
#     [raw] [level=2] [build=rail_hold,rail_fan] [hold] [last=1] [room_limit=240] [tune=key:value,...]
#
# raw: the bot is not healed. level, build, hold, last: soak_bot_chambers.gd. The file: {args, outcome, probe: {place:
# {type, fight, boss, inv, inv_dash, inv_hurt, inv_flight, shots, hurt}}, log: the run's record (RunLog.snapshot)}.
#
#   ... --script <abs>/tools/soak_chambers.gd -- fights=<jobs.jsonl> out=<rows.jsonl> [meta=<save.cfg>] [tune=...]
#
# fights: single fights instead of a run, a line of json each - {name, seed, at, tier, room, chamber, passives, cards,
# trophies} (soak_bot_fights.gd); out gets a line for each as it ends, one already there is not fought again. meta: the
# save each begins from.
# Exit: 0 - the run was played to its end, a death or the tier asked for; 1 - it stuck or did not start.
#
# This file must not name project classes: a --script main loop is compiled before the autoloads (tools/soak.gd).
extends SceneTree

const RUNNER := preload("res://tests/test_runner.gd")
const RUN_LIVE := "res://run/run_live.gd"


## Each tick of the run's fights, by its place («tier.room»): the seconds with an enemy up, of them invulnerable and by
## what (the dash, the seconds after a hit, neither - the flight), the boss's till he falls.
class Probe:
	extends Node

	var places: Dictionary = {}
	var _fight_state: int = -1
	var _fallen: Dictionary = {}
	var _scene: Node = null

	func _ready() -> void:
		_fight_state = int((load(RUN_LIVE) as GDScript).get_script_constant_map()["State"]["FIGHT"])
		var events := get_tree().root.get_node(^"Events")
		events.connect(&"boss_fell", _on_boss_fell.unbind(_arguments(events, &"boss_fell")))

	func _arguments(node: Object, name: StringName) -> int:
		for info: Dictionary in node.get_signal_list():
			if info["name"] == name:
				return (info["args"] as Array).size()
		return 0

	func _on_boss_fell() -> void:
		_fallen[_place()] = true

	func _place() -> String:
		var director: Variant = _scene.get(&"director") if is_instance_valid(_scene) else null
		var run: Variant = director.get(&"run") if director != null else null
		return "%d.%d" % [int(run.get(&"level")), int(run.get(&"room"))] if run != null else ""

	func _physics_process(delta: float) -> void:
		_scene = get_tree().current_scene
		var director: Variant = _scene.get(&"director") if _scene != null else null
		if director == null or int(director.get(&"state")) != _fight_state or bool(director.call(&"entrance_running")):
			return
		var up := false
		for enemy: Variant in _scene.get(&"waves").call(&"get_enemies"):
			if is_instance_valid(enemy) and (not enemy.has_method(&"is_active") or bool(enemy.call(&"is_active"))):
				up = true
				break
		var place := _place()
		if not up or place.is_empty():
			return
		if not places.has(place):
			places[place] = {"type": str(director.call(&"room_type")), "fight": 0.0, "boss": 0.0, "inv": 0.0, "inv_dash": 0.0, "inv_hurt": 0.0, "inv_flight": 0.0}
		var row: Dictionary = places[place]
		row["fight"] += delta
		if row["type"] == "boss" and not _fallen.has(place):
			row["boss"] += delta
		var hero: Node = _scene.get(&"player")
		if not bool(hero.get_node(^"Health").get(&"invulnerable")):
			return
		row["inv"] += delta
		row["inv_dash" if bool(hero.call(&"is_dash_invulnerable")) and not bool(hero.get(&"flying_as_dash")) else ("inv_hurt" if bool(hero.call(&"is_hurt_invulnerable")) else "inv_flight")] += delta


func _initialize() -> void:
	if RUNNER.refuses_user_dir(self):
		return
	var given: Dictionary = {}
	for argument in OS.get_cmdline_user_args():
		given[argument.get_slice("=", 0)] = argument.substr(argument.find("=") + 1) if argument.contains("=") else "1"
	var tuned: Dictionary[StringName, float] = {}
	for pair in str(given.get("tune", "")).split(",", false):
		tuned[StringName(pair.get_slice(":", 0))] = float(pair.get_slice(":", 1))
	await process_frame
	if given.has("fights"):
		await _fights(given, tuned)
		quit(0)
		return
	var bot: Object = (load("res://tests/soak/soak_bot_chambers.gd") as GDScript).new()
	bot.set(&"chamber", StringName(str(given.get("chamber", ""))))
	bot.set(&"chamber_level", int(given.get("level", "1")))
	var build: Array[StringName] = []
	for id in str(given.get("build", "")).split(",", false):
		build.append(StringName(id))
	bot.set(&"build", build)
	bot.set(&"hold", given.has("hold"))
	bot.set(&"last_tier", int(given.get("last", "0")))
	var probe := Probe.new()
	root.add_child(probe)
	var record: Dictionary = {}
	# The bot frees the scene as its run ends: the record is read as the scene leaves the tree.
	node_added.connect(func(node: Node) -> void:
		if node.name == "RunLog":
			node.tree_exiting.connect(func() -> void: record.merge(node.call(&"snapshot"), true)))
	var seeds: Array[int] = [int(given.get("seed", "1"))]
	var none: Array[int] = []
	var raw := given.has("raw")
	await bot.call(&"run", self, none if raw else seeds, seeds if raw else none, float(given.get("room_limit", "240")), tuned)
	var file := FileAccess.open(str(given["out"]), FileAccess.WRITE)
	file.store_string(JSON.stringify({"args": given, "outcome": str(bot.get(&"last_outcome")), "probe": probe.places, "log": record}, "", false))
	file.close()
	quit(1 if str(bot.get(&"last_outcome")).begins_with("stuck") or record.is_empty() else 0)


## The fights of the file `given.fights`, each one's row to `given.out` as it ends.
func _fights(given: Dictionary, tuned: Dictionary[StringName, float]) -> void:
	var out := str(given["out"])
	var fought := {}
	if FileAccess.file_exists(out):
		for line in FileAccess.get_file_as_string(out).split("\n", false):
			fought[str((JSON.parse_string(line) as Dictionary)["name"])] = true
	var jobs: Array[Dictionary] = []
	for line in FileAccess.get_file_as_string(str(given["fights"])).split("\n", false):
		var job: Dictionary = JSON.parse_string(line)
		if not fought.has(str(job["name"])):
			jobs.append(job)
	for key in tuned:
		root.get_node(^"Tuning").call(&"set_value", key, tuned[key])
	var bot: Object = (load("res://tests/soak/soak_bot_fights.gd") as GDScript).new()
	bot.set(&"meta", str(given.get("meta", "")))
	var file := FileAccess.open(out, FileAccess.READ_WRITE if FileAccess.file_exists(out) else FileAccess.WRITE)
	file.seek_end()
	await bot.call(&"play_fights", self, jobs, func(row: Dictionary) -> void:
		file.store_line(JSON.stringify(row, "", false))
		file.flush())
	file.close()
