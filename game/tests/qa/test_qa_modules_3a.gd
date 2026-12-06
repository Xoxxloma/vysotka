## Acceptance, rules 3a (cf008ce, numbers of 151644a after the critic): the
## modules of the presets, their own knobs module/<id>/... (rules 4 unchanged).
## wave: radius 5 m, 25, push 14 m/s; the brute 25 and 7 m/s. lunge: at the
## nearest shooter or healer within 16 m with a clear line (no wall, no pit
## between), else the nearest such enemy in a cone of 60° within 10 m, else 6 m
## along the aim with no blow; flies 32 m/s, untouchable, stops at a wall like
## the dash, does not fall over a shaft, hatch or edge; 55 to the target, 15 and a
## push of 10 m/s to everybody within 2 m of where it lands. stun: a cone of 90°,
## 7 m, stuns 2 s, cuts attacks begun (the brute's charge and grab too), 10.
## chain: up to 5 targets, 25 each, the first within 8 m, jumps up to 6 m, stuns
## 1.0 s. arson (8ya-b.4, task 23): a canister to the aim point, a pool 4 m across
## for 4 s, 4 every 0.25 s; who leaves the fire burns 8 a second 3 s more. casing:
## absorbs 3 blows.
## Until the code holds the module's knobs, each test says PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-6.0, 0.0, 0.75)
const CALM := {
	&"drum/preset": 3.0, &"psychosis/bonus_max": 0.0, &"creep/hp": 500.0, &"creep/damage": 0.0,
	&"brute/hp": 5000.0, &"brute/damage": 0.0, &"env/count_max": 0.0, &"player/max_hp": 100000.0,
	&"shooter/hp": 1000.0, &"shooter/first_shot": 1000.0,
}


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	aim(Vector3.RIGHT)
	await physics_frames(2)


# --- the room's geometry ----------------------------------------------------------

## Whether the floor at `at` is solid: no shaft, pit or edge within `margin`.
func _solid(at: Vector3, margin: float = 0.6) -> bool:
	return not arena.over_pit(at, margin) and not arena.drop_at(at) and not arena.shaft_at(at)


