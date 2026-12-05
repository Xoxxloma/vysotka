## The hero's fall (rules §2.13, D-040): walking, the edge of the shaft or of a
## chute hatch holds him; a dash or a push that carries his centre over it
## drops him: 25 damage and back on the last safe point by the edge. A dash
## that stops short of the edge costs nothing. Numbers are the rules'.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const SOURCE := &"test_hero_fall"
## A 20 x 20 m room: the shaft 3 x 3 at the middle of the far wall (its near
## edge at z -7), a hatch of 1.5 m at the west wall.
const SHAFT := Rect2(-1.5, -10.0, 3.0, 3.0)
const HATCH := Rect2(-10.0, 2.0, 1.5, 1.5)

var _arena: Arena
var _player: Player
var _fell: Array[Vector3] = []


func _begin(at: Vector3, shaft: Rect2 = SHAFT, drops: Array[Rect2] = []) -> void:
	Tuning.remove_modifiers(SOURCE)
	var layout := RoomLayout.new()
	layout.id = &"fall_room"
	layout.size = Vector2(20.0, 20.0)
	layout.player_spawn = Vector2(0.0, 8.0)
	layout.shaft = shaft
	layout.hatches = [HATCH] as Array[Rect2]
	layout.drops = drops
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = at
	add_node(_player)
	_fell = []
	Events.player_fell.connect(_on_fell)


func _end() -> void:
	Events.player_fell.disconnect(_on_fell)
	Tuning.remove_modifiers(SOURCE)
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"dash"]:
		Input.action_release(action)


func _on_fell(at: Vector3) -> void:
	_fell.append(at)


## A dash along the walk `action`.
func _dash(action: StringName) -> void:
	Input.action_press(action)
	await physics_frames(1)
	Input.action_press(&"dash")
	await physics_frames(2)
	Input.action_release(&"dash")
	await seconds(0.3)
	Input.action_release(action)
	await physics_frames(2)


func test_the_number_is_the_rules() -> bool:
	check_near(Player.TUNING_DEFAULTS[&"hero/fall_damage"], 25.0, "hero/fall_damage (§2.13)")
	return true


func test_walking_the_edge_holds_him() -> bool:
	_begin(Vector3(0.0, 0.0, -5.0))
	await physics_frames(2)
	var hp := _player.health.hp
	Input.action_press(&"move_up")
	await seconds(1.5)
	Input.action_release(&"move_up")
	await physics_frames(2)
	check(_fell.is_empty(), "§2.13 walking he does not fall")
	check(not _arena.over_pit(_player.global_position), "the edge holds him: %s" % _player.global_position)
	check_near(_player.health.hp, hp, "and nothing hurts", 0.01)
	_end()
	return true


func test_a_dash_over_the_edge_drops_him_25_and_back_by_the_edge() -> bool:
	_begin(Vector3(0.0, 0.0, -5.5))
	await physics_frames(3)
	var hp := _player.health.hp
	var safe := _player.safe_point()
	await _dash(&"move_up")
	check_eq(_fell.size(), 1, "§2.13 a dash carried his centre over the edge: he falls")
	check_near(hp - _player.health.hp, 25.0, "§2.13 25 damage, the dash's i-frames notwithstanding", 0.01)
	var at := _player.global_position
	check(not _arena.over_pit(at, Player.BODY_RADIUS), "§2.13 back on safe ground: %s" % at)
	check(at.z > -7.0 and at.z < -5.0, "by the edge he went over: %s" % at)
	check(safe != Vector3.INF, "control: a safe point was kept")
	_end()
	return true


func test_a_dash_that_stops_short_costs_nothing() -> bool:
	# 3.5 m of dash from 4 m off the edge: the body reaches over it, the centre does not.
	_begin(Vector3(0.0, 0.0, -3.0))
	await physics_frames(3)
	var hp := _player.health.hp
	await _dash(&"move_up")
	check(_fell.is_empty(), "§2.13 his centre stayed on the floor: no fall")
	check_near(_player.health.hp, hp, "no damage", 0.01)
	check(not _arena.over_pit(_player.global_position), "and he stands on the floor: %s" % _player.global_position)
	_end()
	return true


