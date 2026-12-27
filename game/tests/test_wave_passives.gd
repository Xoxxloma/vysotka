## «Импульс»'s own passives (rules §8яяг), each alone on the game's defaults: drawing in, the wider wave, the echo, the
## middle's double blow, the slow, the recharge given back; all six at once take nothing from each other. The numbers:
## docs/tasks/125_one_chamber.md, «Импульс Гарина».
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const WAVE := 25.0
const ECHO := 17.5
const ALL: Array[StringName] = [&"wave_pull", &"wave_wide", &"wave_ring", &"wave_core", &"wave_slow", &"wave_refund"]

var _rig: Rig


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	super.cleanup()


func _stage(passives: Array[StringName]) -> void:
	_rig = Rig.new(self, &"wave", passives)
	await physics_frames(2)


func _live(scene: PackedScene, at: Vector3) -> Enemy:
	var enemy := scene.instantiate() as Enemy
	enemy.setup(null, null)
	enemy.position = at
	add_node(enemy)
	enemy.health.max_hp = Rig.TOUGH
	enemy.health.reset()
	return enemy


func _off(enemy: Enemy) -> float:
	return Shot.flat(enemy.global_position).distance_to(Shot.flat(_rig.hero.global_position))


func test_it_draws_in_and_strikes_there_once() -> bool:
	await _stage([&"wave_pull"])
	var light := _live(CREEP_SCENE, Vector3(0.0, 0.0, -4.5))
	var heavy := _live(BRUTE_SCENE, Vector3(4.6, 0.0, 0.0))
	var boss := _rig.dummy(Vector3(-4.0, 0.0, 0.0))
	boss.traits.append(Traits.BOSS_BODY)
	var beyond := _rig.dummy(Vector3(0.0, 0.0, 5.4))
	await physics_frames(2)
	light.stun(3.0)
	heavy.stun(3.0)
	var from := _off(heavy)
	_rig.fire(&"wave")
	check_near(Rig.lost(light), 0.0, "on its way: not struck yet")
	await _rig.wait(0.3)
	check(_off(light) < 1.6, "from 4.5 m to closer than 1.6: %.2f" % _off(light))
	check_eq(_rig.blows(light, &"wave").size(), 1, "one blow")
	check_near(Rig.lost(light), WAVE, "the wave's own")
	check_near(_off(heavy), from - (from - 1.2) * 0.5, "the brute half of the way", 0.35)
	check_near(_off(boss), 4.0, "a boss stands", 0.05)
	check_near(Rig.lost(boss), WAVE, "and takes the blow")
	check_near(Rig.lost(beyond), 0.0, "past the wave nothing")
	await _rig.wait(0.4)
	check(_off(light) < 1.8, "no throw off after: %.2f" % _off(light))
	return true


func test_drawn_over_a_pit_they_fall() -> bool:
	var layout := RoomLayout.new()
	layout.id = &"pit_room"
	layout.size = Vector2(20.0, 20.0)
	layout.shaft = Rect2(-1.5, -3.6, 3.0, 1.6)
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	await _stage([&"wave_pull"])
	var enemy := _live(CREEP_SCENE, Vector3(0.0, 0.0, -4.4))
	await physics_frames(2)
	enemy.stun(3.0)
	_rig.fire(&"wave")
	await _rig.wait(0.2)
	check(not is_instance_valid(enemy) or enemy.health.is_dead(), "a pit on its way takes it")
	return true


func test_it_reaches_seven_metres() -> bool:
	await _stage([])
	var enemy := _rig.dummy(Vector3(0.0, 0.0, -6.5))
	var near := _rig.dummy(Vector3(3.0, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(enemy), 0.0, "control: without it 5 m")
	var push := near.knockback_velocity().length()
	near.clear_knockback()
	near.global_position = Vector3(3.0, 0.0, 0.0)
	_rig.hold(&"wave", [&"wave_wide"] as Array[StringName])
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(enemy), WAVE, "at 6.5 m, the damage as it was")
	check_near(near.knockback_velocity().length(), push, "the push as it was", 0.5)
	return true


