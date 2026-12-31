extends TestCase
## «Стриж»'s own passives (rules §8яяг), each alone on the game's defaults: the wider lane, the wound, the way back, the
## blow that does not go through, the harder fists; all six at once and with the cards of a dash. The numbers:
## docs/tasks/129_chamber_build.md, «Стриж».

const Rig := preload("res://tests/stubs/chamber_rig.gd")
const CREEP := preload("res://enemies/creep.tscn")
const HANDS := preload("res://drum/passives/fists_look.gd")
const SPARKS := preload("res://drum/passives/crackle_look.gd")
const LEVELS := preload("res://drum/module_levels.gd")
const LANE := 30.0
const BLAST := 30.0
const FLIGHT := 9.0
## So far from an edge, m, one is surely within it or past it.
const EDGE := 0.05
## Longer than the flight.
const FLY_SEC := 0.45
## The flight itself: its metres at its speed.
const AIR_SEC := 0.3
const ALL: Array[StringName] = [&"lunge_wide", &"lunge_bleed", &"lunge_ticket", &"lunge_guard", &"lunge_fists", &"lunge_refund"]

var _rig: Rig
## The walls' blows heard.
var _slams: Array[float] = []


func cleanup() -> void:
	if _rig != null:
		_rig.close()
		_rig = null
	Upgrades.clear()
	super.cleanup()


func _stage(passives: Array[StringName]) -> void:
	_rig = Rig.new(self, &"lunge", passives)
	await physics_frames(2)


## A press of F, then `sec` seconds; the press took.
func _press(sec: float = FLY_SEC) -> bool:
	var took := _rig.rig.drum.fire()
	await _rig.wait(sec)
	return took


func _hit(amount: float) -> bool:
	return _rig.hero.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE))


func test_the_lane_and_the_blast_are_wider() -> bool:
	await _stage([&"lunge_wide"])
	await _flight_past(1, LANE, BLAST)
	return true


func test_without_the_passive_they_stay_narrow() -> bool:
	await _stage([])
	await _flight_past(1, 0.0, 0.0)
	return true


## A flight past one just within the lane «Размах» makes at `level` (he loses `by_lane`), one just within its blast
## (`by_blast`), and one just out of each: whole.
func _flight_past(level: int, by_lane: float, by_blast: float) -> void:
	var share := _wider(level)
	var half := LEVELS.default_of(&"module/lunge/width") * 0.5 * share
	var blast := LEVELS.default_of(&"module/lunge/splash_radius") * share
	var slant := Vector3(-1.0, 0.0, -1.0).normalized()
	var landing := Vector3(0.0, 0.0, -FLIGHT)
	var beside := _rig.dummy(Vector3(half - EDGE, 0.0, -4.0))
	var past_lane := _rig.dummy(Vector3(-half - EDGE, 0.0, -2.0))
	var by_landing := _rig.dummy(landing + slant * (blast - EDGE))
	var past_blast := _rig.dummy(landing + Vector3(-slant.x, 0.0, slant.z) * (blast + EDGE * 3.0))
	await physics_frames(2)
	check(await _press(), "control: F")
	check_near(Rig.lost(beside), by_lane, "%.2f m off the axis" % (half - EDGE))
	check_near(Rig.lost(past_lane), 0.0, "%.2f m off it: past the lane" % (half + EDGE))
	check_near(Rig.lost(by_landing), by_blast, "%.2f m from the landing" % (blast - EDGE))
	check_near(Rig.lost(past_blast), 0.0, "%.2f m from it: past the blast" % (blast + EDGE * 3.0))
	check_near(_rig.hero.global_position.z, -FLIGHT, "the flight as long as ever", 0.3)


## How many times the chamber's own width «Размах» makes at `level`, by its knob.
static func _wider(level: int) -> float:
	var passive := PassiveEffect.of(&"lunge_wide")
	passive.supposed = level
	return 1.0 + passive.tune(&"lunge_wide/more")


## Rules §8яяг: each level is wider than the one before.
func test_the_lane_and_the_blast_grow_by_level() -> bool:
	check(_wider(1) < _wider(2) and _wider(2) < _wider(3), "wider by level")
	await _stage([])
	_rig.hold(&"lunge", [&"lunge_wide"], 3)
	await _flight_past(3, LANE, BLAST)
	return true