## Whether a body 1 m wide gets from `a` to `b` with no wall or prop in the way
## (a drop is no wall: the flight goes over it).
func _no_wall(a: Vector3, b: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	var side := (b - a).normalized().cross(Vector3.UP) * 0.5
	for offset: Vector3 in [Vector3.ZERO, side, -side]:
		# Not the `rail` layer: the body over a drop that holds the walkers back.
		var query := PhysicsRayQueryParameters3D.create(a + offset + Vector3.UP * 0.6, b + offset + Vector3.UP * 0.6, ~Layers.RAIL)
		var exclude: Array[RID] = [player.get_rid()]
		for i in 8:
			query.exclude = exclude
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				break
			if hit["collider"] is Enemy:
				exclude.append(hit["rid"])
				continue
			return false
	return true


## Points every 0.25 m from `a` to `b`.
static func _along(a: Vector3, b: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var steps := maxi(int(ceil(flat_distance(a, b) / 0.25)), 1)
	for i in steps + 1:
		points.append(a.lerp(b, float(i) / float(steps)))
	return points


## A start on the floor and a direction with `length` m of open, solid floor
## ahead (no wall, no pit); [] when the room has none.
func _open_line(length: float) -> Array:
	var bounds := arena.get_bounds()
	var dirs: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
	var z := bounds.position.y + 1.5
	while z < bounds.end.y - 1.5:
		var x := bounds.position.x + 1.5
		while x < bounds.end.x - 1.5:
			var from := Vector3(x, 0.0, z)
			for dir in dirs:
				var to := from + dir * length
				if not bounds.grow(-1.0).has_point(Vector2(to.x, to.z)):
					continue
				if _along(from, to).all(func(p: Vector3) -> bool: return _solid(p)) and _no_wall(from, to):
					return [from, dir]
			x += 1.0
		z += 1.0
	return []


## A line of `length` m with no wall whose middle crosses a shaft, pit or edge and
## whose two ends are solid; [] when the room has none.
func _line_over_pit(length: float) -> Array:
	var bounds := arena.get_bounds()
	var dirs: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]
	var z := bounds.position.y + 1.0
	while z < bounds.end.y - 1.0:
		var x := bounds.position.x + 1.0
		while x < bounds.end.x - 1.0:
			var from := Vector3(x, 0.0, z)
			for dir in dirs:
				var to := from + dir * length
				if not _solid(from, 0.8) or not _solid(to, 1.0):
					continue
				var over := _along(from, to).any(func(p: Vector3) -> bool: return not _solid(p, 0.0))
				if over and _no_wall(from, to):
					return [from, dir]
			x += 0.5
		z += 0.5
	return []


# --- wave, stun, chain, arson, casing ---------------------------------------------

func test_the_wave_5_m_25_and_14_mps_the_brute_25_and_7() -> bool:
	if not awaits_text("&\"module/wave/", "rules 3a: the wave's numbers"):
		return true
	await _setup(4701)
	var near := spawn(&"creep", HERO + Vector3(4.6, 0.0, 0.0))
	var far := spawn(&"creep", HERO + Vector3(0.0, 0.0, 5.6))
	var brute := spawn(&"brute", HERO + Vector3(-3.0, 0.0, 0.0))
	await physics_frames(2)
	effects.cast(&"wave")
	var brute_speed := 0.0
	for i in 4:
		await physics_frames(1)
		brute_speed = maxf(brute_speed, flat(brute.velocity).length())
	await game_seconds(0.5)
	var hits := hits_on(near)
	check(hits.size() == 1 and is_equal_approx(hits[0]["amount"], 25.0), "§3a the wave: a creep 4.6 m off takes 25: %s" % [hits.map(func(h: Dictionary) -> float: return h["amount"])])
	if hits.size() == 1:
		check_near(hits[0]["knockback"], 14.0, "§3a pushed at 14 m/s")
	check(hits_on(far).is_empty(), "§3a a creep 5.6 m off is untouched (radius 5)")
	check_near(damage_on(brute), 25.0, "§3a the brute takes 25 too", 0.001)
	check_near(brute_speed, 7.0, "§3a and is pushed at 7 m/s", 1.0)
	await finish()
	return true


func test_stun_a_cone_of_90_deg_7_m_2_s_and_10_cuts_the_charge() -> bool:
	if not awaits_text("&\"module/stun/", "rules 3a: the stun's numbers"):
		return true
	await _setup(4702)
	var inside := spawn(&"creep", HERO + Vector3(6.3, 0.0, 0.0))
	var edge := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(40.0)))
	var off := spawn(&"creep", HERO + Vector3(4.0, 0.0, 0.0).rotated(Vector3.UP, deg_to_rad(55.0)))
	var beyond := spawn(&"creep", HERO + Vector3(7.8, 0.0, 0.0))
	await physics_frames(2)
	effects.cast(&"stun")
	var cast_at := clock.now
	await physics_frames(2)
	check(inside.is_stunned() and edge.is_stunned(), "§3a the stun: the creeps in its cone of 90° within 7 m are stunned")
	check(not off.is_stunned() and not beyond.is_stunned(), "§3a 55° off the aim or 7.8 m off: not")
	check_near(damage_on(inside), 10.0, "§3a and take 10", 0.001)
	while inside.is_stunned() and clock.now - cast_at < 3.0:
		await physics_frames(1)
	check_near(clock.now - cast_at, 2.0, "§3a for 2 s", 3.0 * TICK)
	await finish()
	# The brute's charge is cut.
	await _setup(4703, {&"brute/piston_range_max": 0.0})
	var brute := spawn(&"brute", HERO + Vector3(5.0, 0.0, 0.0), true) as Brute
	await physics_frames(2)
	place_player(HERO + Vector3(-6.0, 0.0, 0.0))
	var until := clock.now + 3.0
	while clock.now < until and brute.state != Brute.State.CHARGE_WINDUP:
		await physics_frames(1)
	check_eq(brute.state, Brute.State.CHARGE_WINDUP, "control: the brute hunches for a charge")
	place_player(brute.global_position + Vector3(-4.0, 0.0, 0.0))
	aim(Vector3.RIGHT)
	await physics_frames(1)
	effects.cast(&"stun")
	await physics_frames(2)
	check(brute.is_stunned(), "§3a the stun stuns the brute too")
	var charged := false
	for i in 60:
		await physics_frames(1)
		charged = charged or brute.state == Brute.State.CHARGE
	check(not charged, "§3a and cuts its charge")
	await finish()
	return true