func test_the_echo_comes_once_from_where_it_was_fired() -> bool:
	await _stage([&"wave_ring"])
	var near := _rig.dummy(Vector3(0.0, 0.0, -3.0))
	var rim := _rig.dummy(Vector3(6.8, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	near.clear_knockback()
	near.global_position = Vector3(0.0, 0.0, -3.0)
	check_near(Rig.lost(near), WAVE, "the wave")
	_rig.hero.teleport(Vector3(0.0, 0.0, 9.0))
	await _rig.wait(0.5)
	check_near(Rig.lost(near), WAVE, "0.5 s: not yet")
	await _rig.wait(0.15)
	check_near(Rig.lost(near), WAVE + ECHO, "0.6 s: 70 % of it more, from the old spot")
	check(near.knockback_velocity().length() < 0.1, "no push in it")
	check_near(Rig.lost(rim), ECHO, "2 m past the wave's rim the echo alone")
	await _rig.wait(1.0)
	check_near(Rig.lost(near), WAVE + ECHO, "one a shot")
	return true


func test_those_by_him_take_it_twice() -> bool:
	await _stage([&"wave_core"])
	var near := _rig.dummy(Vector3(0.0, 0.0, -2.0))
	var far := _rig.dummy(Vector3(0.0, 0.0, 4.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(near), WAVE * 2.0, "2 m off")
	check_near(Rig.lost(far), WAVE, "4 m off")
	return true


func test_the_struck_go_at_half_for_three_seconds() -> bool:
	await _stage([&"wave_slow"])
	var enemy := _live(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	var elite := _live(CREEP_SCENE, Vector3(3.0, 0.0, 0.0))
	elite.is_elite = true
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(WorldTime.of(enemy), 0.5, "half its speed")
	check(not elite.is_slowed(), "an elite never")
	await _rig.wait(2.8)
	check_near(WorldTime.of(enemy), 0.5, "2.8 s on")
	await _rig.wait(0.4)
	check_near(WorldTime.of(enemy), 1.0, "after 3 s as before")
	return true


## What a shot into `count` dummies (a boss `boss`) leaves less of the recharge than one into nobody.
func _back(count: int, boss: bool = false) -> float:
	await _stage([&"wave_refund"])
	var struck: Array[Dummy] = []
	for index in count:
		var enemy := _rig.dummy(Vector3(3.0, 0.0, 0.0).rotated(Vector3.UP, TAU * index / count))
		struck.append(enemy)
		if boss:
			enemy.traits.append(Traits.BOSS_BODY)
	await physics_frames(2)
	check(_rig.rig.drum.fire(), "the drum's shot")
	var cut := _rig.rig.drum.cooldown_total() - _rig.rig.drum.cooldown_left()
	for enemy in struck:
		enemy.free()
	_rig.close()
	_rig = null
	return cut


func test_each_struck_takes_off_the_recharge() -> bool:
	check_near(await _back(0), 0.0, "nobody - nothing")
	check_near(await _back(2), 0.6, "two: 0.3 s each")
	check_near(await _back(10), 1.5, "ten: 1.5 s, not 3")
	check_near(await _back(1, true), 0.9, "a boss 0.9 s")
	return true


func test_all_six_at_once() -> bool:
	await _stage(ALL)
	var enemy := _live(CREEP_SCENE, Vector3(0.0, 0.0, -6.5))
	var second := _rig.dummy(Vector3(-4.0, 0.0, 0.0))
	await physics_frames(2)
	enemy.stun(4.0)
	check(_rig.rig.drum.fire(), "the drum's shot")
	await _rig.wait(0.3)
	check(_off(enemy) < 1.6, "wide and drawn in: from 6.5 m to %.2f" % _off(enemy))
	check_near(Rig.lost(enemy), WAVE * 2.0, "struck by him: twice")
	check(enemy.is_slowed(), "slowed")
	check_near(_rig.rig.drum.cooldown_total() - _rig.rig.drum.cooldown_left(), 0.6 + 0.3, "two struck: 0.6 s off, 0.3 s gone", 0.05)
	await _rig.wait(0.4)
	check_near(Rig.lost(enemy), WAVE * 2.0 + ECHO, "and the echo, not doubled")
	check_near(Rig.lost(second), WAVE * 2.0 + ECHO, "the other the same")
	return true