func test_the_flight_cuts_and_the_wound_bleeds_4_s() -> bool:
	await _stage([&"lunge_bleed"])
	var struck := _rig.dummy(Vector3(0.5, 0.0, -4.0))
	await physics_frames(2)
	await _press(5.0)
	check_near(Rig.lost(struck), LANE + 28.0, "30 of the lane, 7 a second for 4 s", 0.05)
	return true


## §8яяг.5: a passive works by its level's number; «Бритва» 7, 9, 11 a second at levels 1, 2, 3.
func test_the_wound_bleeds_by_its_level() -> bool:
	await _stage([&"lunge_bleed"])
	var bled: Array[float] = []
	for level: int in [1, 2, 3]:
		if level > 1:
			check(_rig.rig.drum.drum.raise_level(&"lunge_bleed", 3), "control: level %d" % level)
			Events.drum_changed.emit()
		_rig.hero.teleport(Vector3.ZERO)
		var struck := _rig.dummy(Vector3(0.5, 0.0, -4.0))
		await physics_frames(2)
		check(await _press(5.0), "control: F")
		bled.append(Rig.lost(struck) - LANE)
		struck.queue_free()
		_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	var by_rule: Array[float] = [28.0, 36.0, 44.0]
	for index: int in 3:
		check_near(bled[index], by_rule[index], "level %d: its wound of 4 s" % (index + 1), 0.05)
	return true


func test_f_and_f_back_to_where_he_took_off() -> bool:
	await _stage([&"lunge_ticket"])
	var on_lane := _rig.dummy(Vector3(0.5, 0.0, -4.0))
	var by_start := _rig.dummy(Vector3(1.8, 0.0, 0.5))
	await physics_frames(2)
	check(await _press(), "control: F")
	check_near(_rig.hero.global_position.z, -FLIGHT, "control: there", 0.3)
	on_lane.clear_knockback()
	on_lane.global_position = Vector3(0.5, 0.0, -4.0)
	var left := _rig.rig.drum.cooldown_left()
	var fired := _rig.rig.drum.wheel.shots
	check(await _press(), "F again within half a second, the drum uncharged")
	check(_rig.hero.global_position.length() < 0.5, "back where he took off: %s" % _rig.hero.global_position)
	check_eq(_rig.blows(on_lane, &"lunge").size(), 2, "the lane struck there and back")
	check_near(Rig.lost(on_lane), LANE * 2.0, "30 each")
	check_near(Rig.lost(by_start), 0.0, "no blast at the way back's end")
	check_eq(_rig.rig.drum.wheel.shots, fired, "no shot spent")
	check_near(left - _rig.rig.drum.cooldown_left(), FLY_SEC, "the recharge runs from the first flight", 0.1)
	check(not await _press(), "one way back a shot: the third F is refused")
	return true


func test_a_longer_flight_comes_back_to_where_he_took_off() -> bool:
	await _stage([&"lunge_ticket"])
	Upgrades.apply({&"long_range": 3})
	await physics_frames(2)
	check(await _press(), "control: F")
	check(_rig.hero.global_position.z < -FLIGHT - 1.0, "control: farther than ever, %.2f" % _rig.hero.global_position.z)
	check(await _press(), "F again")
	check(_rig.hero.global_position.length() < 0.1, "back where he took off: %s" % _rig.hero.global_position)
	return true


## Rules §8яяг: at level 3 the lane back strikes 1.3 times as hard as the one there.
func test_the_way_back_strikes_harder_by_level() -> bool:
	await _stage([])
	_rig.hold(&"lunge", [&"lunge_ticket"], 3)
	var on_lane := _rig.dummy(Vector3(0.5, 0.0, -4.0))
	await physics_frames(2)
	await _press()
	check_near(Rig.lost(on_lane), LANE, "there: the lane's own")
	on_lane.clear_knockback()
	on_lane.global_position = Vector3(0.5, 0.0, -4.0)
	check(await _press(), "control: the way back")
	check_near(Rig.lost(on_lane), LANE + LANE * 1.3, "back: 30 % more")
	return true


