extends TestCase

const LIFT_SCENE := preload("res://exits/lift.tscn")
const RAIDER_SCENE := preload("res://enemies/raider.tscn")
const LOADOUT_SCENE := preload("res://weapons/loadout.tscn")
const DUMMY_SCENE := preload("res://enemies/dummy.tscn")

const SETTLE_FRAMES := 3
## Longer than Lift.DOOR_MOVE_SEC.
const DOOR_FRAMES := 30
const WALK_SPEED := 6.0


## Stand-in for the player's body: the same capsule on the same layer, walked by the test.
class BodyStub:
	extends CharacterBody3D

	var walk: Vector3 = Vector3.ZERO

	func _init() -> void:
		collision_layer = Layers.PLAYER_BODY
		collision_mask = Layers.WORLD
		motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
		var shape := CapsuleShape3D.new()
		shape.radius = 0.4
		shape.height = 1.8
		var collider := CollisionShape3D.new()
		collider.shape = shape
		collider.position.y = 0.9
		add_child(collider)

	func _physics_process(_delta: float) -> void:
		velocity = walk
		move_and_slide()


class AimStub:
	extends Node3D

	var direction: Vector3 = Vector3.FORWARD

	func get_aim_direction() -> Vector3:
		return direction


## Counts the three signals of one lift.
class Listener:
	extends RefCounted

	var approached: int = 0
	var cabin_entered: int = 0
	var cabin_exited: int = 0

	func _init(lift: Lift) -> void:
		lift.approached.connect(func() -> void: approached += 1)
		lift.cabin_entered.connect(func() -> void: cabin_entered += 1)
		lift.cabin_exited.connect(func() -> void: cabin_exited += 1)


func _make_lift(at: Vector3 = Vector3.ZERO, turn: float = 0.0) -> Lift:
	var lift := LIFT_SCENE.instantiate() as Lift
	lift.position = at
	lift.rotation.y = turn
	add_node(lift)
	return lift


func _make_body(at: Vector3) -> BodyStub:
	var body := BodyStub.new()
	body.position = at
	add_node(body)
	return body


func _board_text(lift: Lift) -> String:
	var board := lift.get_node(^"Board") as Label3D
	return board.text if board.visible else ""


func _shown_cargo(lift: Lift) -> int:
	var shown := 0
	for child in lift.get_node(^"Cargo").get_children():
		if (child as Node3D).visible:
			shown += 1
	return shown


func test_contract_and_placement() -> bool:
	var lift := _make_lift()
	await physics_frames(SETTLE_FRAMES)
	check(lift.is_in_group(&"exits"), "a lift is in the group of exits")
	check(not lift.is_in_group(&"enemies"), "and is not an enemy")
	check(not lift.is_open(), "closed at the start")
	check(not lift.is_waiting(), "and counts nothing")
	check_eq(lift.cargo(), 0, "nobody rides")
	check_eq(_board_text(lift), "", "the board is dark")
	check_near(Lift.DOORWAY_WIDTH, 4.0, "the doorway is 4 m wide")
	check_near(Lift.CABIN_DEPTH, 2.0, "the cabin is 2 m deep")
	check(Lift.EXIT_COLOR.g > Lift.EXIT_COLOR.r * 2.0 and Lift.EXIT_COLOR.g > Lift.EXIT_COLOR.b * 2.0, "the colour of a way out is green")
	var light := lift.get_node(^"Light") as OmniLight3D
	check(light.visible and light.light_energy > 0.5, "the green light is on before anything happens")
	check(light.position.z < 0.0, "and hangs on the hall side of the doors")

	# One body on `world`: the doors. Nothing in the hall, nothing round the cabin.
	var bodies := lift.find_children("*", "PhysicsBody3D", true, false)
	check_eq(bodies.size(), 1, "the doors are the only body")
	var doors := bodies[0] as StaticBody3D
	check_eq(doors.collision_layer, Layers.WORLD, "closed doors are on the world layer")
	for child in doors.get_children():
		var collider := child as CollisionShape3D
		if collider == null:
			continue
		var box := collider.shape as BoxShape3D
		check_near(box.size.x, Lift.DOORWAY_WIDTH, "the doors fill the doorway")
		check(box.size.y >= WeaponBase.ATTACK_HEIGHT + 0.3, "and stand above the line of a bullet")
		check(collider.position.z - box.size.z * 0.5 >= -0.001, "the doors take no floor from the hall")
		check(collider.position.z + box.size.z * 0.5 <= 0.5, "and little from the cabin")
	return true


