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
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right", &"interact", &"punch"]:
		Input.action_release(action)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = at
	add_node(player)
	return player


func test_every_room_of_the_run_has_two_door_places_in_its_far_wall() -> bool:
	var ids: Array[StringName] = RoomTemplates.FIGHT_IDS.duplicate()
	ids.append(RoomTemplates.TIER_REST)
	for id in ids:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := String(layout.id)
			# Task 6 (§8а.5): a room of the tier's pool has three, for a fork; §8ям.7
			# the crowding's small rooms too (one stands in a pool room's place), 77.7
			# the wide corridors.
			var wanted := 3 if PlaceRooms.IDS.has(id) or RoomTemplates.SmallRooms.IDS.has(id) or RoomTemplates.WideCorridors.IDS.has(id) else 2
			check_eq(layout.doors.size(), wanted, "%s: %d door places" % [label, wanted])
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
	var side := _arena(RoomTemplates.TIER_REST)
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
	# Rules §8б.19 (47.4): the sign painted on the floor; the line while the player is at the door.
	check_eq(door.get_sign(), Door.KIND_REST, "the sign is painted")
	await physics_frames(3)
	check(not door.is_hint_shown(), "the player 3 m off: no line yet")
	check_eq(entered.size(), 0, "an open door does nothing by itself")
	Input.action_press(&"move_up")
	await seconds(0.4)
	check(door.is_hint_shown(), "§8б.19 at the door: its line")
	await seconds(0.4)
	Input.action_release(&"move_up")
	check_eq(entered, [Door.KIND_REST] as Array[StringName], "walking into it emits entered(kind) once")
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
	check(pickup.is_in_group(Groups.MODULE_PICKUPS), "in the group of module pickups")
	check_eq(pickup.letter(), ModuleDb.get_def(&"ram").title.substr(0, 1), "the letter is the first of the module's name")
	check_eq((pickup.get_node(^"Letter") as Label3D).text, pickup.letter(), "and it is written on the block")
	var title := pickup.get_node(^"Title") as Label3D
	check(title != null and title.visible, "the whole name stands above the block")
	check_eq(title.text if title != null else "", ModuleDb.get_def(&"ram").title, "it is the module's name")
	var letter := pickup.get_node(^"Letter") as Label3D
	var hint := pickup.get_node(^"Hint") as Label3D
	check(title != null and letter.position.y < title.position.y and title.position.y < hint.position.y,
		"the letter, the name and the key hint stand one above the other")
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


func test_running_along_the_wall_through_the_doorway_does_not_leave() -> bool:
	var arena := _arena(&"open")
	var door := arena.get_doors()[0]
	door.open(Door.KIND_NEXT, "ДАЛЬШЕ")
	var entered := [0]
	door.entered.connect(func(_kind: StringName) -> void: entered[0] += 1)
	# Along the far wall, 0.5 m from it: right through the doorway in the middle.
	var player := _player(Vector3(-4.0, 0.0, -6.5))
	await physics_frames(3)
	Input.action_press(&"move_right")
	await seconds(1.2)
	Input.action_release(&"move_right")
	check(player.global_position.x > 3.0, "control: the player ran past the door, to x = %.1f" % player.global_position.x)
	check_eq(entered[0], 0, "running along the wall through the doorway does not leave the room")
	check(door.is_open(), "the door stays open")
	# Standing in the doorway does nothing either.
	player.teleport(Vector3(0.0, 0.0, -6.5))
	await seconds(0.5)
	check_eq(entered[0], 0, "standing in the doorway does not leave the room")
	# A brush against the wall shorter than 0.15 s is not a decision.
	Input.action_press(&"move_up")
	await physics_frames(5)
	Input.action_release(&"move_up")
	await physics_frames(5)
	check_eq(entered[0], 0, "0.08 s of pushing into the door is not enough")
	Input.action_press(&"move_up")
	await physics_frames(12)
	Input.action_release(&"move_up")
	check_eq(entered[0], 1, "0.2 s of pushing into it is: the player leaves")
	return true