## What share of the recharge a flight past `on_lane` cut.
func _given_back(level: int, on_lane: Array[Dummy]) -> float:
	_rig.hold(&"lunge", [&"lunge_refund"], level)
	_rig.hero.teleport(Vector3.ZERO)
	for index in on_lane.size():
		on_lane[index].global_position = Vector3(0.5, 0.0, -3.0 - index)
	await physics_frames(2)
	check(_rig.rig.drum.fire(), "control: F")
	var total := _rig.rig.drum.cooldown_total()
	await _rig.wait(FLY_SEC)
	var cut := total - _rig.rig.drum.cooldown_left() - FLY_SEC
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	return cut / total


## Rules §8яяг: a kill gives 40 / 48 / 56 % back, a shot pays once; a boss struck, as anyone struck, nothing.
func test_a_kill_gives_the_recharge_back_once() -> bool:
	await _stage([])
	var none: Array[Dummy] = []
	check_near(await _given_back(1, none), 0.0, "nobody: nothing", 0.02)
	check_near(await _given_back(1, [_rig.dummy(Vector3.ZERO, 20.0), _rig.dummy(Vector3.ZERO, 20.0)]), 0.4, "two killed: once", 0.02)
	check_near(await _given_back(3, [_rig.dummy(Vector3.ZERO, 20.0)]), 0.56, "level 3", 0.02)
	var boss := _rig.dummy(Vector3.ZERO)
	boss.traits.append(Traits.BOSS_BODY)
	check_near(await _given_back(1, [boss]), 0.0, "a boss struck: nothing", 0.02)
	check_near(await _given_back(1, [boss, _rig.dummy(Vector3.ZERO, 20.0)]), 0.4, "a boss and a kill: the kill's", 0.02)
	return true


func test_a_quick_double_press_goes_there_and_back() -> bool:
	await _stage([&"lunge_ticket"])
	check(_rig.rig.drum.fire(), "control: F")
	await _rig.wait(0.1)
	check(await _press(0.1), "F in the flight itself is taken")
	check(_rig.hero.global_position.z < -5.0, "he flies there first")
	await _rig.wait(FLY_SEC * 1.5)
	check(_rig.hero.global_position.length() < 0.5, "then back at once: %s" % _rig.hero.global_position)
	return true


func test_the_way_back_is_open_half_a_second_and_not_in_a_new_room() -> bool:
	await _stage([&"lunge_ticket"])
	var contour := _rig.rig.effects.find_child("FxTicket", true, false) as Node3D
	check(contour != null, "control: the contour where he took off")
	await _press(AIR_SEC + 0.4)
	check(contour.visible, "0.4 s after the landing the contour stands")
	check(await _press(AIR_SEC), "and F takes him back")
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press(AIR_SEC + 0.65)
	check(not contour.visible, "0.65 s after it the contour is gone")
	check(not await _press(), "and there is no way back")
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press()
	_rig.rig.effects.reset_history()
	var here := _rig.hero.global_position
	check(not await _press(), "a new room: none")
	check(_rig.hero.global_position.distance_to(here) < 0.05, "he stands")
	return true


func test_the_way_back_stops_short_of_a_wall_come_in_between_and_of_a_body() -> bool:
	await _stage([&"lunge_ticket"])
	await _press()
	var wall := await _wall(Vector3(0.0, 1.5, -3.0), Vector3(6.0, 3.0, 0.5))
	check(await _press(), "control: he flies")
	check_near(_rig.hero.global_position.z, -3.75, "to the wall", 0.4)
	check(not _rig.hero.is_launching() and not _rig.hero.is_dashing(), "and stands there")
	wall.queue_free()
	_rig.hero.teleport(Vector3.ZERO)
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press()
	var body := _rig.dummy(Vector3.ZERO)
	await physics_frames(2)
	await _press()
	await _rig.wait(0.3)
	var apart := Vector2(_rig.hero.global_position.x - body.global_position.x, _rig.hero.global_position.z - body.global_position.z).length()
	check(apart > body.body_radius, "a body where he took off: he comes out beside it, %.2f m" % apart)
	return true


func test_a_corner_he_slid_round_does_not_keep_him() -> bool:
	await _stage([&"lunge_ticket"])
	# Off his line but in his shoulder's way: he slides round its near corner and lands behind it.
	var thing := await _wall(Vector3(1.2, 1.0, -7.0), Vector3(2.0, 2.0, 3.0))
	_rig.hero.set_aim_override(Vector3(0.0, 0.0, -1.0))
	await _press()
	_rig.hero.teleport(Vector3(1.0, 0.0, -8.95))
	await physics_frames(2)
	check(await _press(), "the thing between him and home: he flies all the same")
	check(_rig.hero.global_position.z > -6.0 or _rig.hero.global_position.x < 0.2, "off from behind it: %s" % _rig.hero.global_position)
	check(is_instance_valid(thing), "control: it stands")
	return true


