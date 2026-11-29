## Doors in the far wall and modules on the floor.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const PICKUP_SCENE := preload("res://pickups/module_pickup.tscn")


func _arena(id: StringName, mirrored: bool = false) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, mirrored)
	add_node(arena)
	return arena


func _player(at: Vector3) -> Player:
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"interact"]:
		Input.action_release(action)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = at
	add_node(player)
	return player


func test_every_room_of_the_run_has_two_door_places_in_its_far_wall() -> bool:
	var ids: Array[StringName] = RoomTemplates.FIGHT_IDS.duplicate()
	ids.append(LevelTable.REST_TEMPLATE)
	for id in ids:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := String(layout.id)
			check_eq(layout.doors.size(), 2, "%s: two door places" % label)
			var spawn := layout.player_spawn
			for point in layout.doors:
				var normal := layout.inward_normal(point)
				check(normal != Vector2.ZERO, "%s: the place %s is on a wall" % [label, point])
				# The far wall: the one the entrance is not at.
				check((spawn - point).dot(normal) > layout.size.dot(normal.abs()) * 0.5, "%s: the door %s is in the wall far from the entrance" % [label, point])
				var front := point + normal * 0.9
				check(layout.is_free(front, 0.5), "%s: the floor in front of the door %s is free" % [label, point])
				if layout.has_shaft():
					check(not layout.shaft.grow(1.0).has_point(front), "%s: the door %s is clear of the shaft" % [label, point])
				for other in layout.doors:
					if other != point:
						check(other.distance_to(point) >= Door.WIDTH + 0.5, "%s: the two doors do not overlap" % label)
				var nav := RoomNav.new(layout, 0.45)
				var path := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(front.x, 0.0, front.y))
				check(not path.is_empty(), "%s: there is a route from the entrance to the door %s" % [label, point])
	return true


func test_arena_builds_closed_doors_looking_into_the_room() -> bool:
	var arena := _arena(&"open")
	var doors := arena.get_doors()
	check_eq(doors.size(), 2, "two doors")
	for index in doors.size():
		var door := doors[index]
		var place := arena.layout.doors[index]
		check(not door.is_open(), "door %d is closed" % index)
		check(door.global_position.is_equal_approx(Vector3(place.x, 0.0, place.y)), "door %d stands on its place" % index)
		check(door.global_basis.z.is_equal_approx(Vector3.BACK), "door %d of a north wall looks south, into the room" % index)
		check(door.get_entry_point().z > place.y, "its entry point is inside the room")
		check_eq(door.get_label(), "", "a closed door has no sign")
	var side := _arena(LevelTable.REST_TEMPLATE)
	var inward := side.get_doors()[0].global_basis.z
	check(inward.is_equal_approx(Vector3.LEFT), "a door of the east wall looks west, got %s" % inward)
	arena.build(RoomTemplates.make(&"block"))
	await frames(2)
	check(not is_instance_valid(doors[0]), "a rebuilt room has new doors")
	check_eq(arena.get_doors().size(), 2, "two of them")
	return true


func test_player_walks_through_an_open_door_once() -> bool:
	var arena := _arena(&"open")
	var door := arena.get_doors()[0]
	var entered: Array[StringName] = []
	door.entered.connect(func(kind: StringName) -> void: entered.append(kind))
	var player := _player(Vector3(0.0, 0.0, -4.5))
	await physics_frames(3)
	Input.action_press(&"move_up")
	await seconds(0.6)
	check_eq(entered.size(), 0, "a closed door lets nobody through")
	check(player.global_position.z < -6.0, "control: the player stands at the wall")
	Input.action_release(&"move_up")
	player.teleport(Vector3(0.0, 0.0, -3.0))
	await physics_frames(3)
	door.open(Door.KIND_REST, "ОТДЫХ: психоз −25")
	check(door.is_open(), "open")
	check_eq(door.kind, Door.KIND_REST, "its kind is kept")
	check_eq(door.get_label(), "ОТДЫХ: психоз −25", "and its sign")
	check((door.get_node(^"Label") as Label3D).visible, "the sign is shown")
	await physics_frames(3)
	check_eq(entered.size(), 0, "an open door does nothing by itself")
	Input.action_press(&"move_up")
	await seconds(0.8)
	Input.action_release(&"move_up")
	check_eq(entered, [Door.KIND_REST] as Array[StringName], "walking in emits entered(kind) once")
	check(not door.is_open(), "the door is used up")
	check_eq((door.get_node(^"Trigger") as Area3D).collision_layer, Layers.PICKUP, "the doorway is on the pickup layer")
	return true


func test_enemies_do_not_open_doors() -> bool:
	var arena := _arena(&"open")
	var door := arena.get_doors()[0]
	door.open(Door.KIND_NEXT, "ДАЛЬШЕ")
	var entered := [0]
	door.entered.connect(func(_kind: StringName) -> void: entered[0] += 1)
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, null)
	creep.position = door.get_entry_point()
	add_node(creep)
	await physics_frames(10)
	check_eq(entered[0], 0, "an enemy in the doorway does not take it")
	check(door.is_open(), "the door stays open")
	return true


func _pickup(id: StringName, at: Vector3) -> ModulePickup:
	var pickup: ModulePickup = PICKUP_SCENE.instantiate()
	pickup.module_id = id
	pickup.position = at
	add_node(pickup)
	return pickup


func test_module_pickup_shows_what_it_is() -> bool:
	var pickup := _pickup(&"ram", Vector3.ZERO)
	await physics_frames(2)
	check(pickup.is_in_group(ModulePickup.GROUP), "in the group of module pickups")
	check_eq(pickup.letter(), ModuleDb.get_def(&"ram").title.substr(0, 1), "the letter is the first of the module's name")
	check_eq((pickup.get_node(^"Letter") as Label3D).text, pickup.letter(), "and it is written on the block")
	var block := pickup.get_node(^"Block") as MeshInstance3D
	var material := (block.mesh as BoxMesh).material as StandardMaterial3D
	check(material.albedo_color.is_equal_approx(ModuleDb.color_of(&"ram")), "the block has the colour of the module's category")
	var other := _pickup(&"stim", Vector3(5.0, 0.0, 0.0))
	var other_material := ((other.get_node(^"Block") as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
	check(not other_material.albedo_color.is_equal_approx(material.albedo_color), "another category, another colour")
	return true


func test_interact_within_reach_picks_the_module() -> bool:
	var pickup := _pickup(&"ram", Vector3.ZERO)
	var picked: Array[ModulePickup] = []
	pickup.picked.connect(func(which: ModulePickup) -> void: picked.append(which))
	var player := _player(Vector3(3.0, 0.0, 0.0))
	await physics_frames(3)
	check(not pickup.is_hint_visible(), "3 m away there is no hint")
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	await physics_frames(2)
	check_eq(picked.size(), 0, "and the key does nothing")
	# Rules: E beside the module. Reach: 1.6 m.
	player.teleport(Vector3(1.5, 0.0, 0.0))
	await physics_frames(3)
	check(pickup.is_hint_visible(), "1.5 m away the hint shows")
	check_eq((pickup.get_node(^"Hint") as Label3D).text, "E", "the hint names the key")
	check_eq(picked.size(), 0, "standing near picks nothing up")
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	check_eq(picked, [pickup] as Array[ModulePickup], "interact picks it up, once")
	player.control_enabled = false
	await physics_frames(3)
	check(not pickup.is_hint_visible(), "a player without control gets no hint")
	Input.action_press(&"interact")
	await physics_frames(3)
	Input.action_release(&"interact")
	check_eq(picked.size(), 1, "and picks nothing up")
	return true
