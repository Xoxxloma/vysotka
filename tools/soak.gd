# Soak run: a simple bot plays whole runs of the real main scene through real
# input and takes random implants. See game/tests/soak/soak_bot.gd.
#
#   godot --headless --path game --fixed-fps 60 --script <abs>/tools/soak.gd -- seeds=1,2,3 [floor_limit=150]
#
# Ends with "SOAK DONE ..." (exit 0) or "SOAK FAILED ..." (exit 1).
#
# This file must not name project classes: a --script main loop is compiled
# before the autoloads exist, and every script it references would fail to
# compile with "Identifier not found: Events". The bot is loaded at run time.
extends SceneTree


func _initialize() -> void:
	var seeds: Array[int] = [1, 2, 3]
	var floor_limit := 150.0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("seeds="):
			seeds.clear()
			for part in argument.trim_prefix("seeds=").split(",", false):
				seeds.append(int(part))
		elif argument.begins_with("floor_limit="):
			floor_limit = float(argument.trim_prefix("floor_limit="))
	await process_frame
	var bot_script := load("res://tests/soak/soak_bot.gd") as GDScript
	if bot_script == null or not bot_script.can_instantiate():
		printerr("FAIL soak: cannot load the bot script")
		print("SOAK FAILED 1 problem(s)")
		quit(1)
		return
	var bot: Object = bot_script.new()
	var ok: bool = await bot.call(&"run", self, seeds, floor_limit)
	quit(0 if ok else 1)
