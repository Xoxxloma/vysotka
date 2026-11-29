extends TestCase

const CASE_SCENE := preload("res://pickups/implant_case.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")

var _taken_signal: int = 0
var _bus_cases: Array[Node3D] = []


func _on_taken() -> void:
	_taken_signal += 1


func _on_bus_taken(case: Node3D) -> void:
	_bus_cases.append(case)


func _case(at: Vector3) -> ImplantCase:
	_taken_signal = 0
	_bus_cases.clear()
	var case := CASE_SCENE.instantiate() as ImplantCase
	case.position = at
	add_node(case)
	case.taken.connect(_on_taken)
	return case


func _player(at: Vector3) -> Player:
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = at
	add_node(player)
	return player


func _arm_delay() -> float:
	return Tuning.f(&"pickup/case_arm_delay", -1.0)


func test_case_is_what_the_contract_says() -> bool:
	var case := _case(Vector3.ZERO)
	check(case is Node3D, "the root is a Node3D")
	check(case.is_in_group(&"implant_cases"), "it is in the implant_cases group")
	check_eq(ImplantCase.COLOR, Color(0.1, 0.9, 1.0), "implant blue")
	check(Tuning.has_key(&"pickup/case_arm_delay"), "the arm delay is a Tuning key")
	var area := case.get_node(^"Pickup") as Area3D
	check_eq(area.collision_layer, Layers.PICKUP, "the pick-up area is on the pickup layer")
	check(area.collision_mask & Layers.PLAYER_BODY != 0, "it looks for the player's body")
	check(area.collision_mask & (Layers.ENEMY_BODY | Layers.WORLD | Layers.ENEMY_HURTBOX) == 0, "and for nothing of the enemies or the world")
	var light := case.get_node(^"Light") as OmniLight3D
	check(light != null and light.light_color.is_equal_approx(ImplantCase.COLOR), "it lights the floor blue")
	var visual := case.get_node(^"Visual") as Node3D
	var before := visual.position.y
	var turned := visual.rotation.y
	await physics_frames(12)
	await frames(2)
	check(absf(visual.position.y - before) > 0.001, "the case bobs")
	check(absf(visual.rotation.y - turned) > 0.001, "and turns")
	check(case.global_position.is_equal_approx(Vector3.ZERO), "the node itself stays where it was put")
	return true


func test_player_walking_onto_the_case_takes_it() -> bool:
	Events.implant_case_taken.connect(_on_bus_taken)
	var case := _case(Vector3(3.0, 0.0, 0.0))
	var player := _player(Vector3(-4.0, 0.0, 0.0))
	await physics_frames(int(_arm_delay() * 60.0) + 6)
	check(case.is_armed(), "the case is armed after the delay")
	check_eq(_taken_signal, 0, "a player 7 m away does not take it")
	player.teleport(Vector3(3.3, 0.0, 0.2))
	await physics_frames(4)
	check_eq(_taken_signal, 1, "touching the case takes it: taken is sent once")
	check_eq(_bus_cases.size(), 1, "Events.implant_case_taken is sent once")
	check(_bus_cases.size() == 1 and _bus_cases[0] == case, "with the case itself")
	await frames(2)
	check(not is_instance_valid(case), "the case removed itself")
	check_eq(_taken_signal, 1, "nothing is sent twice")
	Events.implant_case_taken.disconnect(_on_bus_taken)
	return true


## The carrier is often killed in melee: the player stands where the case drops.
func test_case_dropped_under_the_player_waits_for_the_arm_delay() -> bool:
	var delay := _arm_delay()
	check(delay >= 0.2, "the default delay leaves room for this test")
	_player(Vector3(0.2, 0.0, 0.0))
	await physics_frames(2)
	var case := _case(Vector3.ZERO)
	await physics_frames(int(delay * 60.0) - 4)
	check_eq(_taken_signal, 0, "not taken before the delay is over")
	check(not case.is_armed(), "not armed yet")
	await physics_frames(10)
	check_eq(_taken_signal, 1, "taken once armed, without the player moving")
	return true


func test_enemy_body_does_not_take_the_case() -> bool:
	var case := _case(Vector3.ZERO)
	var enemy := CharacterBody3D.new()
	enemy.collision_layer = Layers.ENEMY_BODY
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	enemy.add_child(shape)
	var hurtbox := Area3D.new()
	hurtbox.collision_layer = Layers.ENEMY_HURTBOX
	hurtbox.collision_mask = 0
	var hurt_shape := CollisionShape3D.new()
	hurt_shape.shape = capsule
	hurt_shape.position = Vector3(0.0, 0.9, 0.0)
	hurtbox.add_child(hurt_shape)
	enemy.add_child(hurtbox)
	enemy.position = Vector3(0.1, 0.0, 0.0)
	add_node(enemy)
	await physics_frames(int(_arm_delay() * 60.0) + 10)
	check(case.is_armed(), "the case is armed")
	check_eq(_taken_signal, 0, "an enemy standing on the case does not take it")
	check(is_instance_valid(case) and not case.is_taken(), "the case is still there")
	return true


## A cutting dash takes the player off the body layer; the case is still picked up.
func test_player_off_the_body_layer_still_takes_the_case() -> bool:
	_case(Vector3.ZERO)
	var player := _player(Vector3(-6.0, 0.0, 0.0))
	await physics_frames(int(_arm_delay() * 60.0) + 6)
	player.teleport(Vector3(0.2, 0.0, 0.0))
	# What a cutting dash does; teleport() puts the layers back, so it comes after.
	player.collision_layer = 0
	await physics_frames(4)
	check_eq(player.collision_layer, 0, "the player is still off the body layer: the case under test")
	check_eq(_taken_signal, 1, "the hurtbox of the player is enough")
	return true


## The contract is the body of the player: no hurtbox is needed.
func test_bare_player_body_takes_the_case() -> bool:
	_case(Vector3.ZERO)
	var body := CharacterBody3D.new()
	body.collision_layer = Layers.PLAYER_BODY
	body.collision_mask = 0
	body.add_to_group(&"player")
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	body.add_child(shape)
	body.position = Vector3(-6.0, 0.0, 0.0)
	add_node(body)
	await physics_frames(int(_arm_delay() * 60.0) + 6)
	check_eq(_taken_signal, 0, "not taken from 6 m away")
	body.global_position = Vector3(0.3, 0.0, 0.0)
	await physics_frames(4)
	check_eq(_taken_signal, 1, "a body of the player group takes the case")
	return true


func test_take_works_once() -> bool:
	Events.implant_case_taken.connect(_on_bus_taken)
	var case := _case(Vector3.ZERO)
	check(not case.is_taken(), "not taken at first")
	case.take()
	check(case.is_taken(), "the case knows it is taken")
	case.take()
	check_eq(_taken_signal, 1, "taken once")
	check_eq(_bus_cases.size(), 1, "announced once")
	await frames(2)
	check(not is_instance_valid(case), "and gone")
	check_eq(tree.get_nodes_in_group(&"implant_cases").size(), 0, "nothing is left in the group")
	Events.implant_case_taken.disconnect(_on_bus_taken)
	return true