## A body of the world of `size` at `at`.
func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = Layers.WORLD
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	wall.add_child(shape)
	add_node(wall)
	wall.global_position = at
	await physics_frames(2)
	return wall


func test_the_first_blow_after_the_landing_does_not_go_through() -> bool:
	await _stage([&"lunge_guard"])
	check(_hit(5.0), "control: before the flight a blow hurts")
	await _press()
	var hp := _rig.hero.health.hp
	check(not _hit(10.0) and _rig.hero.health.hp == hp, "the first blow: nothing")
	check(_hit(10.0) and _rig.hero.health.hp < hp, "the second whole")
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press()
	check(_hit(5.0), "landed again within 6 s of the blow it took: not covered")
	await _rig.wait(6.0)
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press(FLY_SEC + 2.0)
	check(_hit(5.0), "2 s after the landing it is over")
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press()
	check(not _hit(5.0), "rested, it holds again")
	return true


## Rules §8яяг: the blow stopped throws off and strikes all within 2.5 m - 15 / 20 / 25, once in 6 / 5 / 4 s.
func test_the_blow_stopped_bursts_round_him() -> bool:
	await _stage([])
	for row: Array in [[1, 15.0, 6.0], [3, 25.0, 4.0]]:
		_rig.hold(&"lunge", [&"lunge_guard"], row[0] as int)
		_rig.hero.teleport(Vector3.ZERO)
		_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
		await _press()
		var near := _rig.dummy(_rig.hero.global_position + Vector3(2.0, 0.0, 0.0))
		var far := _rig.dummy(_rig.hero.global_position + Vector3(-3.0, 0.0, 0.0))
		await physics_frames(2)
		check(not _hit(10.0), "control: stopped")
		await _rig.wait(0.1)
		check_near(Rig.lost(near), row[1] as float, "level %d: 2 m from him" % row[0])
		check(near.knockback_velocity().x > 0.0, "thrown off him")
		check_near(Rig.lost(far), 0.0, "3 m from him nothing")
		var every: float = row[2]
		await _rig.wait(every - 1.5)
		_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
		await _press()
		check(_hit(5.0), "within %.0f s: not covered" % every)
		await _rig.wait(2.0)
		near.free()
		far.free()
	return true


func test_the_first_three_blows_after_the_flight_half_as_hard_again() -> bool:
	await _stage([&"lunge_fists"])
	var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	var plain: Array[float] = await _a_miss_and_four_blows(target)
	await _rig.wait(2.0)
	_rig.rig.drum.fire()
	await _rig.wait(FLY_SEC)
	var after: Array[float] = await _a_miss_and_four_blows(target)
	for index in 4:
		var share := 1.5 if index < 3 else 1.0
		check_near(after[index] / maxf(plain[index], 0.01), share, "blow %d after the flight" % (index + 1), 0.01)
	return true


## Rules §8яяг: the blow after the flight is 80 % harder at level 3.
func test_the_blow_after_the_flight_at_level_3() -> bool:
	await _stage([])
	_rig.hold(&"lunge", [&"lunge_fists"], 3)
	var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	await _rig.punch()
	var plain := Rig.lost(target)
	await _rig.wait(2.0)
	await _press()
	_rig.hero.teleport(Vector3.ZERO)
	target.clear_knockback()
	target.global_position = Vector3(0.0, 0.0, -1.2)
	await physics_frames(2)
	var before := Rig.lost(target)
	await _rig.punch()
	check_near((Rig.lost(target) - before) / maxf(plain, 0.01), 1.8, "80 % harder", 0.01)
	return true


## A punch at nobody, then what `target` took by each of four.
func _a_miss_and_four_blows(target: Dummy) -> Array[float]:
	var out: Array[float] = []
	_rig.hero.teleport(Vector3.ZERO)
	for index in 5:
		target.clear_knockback()
		target.global_position = _rig.hero.global_position + Rig.AHEAD * (30.0 if index == 0 else 1.2)
		await physics_frames(2)
		var before := Rig.lost(target)
		await _rig.punch()
		if index > 0:
			out.append(Rig.lost(target) - before)
		await _rig.wait(0.4)
	return out


