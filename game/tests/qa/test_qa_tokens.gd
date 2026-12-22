## Acceptance, rules 7.3 (D-039, task 2 step 4; code 5c9d340): attack tokens.
## No more than 3 enemies attack the hero up close at once; one shooter's burst
## at a time. An enemy without a token circles 3-4 m from the hero, works round
## to his back and feints without damage. The brute takes no token. (No leaping
## enemy is in the game yet.)
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-2.0, 0.0, 1.0)
const OPEN := Vector3(0.0, 0.0, 0.75)
const STURDY := {&"player/max_hp": 5000.0, &"creep/hp": 500.0, &"env/count_max": 0.0}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, STURDY.merged(knobs, true))
	no_hit_stop()
	await stage()
	# The grey room (open_room): the scene measured on its floor, its block and its shaft.
	await open_room()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


static func attacking(creep: Creep) -> bool:
	return creep.state == Creep.State.WINDUP or creep.state == Creep.State.LUNGE


func test_no_more_than_3_creeps_attack_at_once() -> bool:
	await _setup(3901)
	var creeps: Array[Creep] = []
	for i in 7:
		var angle := TAU * float(i) / 7.0
		creeps.append(spawn(&"creep", HERO + Vector3(cos(angle), 0.0, sin(angle)) * 4.0, true) as Creep)
	var most := 0
	var waiting_seen := 0
	for i in 360:
		await physics_frames(1)
		place_player(HERO)
		var now := 0
		var waiting := 0
		for creep in creeps:
			if attacking(creep):
				now += 1
			elif creep.is_waiting_for_token():
				waiting += 1
		most = maxi(most, now)
		waiting_seen = maxi(waiting_seen, waiting)
	check(most <= 3, "§7.3 no more than 3 creeps attack up close at once: %d at most" % most)
	check(most >= 2, "control: the crowd did attack: %d at once at most" % most)
	check(waiting_seen >= 4, "§7.3 the others wait for a token: %d at most" % waiting_seen)
	await finish()
	return true


## Without a token (ai/melee_tokens 0) a creep circles 3-4 m off, works round to
## the hero's back and feints without damage or a floor zone.
func test_without_a_token_a_creep_circles_3_to_4_m_works_round_and_feints() -> bool:
	await _setup(3902, {&"ai/melee_tokens": 0.0})
	# The open middle of the grey room: no block within 5 m. Next to a block the ring is
	# cut and the creep goes round it inside (measured to 2.6 m); in the open its
	# straight steps round a ring of 3 m cut the arc by up to 0.25 m - hence 0.3.
	place_player(OPEN)
	var creep := spawn(&"creep", OPEN + Vector3(3.5, 0.0, 0.0), true) as Creep
	var hp := player.health.hp
	var feints := 0
	var was_feinting := false
	var nearest := INF
	var farthest := 0.0
	var circling: Array[float] = []
	var zone_seen := false
	for i in 360:
		await physics_frames(1)
		place_player(OPEN)
		aim(Vector3.RIGHT)
		if i > 60:
			var distance := flat_distance(creep.global_position, player.global_position)
			if creep.state == Creep.State.CIRCLE:
				nearest = minf(nearest, distance)
				farthest = maxf(farthest, distance)
				circling.append(distance)
		if creep.state == Creep.State.FEINT and not was_feinting:
			feints += 1
		was_feinting = creep.state == Creep.State.FEINT
		if creep.state == Creep.State.FEINT and creep.telegraph != null and creep.telegraph.mesh != null and creep.telegraph.mesh.get_surface_count() > 0:
			zone_seen = true
		if attacking(creep):
			check(false, "§7.3 without a token it never attacks")
	# The rule's ring of 3-4 m (§7.3), as the lead set the measure (O-1): the median of
	# the circling 2.8 m at least, and 80 % of it within 2.5-4.5 m. The creep's ring
	# lies on ai/circle_min-max, so its median sits on 3.0 give or take a step; in
	# full gates side by side it has come out 2.89 and 2.98. A ring moved to 2-2.5 m
	# still fails (median 2.31).
	circling.sort()
	var median: float = circling[circling.size() / 2] if not circling.is_empty() else 0.0
	var inside := circling.filter(func(d: float) -> bool: return d >= 2.5 and d <= 4.5).size()
	var share := float(inside) / float(maxi(circling.size(), 1))
	check(median >= 2.8 and median <= 4.0, "§7.3 it circles 3-4 m from the hero: the median %.2f m" % median)
	check(share >= 0.8, "§7.3 80 %% of its circling within 2.5-4.5 m: %.0f %% (%.2f-%.2f m)" % [share * 100.0, nearest, farthest])
	check(feints >= 1, "§7.3 it feints: %d feints in 6 s" % feints)
	check_near(player.health.hp, hp, "§7.3 the feints do no damage")
	check(not zone_seen, "§7.3 a feint shows no zone on the floor")
	var behind := rad_to_deg(Vector3.RIGHT.angle_to(flat(creep.global_position - player.global_position)))
	check(behind > 90.0, "§7.3 it works round to the hero's back: %.0f° off his facing" % behind)
	await finish()
	return true


