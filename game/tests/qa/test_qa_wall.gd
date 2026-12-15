## Acceptance, rules 2.15 (D-038): the wall slam, and rule 7: the brute's circle
## hurts its own. An enemy knocked into a wall or an obstacle faster than 6 m/s
## (the brute: x its push factor, 1.5 m/s) takes 30 +1 a m/s over 6, 45 at most, and is
## stunned 1 s (§8яш.1, task 64.10: was 15 and 0.6 s), once a push; any push counts; a
## thrown enemy reaching the wall takes only its 25; only the speed into the wall counts;
## walls and obstacles are walls, the rim of the shaft and bodies are not (a body flown
## into is a blow of its own, §8яш.1); the slam's damage is whoever pushed - the hero's
## with the psychosis bonus, the brute's as it is.
##
## Room 1·1: the west wall's face is at x = -12, the north wall's at z = -7.
extends "res://tests/qa/qa_base.gd"

const WALL_X := -12.0
const NORTH_Z := -7.0
## env/count_max 0: the walls bare, without the switchboard and the pipe of rules 2.16-2.19.
const EXACT := {&"psychosis/bonus_max": 0.0, &"creep/hp": 500.0, &"brute/hp": 5000.0, &"env/count_max": 0.0}

var slams: Array = []


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, knobs)
	no_hit_stop()
	await stage()
	slams = []
	listen_slams()
	await physics_frames(2)


func listen_slams() -> void:
	if not Events.wall_slammed.is_connected(_on_slam):
		Events.wall_slammed.connect(_on_slam)


func _on_slam(enemy: Node3D, _hit: HitInfo) -> void:
	slams.append(enemy)


func _teardown() -> void:
	if Events.wall_slammed.is_connected(_on_slam):
		Events.wall_slammed.disconnect(_on_slam)
	await finish()


func _wall_hits(enemy: Variant, from: int = 0) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for hit in hits_on(enemy, from):
		if hit["tag"] == Enemy.WALL_TAG:
			out.append(hit)
	return out


## A point `gap` m from the west wall for a body of `radius`, at height z.
static func _by_the_wall(radius: float, gap: float, z: float = 2.0) -> Vector3:
	return Vector3(WALL_X + radius + gap, 0.0, z)


## One punch of the hero at `target`, standing `distance` m east of it.
func _punch_from_east(target: Enemy, distance: float) -> void:
	place_player(target.global_position + Vector3.RIGHT * distance)
	aim(Vector3.LEFT)
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.6)


## §8яш.1: the wall's blow by the speed into the wall: 30 + (v - 6), 45 at most.
static func _slam(speed: float) -> float:
	return minf(30.0 + maxf(speed - 6.0, 0.0), 45.0)


func test_a_finisher_into_a_wall_slams_by_its_speed_and_stuns_1_s_once() -> bool:
	await _setup(2901, EXACT)
	var creep := spawn(&"creep", _by_the_wall(0.4, 1.1))
	await physics_frames(2)
	place_player(creep.global_position + Vector3.RIGHT * 1.9)
	aim(Vector3.LEFT)
	await physics_frames(2)
	for i in 2:
		await tap(&"punch")
		await game_seconds(0.3)
	check(_wall_hits(creep).is_empty(), "§2.15 the first two punches (3 m/s) slam nobody into the wall")
	var from := enemy_hits.size()
	await tap(&"punch")
	var slammed_at := -1.0
	for i in 40:
		await physics_frames(1)
		var wall := _wall_hits(creep, from)
		if not wall.is_empty():
			slammed_at = wall[0]["t"]
			break
	check(slammed_at >= 0.0, "§2.15 the third punch (12 m/s) slams the creep into the wall")
	if slammed_at >= 0.0:
		# 1.1 m of floor at 30 m/s² from 12 m/s: 8.8 m/s into the wall by the formula, more
		# by the ticks (the push fades after each step) - no more than the 12 it began at.
		var amount: float = _wall_hits(creep, from)[0]["amount"]
		check(amount >= _slam(sqrt(144.0 - 2.0 * 30.0 * 1.1)) - 1.0 and amount <= _slam(12.0) + 0.01, "§8яш.1 for 30 + the m/s over 6 by its speed at the wall (33-36): %.1f" % amount)
		check(creep.is_stunned(), "§2.15 and stuns it")
		while creep.is_stunned() and clock.now - slammed_at < 3.0:
			await physics_frames(1)
		check_near(clock.now - slammed_at, 1.0, "§8яш.1 for 1 s", 3.0 * TICK)
	await game_seconds(0.5)
	check_eq(_wall_hits(creep, from).size(), 1, "§2.15 once for the push")
	check_eq(slams.count(creep), 1, "§2.15 the slam is announced once")
	await _teardown()
	return true


