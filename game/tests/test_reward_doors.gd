## Rules §8б.13а: the doors of a cleared room wait for its rewards - shut as in the fight while an upgrade, a container
## or a trophy lies where the hero can walk to it, open the moment the last one is answered; a room with none opens at
## once, a reward out of his reach never locks him in. The boss's trophy - test_trophies21, an easter's exit -
## test_easter83, the stairs' card - test_stairs_card51.
extends "res://tests/qa/qa_base.gd"

const SEED := 13213
## Off the held door's line and back.
const AWAY := 5.0
const NEAR := 0.4
## A pocket's way in, a little wider than a brute's body, m.
const GAP := 1.6

var _opened: int = 0
var _called: int = 0


func cleanup() -> void:
	if Events.rewards_called.is_connected(_on_called):
		Events.rewards_called.disconnect(_on_called)
	super()


func _on_called() -> void:
	_called += 1


## The run's room 1 on the game's defaults cleared: its first pick lies (§8яяг.4).
func _room_1_cleared() -> void:
	_opened = 0
	_called = 0
	await start_main(SEED)
	director.doors_opened.connect(func(_kinds: Array[StringName]) -> void: _opened += 1)
	if not Events.rewards_called.is_connected(_on_called):
		Events.rewards_called.connect(_on_called)


func _held() -> Array[Door]:
	return arena.get_doors().filter(func(door: Door) -> bool: return door.is_held())


## The hero `out` metres off `door`'s point, a few ticks there.
func _stand_off(door: Door, out: float) -> void:
	place_player(door.get_entry_point() + door.global_basis.z * out)
	await physics_frames(4)


func test_the_doors_wait_for_the_container_and_call_him_to_it() -> bool:
	await _room_1_cleared()
	await clear_room()
	await physics_frames(3)
	check_eq(director.get_augment_pickups().size(), 1, "control: the first fight's container")
	check_eq(_held().size(), 1, "its way on held")
	check(open_doors().is_empty() and _opened == 0, "no door open with it lying")
	if _held().is_empty():
		return true
	var door := _held()[0]
	check(door.get_sign() == &"" and door.get_label() == "" and not door.is_hint_shown(), "shut as in the fight: no sign, no line")
	await _stand_off(door, AWAY)
	_called = 0
	await _stand_off(door, NEAR)
	await physics_frames(20)
	check_eq(_called, 1, "the hero at it: the finds called once")
	hold(move_action(-door.global_basis.z))
	await seconds(0.4)
	release_all()
	check_eq([_called, director.run.room], [1, 1], "pushed into it lets nobody through")
	await _stand_off(door, AWAY)
	await _stand_off(door, NEAR)
	check_eq(_called, 2, "come again - called again")
	RunSteps.answer_finds(director)
	check(door.is_open() and _opened == 1, "«В ЛОМ» is an answer: open in the same tick")
	await walk_through(next_door())
	check_eq(director.run.room, 2, "through it into the next room")
	await finish()
	return true


func test_of_two_the_last_one_opens_them() -> bool:
	await _room_1_cleared()
	director.services.rewards.lay_upgrades(1)
	await clear_room()
	await physics_frames(3)
	var rewards := director.services.rewards
	check_eq([director.get_upgrade_pickups().size(), director.get_augment_pickups().size()], [1, 1], "control: a card and a container")
	var card := director.get_upgrade_pickups()[0]
	card.taken.emit(card)
	check(open_doors().is_empty(), "the choice open: shut yet")
	check(rewards.take_upgrade(rewards.offered_upgrades()[0]), "control: a card taken")
	check(open_doors().is_empty() and _opened == 0, "the container lies yet: shut")
	RunSteps.answer_finds(director)
	check(not open_doors().is_empty() and _opened == 1, "both answered: open, once")
	await finish()
	return true


## A card with nothing left to offer is answered by E alone.
func test_a_card_with_nothing_to_give_lets_him_go() -> bool:
	await _room_1_cleared()
	await clear_room()
	await physics_frames(3)
	director.services.rewards.drop_augments()
	director.services.rewards.lay_upgrades(1)
	for id in Upgrades.pool():
		director.run.upgrades[id] = 99
	var card := director.get_upgrade_pickups()[0]
	card.taken.emit(card)
	check_eq(director.state, RunDirector.State.CLEARED, "control: no choice opened")
	check(not open_doors().is_empty(), "the doors open all the same")
	await finish()
	return true


func test_a_reward_out_of_reach_never_locks_him_in() -> bool:
	await _room_1_cleared()
	await clear_room()
	await physics_frames(3)
	if _held().is_empty():
		check(false, "control: a held door")
		return true
	var door := _held()[0]
	await _stand_off(door, AWAY)
	_called = 0
	for pickup in director.get_augment_pickups():
		pickup.position += Vector3(200.0, 0.0, 200.0)
	await _stand_off(door, NEAR)
	check(door.is_open() and _opened == 1, "come up to: nothing to walk to, it opens")
	check_eq(_called, 0, "nothing called")
	await finish()
	return true