func test_a_strong_strike_is_one_of_the_three() -> bool:
	await _stage([&"lunge_fists"])
	var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	var strike := _rig.hero.get_node(^"WeaponMount/Strike") as Strike
	strike.try_strike()
	await _rig.wait(1.5)
	var plain := Rig.lost(target)
	_rig.rig.drum.fire()
	await _rig.wait(FLY_SEC)
	_rig.hero.teleport(Vector3.ZERO)
	target.clear_knockback()
	target.global_position = Vector3(0.0, 0.0, -1.2)
	await physics_frames(2)
	var before := Rig.lost(target)
	strike.try_strike()
	await _rig.wait(1.0)
	check(plain > 0.0, "control: the strike lands")
	check_near((Rig.lost(target) - before) / maxf(plain, 0.01), 1.5, "half as hard again, once", 0.01)
	return true


## The seconds between the fists' swings, `count` of them, pressed without a pause at nobody.
func _paces(count: int) -> Array[float]:
	var fists := _rig.hero.fists
	var out: Array[float] = []
	while not fists.try_swing():
		await physics_frames(1)
	for index in count:
		var ticks := 0
		while true:
			await physics_frames(1)
			ticks += 1
			if fists.try_swing():
				break
		out.append(float(ticks) / Engine.physics_ticks_per_second)
	return out


## The pauses after `count` swings, the first `fast` of them after a flight `faster` times as fast.
func _check_paces(count: int, fast: int, faster: float, what: String) -> void:
	var plain: Array[float] = [Fists.TUNING[&"fists/interval"], Fists.TUNING[&"fists/interval"], Fists.TUNING[&"fists/finisher_recovery"]]
	var paces := await _paces(count)
	for index in count:
		check_near(paces[index], plain[index % 3] / (faster if index < fast else 1.0), "%s: the pause after swing %d" % [what, index + 1], 0.02)
	await _rig.wait(1.0)


func _fly_on() -> void:
	_rig.hero.teleport(Vector3.ZERO)
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await physics_frames(2)
	check(await _press(), "control: F")
	# Past the time a press strikes out of the flight.
	await _rig.wait(0.2)


## Rules §8яяг: «Турбина» - the 6 / 9 / 12 swings after the flight, hit or not, are 50 % faster, the pause after the third
## too; the next one as ever.
func test_the_swings_after_the_flight_are_faster() -> bool:
	await _stage([])
	for row: Array in [[1, 6], [2, 9], [3, 12]]:
		var swings: int = row[1]
		_rig.hold(&"lunge", [&"lunge_turbine"], row[0] as int)
		await _check_paces(4, 0, 1.0, "level %d, before the flight" % row[0])
		await _fly_on()
		await _check_paces(swings + 2, swings, 1.5, "level %d" % row[0])
	return true


## The ring thins as the series go: a line for each left, none after the last.
func test_the_ring_has_a_line_for_every_series_left() -> bool:
	await _stage([])
	_rig.hold(&"lunge", [&"lunge_turbine"], 3)
	await _fly_on()
	check_eq(_lines_on_a_fist(), 4, "twelve swings: four series")
	for left: int in [3, 2, 1, 0]:
		await _paces(2)
		await _rig.wait(0.5)
		check_eq(_lines_on_a_fist(), left, "a series thrown: %d left" % left)
	return true


## The lines of the sparks seen round one of his fists; 0 - none seen.
func _lines_on_a_fist() -> int:
	for node in tree.root.find_children("*", "MeshInstance3D", true, false):
		if node.get_script() == SPARKS and (node as SPARKS).is_visible_in_tree():
			return (node as SPARKS).lines
	return 0


func test_a_second_flight_gives_six_and_not_twelve() -> bool:
	await _stage([&"lunge_turbine"])
	await _fly_on()
	await _check_paces(2, 2, 1.5, "three swings")
	await _fly_on()
	await _check_paces(8, 6, 1.5, "flown again")
	return true


func test_a_new_room_and_the_passive_given_up_end_the_speed() -> bool:
	await _stage([&"lunge_turbine"])
	await _fly_on()
	Events.tier_room_started.emit(RoomInfo.new())
	await _check_paces(3, 0, 1.0, "a new room")
	await _fly_on()
	_rig.hold(&"lunge", [])
	await _check_paces(3, 0, 1.0, "given up")
	check(not Tuning.has_modifiers(&"fists/interval"), "nothing left on his fists")
	return true


