## Extension probe «an enemy of a known kind with sounds of its own»: a stand-in on the creep's body and one on the
## brute's say the sounds of their states, their blow and their steps by their own data alone, no file of the game
## edited; the game's own creep, shock worker, brute, loader and shooter sound as their own.
extends TestCase

const FightRoom := preload("res://tests/stubs/fight_room.gd")
const LOUD := preload("res://tests/extension/probe_loud_enemy.tscn")
const LOUD_HEAVY := preload("res://tests/extension/probe_loud_heavy.tscn")
const HERO_AT := Vector3(0.0, 0.0, 6.0)
const ROOM := Vector2(24.0, 24.0)

var _room: FightRoom


func cleanup() -> void:
	if _room != null:
		_room.close()
	_room = null
	AttackTokens.clear()
	super.cleanup()


## `role`'s own scene walks up to the hero from `far` m: the ids heard till all `wanted` came.
func _heard(role: StringName, far: float, wanted: Array[StringName]) -> Array[StringName]:
	_room = FightRoom.new(self, HERO_AT, ROOM)
	_room.enemy(load(Roles.of(role).scene) as PackedScene, HERO_AT - Vector3(0.0, 0.0, far))
	var missing: Array[StringName] = await _room.missing_after(wanted, 12.0)
	check(missing.is_empty(), "%s says %s (not heard: %s)" % [role, wanted, missing])
	return _room.heard


func test_the_creep_says_its_own() -> bool:
	var heard := await _heard(Roles.CREEP, 6.0, [&"creep_windup", &"creep_lunge", &"creep_hit"])
	check(not heard.has(&"shock_hit"), "its blow its own, not the shock worker's")
	return true


func test_the_shock_worker_says_the_creep_s_and_its_own_blow() -> bool:
	var heard := await _heard(Roles.SHOCK, 6.0, [&"creep_windup", &"creep_lunge", &"shock_hit"])
	check(not heard.has(&"creep_hit"), "its blow heavier than the creep's")
	return true


func test_the_brute_is_heard_by_its_steps() -> bool:
	await _heard(Roles.BRUTE, 10.0, [&"brute_step"])
	return true


func test_the_loader_rolls_without_a_step() -> bool:
	var heard := await _heard(Roles.LOADER, 10.0, [&"loader_aim", &"loader_ram"])
	check(not heard.has(&"brute_step"), "the loader: no steps")
	return true


func test_the_shooter_says_its_burst_once() -> bool:
	var heard := await _heard(Roles.SHOOTER, 7.0, [&"shooter_aim", &"shooter_burst", &"shooter_reload"])
	check_eq(heard.count(&"shooter_burst"), 1, "a burst of rivets: one sound")
	return true


func test_a_new_one_s_sounds_are_its_own_data() -> bool:
	_room = FightRoom.new(self, HERO_AT, ROOM)
	_room.enemy(LOUD, HERO_AT - Vector3(0.0, 0.0, 5.0))
	var missing: Array[StringName] = await _room.missing_after([&"probe_windup", &"probe_hit"], 12.0)
	check(missing.is_empty(), "a creep's kind says its windup and its blow (not heard: %s)" % [missing])
	check(not _room.heard.has(&"creep_windup") and not _room.heard.has(&"creep_hit"), "and none of the creep's: %s" % [_room.heard])
	return true


func test_a_heavy_one_s_steps_are_its_own_data() -> bool:
	_room = FightRoom.new(self, HERO_AT, ROOM)
	var body := _room.enemy(load(Roles.of(Roles.BRUTE).scene) as PackedScene, HERO_AT - Vector3(0.0, 0.0, 10.0)) as Brute
	body.step_sound = &"probe_step"
	var missing: Array[StringName] = await _room.missing_after([&"probe_step"], 12.0)
	check(missing.is_empty(), "a brute's kind says its own step")
	check(not _room.heard.has(&"brute_step"), "and not the brute's")
	return true


## The brute's moments (its slam's windup and blow) by a kind's own data: the game's heavy ones say theirs so.
func test_a_heavy_one_s_blows_are_its_own_data() -> bool:
	_room = FightRoom.new(self, HERO_AT, ROOM)
	_room.enemy(LOUD_HEAVY, HERO_AT - Vector3(0.0, 0.0, 1.6))
	var missing: Array[StringName] = await _room.missing_after([&"probe_slam_windup", &"probe_slam"], 12.0)
	check(missing.is_empty(), "a brute's kind says its slam (not heard: %s)" % [missing])
	check(not _room.heard.has(&"brute_slam_windup") and not _room.heard.has(&"brute_slam"), "and none of the brute's: %s" % [_room.heard])
	return true