## Room 1 cleared over a room with a pocket: its one way in is GAP wide, its container lies in it. The held door.
func _cleared_with_a_pocket() -> Door:
	await _room_1_cleared()
	await stage()
	var layout := RoomTemplates.make(OPEN_ROOM)
	layout.shaft = Rect2()
	layout.obstacles.assign([Rect2(3.0, -3.5, 6.5, 0.5), Rect2(3.0, 3.0, 6.5, 0.5), Rect2(9.0, -3.5, 0.5, 7.0),
		Rect2(3.0, -3.5, 0.5, 3.5 - GAP * 0.5), Rect2(3.0, GAP * 0.5, 0.5, 3.5 - GAP * 0.5)])
	arena.build(layout)
	place_player(arena.to_global(Vector3(-4.0, 0.0, 3.0)))
	await physics_frames(2)
	var fallen := add_node(Node3D.new()) as Node3D
	fallen.global_position = arena.to_global(Vector3(7.0, 0.0, 0.0))
	director.services.rewards.elite_drop(fallen, null)
	director.end_room()
	await physics_frames(3)
	for pickup in director.get_augment_pickups():
		pickup.position = Vector3(7.0, 0.0, 0.0)
	return _held()[0] if not _held().is_empty() else null


## A thing of the world the room's layout has no word of, `size` big, at `at` of the room.
func _unknown_thing(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	arena.room_node().add_child(body)
	body.global_position = arena.to_global(at + Vector3.UP * size.y * 0.5)
	await physics_frames(2)


## Rules §8б.13а: a reward never locks him in - nor one shut off by a thing the room's floor does not know.
func test_a_thing_the_floor_does_not_know_never_locks_him_in() -> bool:
	var door := await _cleared_with_a_pocket()
	check(door != null, "control: held")
	if door == null:
		return true
	await _stand_off(door, AWAY)
	_called = 0
	await _stand_off(door, NEAR)
	check(door.is_held() and _called == 1, "the pocket's way in free: held, the finds called")
	await _stand_off(door, AWAY)
	await _unknown_thing(Vector3(3.25, 0.0, 0.0), Vector3(0.5, 2.0, GAP))
	await _stand_off(door, NEAR)
	check(door.is_open() and _opened == 1, "a thing in the way in: come up to, it opens")
	check_eq(_called, 1, "nothing called")
	await finish()
	return true


## Rules §8б.13а: gone round, such a thing shuts nothing off - the reward in plain sight holds the door.
func test_a_thing_to_go_round_leaves_the_door_held() -> bool:
	var door := await _cleared_with_a_pocket()
	check(door != null, "control: held")
	if door == null:
		return true
	await _stand_off(door, AWAY)
	for pickup in director.get_augment_pickups():
		pickup.position = Vector3(-4.0, 0.0, 2.0)
	var at := arena.to_local(door.get_entry_point())
	await _unknown_thing(at.lerp(Vector3(-4.0, 0.0, 2.0), 0.5), Vector3(2.0, 2.0, 2.0))
	_called = 0
	await _stand_off(door, NEAR)
	check(door.is_held() and _opened == 0, "held as before")
	check_eq(_called, 1, "the finds called")
	await finish()
	return true


## A container of an elite fallen past the walls of a closed pocket lies by the hero.
func test_a_reward_lands_where_he_can_walk() -> bool:
	await _room_1_cleared()
	var layout := RoomTemplates.make(OPEN_ROOM)
	var pocket := Rect2(4.0, -1.5, 3.0, 3.0)
	for wall: Rect2 in [Rect2(3.5, -2.0, 4.0, 0.5), Rect2(3.5, 1.5, 4.0, 0.5), Rect2(3.5, -2.0, 0.5, 4.0), Rect2(7.0, -2.0, 0.5, 4.0)]:
		layout.obstacles.append(wall)
	arena.build(layout)
	place_player(Vector3(-4.0, 0.0, 3.0))
	await physics_frames(2)
	var fallen := add_node(Node3D.new()) as Node3D
	fallen.global_position = Vector3(pocket.get_center().x, 0.0, pocket.get_center().y)
	check(layout.is_free(pocket.get_center(), 0.45), "control: free floor in the pocket")
	director.services.rewards.elite_drop(fallen, null)
	var dropped := director.get_augment_pickups()
	check_eq(dropped.size(), 1, "control: its container")
	if not dropped.is_empty():
		check(not pocket.has_point(Vector2(dropped[0].position.x, dropped[0].position.z)), "not behind the walls: %s" % dropped[0].position)
		check(flat_distance(dropped[0].global_position, player.global_position) < 1.0, "by the hero")
	await finish()
	return true


func test_a_room_with_no_reward_opens_at_once() -> bool:
	await _room_1_cleared()
	var rest := 0
	for index in director.ctx.plan.rooms.size():
		if director.ctx.plan.type_of(index + 1) == Tiers.REST:
			rest = index + 1
			break
	check(rest > 0, "control: a rest in the tier")
	director.start_room(rest)
	await physics_frames(3)
	check(not open_doors().is_empty() and _held().is_empty(), "a rest's doors wait for nothing")
	await finish()
	return true


## A run begun anew over a room whose doors wait: nothing of it holds or opens the new run's.
func test_a_new_run_forgets_the_held_doors() -> bool:
	await _room_1_cleared()
	await clear_room()
	await physics_frames(3)
	check(not _held().is_empty(), "control: held")
	_opened = 0
	director.begin(SEED + 1)
	await physics_frames(3)
	check(_held().is_empty() and _opened == 0, "the shelter's door is its own")
	await out_of_basement()
	await physics_frames(3)
	check(director.get_augment_pickups().is_empty() and _held().is_empty(), "room 1 begins with nothing of the last run's")
	await finish()
	return true
