## Acceptance, rules 7 (D-038): the brute's stance. A bar over the brute, 100. The
## third punch of a series +50, the strike out of a dash +30, an enemy thrown into
## him +50, a slam into a wall +30, a module +40 (once a shot of the drum);
## ordinary punches add nothing. Full: the brute is stunned 2 s and takes x1.5,
## the stance starts over at 0. With nothing added for 3 s it melts 20 a second.
extends "res://tests/qa/qa_base.gd"

const BRUTE_RADIUS := 0.65
## psychosis/bonus_max 0: the punches deal the numbers of the rules exactly.
const EXACT := {&"psychosis/bonus_max": 0.0, &"brute/hp": 5000.0, &"creep/hp": 500.0}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	await physics_frames(2)


static func stance_of(brute: Enemy) -> BruteStance:
	return brute.get_node(^"Stance") as BruteStance


## The hero 1.2 m from the brute's body, east of it, facing it.
func _face(brute: Enemy) -> void:
	place_player(brute.global_position + Vector3.RIGHT * (BRUTE_RADIUS + 1.2))
	aim(Vector3.LEFT)
	await physics_frames(2)


## Punches `count` times at the pace of a series.
func _punches(count: int) -> void:
	for i in count:
		await tap(&"punch")
		await game_seconds(0.3)


func test_ordinary_punches_add_nothing_the_finisher_adds_50() -> bool:
	await _setup(3001, EXACT)
	var brute := spawn(&"brute", Vector3(0.0, 0.0, 2.0))
	var stance := stance_of(brute)
	check(stance != null, "control: the brute has a stance")
	await _face(brute)
	await _punches(2)
	check_eq(hits_on(brute).size(), 2, "control: two punches landed")
	check_near(stance.stance, 0.0, "§7 two ordinary punches add nothing", 0.001)
	await _punches(1)
	check_eq(hits_on(brute).size(), 3, "control: the third punch landed")
	check_near(stance.stance, 50.0, "§7 the third punch of the series adds 50", 0.001)
	check(not brute.is_stunned(), "§7 half a stance does not stun")
	await finish()
	return true


func test_the_strike_out_of_a_dash_adds_30() -> bool:
	await _setup(3002, EXACT)
	var brute := spawn(&"brute", Vector3(0.6, 0.0, 2.0))
	var stance := stance_of(brute)
	place_player(Vector3(-6.0, 0.0, 2.0))
	aim(Vector3.RIGHT)
	await physics_frames(2)
	Input.action_press(&"dash")
	var pressed := false
	for i in 40:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
		if player.is_dashing() and not pressed:
			await tap(&"punch")
			pressed = true
	Input.action_release(&"dash")
	await game_seconds(0.3)
	var hits := hits_on(brute)
	check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 15.0), "control: the strike out of the dash landed (15)")
	check_near(stance.stance, 30.0, "§7 the strike out of a dash adds 30", 0.001)
	await finish()
	return true


func test_an_enemy_thrown_into_him_adds_50() -> bool:
	await _setup(3003, EXACT)
	var brute := spawn(&"brute", Vector3(-1.0, 0.0, 2.0))
	var thrown := spawn(&"creep", Vector3(3.6, 0.0, 2.0))
	var stance := stance_of(brute)
	place_player(Vector3(5.0, 0.0, 2.0))
	aim(Vector3.LEFT)
	await physics_frames(2)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == thrown, "control: the creep is held")
	await tap(&"grab")
	await game_seconds(0.8)
	check(throw_hits.has(brute), "control: the thrown creep flew into the brute")
	check_near(stance.stance, 50.0, "§7 an enemy thrown into the brute adds 50", 0.001)
	await finish()
	return true


