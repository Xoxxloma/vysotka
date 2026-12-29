extends TestCase
## Rules §8яъ: a flight that counts as a dash («Стриж», there and back by «Обратный билет») runs at the game's own pace
## whoever it strikes; its weight is one short stop as he lands. The fists, the blows on the hero and the shots that
## carry him nowhere stop time as ever.

const FIGHT := preload("res://tests/stubs/fight_room.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const CREEP := preload("res://enemies/creep.tscn")
const START := Vector3(-8.0, 0.0, 0.0)
const AHEAD := Vector3.RIGHT
const FRAME := 1.0 / 60.0
const FRAIL := 10.0
const TOUGH := 100000.0
## Longer than a flight, its landing's stop and what it threw against the walls.
const WHOLE_SEC := 1.5

var _room: FIGHT
var _rig: Stage.DrumRig
var _feel: FeelDirector
## The frames since the shot: slowed or not; the ones he took off and landed at.
var _slowed: Array[bool] = []
var _took_off: Array[int] = []
var _landed: Array[int] = []
var _deaths: int = 0
var _slams: int = 0
var _shaken: float = 0.0


func cleanup() -> void:
	super()
	for row: Array in _heard():
		if (row[0] as Signal).is_connected(row[1] as Callable):
			(row[0] as Signal).disconnect(row[1] as Callable)
	if _room != null:
		_room.close()
		_room = null
	Engine.time_scale = 1.0


func _heard() -> Array[Array]:
	return [[Events.player_dashed, _on_took_off], [Events.player_dash_ended, _on_landed], [Events.enemy_died, _on_died],
		[Events.wall_slammed, _on_slammed], [Events.camera_shake_requested, _on_shaken]]


func _on_took_off() -> void:
	_took_off.append(_slowed.size())


func _on_landed() -> void:
	_landed.append(_slowed.size())


func _on_died(_enemy: Actor, _hit: HitInfo) -> void:
	_deaths += 1


func _on_slammed(_enemy: Actor, _hit: HitInfo) -> void:
	_slams += 1


func _on_shaken(trauma: float) -> void:
	_shaken += trauma


## The hero at START of a room `size` big, aiming along AHEAD, `ids` in the drum; the game's feel beside him.
func _stage(ids: Array[StringName], size: Vector2 = Vector2(40.0, 24.0)) -> void:
	_room = FIGHT.new(self, START, size)
	_room.hero.control_enabled = true
	_room.hero.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _room.hero)
	LoopDrum.start(_rig.drum, 5, ids)
	_feel = FeelDirector.new()
	add_node(_feel)
	for row: Array in _heard():
		(row[0] as Signal).connect(row[1] as Callable)
	await physics_frames(3)


## `count` creeps of `hp` along the lane he will fly, by turns to its left and its right.
func _crowd(count: int, hp: float) -> void:
	for index in count:
		var along := 1.0 + 7.5 * (index + 0.5) / count
		_creep(START + Vector3(along, 0.0, 0.6 if index % 2 == 0 else -0.6), hp)
	await physics_frames(2)


func _creep(at: Vector3, hp: float) -> Enemy:
	var creep := _room.enemy(CREEP, at)
	creep.health.max_hp = hp
	creep.health.reset()
	return creep


## F, F again `back_at` frames after when it is not negative, and the frames of `sec` real seconds.
func _shoot(back_at: int = -1, sec: float = WHOLE_SEC) -> void:
	_slowed.clear()
	_took_off.clear()
	_landed.clear()
	_deaths = 0
	_slams = 0
	_shaken = 0.0
	check(_rig.drum.fire(), "control: F")
	for index in ceili(sec / FRAME):
		await frames(1)
		_slowed.append(Engine.time_scale < 0.999)
		if index == back_at:
			check(_rig.drum.fire(), "control: F in the flight")


## The stops of `from`-th frame on, each its length in frames.
func _stops(from: int = 0) -> Array[int]:
	var out: Array[int] = []
	for index in range(from, _slowed.size()):
		if not _slowed[index]:
			continue
		if index == from or not _slowed[index - 1]:
			out.append(0)
		out[-1] += 1
	return out


## The flight `leg` took as long as its metres at its speed, no frame of it slowed.
func _check_pace(leg: int, what: String) -> void:
	var sec := Tuning.f(&"module/lunge/lane", 0.0) / Tuning.f(&"module/lunge/speed", 1.0)
	check_near((_landed[leg] - _took_off[leg]) * FRAME, sec, "%s: in the air as long as its metres take" % what, 2.5 * FRAME)
	check(not _slowed.slice(_took_off[leg] + 1, _landed[leg]).has(true), "%s: time does not stop in the flight" % what)


## The shot spent, he stands at START again, nobody round him, the drum charged.
func _again() -> void:
	for enemy in tree.get_nodes_in_group(Groups.ENEMIES):
		enemy.queue_free()
	_room.hero.teleport(START)
	await physics_frames(3)
	_rig.drum.advance(_rig.drum.cooldown_left() + 0.01)


