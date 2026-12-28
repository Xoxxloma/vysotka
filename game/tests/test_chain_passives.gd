extends TestCase
## «Разрядник»'s own passives (rules §8яяг), each alone on the game's defaults: more targets, the bolt coming back, the
## longer hold, the last one's blast, the charged fists, the unspent jumps' force; all six at once take nothing from
## each other. The numbers: docs/tasks/125_one_chamber.md, «Разрядник».

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const BOLT := 25.0
const ALL: Array[StringName] = [&"chain_more", &"chain_back", &"chain_hold", &"chain_burst", &"chain_fists", &"chain_force"]

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super.cleanup()


func _stage(passives: Array[StringName]) -> void:
	_rig = Rig.new(self, &"chain", passives)
	await physics_frames(2)


## `count` dummies in a row ahead, `apart` m between them, the nearest at `first` m.
func _row(count: int, first: float, apart: float) -> Array[Dummy]:
	var out: Array[Dummy] = []
	for index in count:
		out.append(_rig.dummy(Vector3(0.0, 0.0, -first - apart * index)))
	await physics_frames(2)
	return out


func test_eight_by_each_other_are_all_struck() -> bool:
	await _stage([&"chain_more"])
	var row := await _row(9, 3.0, 0.8)
	_rig.fire(&"chain")
	for index in 8:
		check_near(Rig.lost(row[index]), BOLT, "target %d of 5 + 3 struck" % (index + 1))
	check_near(Rig.lost(row[8]), 0.0, "the ninth not")
	return true


## §3а: the first jump 8 m, the next ones 6 m, nobody past 10 m from the hero - with more targets than there are bodies.
func test_the_current_stays_by_the_hero() -> bool:
	await _stage([&"chain_more"])
	var alone := _rig.dummy(Vector3(0.0, 0.0, -9.0))
	await physics_frames(2)
	_rig.fire(&"chain")
	check_near(Rig.lost(alone), 0.0, "the first jump: nobody at 9 m")
	alone.position.z = -6.6
	var inside := _rig.dummy(Vector3(0.0, 0.0, -9.6))
	var past := _rig.dummy(Vector3(0.0, 0.0, -10.6))
	var aside := _rig.dummy(Vector3(6.8, 0.0, -5.0))
	await physics_frames(2)
	_rig.fire(&"chain")
	check_near(Rig.lost(alone), BOLT, "the first at 6.6 m struck")
	check_near(Rig.lost(inside), BOLT, "the next at 9.6 m struck")
	check_near(Rig.lost(past), 0.0, "one at 10.6 m, a metre from the last struck, is past the current")
	check(not past.is_stunned(), "and not stunned")
	check_near(Rig.lost(aside), 0.0, "a jump past 6 m is too long, 8.4 m from the hero as he is")
	return true


## The way back keeps to the same limit: the first carried off past it meanwhile, the next one takes the blow.
func test_the_way_back_stays_by_the_hero() -> bool:
	await _stage([&"chain_back"])
	var row := await _row(2, 6.0, 2.0)
	_rig.fire(&"chain")
	row[0].position.z = -11.0
	await _rig.wait(0.4)
	check_near(Rig.lost(row[0]), BOLT, "the first, 11 m off by now, once")
	check_near(Rig.lost(row[1]), BOLT * 2.0, "the next that stands near takes the blow back")
	return true


func test_the_bolt_comes_back_to_the_first() -> bool:
	await _stage([&"chain_back"])
	var row := await _row(3, 3.0, 2.5)
	_rig.fire(&"chain")
	check_near(Rig.lost(row[0]), BOLT, "the first struck once as it passes")
	await _rig.wait(0.4)
	check_near(Rig.lost(row[0]), BOLT * 2.0, "and once more as it comes back, whole")
	check_near(Rig.lost(row[1]) + Rig.lost(row[2]), BOLT * 2.0, "the others once each")
	return true


func test_one_enemy_alone_takes_both_blows() -> bool:
	await _stage([&"chain_back"])
	var row := await _row(1, 3.0, 0.0)
	_rig.fire(&"chain")
	await _rig.wait(0.4)
	check_near(Rig.lost(row[0]), BOLT * 2.0, "25 and 25 more")
	return true


func test_the_bolt_goes_past_a_dead_first() -> bool:
	await _stage([&"chain_back"])
	var frail := _rig.dummy(Vector3(0.0, 0.0, -3.0), 20.0)
	var second := _rig.dummy(Vector3(0.0, 0.0, -5.5))
	await physics_frames(2)
	_rig.fire(&"chain")
	await _rig.wait(0.4)
	check(not is_instance_valid(frail), "control: the first died of the bolt")
	check_near(Rig.lost(second), BOLT * 2.0, "the next that stands takes the blow back")
	return true


