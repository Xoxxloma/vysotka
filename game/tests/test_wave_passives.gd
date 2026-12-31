## «Импульс»'s own passives (rules §8яяг), each alone on the game's defaults: drawing in, the wider wave, the echo, the
## middle's double blow, the slow, the recharge given back; all six at once take nothing from each other. The numbers:
## docs/tasks/129_chamber_build.md, «Импульс Гарина».
extends TestCase

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const WAVE := 23.0
## Whom it does not move takes it so many times as hard.
const FIRM := 1.5
const ECHO := 12.65
const ALL: Array[StringName] = [&"wave_pull", &"wave_wide", &"wave_ring", &"wave_core", &"wave_slow", &"wave_refund"]

var _rig: Rig
## The walls' blows heard.
var _slams: Array[float] = []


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
	check_near(Rig.lost(boss), WAVE * FIRM, "and takes the blow alone")
	check_near(Rig.lost(beyond), 0.0, "past the wave nothing")
	await _rig.wait(0.4)
	check(_off(light) < 1.8, "no throw off after: %.2f" % _off(light))
	return true


## Rules §8яяг: the drawn is stunned 1.6 s at level 1, 2 s at level 3, not for the chamber's own 1.2.
func test_the_drawn_is_stunned_by_level() -> bool:
	await _stage([])
	for row: Array in [[1, 1.6], [2, 1.8], [3, 2.0]]:
		var level: int = row[0]
		var stunned: float = row[1]
		_rig.hold(&"wave", [&"wave_pull"], level)
		var light := _live(CREEP_SCENE, Vector3(0.0, 0.0, -4.0))
		await physics_frames(2)
		_rig.fire(&"wave")
		await _rig.wait(0.27 + stunned - 0.1)
		check(light.is_stunned(), "level %d: stunned still" % level)
		await _rig.wait(0.2)
		check(not light.is_stunned(), "level %d: %.1f s over" % [level, stunned])
		light.free()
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