## The strong strike keeps its time and spends no swing.
func test_the_strong_strike_is_no_faster_and_spends_none() -> bool:
	await _stage([&"lunge_turbine"])
	var strike := _rig.hero.get_node(^"WeaponMount/Strike") as Strike
	var windup := strike.windup()
	await _fly_on()
	check_near(strike.windup(), windup, "its windup as ever", 0.001)
	check(strike.try_strike(), "control: the strike")
	await _rig.wait(1.5)
	await _check_paces(8, 6, 1.5, "after it")
	return true


## «Рефлекс» and it multiply, as the attack's speeds do.
func test_the_turbine_with_the_reflex() -> bool:
	await _stage([&"lunge_turbine"])
	Upgrades.apply({&"reflex": 1})
	var own: float = Fists.TUNING[&"fists/interval"] / Tuning.f(&"fists/interval", 0.0)
	check(own > 1.0, "control: «Рефлекс» speeds the fists")
	await _fly_on()
	await _check_paces(3, 3, 1.5 * own, "both")
	return true


## The arms keep up: the clips of all six go at the swings' pace, the seventh's as made.
func test_the_clips_go_at_the_swings_pace() -> bool:
	await _stage([&"lunge_turbine"])
	var look := _rig.hero.find_children("*", "HeroLook", true, false)[0] as HeroLook
	var paces: Array[float] = []
	var heard := func() -> void: paces.append(look.attack_speed())
	await _fly_on()
	_rig.hero.fists.swing_started.connect(heard)
	await _paces(6)
	_rig.hero.fists.swing_started.disconnect(heard)
	for index in 7:
		check_near(paces[index], 1.5 if index < 6 else 1.0, "the clip of swing %d" % (index + 1), 0.001)
	return true


## The looks on his fists now.
func _on_the_fists() -> int:
	return tree.root.find_children("*", "Node3D", true, false).filter(
		func(node: Node) -> bool: return node.get_script() == HANDS and (node as Node3D).is_visible_in_tree()).size()


## «С лёту» beside it: three blows harder, six swings faster, the end of one leaves the other's sparks.
func test_harder_and_faster_at_once() -> bool:
	await _stage([&"lunge_fists", &"lunge_turbine"])
	check_eq(_on_the_fists(), 0, "before the flight nothing")
	var target := _rig.dummy(Vector3(0.0, 0.0, -1.2))
	await physics_frames(2)
	var plain := await _a_miss_and_four_blows(target)
	await _rig.wait(2.0)
	_rig.rig.drum.fire()
	await _rig.wait(FLY_SEC)
	check_eq(_on_the_fists(), 2, "both seen")
	var after := await _a_miss_and_four_blows(target)
	for index in 4:
		check_near(after[index] / maxf(plain[index], 0.01), 1.5 if index < 3 else 1.0, "blow %d after the flight" % (index + 1), 0.01)
	check_eq(_on_the_fists(), 1, "five swings: the harder blows spent, a fast one left")
	await _rig.punch()
	check_eq(_on_the_fists(), 0, "six: none")
	return true


## All six at once with every card of a dash: each does its own, there and back, and he is left standing free.
func test_all_six_with_the_cards_of_a_dash() -> bool:
	await _stage(ALL)
	Upgrades.apply({&"chronotrail": 1, &"hard_landing": 1, &"tupolin": 1, &"opening": 1, &"mania": 1, &"dash_ram": 1, &"kinetic": 1})
	var within := Vector3(LEVELS.default_of(&"module/lunge/width") * 0.5 * _wider(1) - EDGE, 0.0, -4.0)
	var on_lane := _rig.dummy(within)
	var frail := _rig.dummy(Vector3(-0.5, 0.0, -6.0), 20.0)
	await physics_frames(2)
	check(await _press(), "control: F")
	check(not is_instance_valid(frail) or frail.health.is_dead(), "control: one killed")
	check(_rig.rig.drum.cooldown_left() < _rig.rig.drum.cooldown_total() * 0.6, "a part of the recharge back")
	on_lane.clear_knockback()
	on_lane.global_position = within
	check(await _press(), "F: the way back")
	check(_rig.hero.global_position.length() < 0.6, "home: %s" % _rig.hero.global_position)
	check_eq(_rig.blows(on_lane, &"lunge").size(), 2, "the wider lane struck twice")
	check(not _rig.blows(on_lane, &"lunge_bleed").is_empty(), "he bleeds")
	check(not _hit(5.0), "covered after the landing")
	check(not _rig.hero.is_dashing() and not _rig.hero.is_launching(), "he stands free")
	check(_rig.hero.fists.try_swing(), "and strikes")
	return true