func test_sliding_along_the_wall_on_a_diagonal_key_does_not_leave() -> bool:
	var arena := _arena(&"open")
	var door := arena.get_doors()[0]
	door.open(Door.KIND_NEXT, "ДАЛЬШЕ")
	var entered := [0]
	door.entered.connect(func(_kind: StringName) -> void: entered[0] += 1)
	# On the way to a module beside the door: up and right, pressed into the far wall.
	var player := _player(Vector3(-4.0, 0.0, -6.0))
	await physics_frames(3)
	Input.action_press(&"move_up")
	Input.action_press(&"move_right")
	await seconds(1.5)
	Input.action_release(&"move_up")
	Input.action_release(&"move_right")
	check(player.global_position.z < -6.4, "control: the player slid along the wall, z = %.2f" % player.global_position.z)
	check(player.global_position.x > 2.0, "control: past the doorway, to x = %.1f" % player.global_position.x)
	check_eq(entered[0], 0, "a diagonal key along the wall through the doorway does not leave the room")
	# A stick tilted 20 degrees off straight into the wall is pushing into the door.
	player.teleport(Vector3(-0.3, 0.0, -6.5))
	await physics_frames(3)
	Input.action_press(&"move_up", 1.0)
	Input.action_press(&"move_right", 0.36)
	await physics_frames(12)
	Input.action_release(&"move_up")
	Input.action_release(&"move_right")
	check_eq(entered[0], 1, "a stick a little off the straight line goes through the door")
	return true


## Pushes from the doorway `degrees` off straight into the far wall (a stick) for
## 0.4 s; true when the door took the player.
func _push_at(degrees: float) -> bool:
	var arena := _arena(&"open")
	var door := arena.get_doors()[0]
	door.open(Door.KIND_NEXT, "ДАЛЬШЕ")
	var entered := [0]
	door.entered.connect(func(_kind: StringName) -> void: entered[0] += 1)
	var player := _player(Vector3(0.0, 0.0, -6.5))
	await physics_frames(3)
	var angle := deg_to_rad(degrees)
	Input.action_press(&"move_up", cos(angle))
	Input.action_press(&"move_right", sin(angle))
	await seconds(0.4)
	Input.action_release(&"move_up")
	Input.action_release(&"move_right")
	player.queue_free()
	arena.queue_free()
	await physics_frames(2)
	return entered[0] == 1


func test_a_push_counts_up_to_30_degrees_off_the_wall() -> bool:
	# Rules 8.3: no more than 30 degrees off the wall, the edge included.
	check(await _push_at(0.0), "straight into the wall goes through")
	check(await _push_at(30.0), "30 degrees off still goes through")
	check(not await _push_at(31.0), "31 degrees off does not")
	check(not await _push_at(45.0), "nor does a keyboard diagonal")
	return true


func test_a_stunned_player_does_not_go_through() -> bool:
	var arena := _arena(&"open")
	var door := arena.get_doors()[0]
	door.open(Door.KIND_NEXT, "ДАЛЬШЕ")
	var entered := [0]
	door.entered.connect(func(_kind: StringName) -> void: entered[0] += 1)
	var player := _player(Vector3(0.0, 0.0, -6.5))
	await physics_frames(3)
	player.stun(0.5)
	Input.action_press(&"move_up")
	await physics_frames(15)
	check_eq(entered[0], 0, "a stunned player does not walk through a door")
	# The stun runs out while the key is still held: the push counts from then.
	await seconds(0.5)
	check_eq(entered[0], 1, "after the stun the held key takes him through")
	Input.action_release(&"move_up")
	return true


func test_pickup_hint_names_the_gamepad_button_in_gamepad_mode() -> bool:
	var pickup := _pickup(&"ram", Vector3.ZERO)
	var player := _player(Vector3(1.0, 0.0, 0.0))
	await physics_frames(3)
	check(not player.is_gamepad_mode(), "the mouse aims at first")
	check_eq((pickup.get_node(^"Hint") as Label3D).text, "E", "with the keyboard the hint is E")
	var press := InputEventJoypadButton.new()
	press.button_index = JOY_BUTTON_X
	press.pressed = true
	Input.parse_input_event(press)
	await physics_frames(3)
	check(player.is_gamepad_mode(), "a gamepad button switches to the gamepad")
	check_eq((pickup.get_node(^"Hint") as Label3D).text, "Y", "with the gamepad the hint is Y")
	var release := InputEventJoypadButton.new()
	release.button_index = JOY_BUTTON_X
	release.pressed = false
	Input.parse_input_event(release)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(3.0, 0.0)
	Input.parse_input_event(motion)
	await physics_frames(3)
	check_eq((pickup.get_node(^"Hint") as Label3D).text, "E", "the mouse moved: E again")
	return true