func test_chain_5_targets_25_each_first_8_m_jumps_6_m_stuns_1_s() -> bool:
	if not awaits_text("&\"module/chain/", "rules 3a: the chain"):
		return true
	await _setup(4705)
	var line: Array[Enemy] = []
	for i in 6:
		line.append(spawn(&"creep", HERO + Vector3(5.0 + float(i) * 5.0, 0.0, 0.0)))
	await physics_frames(2)
	effects.cast(&"chain")
	var cast_at := clock.now
	await physics_frames(3)
	var struck := line.filter(func(e: Enemy) -> bool: return not hits_on(e).is_empty())
	check_eq(struck.size(), 5, "§3a the chain strikes up to 5 targets (the first 5 m off, jumps of 5 m): %d" % struck.size())
	for enemy: Enemy in struck:
		check_near(damage_on(enemy), 25.0, "§3a 25 each", 0.001)
	while line[0].is_stunned() and clock.now - cast_at < 2.0:
		await physics_frames(1)
	check_near(clock.now - cast_at, 1.0, "§3a and stuns 1.0 s", 4.0 * TICK)
	await finish()
	# Too far for its first, too far for a jump.
	await _setup(4706)
	var first_far := spawn(&"creep", HERO + Vector3(8.8, 0.0, 0.0))
	await physics_frames(2)
	effects.cast(&"chain")
	await physics_frames(3)
	check(hits_on(first_far).is_empty(), "§3a the first target is within 8 m: none 8.8 m off")
	await finish()
	await _setup(4707)
	var first := spawn(&"creep", HERO + Vector3(5.0, 0.0, 0.0))
	var jump_far := spawn(&"creep", HERO + Vector3(11.8, 0.0, 0.0))
	await physics_frames(2)
	effects.cast(&"chain")
	await physics_frames(3)
	check(not hits_on(first).is_empty() and hits_on(jump_far).is_empty(), "§3a a jump reaches 6 m: not a creep 6.8 m from the first")
	await finish()
	return true


## The creeps held where they stand for `seconds` (they walk at the hero; the pool stays put).
func _hold(enemies: Array, places: Array, seconds: float) -> void:
	var until := clock.now + seconds - 0.0001
	while clock.now < until:
		for i in enemies.size():
			var enemy := enemies[i] as Enemy
			if is_instance_valid(enemy):
				enemy.global_position = places[i]
				enemy.clear_knockback()
		await physics_frames(1)