## The threshold: 6 m/s into the wall. A body 0.45 m from the wall slows by 30 m/s²
## on the way (half a metre a second each 1/60 s): pushed at 7.3 m/s it meets the
## wall at about 5.3 and is not slammed; at 8.2 at about 6.7 and is. A push of 5 m/s
## from right at the wall never slams.
func test_the_threshold_is_6_mps_into_the_wall() -> bool:
	for row: Array in [[5.0, 0.05, false], [7.3, 0.45, false], [8.2, 0.45, true]]:
		await _setup(2902, EXACT.merged({&"fists/knockback": row[0]}))
		var creep := spawn(&"creep", _by_the_wall(0.4, row[1]))
		await physics_frames(2)
		await _punch_from_east(creep, 1.8)
		check(not hits_on(creep).is_empty(), "control: the punch at %.1f m/s landed" % row[0])
		check_eq(not _wall_hits(creep).is_empty(), row[2], "§2.15 pushed at %.1f m/s from %.2f m off the wall, the creep is %s" % [row[0], row[1], "slammed" if row[2] else "not slammed"])
		await _teardown()
	return true


func test_any_push_slams_and_a_thrown_enemy_takes_only_its_25() -> bool:
	# The strike out of a dash (12 m/s): the hero dashes and lunges west to the creep.
	await _setup(2903, EXACT)
	var dashed := spawn(&"creep", _by_the_wall(0.4, 0.6))
	place_player(Vector3(-5.0, 0.0, 2.0))
	aim(Vector3.LEFT)
	await physics_frames(2)
	Input.action_press(&"dash")
	for i in 30:
		await physics_frames(1)
		if i == 2:
			Input.action_release(&"dash")
			await tap(&"punch")
	Input.action_release(&"dash")
	await game_seconds(0.6)
	check(not hits_on(dashed).is_empty(), "control: the strike out of the dash landed")
	check_eq(_wall_hits(dashed).size(), 1, "§2.15 the strike out of a dash slams into the wall")
	await _teardown()
	# A thrown creep flies into one standing by the wall; the thrown one reaches the wall too.
	await _setup(2904, EXACT)
	var victim := spawn(&"creep", _by_the_wall(0.4, 0.2))
	var thrown := spawn(&"creep", Vector3(-7.4, 0.0, 2.0))
	place_player(Vector3(-6.0, 0.0, 2.0))
	aim(Vector3.LEFT)
	await physics_frames(2)
	var grab := player.weapon_mount.get_node(^"Grab") as Grab
	await tap(&"grab")
	await physics_frames(1)
	check(grab.held_enemy() == thrown, "control: the creep is held")
	await tap(&"grab")
	await game_seconds(0.8)
	check(throw_hits.has(victim), "control: the thrown creep flew into the other")
	check_eq(_wall_hits(victim).size(), 1, "§2.15 hit by a thrown enemy (8 m/s), the creep by the wall is slammed")
	check(_wall_hits(thrown).is_empty(), "§2.15 the thrown one, reaching the wall, is not slammed")
	check_near(damage_on(thrown), 25.0, "§2.11/§2.15 it takes only its 25", 0.001)
	await _teardown()
	# A module: the wave (14 m/s).
	await _setup(2905, EXACT)
	var waved := spawn(&"creep", _by_the_wall(0.4, 0.4))
	place_player(waved.global_position + Vector3.RIGHT * 3.0)
	await physics_frames(2)
	effects.cast(&"wave")
	await game_seconds(0.6)
	check(not hits_on(waved).is_empty(), "control: the wave hit the creep")
	check_eq(_wall_hits(waved).size(), 1, "§2.15 the wave slams into the wall")
	await _teardown()
	return true