## What `target` loses to a flight past it, 4 m off the start (the lane alone).
func _lane_on(target: Dummy) -> float:
	_rig.hero.teleport(Vector3.ZERO)
	target.clear_knockback()
	target.global_position = Vector3(0.5, 0.0, -4.0)
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await physics_frames(2)
	var before := Rig.lost(target)
	check(await _press(), "control: F")
	return Rig.lost(target) - before


## Rules §8яяг: «Вираж» - 25 % harder on all, on one weakened before the shot 40 / 55 / 70 %, whatever weakened him.
func test_the_flight_goes_for_the_weakened() -> bool:
	await _stage([&"lunge_prey"])
	var target := _rig.dummy(Vector3(0.5, 0.0, -4.0))
	check_near(await _lane_on(target), LANE * 1.25, "a sound one: 25 %")
	for row: Array in [[1, 1.4], [2, 1.55], [3, 1.7]]:
		_rig.hold(&"lunge", [&"lunge_prey"], row[0] as int)
		target.stun(2.0)
		var times: float = row[1]
		check_near(await _lane_on(target), LANE * times, "level %d: a stunned one" % row[0])
	target.stun(2.0)
	_rig.rig.effects.next_scale = 2.8
	check_near(await _lane_on(target), LANE * 2.8 * 1.7, "over a shot 2.8 times as strong: 70 % too")
	return true


func test_a_wound_of_the_same_flight_is_no_weakness() -> bool:
	await _stage([&"lunge_prey", &"lunge_bleed"])
	var target := _rig.dummy(Vector3(0.0, 0.0, -FLIGHT + 1.0))
	target.add_guard(func(hit: HitInfo) -> bool: return hit.knockback <= 0.0 or not _still(hit))
	await physics_frames(2)
	await _press()
	var struck := _rig.blows(target, &"lunge")
	check_eq(struck.size(), 2, "control: the lane, then the landing")
	for amount in struck:
		check_near(amount, LANE * 1.25, "25 % both")
	return true


## The blow keeps `hit`'s target where it stands.
func _still(hit: HitInfo) -> bool:
	hit.knockback = 0.0
	return false


## Rules §8яяг: «Чистый полёт» - 30 % for each flight with no blow taken, three at the most; a blow stopped is no miss.
func test_flights_unhurt_grow_harder() -> bool:
	await _stage([&"lunge_clean"])
	var target := _rig.dummy(Vector3(0.5, 0.0, -4.0))
	for times: float in [1.0, 1.3, 1.6, 1.9, 1.9]:
		check_near(await _lane_on(target), LANE * times, "×%.1f" % times)
	_rig.fire(&"casing")
	for blow in 2:
		check(not _hit(5.0), "control: another thing stops the blow")
		await _rig.wait(1.0)
	check_near(await _lane_on(target), LANE * 1.9, "a blow stopped takes nothing away")
	check(_hit(5.0), "control: a blow taken")
	check_near(await _lane_on(target), LANE, "from the start again")
	for row: Array in [[2, 1.36], [3, 1.42]]:
		check(_hit(5.0), "control: a blow taken")
		_rig.hold(&"lunge", [&"lunge_clean"], row[0] as int)
		await _lane_on(target)
		var times: float = row[1]
		check_near(await _lane_on(target), LANE * times, "level %d" % row[0])
	return true


## Rules §8яяг.18: the passives' shares lie over the chamber's level and overclock, whatever limit those have.
func test_three_clean_flights_over_a_chamber_of_level_3_overclocked() -> bool:
	await _stage([])
	_rig.raise_chamber(&"lunge")
	var target := _rig.dummy(Vector3(0.5, 0.0, -4.0))
	var plain := await _lane_on(target)
	check_near(plain, LANE * 2.25, "control: level 3, overclocked")
	_rig.hold(&"lunge", [&"lunge_clean"], 3)
	_rig.raise_chamber(&"lunge")
	for flight in 3:
		await _lane_on(target)
	check_near(await _lane_on(target) / maxf(plain, 0.01), 2.26, "three clean flights: 42 % each", 0.01)
	return true