## Rules 8ya-b.4 (task 23, game-developer2's 4e28155) over 3a's arson: a canister on an arc to the
## aim point (the test's aim: 5 m ahead), ~0.5 s in the air, the fire catching as it lands - a pool
## 4 m across for 4 s; its fire as 3a's: 4 every 0.25 s (16 ticks, 64), R-33: who stood in it till
## it went burns 8 a second 3 s more. The old strip ahead of the hero burns nothing.
func test_arson_a_canister_s_pool_4_m_across_4_every_quarter_and_8_a_second_3_s_after() -> bool:
	if not awaits_text("&\"module/arson/", "rules 3a: arson"):
		return true
	if not awaits_text("func throw_point", "rules 8ya-b.4: the canister"):
		return true
	await _setup(4708)
	var aim_at := HERO + Vector3(5.0, 0.0, 0.0)
	var places: Array = [aim_at, aim_at + Vector3(0.0, 0.0, 1.6), aim_at + Vector3(0.0, 0.0, 2.6), HERO + Vector3(2.0, 0.0, 0.0)]
	var creeps: Array = []
	for at: Vector3 in places:
		creeps.append(spawn(&"creep", at))
	await physics_frames(2)
	var landed := [Vector3.INF, -1.0]
	effects.throw_landed.connect(func(_kind: StringName, at: Vector3) -> void:
		landed[0] = at
		landed[1] = clock.now, CONNECT_ONE_SHOT)
	var cast_at := clock.now
	effects.cast(&"arson")
	while landed[1] < 0.0 and clock.now - cast_at < 2.0:
		await _hold(creeps, places, TICK)
	check(landed[1] > 0.0, "control: the canister landed")
	check_near(float(landed[1]) - cast_at, 0.5, "§8яб.4 the canister ~0.5 s in the air", 0.15)
	check(flat_distance(landed[0], aim_at) <= 0.3, "§8яб.4 it lands at the aim point: %s (aimed %s)" % [landed[0], aim_at])
	var first := hits_on(creeps[0])
	if not first.is_empty():
		check(float(first[0]["t"]) >= float(landed[1]) - TICK - 0.001, "§8яб.4 no fire before it lands: the first tick at %.3f, landed at %.3f" % [float(first[0]["t"]), float(landed[1])])
	await _hold(creeps, places, 3.95)
	check_near(damage_on(creeps[0]), 64.0, "§3a/§8яб.4 a creep in the pool all its 4 s takes 4 every 0.25 s - 64", 0.001)
	check(not hits_on(creeps[1]).is_empty(), "§8яб.4 1.6 m from its middle is in the pool (4 m across)")
	check(hits_on(creeps[2]).is_empty(), "§8яб.4 2.6 m from its middle is out of it")
	check(hits_on(creeps[3]).is_empty(), "§8яб.4 2 m ahead of the hero (3a's old strip) burns nothing")
	await _hold(creeps, places, 3.6)
	check_near(damage_on(creeps[0]), 64.0 + 24.0, "§3a R-33: who stood in the fire till it went burns 8 a second 3 s more (88)", 0.001)
	await finish()
	await _setup(4709)
	var leaving := spawn(&"creep", aim_at)
	await physics_frames(2)
	landed[1] = -1.0
	effects.throw_landed.connect(func(_kind: StringName, _at: Vector3) -> void: landed[1] = clock.now, CONNECT_ONE_SHOT)
	effects.cast(&"arson")
	cast_at = clock.now
	while landed[1] < 0.0 and clock.now - cast_at < 2.0:
		await _hold([leaving], [aim_at], TICK)
	await _hold([leaving], [aim_at], 1.0)
	# Out of the fire, far from it.
	var away := aim_at + Vector3(0.0, 0.0, 6.0)
	leaving.global_position = away
	var burnt := damage_on(leaving)
	check(burnt >= 16.0 and burnt <= 20.0, "§3a arson: 4 every 0.25 s from its landing, 1 s in the fire: %.1f" % burnt)
	await _hold([leaving], [away], 3.3)
	check_near(damage_on(leaving) - burnt, 24.0, "§3a who leaves the fire burns 8 a second 3 s more (24)", 0.001)
	var after := damage_on(leaving)
	await _hold([leaving], [away], 1.0)
	check_near(damage_on(leaving), after, "§3a and no more after the 3 s", 0.001)
	await finish()
	return true


func test_casing_absorbs_3_blows() -> bool:
	if not awaits_text("&\"module/casing/", "rules 3a: the casing"):
		return true
	await _setup(4709)
	spawn(&"creep", Vector3(10.0, 0.0, 6.0))
	effects.cast(&"casing")
	var hp := player.health.hp
	for i in 4:
		player.hurtbox.take_hit(HitInfo.make(20.0, HitInfo.KIND_AREA))
		await game_seconds(0.7)
	check_near(hp - player.health.hp, 20.0, "§3a the casing absorbs 3 blows; the fourth lands", 0.001)
	await finish()
	return true


# --- the lunge --------------------------------------------------------------------

