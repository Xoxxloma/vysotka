extends TestCase
## «Разрядник»'s own passives (rules §8яяг), each alone on the game's defaults: more targets, the bolt coming back, the
## longer hold, the last one's blast, the charged fists, the unspent jumps' force; all six at once take nothing from
## each other; the numbers of levels 1 and 3; what a boss takes. The numbers: rules §8яяг.23.

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const STUNS := preload("res://drum/shot_stuns.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const BOLT := 23.0
## A boss, whom no stun holds, takes so many times as much.
const FIRM := 1.25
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


## One no stun holds, as the bosses' bodies are.
func _boss(at: Vector3) -> Dummy:
	var out := _rig.dummy(at)
	out.traits.append(Traits.DAZE_PROOF)
	return out


## The drum anew with `id` alone at `level`, the bodies of before gone.
func _level(id: StringName, level: int) -> void:
	for node: Node in tree.get_nodes_in_group(Groups.ENEMIES):
		node.free()
	_rig.hold(&"chain", [], 1)
	_rig.hold(&"chain", [id], level)
	await physics_frames(2)


func test_a_boss_takes_a_quarter_more() -> bool:
	await _stage([])
	var boss := add_node(BOSS_SCENE.instantiate()) as Boss
	boss.global_position = Vector3(0.0, 0.0, -4.0)
	await _rig.wait(1.5)
	check(boss.is_active(), "control: it fights")
	_rig.hits.clear()
	_rig.fire(&"chain")
	check_near(_rig.blows(boss, &"chain")[0], BOLT * FIRM, "23 × 1.25")
	return true


func test_the_numbers_of_the_levels() -> bool:
	await _stage([])
	for level: int in [1, 3]:
		var third := level == 3
		await _level(&"chain_more", level)
		var row := await _row(11, 1.0, 0.8)
		_rig.fire(&"chain")
		var struck := row.filter(func(each: Dummy) -> bool: return Rig.lost(each) > 0.0).size()
		check_eq(struck, 10 if third else 8, "«Удлинитель» %d: targets" % level)
		check_near(Rig.lost(row[0]), BOLT * (1.28 if third else 1.16), "«Удлинитель» %d: harder" % level)
		await _level(&"chain_back", level)
		row = await _row(1, 3.0, 0.0)
		_rig.fire(&"chain")
		await _rig.wait(0.4)
		check_near(Rig.lost(row[0]), BOLT * (2.2 if third else 1.9), "«Петля» %d: there and back" % level)
		await _level(&"chain_hold", level)
		row = await _row(1, 3.0, 0.0)
		var boss := _boss(Vector3(0.0, 0.0, -5.0))
		await physics_frames(2)
		_rig.fire(&"chain")
		check_near(Rig.lost(boss), BOLT * FIRM, "«Судорога» %d: no blow of its own on a boss" % level)
		await _rig.wait(2.8 if third else 2.4)
		check(row[0].is_stunned(), "«Судорога» %d: held still" % level)
		await _rig.wait(0.2)
		check(not row[0].is_stunned(), "«Судорога» %d: over" % level)
		await _level(&"chain_burst", level)
		row = await _row(1, 3.0, 0.0)
		_rig.fire(&"chain")
		check_near(Rig.lost(row[0]), BOLT + (27.0 if third else 18.0), "«Перегруз» %d" % level)
		await _level(&"chain_fists", level)
		row = await _row(2, 1.4, 1.9)
		_rig.fire(&"chain")
		await _rig.punch()
		check_near(_rig.blows(row[1], &"chain_fists")[0], 14.0 if third else 9.0, "«Статика» %d: the next one" % level)
		await _level(&"chain_fists", level)
		row = await _row(1, 1.4, 0.0)
		_rig.fire(&"chain")
		await _rig.wait(0.4)
		await _rig.punch()
		check_near(_rig.blows(row[0], &"chain_fists")[0], 8.0 if third else 5.0, "«Статика» %d: a lone one" % level)
		await _level(&"chain_force", level)
		row = await _row(1, 3.0, 0.0)
		_rig.fire(&"chain")
		check_near(Rig.lost(row[0]), BOLT * (1.0 + (0.96 if third else 0.72)), "«Вольтаж» %d: four jumps for nobody" % level, 0.01)
	return true


## Rules §8яяг.18: whom no stun holds «Судорога» slows for as long as it stuns the others.
func test_the_hold_slows_a_boss_for_as_long() -> bool:
	await _stage([&"chain_hold"])
	var boss := add_node(BOSS_SCENE.instantiate()) as Boss
	boss.global_position = Vector3(0.0, 0.0, -4.0)
	await _rig.wait(1.5)
	check(boss.is_active(), "control: it fights")
	_rig.hits.clear()
	_rig.fire(&"chain")
	check(not boss.is_stunned(), "no stun")
	check(_rig.blows(boss, &"chain_hold").is_empty(), "no blow of its own")
	await _rig.wait(2.4)
	check(boss.is_slowed(), "slowed still")
	await _rig.wait(0.2)
	check(not boss.is_slowed(), "2.5 s over")
	return true


## «Петля» comes back with nothing of «Вольтаж»'s force.
func test_the_way_back_has_no_force() -> bool:
	await _stage([&"chain_back", &"chain_force"])
	var row := await _row(1, 3.0, 0.0)
	_rig.fire(&"chain")
	await _rig.wait(0.4)
	var blows := _rig.blows(row[0], &"chain")
	check_near(blows[0], BOLT * 1.72, "there with four jumps' force", 0.01)
	check_near(blows[1], BOLT * 0.9, "back without it", 0.01)
	return true


func test_eight_by_each_other_are_all_struck() -> bool:
	await _stage([&"chain_more"])
	var row := await _row(9, 3.0, 0.8)
	_rig.fire(&"chain")
	for index in 8:
		check_near(Rig.lost(row[index]), BOLT * 1.16, "target %d of 5 + 3 struck" % (index + 1))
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
	check_near(Rig.lost(alone), BOLT * 1.16, "the first at 6.6 m struck")
	check_near(Rig.lost(inside), BOLT * 1.16, "the next at 9.6 m struck")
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
	check_near(Rig.lost(row[1]), BOLT * 1.9, "the next that stands near takes the blow back")
	return true


func test_the_bolt_comes_back_to_the_first() -> bool:
	await _stage([&"chain_back"])
	var row := await _row(3, 3.0, 2.5)
	_rig.fire(&"chain")
	check_near(Rig.lost(row[0]), BOLT, "the first struck once as it passes")
	await _rig.wait(0.4)
	check_near(Rig.lost(row[0]), BOLT * 1.9, "and once more as it comes back, 90 %")
	check_near(Rig.lost(row[1]) + Rig.lost(row[2]), BOLT * 2.0, "the others once each")
	return true


func test_one_enemy_alone_takes_both_blows() -> bool:
	await _stage([&"chain_back"])
	var row := await _row(1, 3.0, 0.0)
	_rig.fire(&"chain")
	await _rig.wait(0.4)
	check_near(Rig.lost(row[0]), BOLT * 1.9, "23 and 20.7 more")
	return true


func test_the_bolt_goes_past_a_dead_first() -> bool:
	await _stage([&"chain_back"])
	var frail := _rig.dummy(Vector3(0.0, 0.0, -3.0), 20.0)
	var second := _rig.dummy(Vector3(0.0, 0.0, -5.5))
	await physics_frames(2)
	_rig.fire(&"chain")
	await _rig.wait(0.4)
	check(not is_instance_valid(frail), "control: the first died of the bolt")
	check_near(Rig.lost(second), BOLT * 1.9, "the next that stands takes the blow back")
	return true


func test_the_hold_is_longer_and_not_again_at_once() -> bool:
	await _stage([&"chain_hold"])
	var row := await _row(1, 3.0, 0.0)
	_rig.fire(&"chain")
	await _rig.wait(2.3)
	check(row[0].is_stunned(), "still held 2.3 s after the first shot")
	await _rig.wait(0.3)
	check(not row[0].is_stunned(), "free after 2.5 s")
	_rig.fire(&"chain")
	check(not row[0].is_stunned(), "the second shot, 2.6 s after the first, does not hold him")
	await _rig.wait(0.5)
	_rig.fire(&"chain")
	await _rig.wait(2.3)
	check(row[0].is_stunned(), "3 s after the first it does, 2.5 s again")
	return true


## Rules §8яяг.18: a shot each time a stun of the drum may take again - «Судорога» holds nobody for good, «Петля» beside
## it or not: between two of its stuns a creep is on its feet, a boss at its own pace.
func test_shot_after_shot_it_holds_nobody_for_good() -> bool:
	await _stage([])
	var every := roundi(STUNS.tuned(&"module/stun_every") * Engine.physics_ticks_per_second) + 1
	var alone: Array[StringName] = [&"chain_hold"]
	var with_the_return: Array[StringName] = [&"chain_hold", &"chain_back"]
	for level: int in [1, 2, 3]:
		for held: Array[StringName] in [alone, with_the_return]:
			await _level(&"chain_hold", level)
			_rig.hold(&"chain", held, level)
			var creep := add_node(CREEP_SCENE.instantiate()) as Enemy
			creep.global_position = Vector3(0.0, 0.0, -3.0)
			var boss := add_node(BOSS_SCENE.instantiate()) as Boss
			boss.global_position = Vector3(0.0, 0.0, -5.0)
			await _rig.wait(1.5)
			var lasted := Vector2i.ZERO
			for shot in 3:
				creep.health.max_hp = Rig.TOUGH
				creep.health.reset()
				boss.health.reset()
				_rig.fire(&"chain")
				check(creep.is_stunned() and boss.is_slowed(), "%s %d, shot %d: holds them" % [held, level, shot + 1])
				lasted = Vector2i.ZERO
				for frame in every:
					await physics_frames(1)
					lasted += Vector2i(int(creep.is_stunned()), int(boss.is_slowed()))
				check(lasted.x < every, "%s %d, shot %d: the creep on its feet before the next" % [held, level, shot + 1])
				check(lasted.y < every, "%s %d, shot %d: the boss at its own pace before the next" % [held, level, shot + 1])
			check(absi(lasted.x - lasted.y) <= 2, "%s %d: a boss slowed for as long as a creep is stunned" % [held, level])
	return true


func test_the_last_of_the_chain_bursts() -> bool:
	await _stage([&"chain_burst"])
	var row := await _row(5, 2.0, 1.9)
	var beside := _rig.dummy(row[4].position + Vector3(2.0, 0.0, 0.0))
	var far := _rig.dummy(row[4].position + Vector3(3.2, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"chain")
	check_near(Rig.lost(row[4]), BOLT + 18.0, "the last: the bolt and his own blast")
	check_near(Rig.lost(beside), 18.0, "one 2 m from him 18")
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
	check_near(Rig.lost(beside) - before, 9.0, "a swing on the first sends 9 to the one by him")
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
	check_near(Rig.lost(row[0]), BOLT * 1.72, "four jumps for nobody: +72 %", 0.01)
	var second := _rig.dummy(Vector3(0.0, 0.0, -5.0))
	await physics_frames(2)
	_rig.fire(&"chain")
	check_near(Rig.lost(second), BOLT * 1.54, "two struck, three jumps left: +54 %", 0.01)
	return true


## What the six do together to one alone: none takes another's part away.
func test_all_six_together() -> bool:
	await _stage(ALL)
	var row := await _row(1, 1.4, 0.0)
	_rig.fire(&"chain")
	await _rig.wait(0.3)
	check_near(Rig.lost(row[0]), BOLT * (1.0 + 0.16 + 0.72) + BOLT * 0.9 * 1.16 + 18.0, "one alone: there, back and the blast", 0.05)
	check(row[0].is_stunned(), "and he is held")
	# The blast threw him off: back within the fists' reach.
	row[0].clear_knockback()
	row[0].global_position = Vector3(0.0, 0.0, -1.4)
	await physics_frames(2)
	await _rig.punch()
	check_eq(_rig.blows(row[0], &"chain_fists").size(), 1, "and the fists are charged")
	return true