func test_closed_doors_stop_the_body_and_open_doors_let_it_in() -> bool:
	var lift := _make_lift()
	var seen := Listener.new(lift)
	var body := _make_body(Vector3(0.0, 0.0, -6.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.approached, 0, "6 m from the doors is not an approach")
	body.walk = Vector3(0.0, 0.0, WALK_SPEED)
	await physics_frames(90)
	check_eq(seen.approached, 1, "walking up to the doors is reported once")
	check(body.global_position.z < -0.35, "closed doors stop the body, it is at z = %.2f" % body.global_position.z)
	check(body.global_position.z > -0.6, "control: it walked right up to them")
	check_eq(seen.cabin_entered, 0, "nobody is in the cabin")

	lift.open()
	check(lift.is_open(), "open() opens at once")
	check(await _wait_until(func() -> bool: return body.global_position.z > 1.0, 60), "the body walked into the cabin, it is at z = %.2f" % body.global_position.z)
	body.walk = Vector3.ZERO
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.cabin_entered, 1, "the cabin reports it once")
	check_eq(seen.cabin_exited, 0, "and no exit")
	check_eq(seen.approached, 1, "standing in the call zone was not reported again")

	body.walk = Vector3(0.0, 0.0, -WALK_SPEED)
	await physics_frames(60)
	check_eq(seen.cabin_exited, 1, "walking out is reported")
	check_eq(seen.approached, 2, "stepping out of the cabin is an entry into the call zone too")
	check(body.global_position.z < -3.5, "control: the body left the call zone")
	body.walk = Vector3(0.0, 0.0, WALK_SPEED)
	await physics_frames(20)
	check_eq(seen.approached, 3, "every new approach is reported")
	return true


func test_cabin_begins_past_the_doorway() -> bool:
	var lift := _make_lift()
	var seen := Listener.new(lift)
	lift.open()
	var body := _make_body(Vector3(0.0, 0.0, 0.2))
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.cabin_entered, 0, "a body standing in the doorway is not in the cabin")
	body.position = Vector3(1.5, 0.0, 0.6)
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.cabin_entered, 1, "0.6 m past the doorway it is, at the side of the cabin too")
	return true


func test_lift_works_turned_and_moved() -> bool:
	# The cabin is to the west: the doors look east.
	var lift := _make_lift(Vector3(10.0, 0.0, -4.0), -PI * 0.5)
	var seen := Listener.new(lift)
	var body := _make_body(Vector3(18.0, 0.0, -4.0))
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.approached, 0, "8 m east of the doors is not an approach")
	body.walk = Vector3(-WALK_SPEED, 0.0, 0.0)
	await physics_frames(120)
	check_eq(seen.approached, 1, "the call zone is in front of the doors, to the east")
	check(body.global_position.x > 10.35, "the doors stop the body, it is at x = %.2f" % body.global_position.x)
	lift.open()
	check(await _wait_until(func() -> bool: return body.global_position.x < 9.0, 60), "it walks into the cabin, it is at x = %.2f" % body.global_position.x)
	await physics_frames(1)
	check_eq(seen.cabin_entered, 1, "the cabin is behind the doors, to the west")
	return true


func test_doors_stop_bullets_and_enemies_until_opened() -> bool:
	var lift := _make_lift()
	var dummy := DUMMY_SCENE.instantiate() as Dummy
	dummy.respawn = false
	dummy.position = Vector3(0.0, 0.0, 1.2)
	add_node(dummy)
	var aim := AimStub.new()
	aim.position = Vector3(0.0, 0.0, -4.0)
	aim.direction = Vector3(0.0, 0.0, 1.0)
	var loadout := LOADOUT_SCENE.instantiate() as Loadout
	aim.add_child(loadout)
	add_node(aim)
	await physics_frames(SETTLE_FRAMES)
	var hp := dummy.health.hp
	check(loadout.gun.try_fire(), "control: the gun fires")
	check_near(dummy.health.hp, hp, "closed doors stop the bullet")
	lift.open()
	await seconds(0.25)
	check(loadout.gun.try_fire(), "control: the gun fires again")
	check(dummy.health.hp < hp, "open doors let the bullet into the cabin")

	lift.close()
	var raider := RAIDER_SCENE.instantiate() as Raider
	raider.setup(aim, null)
	raider.position = Vector3(0.0, 0.0, 1.2)
	dummy.queue_free()
	add_node(raider)
	await physics_frames(90)
	check(raider.global_position.z > 0.5, "an enemy in the cabin does not pass closed doors, it is at z = %.2f" % raider.global_position.z)
	lift.open()
	check(await _wait_until(func() -> bool: return raider.global_position.z < -0.5, 120), "open doors let it out into the hall")
	return true


func test_close_shuts_the_doorway_again() -> bool:
	var lift := _make_lift()
	var seen := Listener.new(lift)
	lift.open()
	var body := _make_body(Vector3(0.0, 0.0, 1.2))
	await physics_frames(SETTLE_FRAMES)
	check_eq(seen.cabin_entered, 1, "control: the body is in the cabin")
	lift.close()
	check(not lift.is_open(), "close() closes at once")
	body.walk = Vector3(0.0, 0.0, -WALK_SPEED)
	await physics_frames(60)
	check(body.global_position.z > 0.5, "the doors shut the body in, it is at z = %.2f" % body.global_position.z)
	check_eq(seen.cabin_exited, 0, "it has not left the cabin")
	lift.close()
	check(not lift.is_open(), "a second close() changes nothing")

	# Back to where it started: a new wait and a new opening.
	lift.start_wait(0.5)
	check(lift.is_waiting(), "a closed lift can be waited for again")
	check_eq(_board_text(lift), "1", "the board counts again")
	lift.open()
	check(lift.is_open(), "and opened again")
	await physics_frames(60)
	check(body.global_position.z < -1.0, "the body walks out, it is at z = %.2f" % body.global_position.z)
	check_eq(seen.cabin_exited, 1, "and the cabin reports it")
	return true


