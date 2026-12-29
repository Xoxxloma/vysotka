## Acceptance, rules §8яяг, §8яс.11 (docs/tasks/129_chamber_build.md, the numbers of 29 December): the perks that go over
## to the neighbours or answer a blow, in the played run by the player's keys, without them and at their three levels.
extends "res://tests/qa/qa_chamber.gd"

const ARSON := preload("res://drum/effects/arson.gd")
## §8ящ.3 the strong strike's blow; §8яяг the wave's; the canister down.
const STRIKE := 30.0
const WAVE := 25.0
const LANDED := 0.6


## «Наследство»: one weakened, dead of a punch - the two nearest within 6 m take 15 / 20 / 25 and stand stunned for 1 s.
func test_the_heirs_of_a_weakened_one() -> bool:
	await _run(&"chain")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"chain", &"chain_heir", level, [Vector3(1.2, 0.0, 0.0), Vector3(3.2, 0.0, 0.0), Vector3(1.2, 0.0, 3.0), Vector3(1.2, 0.0, 5.0)])
		_stood[0].slow(5.0, 0.5)
		_stood[0].health.hp = 1.0
		var from := enemy_hits.size()
		await tap(&"punch")
		await game_seconds(BLOW)
		check(not is_instance_valid(_stood[0]) or _stood[0].health.is_dead(), "control: he is dead of the punch")
		for heir: Enemy in [_stood[1], _stood[2]]:
			check_eq(_blows(heir, &"chain_heir", from).size(), mini(level, 1), "level %d: one blow each of the two" % level)
			check_near(_first(_blows(heir, &"chain_heir", from)), 0.0 if level == 0 else _by(level, 15.0, 20.0, 25.0), "level %d: the whole of it" % level, 0.1)
			check_eq(heir.is_stunned(), level > 0, "level %d: stunned" % level)
		check(_blows(_stood[3], &"chain_heir", from).is_empty(), "level %d: the third nothing" % level)
		await game_seconds(1.1)
		check(not _stood[1].is_stunned(), "level %d: for 1 s" % level)
	await finish()
	return true


## «Перекинулось»: one dies burning in the pool - the two nearest who do not burn, within 4 m, take 6 / 9 / 12 and burn.
func test_the_fire_that_leaps() -> bool:
	await _run(&"arson")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"arson", &"arson_spread", level, [Vector3(0.0, 0.0, 6.0), Vector3(-1.0, 0.0, 6.0), Vector3(1.0, 0.0, 6.0), Vector3(2.0, 0.0, 6.0)])
		await _fire(LANDED)
		var pools := main.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is ARSON.FireZone)
		check_eq(pools.size(), 1, "control: the pool lies")
		if pools.is_empty():
			break
		var middle := flat((pools[0] as ARSON.FireZone).origin)
		var places: Array[Vector3] = [Vector3.ZERO, Vector3(0.0, 0.0, 2.9), Vector3(0.0, 0.0, -3.1), Vector3(3.6, 0.0, 0.0)]
		for index in places.size():
			_stood[index].global_position = middle + places[index]
		await game_seconds(0.6)
		check(ARSON.burns(_stood[0], &"arson"), "control: he burns")
		check(_lost(_stood[1]) + _lost(_stood[2]) + _lost(_stood[3]) == 0.0, "control: the others are off the pool")
		var from := enemy_hits.size()
		_stood[0].health.hp = 0.5
		await game_seconds(0.8)
		check(not is_instance_valid(_stood[0]) or _stood[0].health.is_dead(), "control: dead of the fire")
		for heir: Enemy in [_stood[1], _stood[2]]:
			check_eq(_blows(heir, &"arson_spread", from).size(), mini(level, 1), "level %d: one blow each of the two" % level)
			check_near(_first(_blows(heir, &"arson_spread", from)), 0.0 if level == 0 else _by(level, 6.0, 9.0, 12.0), "level %d: the whole of it" % level, 0.1)
			check_eq(ARSON.burns(heir, &"arson"), level > 0, "level %d: he burns" % level)
		check(_blows(_stood[3], &"arson_spread", from).is_empty() and not ARSON.burns(_stood[3], &"arson"), "level %d: the third nothing" % level)
	await finish()
	return true


## «Отпор»: the blow at the hero 20 / 30 / 40 % weaker, a wave of 70 / 85 / 100 %, once in 8 / 7 / 6 s, the drum charged.
func test_the_blow_answered() -> bool:
	await _run(&"wave")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"wave", &"wave_hurt", level, [Vector3(3.0, 0.0, 0.0)])
		var weaker := 20.0 if level == 0 else 20.0 * (1.0 - _by(level, 0.2, 0.3, 0.4))
		var from := enemy_hits.size()
		check_near(_hurt(20.0), weaker, "level %d: the blow of 20" % level, 0.01)
		await game_seconds(0.4)
		check_near(_first(_blows(_stood[0], &"wave_hurt", from)), 0.0 if level == 0 else WAVE * _by(level, 0.7, 0.85, 1.0), "level %d: the wave" % level, 0.1)
		check(drum.is_ready(), "level %d: the drum is charged as it was" % level)
		if level == 0:
			continue
		await game_seconds(_by(level, 8.0, 7.0, 6.0) - 1.0)
		check_near(_hurt(20.0), 20.0, "level %d: within the rest whole" % level, 0.01)
		await game_seconds(0.8)
		check_near(_hurt(20.0), weaker, "level %d: rested, weaker again" % level, 0.01)
		await game_seconds(0.3)
	await finish()
	return true


## What a blow of `amount` takes of the hero.
func _hurt(amount: float) -> float:
	var before := player.health.hp + player.health.armor
	player.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))
	return before - player.health.hp - player.health.armor


## «Молот»: by the key of the strong strike 70 / 80 / 90 % of it to those behind him within 4.5 / 5 / 5.5 m, no push.
func test_the_ring_of_the_strong_strike() -> bool:
	await _run(&"rail")
	for level: int in [0, 1, 2, 3]:
		await _anew(&"rail", &"", 0, [Vector3(1.3, 0.0, 0.0), Vector3(-3.0, 0.0, 2.0), Vector3(-5.2, 0.0, 0.0), Vector3(-7.0, 0.0, 0.0)])
		Upgrades.apply({&"hammer": level} if level > 0 else {})
		await game_seconds(1.2)
		var spot := _stood[1].global_position
		await tap(&"grab")
		await game_seconds(0.5)
		var ring := 0.0 if level == 0 else STRIKE * _by(level, 0.7, 0.8, 0.9)
		check_near(_lost(_stood[0]), STRIKE, "level %d: the struck one the blow alone" % level, 0.1)
		check_near(_lost(_stood[1]), ring, "level %d: 3.6 m behind him" % level, 0.1)
		check(flat_distance(_stood[1].global_position, spot) < 0.05, "level %d: no push" % level)
		check_near(_lost(_stood[2]), ring if level >= 2 else 0.0, "level %d: 5.2 m off, his edge at 4.8" % level, 0.1)
		check_near(_lost(_stood[3]), 0.0, "level %d: %.1f m off" % [level, flat_distance(_stood[3].global_position, player.global_position)])
	Upgrades.apply({})
	await finish()
	return true