## Rules §8яяг: «Форсаж» - his own next dash after the landing cuts whom it passes for 50 / 65 / 80 % of the lane, once.
func test_the_dash_after_the_landing_cuts() -> bool:
	await _stage([&"lunge_after"])
	for row: Array in [[1, 0.5], [2, 0.65], [3, 0.8]]:
		_rig.hold(&"lunge", [&"lunge_after"], row[0] as int)
		var target := _rig.dummy(Vector3(0.5, 0.0, -30.0))
		await _lane_on(_rig.dummy(Vector3(0.5, 0.0, -30.0)))
		var share: float = row[1]
		check_near(await _dash_past(target), LANE * share, "level %d: the first dash" % row[0])
		check_near(await _dash_past(target), 0.0, "the next one nothing")
		target.free()
	return true


## What `target`, 1.5 m ahead of him, loses to a dash of his own past it.
func _dash_past(target: Dummy) -> float:
	_rig.hero.teleport(Vector3.ZERO)
	target.global_position = Vector3(0.5, 0.0, -1.5)
	await physics_frames(2)
	var before := Rig.lost(target)
	_rig.hero.give_dash_charges(1)
	check(_rig.hero.dash_toward(Rig.AHEAD), "control: he dashes")
	await _rig.wait(0.5)
	return Rig.lost(target) - before


func test_a_flight_spends_no_charge_and_a_new_room_takes_it() -> bool:
	await _stage([&"lunge_after", &"lunge_ticket"])
	var target := _rig.dummy(Vector3(0.5, 0.0, -30.0))
	await _press()
	check(await _press(), "control: the way back, a flight")
	check_near(await _dash_past(target), LANE * 0.5, "the charge is there after it")
	_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
	await _press()
	Events.tier_room_started.emit(RoomInfo.new())
	check_near(await _dash_past(target), 0.0, "a new room: none")
	return true


## Rules §8яяг: «Бульдозер» - the struck go along the flight at 15 / 17 / 19 m/s, their wall's blow (30 at the least) is
## 50 / 75 / 100 % harder.
func test_the_struck_go_along_the_flight_into_the_wall() -> bool:
	await _stage([&"lunge_plow"])
	await _wall(Vector3(0.0, 1.5, -9.0), Vector3(8.0, 3.0, 0.5))
	Events.wall_slammed.connect(_on_slam)
	for row: Array in [[1, 1.5], [2, 1.75], [3, 2.0]]:
		_rig.hold(&"lunge", [&"lunge_plow"], row[0] as int)
		var enemy := CREEP.instantiate() as Enemy
		enemy.setup(null, null)
		add_node(enemy)
		enemy.global_position = Vector3(0.6, 0.0, -5.5)
		enemy.health.max_hp = Rig.TOUGH
		enemy.health.reset()
		_rig.hero.teleport(Vector3.ZERO)
		_rig.rig.drum.advance(_rig.rig.drum.cooldown_left() + 0.01)
		_slams.clear()
		await physics_frames(2)
		check(await _press(), "control: F")
		var times: float = row[1]
		check_eq(_slams.size(), 1, "level %d: into the wall, once" % row[0])
		check(_slams.size() == 1 and _slams[0] >= 30.0 * times and _slams[0] <= 45.0 * times, "its blow ×%.1f: %s" % [times, _slams])
		enemy.free()
	Events.wall_slammed.disconnect(_on_slam)
	return true


func _on_slam(_enemy: Actor, hit: HitInfo) -> void:
	_slams.append(hit.amount)


func test_the_plow_has_no_blow_of_its_own_on_a_boss() -> bool:
	await _stage([&"lunge_plow"])
	var boss := _rig.dummy(Vector3(0.5, 0.0, -FLIGHT + 1.0))
	boss.traits.append(Traits.BOSS_BODY)
	await physics_frames(2)
	await _press()
	check(not _rig.blows(boss, &"lunge").is_empty(), "control: the flight struck him")
	check(_rig.blows(boss, &"lunge_plow").is_empty(), "nothing more")
	return true