func test_a_slam_into_a_wall_adds_30_on_top_of_its_push() -> bool:
	# Room 1·1: the west wall's face is at x = -12. The finisher (3 m/s for the
	# brute, over its 1.5) slams him into it: 50 for the finisher, 30 for the wall.
	await _setup(3004, EXACT)
	var brute := spawn(&"brute", Vector3(-12.0 + BRUTE_RADIUS + 0.03, 0.0, 2.0))
	var stance := stance_of(brute)
	await _face(brute)
	await _punches(3)
	await game_seconds(0.3)
	var wall := hits_on(brute).filter(func(h: Dictionary) -> bool: return h["tag"] == Enemy.WALL_TAG)
	check_eq(wall.size(), 1, "control: the brute was slammed into the wall")
	check_near(stance.stance, 50.0 + 30.0, "§7 the finisher 50 and the wall 30; the slam's damage adds nothing more", 0.001)
	await finish()
	return true


## A module adds 40 once a shot of the drum: the burning zone of arson hits 12
## times and still adds 40; the next shot adds 40 again.
func test_a_module_adds_40_once_a_shot() -> bool:
	# The drum fires the module it is turned to: no misfires, no black chamber.
	await _setup(3005, EXACT.merged({
		&"drum/mode": 1.0, &"drum/misfire_per_strong": 0.0,
		&"psychosis/black_recharge_low": 100000.0, &"psychosis/black_recharge_high": 100000.0,
	}))
	var brute := spawn(&"brute", Vector3(0.0, 0.0, 2.0))
	var stance := stance_of(brute)
	place_player(Vector3(2.5, 0.0, 2.0))
	aim(Vector3.LEFT)
	await physics_frames(2)
	await _fire(&"arson")
	await game_seconds(1.2)
	var ticks := hits_on(brute).filter(func(h: Dictionary) -> bool: return h["kind"] == HitInfo.KIND_DRUM).size()
	check(ticks >= 3, "control: arson burned the brute several times: %d" % ticks)
	check_near(stance.stance, 40.0, "§7 a module adds 40, once for the shot (%d burns)" % ticks, 0.001)
	await _fire(&"wave")
	await physics_frames(3)
	check_near(stance.stance, 80.0, "§7 the next shot adds 40 more", 0.001)
	await finish()
	return true


func _fire(id: StringName) -> void:
	var chamber := -1
	for i in Drum.MODULE_CHAMBERS:
		if drum.drum.module_at(i) == id:
			chamber = i
	if chamber < 0:
		chamber = 0
		drum.install(0, id)
	drum.drum.hammer = chamber
	if not drum.is_ready():
		drum.advance(drum.cooldown_left() + 0.001)
	var shots := fired.size()
	await tap(&"drum_fire")
	check(fired.size() == shots + 1 and fired[shots]["outcome"] == Drum.OUT_MODULE and fired[shots]["module"] == id, "control: F fired `%s`" % id)


func test_a_full_stance_stuns_2_s_takes_x1_5_and_starts_over() -> bool:
	await _setup(3006, EXACT)
	var brute := spawn(&"brute", Vector3(0.0, 0.0, 2.0))
	var stance := stance_of(brute)
	await _face(brute)
	await _punches(3)
	await game_seconds(0.3)
	await _face(brute)
	await _punches(2)
	check_near(stance.stance, 50.0, "control: one finisher in, two punches more")
	var from := enemy_hits.size()
	await tap(&"punch")
	var broke_at := -1.0
	for i in 30:
		await physics_frames(1)
		if brute.is_stunned():
			broke_at = clock.now
			break
	check(broke_at >= 0.0, "§7 the second finisher fills the stance: the brute is stunned")
	check_near(stance.stance, 0.0, "§7 a full stance starts over at 0", 0.001)
	var finisher := hits_on(brute, from)
	check(finisher.size() == 1 and is_equal_approx(finisher[0]["amount"], 15.0), "control: the finisher that breaks it is 15 (the x1.5 begins after it)")
	# During the 2 s: an ordinary punch of 10 takes 15.
	await game_seconds(0.6)
	await _face(brute)
	from = enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.2)
	var open := hits_on(brute, from)
	check(open.size() == 1 and is_equal_approx(open[0]["amount"], 15.0), "§7 broken, the brute takes x1.5: a punch of 10 deals %s" % [open.map(func(h: Dictionary) -> float: return h["amount"])])
	while brute.is_stunned() and clock.now - broke_at < 4.0:
		await physics_frames(1)
	check_near(clock.now - broke_at, 2.0, "§7 the stun lasts 2 s", 3.0 * TICK)
	await game_seconds(0.6)
	await _face(brute)
	from = enemy_hits.size()
	await tap(&"punch")
	await game_seconds(0.2)
	var after := hits_on(brute, from)
	check(after.size() == 1 and is_equal_approx(after[0]["amount"], 10.0), "§7 after the stun the brute takes the punch as it is (10): %s" % [after.map(func(h: Dictionary) -> float: return h["amount"])])
	await finish()
	return true