## The slam belongs to whoever pushed: from the hero it is his damage with the
## psychosis bonus; from the brute's circle (8 m/s outward) 15 as it is. Since task 60.2 the brute
## spares its own by default (rules 7 «Громила задания 60», p. 6): its friendly fire named on here
## (`brute/friendly_fire` 1, «как было») - the slam is the subject.
func test_the_slam_is_the_damage_of_whoever_pushed() -> bool:
	# Psychosis raised to about 50: the bonus (rules 5.4) is half of bonus_max x psychosis / 100.
	var knobs := {&"psychosis/start_accumulated": 41.0, &"creep/hp": 500.0, &"fists/knockback": 12.0, &"brute/friendly_fire": 1.0}
	await _setup(2906, knobs)
	var psychosis := drum.psychosis_total()
	check(psychosis > 30.0, "control: psychosis is raised: %.1f" % psychosis)
	var bonus := 1.0 + rules_bonus(psychosis)
	var pushed := spawn(&"creep", _by_the_wall(0.4, 0.3))
	await physics_frames(2)
	await _punch_from_east(pushed, 1.8)
	var by_hero := _wall_hits(pushed)
	# 12 m/s, 0.3 m of floor: about 11.2 m/s into the wall - 35.2 before the bonus.
	var plain := float(by_hero[0]["amount"]) / bonus if by_hero.size() == 1 else 0.0
	check(by_hero.size() == 1 and plain >= _slam(sqrt(144.0 - 18.0)) - 1.0 and plain <= _slam(12.0) + 0.01, "§2.15/§1.5/§8яш.1 pushed by the hero: its blow by the speed x (1 + the bonus of psychosis %.0f): %.2f before the bonus (%s)" % [psychosis, plain, by_hero.map(func(h: Dictionary) -> float: return h["amount"])])
	await _teardown()
	await _setup(2907, knobs.merged({&"brute/hp": 5000.0}))
	place_player(Vector3(-10.6, 0.0, 4.2))
	var inside := spawn(&"creep", _by_the_wall(0.4, 0.05, 2.0))
	var brute := spawn(&"brute", Vector3(-8.6, 0.0, 2.6), true) as Brute
	var waited := 0
	while brute.state != Brute.State.TELEGRAPH and waited < 120:
		player.health.heal(1000.0)
		await physics_frames(1)
		waited += 1
	check_eq(brute.state, Brute.State.TELEGRAPH, "control: the brute starts its circle")
	while brute.state == Brute.State.TELEGRAPH:
		await physics_frames(1)
	await game_seconds(0.5)
	var by_brute := _wall_hits(inside)
	# 8 m/s from 5 cm off the wall: about 8 m/s into it - 32 as it is.
	check(by_brute.size() == 1 and absf(float(by_brute[0]["amount"]) - _slam(8.0)) < 1.0, "§2.15/§8яш.1 pushed by the brute's circle: its blow by the speed as it is (about 32), whatever the psychosis: %s" % [by_brute.map(func(h: Dictionary) -> float: return h["amount"])])
	await _teardown()
	return true


## Only the speed into the wall counts: a push along the wall slides; walls and
## obstacles are walls - the rim of the shaft and bodies are not.
func test_a_glancing_push_slides_and_the_rim_and_bodies_are_no_walls() -> bool:
	# 12 m/s at 15° to the wall (3.1 m/s into it): it slides; at 60° (10.4 m/s): a slam.
	for row: Array in [[15.0, false], [60.0, true]]:
		await _setup(2908, EXACT.merged({&"fists/knockback": 12.0}))
		var creep := spawn(&"creep", _by_the_wall(0.4, 0.3))
		await physics_frames(2)
		var angle := deg_to_rad(row[0])
		var way := Vector3(-sin(angle), 0.0, -cos(angle))
		var start := creep.global_position
		place_player(start - way * 1.8)
		aim(way)
		await physics_frames(2)
		await tap(&"punch")
		await game_seconds(0.6)
		check(not hits_on(creep).is_empty(), "control: the punch landed")
		check_eq(not _wall_hits(creep).is_empty(), row[1], "§2.15 pushed at 12 m/s, %d° to the wall: %s" % [row[0], "a slam" if row[1] else "it slides along, no slam"])
		if not row[1]:
			check(absf(creep.global_position.z - start.z) > 1.0, "§2.15 the glancing push carries it along the wall: %.2f m" % absf(creep.global_position.z - start.z))
		await _teardown()
	# A body: a creep knocked at 12 m/s into a brute standing behind it.
	await _setup(2909, EXACT.merged({&"fists/knockback": 12.0}))
	var brute := spawn(&"brute", Vector3(-7.5, 0.0, 2.0))
	await physics_frames(1)
	var creep := spawn(&"creep", Vector3(-7.5 + brute.body_radius + 0.45, 0.0, 2.0))
	await physics_frames(2)
	await _punch_from_east(creep, 1.8)
	check(not hits_on(creep).is_empty(), "control: the punch landed")
	check(_wall_hits(creep).is_empty(), "§2.15 a body is no wall: knocked into a brute, the creep takes no wall's blow (a body's of its own, §8яш.1)")
	await _teardown()
	# The rim of the shaft (room 1·1, its south edge at z -4, test_qa_shaft): a brute
	# at the rim, waved at 3.5 m/s (above its 1.5), stays there and is not slammed.
	await _setup(2910, EXACT)
	var at_rim := spawn(&"brute", Vector3(9.6, 0.0, -3.3))
	place_player(Vector3(9.0, 0.0, -0.8))
	await physics_frames(2)
	effects.cast(&"wave")
	await game_seconds(0.6)
	check(not hits_on(at_rim).is_empty(), "control: the wave hit the brute")
	check(_wall_hits(at_rim).is_empty(), "§2.15 the rim of the shaft is no wall: the brute pushed against it is not slammed")
	await _teardown()
	return true


