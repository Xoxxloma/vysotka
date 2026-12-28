## Rules §8яяг: «Гиперболоид»'s own passives, each alone in the drum with it, on the game's defaults - and as many
## at once as the drum holds.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const AHEAD := Vector3(0.0, 0.0, -1.0)
const FIST := 10.0

var _player: Player
var _rig: Stage.DrumRig


func _stage(ids: Array[StringName]) -> void:
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	_player.set_aim_override(AHEAD)
	var holder := Node.new()
	add_node(holder)
	_rig = Stage.add_drum(holder, _player)
	var drum: Array[StringName] = [&"rail"]
	LoopDrum.start(_rig.drum, 5, drum + ids)


func _enemy(at: Vector3, hp: float = 1000.0) -> Enemy:
	var enemy := CREEP_SCENE.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.set_max_hp(hp)
	enemy.health.reset()
	return enemy


func _wall(at: Vector3, size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = at


func _lost(enemy: Actor) -> float:
	return enemy.health.max_hp - enemy.health.hp


func _fire() -> void:
	await physics_frames(2)
	check(_rig.drum.fire(), "control: the shot")


func test_the_standing_beam_while_he_punches() -> bool:
	_stage([&"rail_hold"])
	var on_line := _enemy(Vector3(0.0, 0.0, -6.0))
	var before_him := _enemy(Vector3(0.0, 0.0, -1.3))
	await _fire()
	await seconds(0.1)
	check_near(_lost(on_line), 14.0, "its first blow at once")
	check((_player.get_node(^"WeaponMount/Fists") as Fists).try_swing(), "he punches while it stands")
	await seconds(1.1)
	check_near(_lost(on_line), 56.0, "a second on the line: 56")
	check(_lost(before_him) > 56.0, "and the punch landed: %.1f" % _lost(before_him))
	await seconds(0.5)
	check_near(_lost(on_line), 56.0, "then it is out")
	return true


func test_the_standing_beam_follows_the_aim_no_faster_than_its_turn() -> bool:
	_stage([&"rail_hold"])
	var ahead := _enemy(Vector3(0.0, 0.0, -6.0))
	var at_60 := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(60.0)) * 6.0)
	var behind := _enemy(Vector3(0.0, 0.0, 6.0))
	await _fire()
	_player.set_aim_override(AHEAD.rotated(Vector3.UP, deg_to_rad(60.0)))
	await seconds(1.2)
	check_near(_lost(ahead), 14.0, "the beam left it")
	check(_lost(at_60) >= 28.0, "and came to the aim, 60 deg off, in half a second: %.0f" % _lost(at_60))
	check_near(_lost(behind), 0.0, "nobody behind him")
	return true


func test_the_fan() -> bool:
	_stage([&"rail_fan"])
	var ahead := _enemy(Vector3(0.0, 0.0, -8.0))
	var left := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(20.0)) * 8.0)
	var right := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(-20.0)) * 8.0)
	var at_hand := _enemy(Vector3(0.0, 0.0, -1.0))
	await _fire()
	await physics_frames(2)
	check_near(_lost(ahead), 40.0, "the middle beam as ever")
	for aside: Enemy in [left, right]:
		check_near(_lost(aside), 28.0, "20 deg off: 28")
	check_near(_lost(at_hand), 40.0, "where the three meet a body takes one, the middle one")
	return true


func _against_a_wall(ids: Array[StringName]) -> float:
	_stage(ids)
	var enemy := _enemy(Vector3(0.2, 0.0, -6.0))
	_wall(Vector3(2.7, 1.0, -6.0), Vector3(0.5, 2.0, 6.0))
	await _fire()
	await seconds(0.8)
	return _lost(enemy)


func test_the_push_throws_into_the_wall() -> bool:
	check_near(await _against_a_wall([]), 40.0, "control: the plain beam does not push")
	check(await _against_a_wall([&"rail_push"]) > 40.0, "2 m off the wall: the wall's blow too")
	return true


func test_the_burn() -> bool:
	_stage([&"rail_burn"])
	var struck: Array[Enemy] = []
	for index in 3:
		struck.append(_enemy(Vector3(0.0, 0.0, -3.0 - 2.0 * index)))
	await _fire()
	await seconds(5.0)
	for enemy: Enemy in struck:
		check_near(_lost(enemy), 40.0 + 28.0, "the beam, then 7 a second for 4 on each it struck", 0.1)
	return true


func _left_after(ids: Array[StringName], count: int) -> float:
	_stage(ids)
	for index in count:
		_enemy(Vector3(0.0, 0.0, -3.0 - 2.0 * index))
	await _fire()
	return _rig.drum.cooldown_left()


func test_the_refund() -> bool:
	var ids: Array[StringName] = [&"rail_refund"]
	var one := await _left_after(ids, 1)
	check_near(one, await _left_after([], 1), "one on the line: nothing back")
	check_near(one - await _left_after(ids, 2), 1.3, "two: 1.3 s back")
	check_near(one - await _left_after(ids, 3), 1.3, "three: as much")
	return true