func test_pushed_into_the_slot_by_a_pit_he_is_put_back_unhurt() -> bool:
	# The shaft 0.6 m off the west wall: a slot narrower than his body. A push
	# carries him into it with his centre short of the pit (the soak bot was
	# wedged there for minutes); as the push ends the edge puts him back.
	_begin(Vector3(-9.6, 0.0, -5.5), Rect2(-9.4, -10.0, 3.0, 3.0))
	await physics_frames(3)
	var hp := _player.health.hp
	# A hard push (a charge and a piston at once) along the slot, 4.7 m of it
	# faster than his walk.
	_player.apply_knockback(Vector3(0.0, 0.0, -25.0))
	await seconds(1.0)
	var at := _player.global_position
	check(_fell.is_empty(), "his centre stayed off the pit: no fall")
	check_near(_player.health.hp, hp, "no damage", 0.01)
	check(not _arena.over_pit(at, Player.BODY_RADIUS - Player.OVER_EDGE), "§2.13 not wedged by the pit: %s" % at)
	check(at.z > -7.0, "back out of the slot: %s" % at)
	_end()
	return true


func test_a_push_over_the_edge_drops_him_too() -> bool:
	_begin(Vector3(0.0, 0.0, -6.0))
	await physics_frames(3)
	var hp := _player.health.hp
	_player.apply_knockback(Vector3(0.0, 0.0, -14.0))
	await seconds(0.5)
	check_eq(_fell.size(), 1, "§2.13 pushed over the edge: he falls")
	check_near(hp - _player.health.hp, 25.0, "25 damage", 0.01)
	check(not _arena.over_pit(_player.global_position, Player.BODY_RADIUS), "back on safe ground")
	_end()
	_begin(Vector3(0.0, 0.0, -6.0))
	await physics_frames(3)
	_player.apply_knockback(Vector3(0.0, 0.0, -5.0))
	await seconds(0.5)
	check(_fell.is_empty(), "a push no faster than his walk: the edge holds")
	_end()
	return true


func test_the_gallery_s_edge_drops_him_and_holds_his_walk() -> bool:
	# The edge with no railing: the near strip of 2 m (z 6 to 8 of a room to 10).
	var edge := Rect2(-10.0, 6.0, 20.0, 2.0)
	_begin(Vector3(3.0, 0.0, 3.5), SHAFT, [edge] as Array[Rect2])
	await physics_frames(3)
	var hp := _player.health.hp
	Input.action_press(&"move_down")
	await seconds(1.0)
	Input.action_release(&"move_down")
	await physics_frames(2)
	check(_fell.is_empty() and not _arena.over_pit(_player.global_position), "§2.13 walking, the edge holds him: %s" % _player.global_position)
	await _dash(&"move_down")
	check_eq(_fell.size(), 1, "§2.13 a dash over the edge: he falls")
	check_near(hp - _player.health.hp, 25.0, "25 damage", 0.01)
	check(_player.global_position.z < 6.0 and _player.global_position.z > 4.5, "back on the floor by the edge: %s" % _player.global_position)
	_end()
	return true


## Q-14 (the tester's chaos, seed 21): a strike's lunge right after a push
## carried him over the shaft with the edge out of his mask and no check; as it
## ended the edge's body pushed him 1.5 m off it, no fall. The lunge is his own
## step: the edge holds it; and he never stands over a pit a frame without a fall.
func test_a_strike_s_lunge_after_a_push_never_leaves_him_over_the_shaft() -> bool:
	_begin(Vector3(0.0, 0.0, -6.2))
	await physics_frames(3)
	var hp := _player.health.hp
	_player.apply_knockback(Vector3(0.0, 0.0, -9.0))
	await physics_frames(1)
	_player.lunge(Vector3.FORWARD, 1.8, 0.15)
	var over := 0
	for i in 30:
		await physics_frames(1)
		if _arena.over_pit(_player.global_position):
			over += 1
	check_eq(over, 0, "Q-14: never over the shaft a frame without falling")
	check(_fell.is_empty(), "§2.13 the lunge of a strike is his own step: the edge holds it")
	check_near(_player.health.hp, hp, "no damage", 0.01)
	_end()
	return true


func test_the_hatch_drops_him_as_the_shaft() -> bool:
	_begin(Vector3(-6.5, 0.0, 2.75))
	await physics_frames(3)
	var hp := _player.health.hp
	await _dash(&"move_left")
	check_eq(_fell.size(), 1, "§2.13 a dash over the chute hatch: he falls")
	check_near(hp - _player.health.hp, 25.0, "25 damage", 0.01)
	# Walking on after it, the hatch's rail holds his body at its very edge: the
	# physics' half a millimetre past it is no part of him over the hatch.
	check(not _arena.over_pit(_player.global_position, Player.BODY_RADIUS - 0.01), "back by the hatch: %s" % _player.global_position)
	_end()
	return true