func test_lunge_at_the_shooter_32_mps_untouchable_55_and_15_round() -> bool:
	if not awaits_text("&\"module/lunge/", "rules 3a: the lunge"):
		return true
	await _setup(4710)
	var line := _open_line(15.0)
	check(not line.is_empty(), "control: the room has 15 m of open floor")
	if line.is_empty():
		await finish()
		return true
	var start: Vector3 = line[0]
	var dir: Vector3 = line[1]
	var side := dir.cross(Vector3.UP)
	place_player(start)
	aim(dir)
	var crowd := spawn(&"creep", start + dir * 3.0)
	var shooter := spawn(&"shooter", start + dir * 13.0)
	var by := spawn(&"creep", start + dir * 13.0 + side * 1.5)
	await physics_frames(2)
	effects.cast(&"lunge")
	var cast_at := clock.now
	var arrived := -1.0
	var touched := false
	await physics_frames(1)
	while clock.now - cast_at < 1.5 and arrived < 0.0:
		if player.hurtbox.take_hit(HitInfo.make(1.0, HitInfo.KIND_AREA)):
			touched = true
		await physics_frames(1)
		if not hits_on(shooter).is_empty():
			arrived = clock.now
	check(arrived > 0.0, "§3a the lunge reaches the shooter 13 m off past the creep in the way")
	if arrived > 0.0:
		check_near(flat_distance(player.global_position, start) / (arrived - cast_at), 32.0, "§3a at about 32 m/s", 6.0)
	check(not touched, "§3a untouchable in flight")
	# R-32: 55 to any target, «(стрелок 40, хилер 35)» is their health (Q-16 fixed
	# in 9281b53).
	var blow: float = hits_on(shooter)[0]["amount"] if not hits_on(shooter).is_empty() else 0.0
	check_near(blow, 55.0, "§3a (R-32) the lunge strikes the shooter 55", 0.001)
	var round_hits := hits_on(by)
	check(round_hits.size() == 1 and is_equal_approx(round_hits[0]["amount"], 15.0), "§3a 15 to a creep 1.5 m from the target")
	if round_hits.size() == 1:
		check_near(round_hits[0]["knockback"], 10.0, "§3a and a push of 10 m/s")
	check(hits_on(crowd).is_empty(), "§3a the creep it flew past is not hit")
	await finish()
	return true


## No shooter or healer: the nearest enemy in a cone of 60° within 10 m, 55.
func test_lunge_at_a_creep_in_the_cone_55() -> bool:
	if not awaits_text("&\"module/lunge/", "rules 3a: the lunge at a creep"):
		return true
	await _setup(4715)
	var line := _open_line(11.0)
	check(not line.is_empty(), "control: the room has 11 m of open floor")
	if line.is_empty():
		await finish()
		return true
	var start: Vector3 = line[0]
	var dir: Vector3 = line[1]
	var side := dir.cross(Vector3.UP)
	place_player(start)
	aim(dir)
	var target := spawn(&"creep", start + dir * 8.0 + side * 1.5)
	var off_cone := spawn(&"creep", start + dir * 3.0 + side * 3.0)
	var beyond := spawn(&"creep", start + dir * 10.8)
	await physics_frames(2)
	effects.cast(&"lunge")
	await game_seconds(1.0)
	var hits := hits_on(target)
	check(hits.size() >= 1 and is_equal_approx(hits[0]["amount"], 55.0), "§3a the nearest creep in the cone within 10 m (8 m, 11° off) takes 55: %s" % [hits.map(func(h: Dictionary) -> float: return h["amount"])])
	check(hits_on(off_cone).is_empty(), "§3a a creep 45° off the aim (out of the 60° cone) is not the target")
	check(damage_on(beyond) < 55.0, "§3a nor one 10.8 m off")
	await finish()
	return true