## The brute is pushed four times weaker and its threshold is 6 x 0.25 = 1.5 m/s:
## a punch (0.75 m/s) does not slam it, the finisher (3 m/s) does.
func test_the_brute_is_slammed_from_1_5_mps() -> bool:
	await _setup(2911, EXACT)
	var probe := spawn(&"brute", Vector3(0.0, 0.0, 5.0))
	await physics_frames(1)
	var radius := probe.body_radius
	probe.queue_free()
	var brute := spawn(&"brute", _by_the_wall(radius, 0.03))
	await physics_frames(2)
	place_player(brute.global_position + Vector3.RIGHT * (radius + 1.4))
	aim(Vector3.LEFT)
	await physics_frames(2)
	for i in 2:
		await tap(&"punch")
		await game_seconds(0.3)
	check(_wall_hits(brute).is_empty(), "§2.15 punches at 3 m/s push the brute at 0.75: under its 1.5, no slam")
	await tap(&"punch")
	await game_seconds(0.6)
	check_eq(hits_on(brute).filter(func(h: Dictionary) -> bool: return h["tag"] != Enemy.WALL_TAG).size(), 3, "control: three punches landed")
	check_eq(_wall_hits(brute).size(), 1, "§2.15 the finisher (12 / 4 = 3 m/s, over 1.5) slams the brute into the wall")
	await _teardown()
	return true


## Rules 7 (D-038): the brute's circle hits its own - 25 and a push of 8 m/s
## outward - every enemy in the circle; nobody outside it; not the brute itself. Since task 60.2 only
## with `brute/friendly_fire` 1 («Громила задания 60», p. 6: by default its own are spared - its
## circle waits for task 60.9 with its close fight); named on here.
func test_the_brute_s_circle_hits_its_own() -> bool:
	await _setup(2912, {&"creep/hp": 500.0, &"brute/hp": 5000.0, &"psychosis/bonus_max": 0.0, &"brute/friendly_fire": 1.0})
	place_player(Vector3(2.0, 0.0, 2.0))
	var brute := spawn(&"brute", Vector3(0.0, 0.0, 2.0), true) as Brute
	var near := spawn(&"creep", Vector3(0.0, 0.0, 4.2))
	var far := spawn(&"creep", Vector3(0.0, 0.0, -1.8))
	var other := spawn(&"brute", Vector3(-2.4, 0.0, 2.0))
	var waited := 0
	while brute.state != Brute.State.TELEGRAPH and waited < 120:
		await physics_frames(1)
		waited += 1
	check_eq(brute.state, Brute.State.TELEGRAPH, "control: the brute starts its circle")
	var centre := brute.slam_centre()
	far.global_position = centre + Vector3(0.0, 0.0, -3.6)
	var near_from := near.global_position
	var hp := player.health.hp
	while brute.state == Brute.State.TELEGRAPH:
		player.health.invulnerable = false
		await physics_frames(1)
	await game_seconds(0.6)
	check_near(hp - player.health.hp, 25.0, "control: the circle hits the hero for 25")
	check_near(damage_on(near), 25.0, "§7 a creep in the circle takes 25", 0.001)
	check_near(flat_distance(near.global_position, near_from), 8.0 * 8.0 / 60.0, "§7 and is pushed at 8 m/s (1.07 m)", 0.2)
	check(flat(near.global_position - near_from).normalized().dot(flat(near_from - centre).normalized()) > 0.9, "§7 outward from the centre of the circle")
	check(hits_on(far).is_empty(), "§7 a creep 3.6 m from the centre (outside 3.2) is untouched")
	check_near(damage_on(other), 25.0, "§7 another brute in the circle takes 25 too", 0.001)
	check(hits_on(brute).is_empty(), "§7 the brute does not hit itself")
	await _teardown()
	return true


## Once a push: a creep knocked diagonally into a corner meets both walls, each
## faster than 6 m/s, and is slammed once.
func test_a_push_into_a_corner_slams_once() -> bool:
	await _setup(2913, EXACT.merged({&"fists/knockback": 14.0}))
	var creep := spawn(&"creep", Vector3(WALL_X + 0.4 + 0.3, 0.0, NORTH_Z + 0.4 + 0.2))
	await physics_frames(2)
	var way := Vector3(-1.0, 0.0, -1.0).normalized()
	place_player(creep.global_position - way * 1.8)
	aim(way)
	await physics_frames(2)
	await tap(&"punch")
	await game_seconds(0.8)
	check(not hits_on(creep).is_empty(), "control: the punch landed")
	var at := creep.global_position
	check(at.x < WALL_X + 0.6 and at.z < NORTH_Z + 0.6, "control: the creep ended in the corner: %s" % at)
	check_eq(_wall_hits(creep).size(), 1, "§2.15 knocked into a corner, against two walls, the creep is slammed once")
	check_eq(slams.count(creep), 1, "§2.15 and the slam is announced once")
	await _teardown()
	return true