func test_a_flight_through_a_crowd_never_stops_till_he_lands() -> bool:
	await _stage([&"lunge"])
	for count: int in [3, 8]:
		await _again()
		await _crowd(count, FRAIL)
		await _shoot()
		check(_deaths >= 3, "control: %d of %d killed" % [_deaths, count])
		_check_pace(0, "%d on his way" % count)
		var stops := _stops(_landed[0])
		check_eq(stops.size(), 1, "%d killed: one stop, as he lands" % _deaths)
		check(not stops.is_empty() and stops[0] * FRAME <= Tuning.f(&"feel/kill_stop", 0.0) + 2.0 * FRAME, "a kill's, not their sum: %s frames" % [stops])
	return true


func test_there_and_back_through_a_crowd_is_one_stop_at_the_end() -> bool:
	await _stage([&"lunge", &"lunge_ticket"])
	await _crowd(8, TOUGH)
	for enemy in tree.get_nodes_in_group(Groups.ENEMIES):
		(enemy as Enemy).set_physics_process(false)
	await _shoot(4)
	check_eq(_landed.size(), 2, "control: there and back")
	_check_pace(0, "there")
	_check_pace(1, "back")
	check_eq(_stops().size(), 1, "one stop of the two flights: %s" % [_stops()])
	check(not _slowed.slice(0, _landed[1]).has(true), "as he lands the second time")
	return true


## Rules §8яяг: what «Стриж»'s own passives add to a flight - harder blows, a throw along it, the walls' blows harder.
func test_his_passives_never_stop_time_in_the_flight() -> bool:
	await _stage([&"lunge", &"lunge_plow", &"lunge_prey", &"lunge_clean", &"lunge_after"])
	for hp: float in [FRAIL, TOUGH]:
		await _again()
		await _crowd(8, hp)
		await _shoot(-1, 0.75)
		_check_pace(0, "eight of %.0f" % hp)
		check_eq(_stops().size(), 1, "one stop, as he lands: %s" % [_stops()])
	return true


## Those the lane's end threw go into the walls a moment after he lands: no stop of their own.
func test_those_he_threw_against_a_wall_after_the_landing_begin_no_second_stop() -> bool:
	await _stage([&"lunge"], Vector2(40.0, 4.2))
	for side: float in [1.0, -1.0]:
		_creep(START + Vector3(8.6, 0.0, 0.95 * side), TOUGH).set_physics_process(true)
		_creep(START + Vector3(6.0, 0.0, 0.8 * side), TOUGH)
	await physics_frames(2)
	await _shoot(-1, 0.75)
	check(_slams >= 1, "control: %d against the walls" % _slams)
	_check_pace(0, "between two walls")
	check_eq(_stops().size(), 1, "one stop: %s" % [_stops()])
	return true


func test_a_flight_past_nobody_lands_with_the_shot_s_own_stop() -> bool:
	await _stage([&"lunge"])
	await _shoot()
	_check_pace(0, "an empty lane")
	var stops := _stops()
	check_eq(stops.size(), 1, "one stop")
	var longest: int = stops.max() if not stops.is_empty() else 0
	check_near(longest * FRAME, Tuning.f(&"feel/drum_stop", 0.0), "of a shot", 2.0 * FRAME)
	return true


func test_the_camera_shakes_no_harder_for_more_of_them() -> bool:
	var shaken: Array[float] = []
	await _stage([&"lunge"])
	for count: int in [3, 8]:
		await _again()
		await _crowd(count, FRAIL)
		await _shoot()
		check(_deaths >= 3, "control: %d of %d killed" % [_deaths, count])
		shaken.append(_shaken)
	check_near(shaken[1], shaken[0], "eight on his way shake as three do", 0.01)
	return true


## The blow of an enemy killed by `kind`, told as the game tells it.
func _kill_by(kind: StringName) -> void:
	Events.enemy_died.emit(_creep(Vector3(0.0, 0.0, 9.0), TOUGH), HitInfo.make(10.0, kind))


func test_the_fists_and_a_blow_on_the_hero_stop_time_right_after_a_landing() -> bool:
	await _stage([&"lunge"])
	await _shoot(-1, 0.45)
	check(Engine.time_scale > 0.999, "control: the landing's stop is over")
	_kill_by(HitInfo.KIND_MELEE)
	check_near(_feel.hit_stop_left(), Tuning.f(&"feel/kill_stop", 0.0), "a kill of the fists stops time", 0.001)
	await frames(10)
	Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_CONTACT))
	check_near(_feel.hit_stop_left(), Tuning.f(&"feel/player_hit_stop", 0.0), "so does a blow on the hero", 0.001)
	return true


func test_a_shot_that_carries_him_nowhere_stops_time_at_once_and_at_each_kill() -> bool:
	await _stage([&"wave"])
	_creep(START + Vector3(2.0, 0.0, 0.0), FRAIL)
	await physics_frames(2)
	check(_rig.drum.fire(), "control: F")
	check(_feel.is_hit_stopped(), "the shot's stop at once")
	await seconds(0.5)
	for index in 3:
		_kill_by(HitInfo.KIND_DRUM)
		check(_feel.is_hit_stopped(), "kill %d of the drum's stops time" % (index + 1))
		await frames(12)
		check(not _feel.is_hit_stopped(), "control: time runs again")
	return true