func test_the_hold_is_twice_as_long_and_not_again_at_once() -> bool:
	await _stage([&"chain_hold"])
	var row := await _row(1, 3.0, 0.0)
	_rig.fire(&"chain")
	await _rig.wait(1.8)
	check(row[0].is_stunned(), "still held 1.8 s after the first shot")
	await _rig.wait(0.3)
	check(not row[0].is_stunned(), "free after 2 s")
	_rig.fire(&"chain")
	await _rig.wait(0.9)
	check(row[0].is_stunned(), "the second shot, 2.1 s after the first, holds as ever")
	await _rig.wait(0.2)
	check(not row[0].is_stunned(), "1 s only")
	await _rig.wait(3.2)
	_rig.fire(&"chain")
	await _rig.wait(1.8)
	check(row[0].is_stunned(), "rested over 4 s, it is held 2 s again")
	return true


func test_the_last_of_the_chain_bursts() -> bool:
	await _stage([&"chain_burst"])
	var row := await _row(5, 2.0, 1.9)
	var beside := _rig.dummy(row[4].position + Vector3(2.0, 0.0, 0.0))
	var far := _rig.dummy(row[4].position + Vector3(3.2, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"chain")
	check_near(Rig.lost(row[4]), BOLT + 22.0, "the last: the bolt and his own blast")
	check_near(Rig.lost(beside), 22.0, "one 2 m from him 22")
	check_near(Rig.lost(far), 0.0, "one past 2.5 m nothing")
	check_near(Rig.lost(row[0]), BOLT, "the first the bolt alone")
	check(beside.knockback_velocity().x > 5.0, "thrown off him: %s" % beside.knockback_velocity())
	return true


func test_the_charged_fists_pass_a_spark_on() -> bool:
	await _stage([&"chain_fists"])
	_rig.dummy(Vector3(0.0, 0.0, -1.4))
	var beside := _rig.dummy(Vector3(0.0, 0.0, -3.3))
	await physics_frames(2)
	await _rig.punch()
	check_near(Rig.lost(beside), 0.0, "control: before a shot a punch reaches the first alone")
	_rig.fire(&"chain")
	var before := Rig.lost(beside)
	await _rig.wait(0.3)
	await _rig.punch()
	check_near(Rig.lost(beside) - before, 10.0, "a swing on the first sends 10 to the one by him")
	await _rig.wait(3.0)
	before = Rig.lost(beside)
	await _rig.punch()
	check_near(Rig.lost(beside) - before, 0.0, "3 s after the shot no more")
	return true


func test_the_fists_charge_is_left_in_its_room() -> bool:
	await _stage([&"chain_fists"])
	var foe := _rig.dummy(Vector3(0.0, 0.0, -1.4))
	await physics_frames(2)
	_rig.fire(&"chain")
	await _rig.punch()
	check_eq(_rig.blows(foe, &"chain_fists").size(), 1, "control: the fists charged")
	Events.tier_room_started.emit(RoomInfo.new())
	await _rig.wait(0.4)
	await _rig.punch()
	check_eq(_rig.blows(foe, &"chain_fists").size(), 1, "in the next room no spark of the last one's shot")
	return true


func test_the_charged_fists_burn_a_lone_one() -> bool:
	await _stage([&"chain_fists"])
	var alone := _rig.dummy(Vector3(0.0, 0.0, -1.4))
	await physics_frames(2)
	_rig.fire(&"chain")
	await _rig.punch()
	var sparks := _rig.blows(alone, &"chain_fists")
	check_eq(sparks.size(), 1, "one spark a swing")
	check(sparks.size() == 1 and is_equal_approx(sparks[0], 5.0), "5 to him himself: %s" % [sparks])
	return true


func test_unspent_jumps_make_the_bolt_stronger() -> bool:
	await _stage([&"chain_force"])
	var row := await _row(1, 3.0, 0.0)
	_rig.fire(&"chain")
	check_near(Rig.lost(row[0]), 45.0, "four jumps for nobody: 45, not 25", 0.01)
	var second := _rig.dummy(Vector3(0.0, 0.0, -5.0))
	await physics_frames(2)
	_rig.fire(&"chain")
	check_near(Rig.lost(second), BOLT * 1.6, "two struck, three jumps left: +60 %", 0.01)
	return true


## What the six do together to one alone: none takes another's part away.
func test_all_six_together() -> bool:
	await _stage(ALL)
	var row := await _row(1, 1.4, 0.0)
	_rig.fire(&"chain")
	await _rig.wait(0.3)
	check_near(Rig.lost(row[0]), (BOLT * 2.0 + 22.0) * 1.8, "one alone: there, back and the blast, all ×1.8", 0.05)
	check(row[0].is_stunned(), "and he is held")
	# The blast threw him off: back within the fists' reach.
	row[0].clear_knockback()
	row[0].global_position = Vector3(0.0, 0.0, -1.4)
	await physics_frames(2)
	await _rig.punch()
	check_eq(_rig.blows(row[0], &"chain_fists").size(), 1, "and the fists are charged")
	return true