func test_with_nothing_added_for_3_s_the_stance_melts_20_a_second() -> bool:
	await _setup(3007, EXACT)
	var brute := spawn(&"brute", Vector3(0.0, 0.0, 2.0))
	var stance := stance_of(brute)
	await _face(brute)
	await _punches(3)
	var gained_at := -1.0
	for hit in hits_on(brute):
		if is_equal_approx(hit["amount"], 15.0):
			gained_at = hit["t"]
	check_near(stance.stance, 50.0, "control: the finisher added 50")
	place_player(Vector3(8.0, 0.0, 2.0))
	await game_seconds(maxf(gained_at + 2.9 - clock.now, 0.0))
	check_near(stance.stance, 50.0, "§7 for 3 s the stance keeps", 0.001)
	await game_seconds(1.1)
	check_near(stance.stance, 50.0 - 20.0 * (clock.now - gained_at - 3.0), "§7 then it melts 20 a second", 0.7)
	await game_seconds(2.0)
	check_near(stance.stance, 0.0, "§7 down to 0, not below", 0.001)
	await finish()
	return true


func test_the_bar_hangs_over_the_brute_while_there_is_a_stance() -> bool:
	await _setup(3008, EXACT)
	var brute := spawn(&"brute", Vector3(0.0, 0.0, 2.0))
	var stance := stance_of(brute)
	var shown := func() -> bool:
		for child in stance.get_children():
			if child is GeometryInstance3D and (child as GeometryInstance3D).is_visible_in_tree():
				return true
		return false
	check(not shown.call(), "§7 an empty stance shows no bar")
	await _face(brute)
	await _punches(3)
	check(shown.call(), "§7 a stance of 50 shows its bar")
	var top := -INF
	for child in stance.get_children():
		if child is GeometryInstance3D:
			top = maxf(top, (child as Node3D).global_position.y)
	var head := brute.global_position.y + 1.8
	check(top > head, "§7 the bar is over the brute's head: %.2f m" % top)
	await finish()
	return true


## Rules 7 (R-22, cfb7fe5): while the break keeps the brute stunned, the stance
## does not fill - no chain of breaks. A finisher in the 2 s adds nothing; the
## first after them adds 50 again.
func test_while_broken_the_stance_does_not_fill() -> bool:
	await _setup(3009, EXACT)
	var brute := spawn(&"brute", Vector3(0.0, 0.0, 2.0))
	var stance := stance_of(brute)
	for series in 2:
		await _face(brute)
		await _punches(3)
		await game_seconds(0.3)
	check(brute.is_stunned() and stance.is_broken(), "control: two finishers broke the stance")
	var broke := clock.now
	await _face(brute)
	await _punches(3)
	check(brute.is_stunned(), "control: the third finisher landed inside the 2 s (%.2f s)" % (clock.now - broke))
	check_near(stance.stance, 0.0, "§7 while broken, a finisher adds nothing", 0.001)
	while brute.is_stunned():
		await physics_frames(1)
	await game_seconds(0.3)
	await _face(brute)
	await _punches(3)
	check_near(stance.stance, 50.0, "§7 after the stun the finisher adds 50 again", 0.001)
	await finish()
	return true
