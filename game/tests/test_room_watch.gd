## The net under the hero's body (core/room_watch.gd): out of the room's walls for hero/out_of_walls_sec and by no door,
## he is back on his last safe point, his way out written in the run's log; against a wall, in a shorter stay out and
## leaving by a door it does nothing.
extends "res://tests/run_log_case.gd"

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const KNOB := &"hero/out_of_walls_sec"
const SIZE := Vector2(20.0, 16.0)
const START := Vector3(3.0, 0.0, 2.0)
## Behind the far wall (its face at z -8), clear of its body.
const BEHIND := Vector3(4.0, 0.0, -12.0)

var _room: FIGHT
var _told: int = 0


func cleanup() -> void:
	super()
	if _room != null:
		_room.close()
		_room = null
	_told = 0


func _hero_in_a_room() -> Player:
	_room = FIGHT.new(self, START, SIZE)
	_room.hero.room_watch.put_back.connect(func(_left: Vector3, _from: Vector3, _to: Vector3, _moves: Array[StringName]) -> void: _told += 1)
	await physics_frames(3)
	return _room.hero


## Half of the knob's time out, and a little over all of it.
func _part() -> float:
	return Tuning.f(KNOB, 0.0) * 0.5


func test_out_of_the_walls_he_comes_back_to_his_safe_point() -> bool:
	var hero := await _hero_in_a_room()
	var safe := hero.safe_point()
	check(safe.is_finite(), "control: he stood on a safe point")
	hero.global_position = BEHIND
	await seconds(_part())
	check_eq(_told, 0, "not before the knob's time")
	check(not _room.arena.within_walls(hero.global_position), "control: he is out")
	await seconds(_part() + 0.1)
	check_eq(_told, 1, "told once")
	check(hero.global_position.distance_to(safe) < 0.05, "back on the safe point: %s of %s" % [hero.global_position, safe])
	return true


func test_a_short_stay_out_and_a_wall_he_leans_on_are_nothing() -> bool:
	var hero := await _hero_in_a_room()
	for turn in 3:
		hero.global_position = BEHIND
		await seconds(_part())
		hero.global_position = START
		await physics_frames(2)
	hero.global_position = Vector3(START.x, 0.0, -SIZE.y * 0.5 + Hero.BODY_RADIUS)
	await seconds(_part() * 4.0)
	check_eq(_told, 0, "nobody put back")
	return true


func test_leaving_by_a_door_he_is_left_alone() -> bool:
	var hero := await _hero_in_a_room()
	hero.way_out.begin(PackedVector3Array([Vector3(START.x, 0.0, -SIZE.y * 0.5 - 2.0)]))
	await seconds(_part() * 2.0 + SIZE.y / Tuning.f(&"player/speed", 7.0))
	check(not _room.arena.within_walls(hero.global_position), "control: he is out through the doorway")
	check_eq(_told, 0, "the net left him alone")
	return true


## Held, he is where the holder puts him: behind the wall it is no time out yet and no point inside; inside it is one.
func test_let_go_behind_the_wall_his_last_point_inside_is_where_he_was_carried_out_from() -> bool:
	var hero := await _hero_in_a_room()
	var inside: Array[Vector3] = []
	hero.room_watch.put_back.connect(func(left: Vector3, _from: Vector3, _to: Vector3, _moves: Array[StringName]) -> void: inside.append(left))
	var holder := StubEnemy.new()
	add_node(holder)
	var carried := Vector3(-4.0, 0.0, -5.0)
	check(hero.seize(holder, 10.0), "control: seized")
	hero.carry_to(carried)
	await physics_frames(3)
	hero.carry_to(BEHIND)
	await seconds(_part() * 3.0)
	check_eq(_told, 0, "held behind the wall: nobody put back")
	hero.release_seized(BEHIND)
	await seconds(_part())
	check_eq(_told, 0, "the knob's time runs from the letting go")
	await seconds(_part() + 0.1)
	check_eq(inside.size(), 1, "told once")
	if inside.size() == 1:
		check(Flat.distance(inside[0], carried) < 0.05, "his last point inside: %s of %s" % [inside[0], carried])
	return true


func test_the_run_s_log_tells_the_room_the_place_and_his_moves() -> bool:
	_stage()
	_room = FIGHT.new(self, START, SIZE)
	_begin()
	_director.enter(1, 3, &"fight")
	_player.global_position = START
	await physics_frames(2)
	_player.launch(Vector3.FORWARD, 1.0, 0.1)
	await physics_frames(10)
	_player.global_position = BEHIND
	await seconds(_part() * 2.0 + 0.2)
	_director.end(false, "")
	var rows: Array = (_read().get("events", []) as Array).filter(func(row: Dictionary) -> bool: return row["type"] == "hero_out_of_walls")
	check_eq(rows.size(), 1, "one row")
	if rows.size() == 1:
		var row := rows[0] as Dictionary
		var from: Array = row["from"]
		var left: Array = row["left"]
		var doing: String = row["doing"]
		check_near(_number(row["room"]), 3.0, "the room's number")
		check_eq(row["template"], "open", "the room's form")
		check_near(_number(from[0]), BEHIND.x, "from where, x", 0.05)
		check_near(_number(from[1]), BEHIND.z, "from where, z", 0.05)
		check_eq(left.size(), 2, "his last point inside")
		check(doing.contains("flight"), "what carried him: %s" % doing)
	_finish()
	return true