func test_it_reaches_eight_metres_at_level_3() -> bool:
	await _stage([])
	_rig.hold(&"wave", [&"wave_wide"], 3)
	var inside := _rig.dummy(Vector3(0.0, 0.0, -7.9))
	var outside := _rig.dummy(Vector3(8.2, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(inside), WAVE, "at 7.9 m")
	check_near(Rig.lost(outside), 0.0, "at 8.2 m nothing")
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
	check_near(Rig.lost(near), WAVE + ECHO, "0.6 s: 55 % of it more, from the old spot")
	check(near.knockback_velocity().length() < 0.1, "no push in it")
	check_near(Rig.lost(rim), ECHO, "2 m past the wave's rim the echo alone")
	await _rig.wait(1.0)
	check_near(Rig.lost(near), WAVE + ECHO, "one a shot")
	return true


func test_the_echo_and_the_middle_at_level_3() -> bool:
	await _stage([])
	_rig.hold(&"wave", [&"wave_ring", &"wave_core"], 3)
	var near := _rig.dummy(Vector3(0.0, 0.0, -2.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(near), WAVE * 2.4, "by him: 140 % more")
	await _rig.wait(0.7)
	check_near(Rig.lost(near), WAVE * 2.4 + WAVE * 0.85, "the echo 85 %, not raised")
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


func test_the_struck_go_a_fifth_slower_for_three_seconds() -> bool:
	await _stage([&"wave_slow"])
	var enemy := _live(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	var elite := _live(CREEP_SCENE, Vector3(3.0, 0.0, 0.0))
	elite.is_elite = true
	await physics_frames(2)
	_rig.fire(&"wave")
	for struck: Enemy in [enemy, elite]:
		check_near(WorldTime.of(struck), 0.8, "20 % slower, an elite too")
		check_near(Rig.lost(struck), WAVE, "the wave's damage alone")
	await _rig.wait(2.8)
	check_near(WorldTime.of(enemy), 0.8, "2.8 s on")
	await _rig.wait(0.4)
	check_near(WorldTime.of(enemy), 1.0, "after 3 s as before")
	return true


## Rules §8яяг: level 3 slows by 30 % for 4 s, a boss as anyone.
func test_the_slow_at_level_3() -> bool:
	await _stage([])
	_rig.hold(&"wave", [&"wave_slow"], 3)
	var enemy := _live(CREEP_SCENE, Vector3(0.0, 0.0, -3.0))
	var boss := _rig.dummy(Vector3(3.0, 0.0, 0.0))
	boss.traits.append_array([Traits.BOSS_BODY, Traits.DAZE_PROOF])
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(boss), WAVE * FIRM, "a boss: the wave's damage alone")
	for struck: Enemy in [enemy, boss]:
		check_near(WorldTime.of(struck), 0.7, "30 % slower")
	await _rig.wait(3.8)
	check(enemy.is_slowed() and boss.is_slowed(), "3.8 s on: slow")
	await _rig.wait(0.4)
	check(not enemy.is_slowed() and not boss.is_slowed(), "after 4 s as before")
	return true


## What a shot into `count` dummies (a boss `boss`) leaves less of the recharge than one into nobody; the passive at
## `level`.
func _back(count: int, boss: bool = false, level: int = 1) -> float:
	await _stage([])
	_rig.hold(&"wave", [&"wave_refund"], level)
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
	check_near(await _back(2), 1.2, "two: 0.6 s each")
	check_near(await _back(10), 2.4, "ten: 2.4 s, not 6")
	check_near(await _back(1, true), 0.6, "a boss as anyone")
	check_near(await _back(2, false, 3), 1.6, "level 3: 0.8 s each")
	check_near(await _back(10, false, 3), 2.4, "level 3: 2.4 s at the most")
	check_near(await _back(1, true, 3), 0.8, "level 3: a boss as anyone")
	return true


## Rules §8яяг.18: what another gives back of the same recharge counts with «Динамо»'s, 70 % of it at most together.
func test_its_refund_and_another_s_are_under_one_limit() -> bool:
	await _stage([&"wave_refund"])
	for index in 3:
		_rig.dummy(Vector3(3.0, 0.0, 0.0).rotated(Vector3.UP, TAU * index / 3))
	await physics_frames(2)
	check(_rig.rig.drum.fire(), "the drum's shot")
	var whole := _rig.rig.drum.cooldown_total()
	check_near(whole - _rig.rig.drum.cooldown_left(), 1.8, "control: three struck, 0.6 s each")
	_rig.rig.passives.acting(&"wave_refund").port.refund(0.5)
	check_near(_rig.rig.drum.cooldown_left(), whole * 0.3, "half of it more by another: 30 % left, not 10")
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
	check_near(_rig.rig.drum.cooldown_total() - _rig.rig.drum.cooldown_left(), 1.2 + 0.3, "two struck: 1.2 s off, 0.3 s gone", 0.05)
	await _rig.wait(0.4)
	check_near(Rig.lost(enemy), WAVE * 2.0 + ECHO, "and the echo, not doubled")
	check_near(Rig.lost(second), WAVE * 2.0 + ECHO, "the other the same")
	return true


## Rules §8яяг: whom the wave does not move - a boss, the brute - takes it 1.5 times as hard; what its passives add adds to
## that.
func test_the_unmoved_take_it_harder() -> bool:
	await _stage([])
	var boss := _rig.dummy(Vector3(-2.0, 0.0, 0.0))
	boss.traits.append(Traits.BOSS_BODY)
	var brute := _rig.dummy(Vector3(2.0, 0.0, 0.0))
	brute.traits.append(Traits.WAVE_HEAVY_PUSH)
	var light := _rig.dummy(Vector3(0.0, 0.0, 2.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	check_near(Rig.lost(boss), WAVE * FIRM, "a boss")
	check_near(Rig.lost(brute), WAVE * FIRM, "the brute and its kin")
	check_near(Rig.lost(light), WAVE, "one it throws")
	_rig.hold(&"wave", [&"wave_core", &"wave_ring"])
	boss.health.reset()
	await physics_frames(2)
	boss.clear_knockback()
	boss.global_position = Vector3(-2.0, 0.0, 0.0)
	_rig.fire(&"wave")
	boss.clear_knockback()
	check_near(Rig.lost(boss), WAVE * (FIRM + 1.0), "with «Эпицентр»: added, not multiplied")
	await _rig.wait(0.7)
	check_near(Rig.lost(boss), WAVE * (FIRM + 1.0) + ECHO * FIRM, "the echo is the chamber's: harder too")
	return true


## A creep of the hero's by him, its blow just begun.
func _winding() -> Enemy:
	var enemy := _live(CREEP_SCENE, Vector3(0.0, 0.0, -1.3))
	enemy.setup(_rig.hero, null)
	await _till_winding(enemy)
	return enemy


func _till_winding(enemy: Enemy) -> void:
	for step in 300:
		if enemy.is_winding():
			break
		await physics_frames(1)
	check(enemy.is_winding(), "control: its windup")


## Rules §8яяг: «Наперехват» - one caught in his windup takes it 2.2 / 2.5 / 2.8 times as hard and his blow is off; a boss
## takes as much, his blow goes on.
func test_a_blow_half_made_is_caught() -> bool:
	await _stage([&"wave_parry"])
	for row: Array in [[1, 2.2], [2, 2.5], [3, 2.8]]:
		_rig.hold(&"wave", [&"wave_parry"], row[0] as int)
		var times: float = row[1]
		var enemy := await _winding()
		var calm := _rig.dummy(Vector3(3.0, 0.0, 0.0))
		await physics_frames(1)
		_rig.fire(&"wave")
		check_near(Rig.lost(enemy), WAVE * times, "level %d: in the windup" % row[0])
		check(not enemy.is_winding() and enemy.is_stunned(), "its blow is off")
		check_near(Rig.lost(calm), WAVE, "one at rest: the wave's own")
		enemy.free()
		calm.free()
	var boss := _rig.dummy(Vector3(-3.0, 0.0, 0.0))
	boss.traits.append(Traits.BOSS_BODY)
	var mark := Telegraph.new()
	boss.add_child(mark)
	mark.visible = true
	await physics_frames(1)
	_rig.fire(&"wave")
	check_near(Rig.lost(boss), WAVE * 3.0, "a boss: with what the unmoved take 230 % more, 200 % at the most")
	check(mark.visible, "his blow goes on")
	return true


## Rules §8яяг: a blow half made broken is no stun of theirs - the second wave in 3 s breaks the next one, and the
## count goes on from the first wave's stun.
func test_every_wave_breaks_the_blow_half_made() -> bool:
	await _stage([&"wave_parry"])
	var enemy := await _winding()
	_rig.fire(&"wave")
	check(not enemy.is_winding(), "control: the first is broken")
	var struck_at := Engine.get_physics_frames()
	enemy.clear_knockback()
	enemy.global_position = Vector3(0.0, 0.0, -1.3)
	await _till_winding(enemy)
	check(Engine.get_physics_frames() - struck_at < 3 * Engine.physics_ticks_per_second, "control: within 3 s")
	_rig.fire(&"wave")
	check(not enemy.is_winding() and enemy.is_stunned(), "the next one too")
	_rig.hold(&"wave", [&"wave_pull"], 3)
	await physics_frames(maxi(struck_at + roundi(3.05 * Engine.physics_ticks_per_second) - Engine.get_physics_frames(), 40))
	check(not enemy.is_stunned(), "control: he is up")
	enemy.clear_knockback()
	enemy.global_position = Vector3(0.0, 0.0, -2.0)
	_rig.fire(&"wave")
	await _rig.wait(0.3)
	check(enemy.is_stunned(), "3 s after the first «Воронка» stuns him")
	return true


## Rules §8яяг.18: the passives' shares together are 200 % at the most.
func test_the_shares_together_no_more_than_200() -> bool:
	await _stage([])
	_rig.hold(&"wave", [&"wave_core", &"wave_parry"], 3)
	var enemy := await _winding()
	_rig.fire(&"wave")
	check_near(Rig.lost(enemy), WAVE * 3.0, "140 % for one near, 180 % in his windup: 200 %")
	return true


func _strong_strike() -> void:
	(_rig.hero.get_node(^"WeaponMount/Strike") as Strike).try_strike()
	await _rig.wait(1.5)


## Rules §8яяг: «Второй такт» - the first strong strike to land after a shot lets off a wave of 3 m at 55 / 70 / 85 %.
func test_the_strong_strike_after_a_shot_lets_off_a_wave() -> bool:
	await _stage([&"wave_strike"])
	for row: Array in [[1, 0.55], [2, 0.7], [3, 0.85]]:
		_rig.hold(&"wave", [&"wave_strike"], row[0] as int)
		var before := _rig.dummy(Vector3(0.0, 0.0, -1.2))
		var behind := _rig.dummy(Vector3(0.0, 0.0, 2.8))
		var beyond := _rig.dummy(Vector3(3.6, 0.0, 0.0))
		await physics_frames(2)
		await _strong_strike()
		check(_rig.blows(behind, &"wave_strike").is_empty(), "no shot before it: none")
		before.global_position = Vector3(0.0, 0.0, -1.2)
		_rig.fire(&"wave")
		for body: Dummy in [before, behind, beyond]:
			body.clear_knockback()
		before.global_position = Vector3(0.0, 0.0, -1.2)
		behind.global_position = Vector3(0.0, 0.0, 2.8)
		beyond.global_position = Vector3(3.6, 0.0, 0.0)
		await physics_frames(2)
		await _strong_strike()
		var share: float = row[1]
		check_eq(_rig.blows(behind, &"wave_strike"), [WAVE * share] as Array[float], "level %d: its wave" % row[0])
		check(behind.global_position.z > 3.0, "and its throw: %.2f" % behind.global_position.z)
		check(_rig.blows(beyond, &"wave_strike").is_empty(), "3.6 m off nothing")
		await _strong_strike()
		check_eq(_rig.blows(behind, &"wave_strike").size(), 1, "the next strike none")
		for body: Dummy in [before, behind, beyond]:
			body.free()
	return true


## Rules §8яяг: «Накачка» - `count` swings of the fists that hit `target`, a step before him, the series' pause between.
func _swings_at(target: Dummy, count: int) -> void:
	for index in count:
		target.clear_knockback()
		target.global_position = Vector3(0.0, 0.0, -1.2)
		await physics_frames(2)
		await _rig.punch()
		await _rig.wait(0.4)


## What the wave's shot does to one `metres` off to the side; 0 - it did not reach him.
func _wave_at(metres: float) -> float:
	var there := _rig.dummy(Vector3(metres, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	var out := Rig.lost(there)
	there.free()
	return out


## Each swing that hit: 6 / 8 / 10 % harder, 3 / 4 / 5 % wider, one a swing however many it hit; the shot spends it all.
func test_the_swings_that_hit_pump_the_next_wave() -> bool:
	await _stage([])
	for row: Array in [[1, 0.06, 0.03], [2, 0.08, 0.04], [3, 0.1, 0.05]]:
		_rig.hold(&"wave", [&"wave_pump"], row[0] as int)
		var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
		var beside := _rig.dummy(Vector3(0.7, 0.0, -1.2))
		await _swings_at(target, 2)
		check(Rig.lost(beside) > 0.0, "control: a swing hits two")
		var harder: float = row[1]
		var wider: float = row[2]
		var rim := 5.0 * (1.0 + wider * 2.0)
		var beyond := _rig.dummy(Vector3(-rim - 0.1, 0.0, 0.0))
		check_near(await _wave_at(rim - 0.1), WAVE * (1.0 + harder * 2.0), "level %d: two swings, 0.1 m inside its rim" % row[0], 0.05)
		check_near(Rig.lost(beyond), 0.0, "level %d: 0.1 m past it" % row[0])
		check_near(await _wave_at(4.9), WAVE, "level %d: the next wave as ever" % row[0])
		check_near(await _wave_at(5.1), 0.0, "level %d: and as wide" % row[0])
		for body: Dummy in [target, beside, beyond]:
			body.free()
	return true


## No more than 50 % and 25 % whatever he strikes; with «Охват» no more than the 75 % of every chamber's size.
func test_the_pump_has_its_limits() -> bool:
	await _stage([])
	_rig.hold(&"wave", [&"wave_pump"], 3)
	var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await _swings_at(target, 8)
	var past := _rig.dummy(Vector3(-6.35, 0.0, 0.0))
	check_near(await _wave_at(6.15), WAVE * 1.5, "eight swings at 10 %: 50 %")
	check_near(Rig.lost(past), 0.0, "and no more than 6.25 m")
	past.free()
	_rig.hold(&"wave", [&"wave_pump", &"wave_wide"], 3)
	await _swings_at(target, 5)
	past = _rig.dummy(Vector3(-8.85, 0.0, 0.0))
	check_near(await _wave_at(8.65), WAVE * 1.5, "60 % of «Охват» and 25 %: 8.75 m")
	check_near(Rig.lost(past), 0.0, "and no farther")
	_rig.hold(&"wave", [&"wave_pump", &"wave_core"], 1)
	await _swings_at(target, 2)
	check_near(await _wave_at(2.0), WAVE * 2.12, "with «Эпицентр»: 100 and 12 % added up", 0.05)
	return true


func test_a_miss_a_strong_strike_and_a_new_room_pump_nothing() -> bool:
	await _stage([&"wave_pump"])
	await _rig.punch()
	await _rig.wait(0.4)
	check_near(await _wave_at(4.0), WAVE, "a swing at nobody")
	var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	await _strong_strike()
	check(Rig.lost(target) > 0.0, "control: the strong strike hit")
	check_near(await _wave_at(4.0), WAVE, "a strong strike")
	await _swings_at(target, 2)
	Events.tier_room_started.emit(RoomInfo.new())
	check_near(await _wave_at(4.0), WAVE, "a new room")
	return true


## The charge is the player's own shot's: «Второй такт»'s small wave and a repeat neither have it nor spend it.
func test_the_pump_waits_for_the_player_s_shot() -> bool:
	await _stage([&"wave_pump", &"wave_strike"])
	var shots: Array[Shot] = []
	_rig.rig.effects.shot_cast.connect(func(shot: Shot) -> void: shots.append(shot))
	_rig.fire(&"wave")
	var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await _swings_at(target, 2)
	var near := _rig.dummy(Vector3(0.0, 0.0, 2.9))
	var past := _rig.dummy(Vector3(3.1, 0.0, 0.0))
	await physics_frames(2)
	await _strong_strike()
	check_near(Rig.lost(near), WAVE * 0.55, "the small wave: its own share", 0.05)
	check_near(Rig.lost(past), 0.0, "and its own 3 m")
	near.free()
	past.free()
	var there := _rig.dummy(Vector3(4.0, 0.0, 0.0))
	await physics_frames(2)
	_rig.rig.effects.repeat(shots[0], 1.0)
	check_near(Rig.lost(there), WAVE, "a repeat: the wave as ever")
	there.free()
	check_near(await _wave_at(5.2), WAVE * 1.12, "the player's shot has it all yet", 0.05)
	return true


## Rules §8яяг: «Кувалда» - thrown 20 % harder, the wall's blow (30 at the least, 45 at the most) 75 / 105 / 135 % harder.
func test_the_wave_throws_into_the_wall() -> bool:
	await _stage([])
	var free := _rig.dummy(Vector3(-3.0, 0.0, 0.0))
	await physics_frames(2)
	_rig.fire(&"wave")
	var plain := free.knockback_velocity().length()
	free.free()
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 3.0, 8.0)
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = Vector3(5.0, 1.5, 0.0)
	Events.wall_slammed.connect(_on_slam)
	for row: Array in [[1, 1.75], [2, 2.05], [3, 2.35]]:
		_rig.hold(&"wave", [&"wave_wall"], row[0] as int)
		var enemy := _live(CREEP_SCENE, Vector3(3.0, 0.0, 0.0))
		free = _rig.dummy(Vector3(-3.0, 0.0, 0.0))
		var boss := _rig.dummy(Vector3(0.0, 0.0, 3.0))
		boss.traits.append(Traits.BOSS_BODY)
		_slams.clear()
		await physics_frames(2)
		_rig.fire(&"wave")
		check_near(free.knockback_velocity().length() / plain, 1.2, "20 % harder", 0.01)
		await _rig.wait(0.3)
		var times: float = row[1]
		check_eq(_slams.size(), 1, "level %d: into the wall, once" % row[0])
		check(_slams.size() == 1 and _slams[0] >= 30.0 * times and _slams[0] <= 45.0 * times, "its blow ×%.2f: %s" % [times, _slams])
		check(_rig.blows(boss, &"wave_wall").is_empty(), "no blow of its own on a boss")
		for body: Enemy in [enemy, free, boss]:
			body.free()
	Events.wall_slammed.disconnect(_on_slam)
	return true


func _on_slam(_enemy: Actor, hit: HitInfo) -> void:
	_slams.append(hit.amount)


func _struck_he() -> bool:
	var through := _rig.hero.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	await _rig.wait(1.0)
	return through


## Rules §8яяг: «Отпор» - a blow at the hero, taken or stopped by whatever, lets off a wave of 70 / 85 / 100 %, once in
## 8 / 7 / 6 s; the drum is not touched.
func test_a_blow_at_him_lets_off_a_wave() -> bool:
	await _stage([&"wave_hurt"])
	for row: Array in [[1, 0.7, 8.0], [2, 0.85, 7.0], [3, 1.0, 6.0]]:
		_rig.hold(&"wave", [])
		_rig.hold(&"wave", [&"wave_hurt"], row[0] as int)
		var near := _rig.dummy(Vector3(0.0, 0.0, -4.0))
		var share: float = row[1]
		var every: float = row[2]
		await physics_frames(2)
		check(await _struck_he(), "control: a blow taken")
		check_eq(_rig.blows(near, &"wave_hurt"), [WAVE * share] as Array[float], "level %d: its wave" % row[0])
		check_near(_rig.rig.drum.cooldown_left(), 0.0, "the drum as it was")
		check(near.global_position.z < -4.5, "thrown: %.2f" % near.global_position.z)
		near.global_position = Vector3(0.0, 0.0, -4.0)
		await _rig.wait(every - 2.5)
		await _struck_he()
		check_eq(_rig.blows(near, &"wave_hurt").size(), 1, "within %.0f s: none" % every)
		await _rig.wait(1.0)
		_rig.fire(&"casing")
		near.global_position = Vector3(0.0, 0.0, -4.0)
		check(not await _struck_he(), "control: another thing stopped the blow")
		check_eq(_rig.blows(near, &"wave_hurt").size(), 2, "rested, on a blow stopped too")
		check(not await _struck_he(), "control: the last of what stops them")
		near.free()
	return true


## One blow of `amount` at him now; what it took of his health and his armour together.
func _taken(amount: float, true_damage: bool = false) -> float:
	var health := _rig.hero.health
	var before := health.hp + health.armor
	var hit := HitInfo.make(amount, HitInfo.KIND_MELEE)
	hit.true_damage = true_damage
	_rig.hero.hurtbox.take_hit(hit)
	return before - health.hp - health.armor


## Rules §8яяг: the blow «Отпор» goes off by is weaker by 20 / 30 / 40 %; the second of the same frame and those within
## its rest land whole; rested, the next one is weaker again.
func test_the_blow_that_lets_off_the_wave_is_weaker() -> bool:
	await _stage([])
	check_near(_taken(20.0), 20.0, "control: whole without it")
	for row: Array in [[1, 16.0, 8.0], [2, 14.0, 7.0], [3, 12.0, 6.0]]:
		_rig.hold(&"wave", [])
		_rig.hold(&"wave", [&"wave_hurt"], row[0] as int)
		_rig.hero.health.reset()
		var weaker: float = row[1]
		var every: float = row[2]
		check_near(_taken(20.0), weaker, "level %d: the first" % row[0], 0.01)
		check_near(_taken(20.0), 20.0, "the second of the same frame whole")
		await _rig.wait(every - 1.0)
		check_near(_taken(20.0), 20.0, "within %.0f s whole" % every)
		_rig.hero.health.reset()
		await _rig.wait(1.5)
		check_near(_taken(20.0), weaker, "rested: weaker again", 0.01)
	return true


## Rules §8яяг: his armour is spared as his health; what goes past every defence lands whole and lets off the wave.
func test_the_weaker_blow_on_armour_and_true_damage() -> bool:
	await _stage([&"wave_hurt"])
	var near := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	var health := _rig.hero.health
	health.set_max_armor(50.0)
	health.refill_armor()
	var full := health.hp
	check_near(_taken(20.0), 16.0, "weaker on the armour", 0.01)
	check_near(health.armor, 34.0, "all of it in the armour", 0.01)
	check_near(health.hp, full, "his health whole")
	await _rig.wait(0.2)
	check_eq(_rig.blows(near, &"wave_hurt").size(), 1, "its wave")
	await _rig.wait(8.5)
	# The first wave has thrown it past the next one's reach.
	near.global_position = Vector3(0.0, 0.0, -4.0)
	await physics_frames(2)
	check_near(_taken(20.0, true), 20.0, "true damage whole")
	await _rig.wait(0.2)
	check_eq(_rig.blows(near, &"wave_hurt").size(), 2, "its wave too")
	return true


## Rules §8яяг: a blow his dash takes him through spends nothing - the next that reaches him is weaker and lets off the
## wave; one another thing stopped whole spends it.
func test_a_blow_dodged_spends_nothing_a_stopped_one_does() -> bool:
	await _stage([&"wave_hurt"])
	var near := _rig.dummy(Vector3(0.0, 0.0, 2.0))
	await physics_frames(2)
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes")
	await physics_frames(2)
	check(_rig.hero.is_dash_invulnerable(), "control: in its i-frames")
	check_near(_taken(20.0), 0.0, "control: through him")
	await _rig.wait(0.7)
	check(_rig.blows(near, &"wave_hurt").is_empty(), "no wave by it")
	_rig.hero.teleport(Vector3.ZERO)
	check_near(_taken(20.0), 16.0, "the next one weaker", 0.01)
	await _rig.wait(0.2)
	check_eq(_rig.blows(near, &"wave_hurt").size(), 1, "and its wave")
	await _rig.wait(8.5)
	near.global_position = Vector3(0.0, 0.0, 2.0)
	await physics_frames(2)
	_rig.hero.set_screen(true)
	check_near(_taken(20.0), 0.0, "control: the screen stops it")
	await _rig.wait(1.0)
	check_eq(_rig.blows(near, &"wave_hurt").size(), 2, "its wave")
	check_near(_taken(20.0), 20.0, "within the rest whole")
	return true


## Rules §8яяг: a new room before the wave went off: none in it, the first blow there is weaker; the rest goes on
## through a new room.
func test_the_weaker_blow_and_a_new_room() -> bool:
	await _stage([&"wave_hurt"])
	var near := _rig.dummy(Vector3(0.0, 0.0, -4.0))
	await physics_frames(2)
	check_near(_taken(20.0), 16.0, "control: weaker", 0.01)
	Events.tier_room_started.emit(RoomInfo.new())
	await _rig.wait(0.2)
	check(_rig.blows(near, &"wave_hurt").is_empty(), "the last room's wave does not go off")
	check_near(_taken(20.0), 16.0, "the first blow of the room weaker", 0.01)
	await _rig.wait(0.2)
	check_eq(_rig.blows(near, &"wave_hurt").size(), 1, "its wave")
	Events.tier_room_started.emit(RoomInfo.new())
	check_near(_taken(20.0), 20.0, "the rest of the last room goes on")
	return true
