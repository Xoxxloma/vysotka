# A shooter in a room with covers: its state, its distance to its cover and its line, in time (not committed).
#   godot --headless --path game --fixed-fps 60 --script <abs>/peek_probe.gd -- <room id> <x> <z> <seconds>
extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var id := StringName(args[0])
	var at := Vector3(float(args[1]), 0.0, float(args[2]))
	var seconds := float(args[3])
	await process_frame
	(load("res://main.gd") as GDScript).set(&"pending_seed", 7)
	var scene: Node = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	for i in 30:
		await physics_frame
	var arena: Node3D = get_first_node_in_group(&"arena")
	var waves: Node = null
	var player: Node3D = null
	for node in scene.find_children("*", "", true, false):
		if node.has_method(&"get_enemies") and node.has_method(&"wave_size"):
			waves = node
		elif node.has_method(&"teleport") and node.has_method(&"set_aim_override"):
			player = node
	waves.call(&"stop")
	arena.call(&"build", (load("res://rooms/room_templates.gd") as GDScript).call(&"make", id, false))
	player.call(&"teleport", arena.call(&"get_player_spawn"))
	for enemy in get_nodes_in_group(&"enemies"):
		enemy.queue_free()
	await physics_frame
	var shooter := (load("res://enemies/shooter.tscn") as PackedScene).instantiate() as Node3D
	shooter.call(&"setup", player, arena.get(&"nav"))
	shooter.position = at
	scene.add_child(shooter)
	var health: Node = player.get_node(^"Health")
	var names := ["MOVE", "AIM", "BURST", "WINDUP", "RELOAD"]
	var last := ""
	var frames := int(seconds * 60.0)
	for f in frames:
		await physics_frame
		health.call(&"heal", 1000.0)
		if not is_instance_valid(shooter):
			break
		var cover: Vector3 = shooter.call(&"cover")
		var to_cover := INF if cover == Vector3.INF else Vector2(cover.x - shooter.global_position.x, cover.z - shooter.global_position.z).length()
		var clear: bool = shooter.call(&"line_is_clear", shooter.call(&"muzzle_towards_target"), player.global_position)
		var line := "%s cover %s line %s" % [names[int(shooter.get(&"state"))], "-" if to_cover == INF else ("at" if to_cover < 0.6 else "away"), "clear" if clear else "blocked"]
		if f % 60 == 0 and f > 420:
			print("   dbg may %s side %s here %s dist %.1f flee %s appr %s bottle %s" % [shooter.call(&"_may_shoot"), shooter.call(&"_side_step"), shooter.global_position, shooter.call(&"distance_to_target"), shooter.get(&"_fleeing"), shooter.get(&"_approaching"), shooter.get(&"_bottle_next")])
		if line != last:
			print("t %5.2f  %s" % [f / 60.0, line])
			last = line
	quit(0)