## The seconds given back while the repeat of «Дублёр»'s shot (its every fourth) strikes.
func _back_by_the_repeat(ids: Array[StringName]) -> float:
	_stage(ids)
	for index in 2:
		_enemy(Vector3(0.0, 0.0, -3.0 - 2.0 * index), 5000.0)
	await _fire()
	for shot in 3:
		await seconds(1.2)
		_rig.drum.cut_cooldown(INF)
		check(_rig.drum.fire(), "control: shot %d" % (shot + 2))
	await seconds(0.4)
	var before := _rig.drum.cooldown_left()
	await seconds(0.55)
	return before - _rig.drum.cooldown_left() - 0.55


func test_the_refund_once_a_shot_while_a_beam_and_its_repeat_strike_in_turns() -> bool:
	var plain := await _back_by_the_repeat([&"rail_refund", &"doubler"])
	check_near(plain, 1.3, "control: the repeat of a plain beam pays its own", 0.1)
	var standing := await _back_by_the_repeat([&"rail_refund", &"doubler", &"rail_hold"])
	check_near(standing, plain, "standing beams strike in turns: no more than that", 0.1)
	return true


func test_a_standing_beam_stays_in_its_room() -> bool:
	_stage([&"rail_hold"])
	var enemy := _enemy(Vector3(0.0, 0.0, -6.0))
	await _fire()
	await seconds(0.1)
	check_near(_lost(enemy), 14.0, "control: its first blow")
	_rig.effects.reset_history()
	await seconds(1.2)
	check_near(_lost(enemy), 14.0, "a new room: it is out")
	return true


func _boss(at: Vector3) -> Boss:
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.position = at
	add_node(boss)
	boss.health.set_max_hp(5000.0)
	boss.health.reset()
	return boss


func test_a_boss_stands_burns_in_full_and_gives_a_second_back() -> bool:
	_stage([&"rail_refund", &"rail_burn", &"rail_push"])
	var boss := _boss(Vector3(0.0, 0.0, -6.0))
	await _fire()
	check_near(_rig.drum.cooldown_total() - _rig.drum.cooldown_left(), 1.0, "a boss alone: 1.0 s back", 0.03)
	await seconds(0.3)
	check(absf(boss.global_position.x) < 0.05, "no push moves it: %.2f" % boss.global_position.x)
	var struck := _lost(boss)
	await seconds(4.5)
	check_near(_lost(boss), 40.0 + 28.0, "the beam and the whole burn", 0.1)
	check(struck >= 40.0, "control: the beam")
	return true


func test_the_mark() -> bool:
	_stage([&"rail_mark"])
	var enemy := _enemy(Vector3(0.0, 0.0, -6.0))
	await _fire()
	await seconds(0.1)
	check_near(_lost(enemy), 40.0, "the beam itself as ever")
	enemy.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(_lost(enemy), 40.0 + FIST * 1.2, "a punch of 10: 12")
	return true


## The drum holds five beside the chamber: each of the six is left out in one of the two sets at most.
func test_five_at_once() -> bool:
	await _five([&"rail_hold", &"rail_fan", &"rail_push", &"rail_burn", &"rail_mark"])
	return true


func test_another_five_at_once() -> bool:
	await _five([&"rail_refund", &"rail_hold", &"rail_push", &"rail_burn", &"rail_mark"])
	return true


func _five(ids: Array[StringName]) -> void:
	_stage(ids)
	var ahead := _enemy(Vector3(0.0, 0.0, -6.0))
	var next := _enemy(Vector3(0.3, 0.0, -9.0))
	var aside := _enemy(AHEAD.rotated(Vector3.UP, deg_to_rad(20.0)) * 8.0)
	await _fire()
	if ids.has(&"rail_refund"):
		check(_rig.drum.cooldown_left() <= _rig.drum.cooldown_total() - 1.25, "the refund at the first blow")
	await seconds(0.6)
	check(absf(next.global_position.x) < 0.6, "nobody thrown off the beam while it stands")
	await seconds(0.8)
	check(absf(next.global_position.x) > 1.0, "thrown by its last blow: %.2f" % next.global_position.x)
	check(_lost(ahead) >= 56.0, "all four blows of the standing beam (%.1f)" % _lost(ahead))
	if ids.has(&"rail_fan"):
		check(_lost(aside) >= 28.0, "and the side one's (%.1f)" % _lost(aside))
	var before := ahead.health.hp
	ahead.hurtbox.take_hit(HitInfo.make(FIST, HitInfo.KIND_MELEE, _player))
	check_near(before - ahead.health.hp, FIST * 1.2, "the mark")
	await seconds(1.0)
	check(ahead.health.hp < before - FIST * 1.2 - 1.0, "the burn goes on")