func test_doors_are_drawn_as_they_are() -> bool:
	var lift := _make_lift()
	var left := lift.get_node(^"LeafLeft") as MeshInstance3D
	var right := lift.get_node(^"LeafRight") as MeshInstance3D
	await physics_frames(SETTLE_FRAMES)
	check_near(left.scale.x, 1.0, "closed: the left leaf is whole")
	check_near(left.position.x, -1.0, "and covers its half of the doorway", 0.01)
	check_near(right.position.x, 1.0, "the right leaf covers the other half", 0.01)
	lift.open()
	await physics_frames(DOOR_FRAMES)
	check(left.scale.x < 0.1 and right.scale.x < 0.1, "open: both leaves are gone into the jambs")
	check(left.position.x < -1.8 and right.position.x > 1.8, "each to its own side")
	lift.close()
	await physics_frames(DOOR_FRAMES)
	check_near(left.scale.x, 1.0, "closed again: the left leaf is whole")
	check_near(right.scale.x, 1.0, "and the right one")
	# Closed half way through opening: the leaves turn back from where they are.
	lift.open()
	await physics_frames(8)
	var half_open := left.scale.x
	check(half_open < 0.9 and half_open > 0.3, "control: caught half open at %.2f" % half_open)
	lift.close()
	await physics_frames(2)
	check(left.scale.x > half_open, "closing starts from where the leaves are")
	return true


func test_wait_is_counted_down_on_the_board() -> bool:
	var lift := _make_lift()
	await physics_frames(SETTLE_FRAMES)
	lift.start_wait(3.0)
	check(lift.is_waiting(), "the lift is waited for")
	check(not lift.is_open(), "the doors stay shut during the wait")
	check_eq(_board_text(lift), "3", "the board shows the whole wait")
	await physics_frames(30)
	check_eq(_board_text(lift), "3", "2.5 s left reads 3")
	check_near(lift.wait_left(), 2.5, "half a second gone", 0.05)
	await physics_frames(60)
	check_eq(_board_text(lift), "2", "1.5 s left reads 2")
	await physics_frames(120)
	check_eq(_board_text(lift), "0", "the board holds zero when the time is out")
	check(lift.is_waiting(), "the lift does not open itself: its owner does")
	check(not lift.is_open(), "the doors are still shut")
	check_near(lift.wait_left(), 0.0, "nothing left")

	lift.open()
	check(not lift.is_waiting(), "open() ends the wait")
	check_eq(_board_text(lift), "", "and clears the board")
	lift.start_wait(5.0)
	check(not lift.is_waiting(), "an open lift is not waited for")
	return true


func test_wait_restarts_and_survives_a_pause() -> bool:
	var lift := _make_lift()
	await physics_frames(SETTLE_FRAMES)
	lift.start_wait(2.0)
	await physics_frames(60)
	lift.start_wait(8.0)
	check_eq(_board_text(lift), "8", "a new wait starts over")
	await physics_frames(30)
	var left := lift.wait_left()
	tree.paused = true
	await physics_frames(30)
	tree.paused = false
	check_near(lift.wait_left(), left, "a paused game does not count the wait down", 0.02)
	return true


func test_cargo_is_shown_on_the_board() -> bool:
	var lift := _make_lift()
	await physics_frames(SETTLE_FRAMES)
	check_eq(_shown_cargo(lift), 0, "nobody rides at the start")
	lift.set_cargo(3)
	check_eq(lift.cargo(), 3, "three ride")
	check_eq(_shown_cargo(lift), 3, "three figures on the board")
	var row := lift.get_node(^"Cargo")
	var xs: Array[float] = []
	for child in row.get_children():
		xs.append((child as Node3D).position.x)
	check_near(xs[0] + xs[2], 0.0, "the row is centred over the doorway", 0.001)
	check(xs[1] - xs[0] > 0.2, "the figures stand apart")
	lift.set_cargo(1)
	check_eq(_shown_cargo(lift), 1, "two stepped out: one figure")
	lift.set_cargo(40)
	check_eq(lift.cargo(), 40, "a crowd is counted in full")
	check_eq(_shown_cargo(lift), Lift.CARGO_SHOWN_MAX, "but drawn no wider than the doorway")
	check(float(Lift.CARGO_SHOWN_MAX - 1) * Lift.CARGO_STEP < Lift.DOORWAY_WIDTH, "control: the full row fits")
	lift.set_cargo(0)
	check_eq(_shown_cargo(lift), 0, "0 clears the board")
	lift.set_cargo(-2)
	check_eq(lift.cargo(), 0, "a negative count is nobody")
	# The cargo is shown whatever the doors do.
	lift.set_cargo(2)
	lift.open()
	check_eq(_shown_cargo(lift), 2, "open doors do not hide who has not stepped out yet")
	return true


func _wait_until(condition: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if condition.call():
			return true
		await physics_frames(1)
	return condition.call()