## A token goes back when its holder dies: with one token, the next creep attacks.
func test_a_token_goes_back_when_its_holder_dies() -> bool:
	await _setup(3903, {&"ai/melee_tokens": 1.0})
	var first := spawn(&"creep", HERO + Vector3(2.5, 0.0, 0.0), true) as Creep
	var second := spawn(&"creep", HERO + Vector3(-3.5, 0.0, 0.0), true) as Creep
	var until := clock.now + 3.0
	while clock.now < until and not attacking(first) and not attacking(second):
		await physics_frames(1)
		place_player(HERO)
	var holder := first if attacking(first) else second
	var other := second if holder == first else first
	check(attacking(holder), "control: one creep attacks")
	check(not attacking(other), "§7.3 one token: the other does not")
	kill(holder)
	var freed := false
	until = clock.now + 3.0
	while clock.now < until:
		await physics_frames(1)
		place_player(HERO)
		if attacking(other):
			freed = true
			break
	check(freed, "§7.3 its holder dead, the token goes to the other creep")
	await finish()
	return true


## Rules 7.3 (819ebdb, ai/shot_tokens 2): two bursts at once, never a third.
func test_two_shooters_fire_at_once_never_three() -> bool:
	await _setup(3904, {&"shooter/rivet_damage": 0.0})
	var shooters: Array[Shooter] = [
		spawn(&"shooter", HERO + Vector3(9.0, 0.0, 0.0), true) as Shooter,
		spawn(&"shooter", HERO + Vector3(-8.0, 0.0, 2.0), true) as Shooter,
		spawn(&"shooter", HERO + Vector3(3.0, 0.0, -7.5), true) as Shooter,
	]
	var most := 0
	for i in 600:
		await physics_frames(1)
		var now := 0
		for shooter in shooters:
			if shooter.state == Shooter.State.AIM or shooter.state == Shooter.State.BURST:
				now += 1
		most = maxi(most, now)
	check(most <= 2, "§7.3 no more than 2 shooters aim and fire at once: %d at most" % most)
	check(most == 2, "§7.3 two do fire together: %d at most" % most)
	await finish()
	return true


## The brute takes no token: with every token held, it still winds up its circle.
func test_the_brute_takes_no_token() -> bool:
	await _setup(3905, {&"ai/melee_tokens": 0.0, &"brute/damage": 0.0, &"brute/piston_range_max": 0.0})
	var brute := spawn(&"brute", HERO + Vector3(2.0, 0.0, 0.0), true) as Brute
	var wound := false
	for i in 120:
		await physics_frames(1)
		if brute.state == Brute.State.TELEGRAPH:
			wound = true
			break
	check(wound, "§7.3 with no token to be had, the brute still winds up its circle")
	await finish()
	return true