## No target: 6 m along the aim, no blow; a wall stops it like the dash.
func test_lunge_without_a_target_6_m_and_a_wall_stops_it() -> bool:
	if not awaits_text("&\"module/lunge/", "rules 3a: the lunge without a target"):
		return true
	await _setup(4711)
	var line := _open_line(8.0)
	check(not line.is_empty(), "control: the room has 8 m of open floor")
	if line.is_empty():
		await finish()
		return true
	var start: Vector3 = line[0]
	var dir: Vector3 = line[1]
	place_player(start)
	aim(dir)
	# A live enemy behind him, out of the cone.
	var behind := spawn(&"creep", start - dir * 3.0)
	await physics_frames(2)
	effects.cast(&"lunge")
	await game_seconds(1.0)
	check_near(flat_distance(player.global_position, start), 6.0, "§3a no target: 6 m along the aim", 0.5)
	check(hits_on(behind).is_empty(), "§3a with no blow")
	await finish()
	# 3 m before a wall: it stops there, in the room.
	await _setup(4712)
	var bounds := arena.get_bounds()
	var wall_start := Vector3(bounds.end.x - 3.0, 0.0, start.z)
	for z in range(int(bounds.position.y) + 2, int(bounds.end.y) - 1):
		var at := Vector3(bounds.end.x - 3.0, 0.0, float(z))
		if _solid(at) and _no_wall(at, Vector3(bounds.end.x - 0.6, 0.0, float(z))):
			wall_start = at
			break
	place_player(wall_start)
	aim(Vector3.RIGHT)
	spawn(&"creep", wall_start + Vector3(-4.0, 0.0, 0.0))
	await physics_frames(2)
	effects.cast(&"lunge")
	await game_seconds(1.0)
	var at := player.global_position
	check(bounds.has_point(Vector2(at.x, at.z)), "§3a the wall stops the lunge: the hero is still in the room (%.2f, %.2f)" % [at.x, at.z])
	check(at.x - wall_start.x < 3.0 and at.x - wall_start.x > 1.5, "§3a he flew up to the wall: %.2f m of 3" % (at.x - wall_start.x))
	await finish()
	return true


## The gallery (room 1·3 of sets 2 and 3): rooms 1·1 and 1·2 cleared and walked
## through, its waves stopped and its enemies gone. False when it was not reached.
func _into_gallery(run_seed: int) -> bool:
	await start_main(run_seed, CALM.merged({
		&"level/waves_set": 3.0, &"level/rooms": 3.0, &"wave/spawn_telegraph": 0.0, &"shooter/rivet_damage": 0.0,
	}, true))
	no_hit_stop()
	for step in 2:
		if director.state == RunDirector.State.FIGHT:
			await clear_room(60.0)
		if director.state != RunDirector.State.CLEARED:
			return false
		var kind := Door.KIND_FIGHT if door_of(Door.KIND_FIGHT) != null else Door.KIND_NEXT
		if not await walk_through(kind):
			return false
	await physics_frames(2)
	await stage()
	for enemy in waves.get_enemies():
		kill(enemy)
	await physics_frames(3)
	return room_label() == "1·3"


## A blind lunge stops short of a pit (Q-17, rules 8847157) and the hero does not
## fall; a shooter beyond a pit is no target (no clear line). In the gallery.
func test_lunge_does_not_fall_over_a_pit_and_skips_a_target_beyond_it() -> bool:
	if not awaits_text("&\"module/lunge/", "rules 3a: the lunge over a pit"):
		return true
	var reached := await _into_gallery(4713)
	check(reached, "control: the run reached the gallery, 1·3")
	var line := _line_over_pit(6.0) if reached else []
	check(not line.is_empty(), "control: the gallery has a pit with solid floor on both sides 6 m apart")
	if line.is_empty():
		await finish()
		return true
	var start: Vector3 = line[0]
	var dir: Vector3 = line[1]
	place_player(start)
	aim(dir)
	await physics_frames(2)
	var hp := player.health.hp
	effects.cast(&"lunge")
	await game_seconds(1.0)
	check_near(player.health.hp, hp, "§3a the lunge flies over the pit: the hero did not fall (a fall costs 25)")
	# Q-17, closed by the rules (8847157): blind, up to 6 m, stopping short of a
	# wall or a pit - not over it.
	var to_pit := 6.0
	for point in _along(start, start + dir * 6.0):
		if not _solid(point, 0.0):
			to_pit = flat_distance(point, start)
			break
	var flown := flat_distance(player.global_position, start)
	check(flown < to_pit, "§3a (Q-17) the blind lunge stops short of the pit %.2f m ahead: flew %.2f m" % [to_pit, flown])
	check(_solid(player.global_position, 0.0), "§3a and stands on the floor, not over the pit")
	# Back at the start, a shooter beyond the pit, the aim away from it.
	place_player(start)
	aim(-dir)
	var shooter := spawn(&"shooter", start + dir * 6.0)
	await physics_frames(2)
	effects.cast(&"lunge")
	await game_seconds(1.0)
	check(hits_on(shooter).is_empty(), "§3a a shooter beyond a pit is no target")
	await finish()
	return true
