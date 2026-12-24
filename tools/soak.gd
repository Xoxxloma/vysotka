# Soak run: a simple bot plays whole runs of the real main scene, both levels,
# through real input. See game/tests/soak/soak_bot.gd.
#
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/soak.gd -- seeds=1,2 [raw=3] [room_limit=180] [tune=drum/cooldown:6,...] [style=heavy,agile,shooter]
#
# seeds: runs in which the bot is healed every tick; each must be won.
# raw:   runs without healing; how far the bot gets is printed, a death is no failure.
# tune:  knobs set before the first run, as key:value pairs (what the F1 panel would set).
# style: rules §8яс.15 - the style the bot leads with, a run each by turns (raw seeds first).
# logs:  task 63.3 - the folder the runs' records go to (RunLog.directory; headless none without it).
#
# Ends with "SOAK DONE ..." (exit 0) or "SOAK FAILED ..." (exit 1).
#
# This file must not name project classes: a --script main loop is compiled
# before the autoloads exist, and every script it references would fail to
# compile with "Identifier not found: Events". The bot is loaded at run time.
extends SceneTree

## Its user:// only under .logs (engineering §9.4): the runner's check.
const RUNNER := preload("res://tests/test_runner.gd")


func _initialize() -> void:
	if RUNNER.refuses_user_dir(self):
		return
	var seeds: Array[int] = [1, 2]
	var raw_seeds: Array[int] = []
	var room_limit := 180.0
	var tuned: Dictionary[StringName, float] = {}
	var styles: Array[StringName] = []
	var logs := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("seeds="):
			seeds = _numbers(argument.trim_prefix("seeds="))
		elif argument.begins_with("raw="):
			raw_seeds = _numbers(argument.trim_prefix("raw="))
		elif argument.begins_with("room_limit="):
			room_limit = float(argument.trim_prefix("room_limit="))
		elif argument.begins_with("logs="):
			logs = argument.trim_prefix("logs=")
		elif argument.begins_with("style="):
			for style in argument.trim_prefix("style=").split(",", false):
				styles.append(StringName(style))
		elif argument.begins_with("tune="):
			for pair in argument.trim_prefix("tune=").split(",", false):
				var parts := pair.split(":")
				if parts.size() != 2 or not parts[1].is_valid_float():
					printerr("FAIL soak: `%s` is not key:value" % pair)
					print("SOAK FAILED 1 problem(s)")
					quit(1)
					return
				tuned[StringName(parts[0])] = float(parts[1])
	await process_frame
	var bot_script := load("res://tests/soak/soak_bot.gd") as GDScript
	if bot_script == null or not bot_script.can_instantiate():
		printerr("FAIL soak: cannot load the bot script")
		print("SOAK FAILED 1 problem(s)")
		quit(1)
		return
	var bot: Object = bot_script.new()
	bot.set(&"lead_styles", styles)
	if not logs.is_empty():
		# Task 63.3: each run's RunLog writes there (by its name: no class named here).
		node_added.connect(func(node: Node) -> void:
			if node.name == "RunLog":
				node.set(&"directory", logs))
	var ok: bool = await bot.call(&"run", self, seeds, raw_seeds, room_limit, tuned)
	quit(0 if ok else 1)


func _numbers(text: String) -> Array[int]:
	var out: Array[int] = []
	for part in text.split(",", false):
		out.append(int(part))
	return out
