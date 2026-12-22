## Acceptance, rules 7 «Громила задания 60», p. 2, 3 and 6 (task 60.1-60.2, 5f3718a3; the author on
## build task-59: «они часто стоят уперевшись в стену и что то там бьют непойми что, плюс скорее всего
## френдли файер их можно убрать, они мне вообще урона не наносят а своих бьют»). The real game on the
## drum's loop (qa_fight51), the brute at his size 1.2 (§8ж.4, the game's; qa_base pins the old
## acceptance's at 1):
## - p. 6 with §7.4 of 22.12 (no friendly fire of the enemies at all):
##   no enemy hurts its own - the brute's charge, the loader's ram and thrust, the kamikaze's blast;
## - p. 3: a charge only where its body (1.56 m wide) runs to the hero - up to his spot less its own
##   radius; with the eye-line clear past an inner corner its body would meet, no charge.
## Rules 7 «Громила задания 60.9» (ea0eb77f; the author: «неплохо бы громиле на первом этаже сделать
## какие нибудь свои уникальные атаки (хотя бы часть) например атаку по кругу, резкое сближение и атака
## рукой»; on the lead's plan «по громиле ок»):
## - p. 1: the attack by where the hero is - up close in front within its hands (1.6 m x 1.2, 60°) the
##   grab; up close behind or at its side (within 3 m x 1.2) the circle; from 3 to 6 m «Наскок»; further
##   the charge. Task 60.12 (ad8aabd1, R-103): in front past its hands and nearer than 3 m it steps in
##   and grabs - never the circle; head on from 3 m (inside the circle's 3.6 m too) «Наскок»;
## - p. 2, 3, 6: the circle (25, 3.2 m x 1.2) and «Наскок» never hurt its own;
## - p. 3: «Наскок» - its strip follows the hero 0.3 s of the 0.6 s windup and stands still; a jump of
##   4 m at most along it, then its hand: 20 and a push of 10 to the hero in the strip; a step aside
##   after the aim has stopped gets away; then it stands open 0.8 s.
extends "res://tests/qa/qa_fight51.gd"

## «Громила задания 60.9».
const GRAB := 1.6 * 1.2
const LEAP_WINDUP := 0.6
const LEAP_AIM := 0.3
const LEAP_LENGTH := 4.0
const LEAP_DAMAGE := 20.0
const LEAP_PUSH := 10.0
const LEAP_OPEN := 0.8
const SLAM_DAMAGE := 25.0

const LOADER := "res://enemies/loader.tscn"
const KAMIKAZE := "res://enemies/kamikaze.tscn"
## §8ж.4: the game's brute; «Громила задания 60», p. 3: his body 1.56 m wide.
const SIZE := {&"brute/scale": 1.2, &"elite/brute_scale": 1.15, &"t2/enemy_dmg": 1.0}
const BODY := 0.78
const FROM := 6.0
const LENGTH := 10.0
## The rooms of tier 1 with inner corners (rules p. 3).
const CORNERED: Array[StringName] = [&"corridor_l", &"corridor_t", &"corridor_kitchen"]


func _state_of(enemy: Enemy) -> int:
	return int(enemy.get(&"state"))


func _until_state(enemy: Enemy, wanted: int, limit: float) -> bool:
	var until := clock.now + limit
	while clock.now < until and is_instance_valid(enemy) and _state_of(enemy) != wanted:
		await physics_frames(1)
	return is_instance_valid(enemy) and _state_of(enemy) == wanted


## A creep standing at `at` that takes blows and stays (its hp 100000 by LOOP).
func _creep(at: Vector3) -> Enemy:
	return await _enemy(&"creep", at)


## The brute's charge through its own, the loader's ram and thrust, the kamikaze's blast: no enemy
## hurts its own (§7.4 of 22.12: no friendly fire of the enemies at all).
func test_no_enemy_hurts_its_own() -> bool:
	await _setup(60101, SIZE)
	await _to_open_room()
	var way := _open_way(9.5, 90)
	check(way != Vector3.ZERO, "control: 9.5 m of open floor from the centre")
	if way == Vector3.ZERO:
		await _done()
		return true
	# The brute's charge: 9 m off along the way, a creep 4 m before it on its path.
	var brute := await _enemy_of("res://enemies/brute.tscn", _centre + way * 9.0, true)
	var creep := await _creep(_centre + way * 5.0)
	place_player(_centre)
	check(await _until_state(brute, Brute.State.CHARGE_WINDUP, 3.0), "control: the brute hunches for its charge")
	check(await _until_state(brute, Brute.State.CHARGE, 2.0), "control: it charges")
	while is_instance_valid(brute) and _state_of(brute) == Brute.State.CHARGE:
		place_player(_centre)
		await physics_frames(1)
	var passed := flat(brute.global_position - _centre).dot(way) < 5.0 - 1.0
	check(passed, "control: it ran past the creep")
	check(hits_on(creep).is_empty(), "§7/60 p. 6: the brute's charge leaves its own on its path untouched: %s" % [hits_on(creep)])
	kill(brute)
	kill(creep)
	await game_seconds(0.5)
	# The loader's ram: 9 m off, a creep on its path.
	var loader := await _enemy_of(LOADER, _centre + way * 9.0, true)
	creep = await _creep(_centre + way * 5.0)
	place_player(_centre)
	check(await _until_state(loader, Brute.State.CHARGE, 4.0), "control: the loader rams")
	var until := clock.now + 2.0
	while clock.now < until and is_instance_valid(loader) and _state_of(loader) == Brute.State.CHARGE:
		place_player(_centre)
		await physics_frames(1)
	await physics_frames(2)
	check(hits_on(creep).is_empty(), "§7.4 (22.12): the loader's ram leaves its own on its path untouched: %s" % [hits_on(creep)])
	kill(loader)
	kill(creep)
	await game_seconds(0.5)
	# The loader's thrust: 4.5 m off (2.5-6 m); as it winds up, a creep 2 m before it in its strip.
	# The hero back at the centre (the ram pushed him), held there.
	for i in 60:
		place_player(_centre)
		await physics_frames(1)
	loader = await _enemy_of(LOADER, _centre + way * 4.5, true)
	place_player(_centre)
	var thrust := await _until_state(loader, Brute.State.PISTON, 6.0)
	check(thrust, "control: the loader thrusts its forks (its state %d, %.2f m off)" % [_state_of(loader), flat_distance(loader.global_position, _centre)])
	var forks := flat(_centre - loader.global_position).normalized()
	creep = await _creep(flat(loader.global_position) + forks * 2.0 + forks.cross(Vector3.UP) * 0.3)
	until = clock.now + 2.0
	while clock.now < until and is_instance_valid(loader) and _state_of(loader) == Brute.State.PISTON:
		place_player(_centre)
		await physics_frames(1)
	await physics_frames(2)
	check(hits_on(creep).is_empty(), "§7.4 (22.12): the loader's thrust leaves its own in its strip untouched: %s" % [hits_on(creep)])
	kill(loader)
	kill(creep)
	await game_seconds(0.5)
	await _kamikaze_spares_its_own(way)
	await _done()
	return true


## The kamikaze lit by the hero 2 m off `way`, a creep 1.5 m beside it: its blast leaves the creep untouched.
func _kamikaze_spares_its_own(way: Vector3) -> void:
	var kamikaze := await _enemy_of(KAMIKAZE, _centre + way * 2.0, true)
	var creep := await _creep(_centre + way * 2.0 + way.cross(Vector3.UP) * 1.5)
	var from := enemy_hits.size()
	var until := clock.now + 3.0
	var blew := false
	while clock.now < until and not blew:
		place_player(_centre)
		await physics_frames(1)
		blew = not is_instance_valid(kamikaze) or kamikaze.is_queued_for_deletion()
	await physics_frames(2)
	check(blew, "control: the kamikaze blew up")
	check(hits_on(creep, from).is_empty(), "§7.4 (22.12): the kamikaze's blast leaves its own untouched: %s" % [hits_on(creep, from)])
	kill(creep)


## [hero, brute] (world) in `room` for a charge's line of 7-10 m with the eye-line (1 m up) clear:
## `blocked` - its body (radius 0.78) stops at least 1 m short of the hero's spot less its radius;
## else it runs the whole way. [] for none.
func _line(blocked: bool) -> Array:
	var space := player.get_world_3d().direct_space_state
	var skip := Breakables.bodies(player)
	skip.append(player.get_rid())
	var body := SphereShape3D.new()
	body.radius = BODY
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.shape = body
	sweep.collision_mask = Layers.WORLD | Layers.RAIL
	sweep.exclude = skip
	var half := arena.layout.size * 0.5
	var x := -half.x + 1.0
	while x <= half.x - 1.0:
		var z := -half.y + 1.0
		while z <= half.y - 1.0:
			if arena.layout.is_free(Vector2(x, z), 0.7):
				var hero := arena.to_global(Vector3(x, 0.0, z))
				for degrees in range(0, 360, 10):
					var way := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(float(degrees)))
					for distance: float in [7.0, 8.5, 10.0]:
						var at := hero + way * distance
						var local := arena.to_local(at)
						if not arena.layout.is_free(Vector2(local.x, local.z), BODY + 0.15):
							continue
						var eye := PhysicsRayQueryParameters3D.create(at + Vector3.UP, hero + Vector3.UP, Layers.WORLD)
						eye.exclude = skip
						if not space.intersect_ray(eye).is_empty():
							continue
						var run := minf(distance, LENGTH)
						sweep.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, BODY + 0.05, at.z))
						sweep.motion = -way * run
						var share := space.cast_motion(sweep)
						var free := run * (float(share[0]) if share.size() > 0 else 1.0)
						if blocked and free < run - BODY - 1.0 and free > 0.3:
							return [hero, at]
						if not blocked and free >= run - 0.01:
							return [hero, at]
				z += 1.0
				continue
			z += 1.0
		x += 1.0
	return []


## p. 3: the hero past an inner corner - the eye-line clear, its body would meet the corner: the
## brute (standing) never hunches for a charge; with its body's way clear in the same room it does.
func test_no_charge_where_its_body_would_meet_a_corner() -> bool:
	var found := false
	for room: StringName in CORNERED:
		await _setup(60102, SIZE.merged({&"brute/speed": 0.0}, true))
		arena.build(RoomTemplates.make(room, false))
		await physics_frames(3)
		var line := _line(true)
		if line.is_empty():
			await _done()
			continue
		found = true
		var clear := _line(false)
		check(not clear.is_empty(), "control: %s has a line its body runs whole too" % room)
		for row: Array in [[line, false], [clear, true]]:
			var pair: Array = row[0]
			if pair.is_empty():
				continue
			var hero: Vector3 = pair[0]
			var at: Vector3 = pair[1]
			place_player(hero)
			var brute := await _enemy_of("res://enemies/brute.tscn", at, true)
			check_near(float(brute.get(&"body_radius")), BODY, "control: the brute's body 1.56 m wide", 0.01)
			var hunched := false
			for i in 120:
				place_player(hero)
				await physics_frames(1)
				hunched = hunched or _state_of(brute) == Brute.State.CHARGE_WINDUP
			var label := "%s, the hero %.1f m off at (%.1f, %.1f)" % [room, flat_distance(hero, at), hero.x, hero.z]
			if row[1]:
				check(hunched, "§7/60 p. 2: its body's way clear - it hunches for a charge (%s)" % label)
			else:
				check(not hunched, "§7/60 p. 3: the eye-line clear, its body would meet a corner - no charge (%s)" % label)
			kill(brute)
			await game_seconds(0.3)
		await _done()
		break
	check(found, "control: an inner corner of a clear eye-line and a blocked body found in %s" % [CORNERED])
	return true


## A standing brute (it cannot walk, so it never turns by walking) facing +way, past its spawn mark.
## Put back where it was asked for: the hero placed before it was spawned may have pushed it (its body
## came in under its spawn mark); the caller puts the hero where he stands after this.
func _standing(at: Vector3, way: Vector3) -> Brute:
	var brute := await _enemy_of("res://enemies/brute.tscn", at, true) as Brute
	brute.global_position = Vector3(at.x, 0.0, at.z)
	brute.clear_knockback()
	brute.face(way)
	return brute


static func _state_named(name: String) -> int:
	return int(Brute.State.get(name, -99))


## p. 1: the hero put round a standing brute facing east: what it winds up first. Task 60.12: head
## on past its hands (2.6 m) it walks in and grabs - the one row where it may walk; the circle there
## (the 60.9 reading this test held before) is red.
func test_its_attack_by_where_he_stands() -> bool:
	var names := {_state_named("GRAB_WINDUP"): "the grab", Brute.State.TELEGRAPH: "the circle", _state_named("LEAP_WINDUP"): "«Наскок»", Brute.State.CHARGE_WINDUP: "the charge", Brute.State.PISTON: "a piston", -1: "nothing"}
	# [where the hero stands from the brute (east its front), what it winds up, it may walk]
	var cases: Array[Array] = [
		[Vector3(1.5, 0.0, 0.0), "the grab", false], [Vector3(2.6, 0.0, 0.0), "the grab", true],
		[Vector3(-1.5, 0.0, 0.0), "the circle", false], [Vector3(0.0, 0.0, 1.8), "the circle", false],
		[Vector3(3.3, 0.0, 0.0), "«Наскок»", false], [Vector3(4.5, 0.0, 0.0), "«Наскок»", false],
		[Vector3(8.0, 0.0, 0.0), "the charge", false],
	]
	for row: Array in cases:
		var walks: bool = row[2]
		await _setup(60103, SIZE if walks else SIZE.merged({&"brute/speed": 0.0}, true))
		var way := _open_way(9.0, 90)
		var spot: Vector3 = _centre - way * 0.5
		var side := way.cross(Vector3.UP)
		var off: Vector3 = row[0]
		var hero := spot + way * off.x + side * off.z
		place_player(hero)
		var brute := await _standing(spot, way)
		place_player(hero)
		var seen := -1
		var how := ""
		for i in 120:
			await physics_frames(1)
			if names.has(_state_of(brute)) and _state_of(brute) != -1:
				seen = _state_of(brute)
				how = "%.2f m, %.0f° off its front" % [flat_distance(brute.global_position, player.global_position), rad_to_deg(brute.facing.angle_to(flat(player.global_position - brute.global_position)))]
				break
		check_eq(names.get(seen, str(seen)), row[1], "§7/60.9 p. 1, 60.12: the hero %.1f m ahead, %.1f m aside of the brute: %s (%s)" % [off.x, off.z, row[1], how])
		if walks and seen == _state_named("GRAB_WINDUP"):
			check(flat_distance(brute.global_position, player.global_position) <= GRAB + 0.05, "60.12: it stepped in to its hands' reach (%s)" % how)
		await _done()
	return true


## p. 2, 6: the circle (the hero behind it) and «Наскок» (4.5 m in front) spare its own in their zones.
func test_its_circle_and_its_leap_spare_its_own() -> bool:
	for leap: bool in [false, true]:
		await _setup(60104, SIZE.merged({&"brute/speed": 0.0, &"brute/damage": SLAM_DAMAGE}, true))
		var way := _open_way(6.0, 90)
		var side := way.cross(Vector3.UP)
		var spot: Vector3 = _centre
		var hero: Vector3 = spot + (way * 4.5 if leap else -way * 1.5)
		place_player(hero)
		var brute := await _standing(spot, way)
		place_player(hero)
		var creep := await _creep(spot + (way * 2.0 + side * 0.3 if leap else side * 2.0))
		var hp := player.health.hp
		var wanted := _state_named("LEAP_WINDUP") if leap else Brute.State.TELEGRAPH
		check(await _until_state(brute, wanted, 1.5), "control: it winds up %s" % ("«Наскок»" if leap else "the circle"))
		var until := clock.now + 2.0
		while clock.now < until and player.health.hp >= hp - 0.001:
			place_player(hero)
			await physics_frames(1)
		await physics_frames(2)
		check_near(hp - player.health.hp, LEAP_DAMAGE if leap else SLAM_DAMAGE, "§7/60.9 control: the hero in its zone takes %s" % ("20" if leap else "25"), 0.001)
		check(hits_on(creep).is_empty(), "§7/60.9 p. 6: its own in the zone of %s untouched: %s" % ["«Наскок»" if leap else "the circle", hits_on(creep)])
		await _done()
	return true


## p. 3: «Наскок» from 4.5 m - the hero walking across its strip the first 0.3 s (2.5 m/s), then
## standing: its strip followed him to there and stood; the jump along it, at most 4 m; his 20 and a
## push of 10; the brute open 0.8 s. Again, the hero stepping 1.6 m aside at 0.4 s: not hit.
func test_its_leap_follows_0_3_s_then_stands() -> bool:
	for step_aside: bool in [false, true]:
		await _setup(60105 + int(step_aside), SIZE.merged({&"brute/speed": 0.0}, true))
		await _to_open_room()
		var way := _open_way(6.0, 90)
		var side := way.cross(Vector3.UP)
		var spot: Vector3 = _centre
		var hero: Vector3 = spot + way * 4.5
		place_player(hero)
		var brute := await _standing(spot, way)
		place_player(hero)
		check(await _until_state(brute, _state_named("LEAP_WINDUP"), 1.5), "control: it winds up «Наскок»")
		var began := clock.now
		var from := flat(brute.global_position)
		var at_start := flat(hero - from).normalized()
		var hp := player.health.hp
		var hits := player_hits.size()
		var stood := hero
		while _state_of(brute) == _state_named("LEAP_WINDUP") and clock.now - began < 1.5:
			var t := clock.now - began
			if t < LEAP_AIM:
				stood = hero + side * 2.5 * t
			elif step_aside and t >= LEAP_AIM + 0.1:
				stood = hero + side * (2.5 * LEAP_AIM + 1.6)
			place_player(stood)
			await physics_frames(1)
		var windup := clock.now - began
		var aimed := flat(hero + side * 2.5 * LEAP_AIM - from).normalized()
		while _state_of(brute) == _state_named("LEAP") and clock.now - began < 2.5:
			place_player(stood)
			await physics_frames(1)
		var landed := clock.now
		await physics_frames(2)
		var jump := flat(brute.global_position) - from
		var label := "a step aside" if step_aside else "standing"
		check_near(windup, LEAP_WINDUP, "§7/60.9 p. 3: its windup 0.6 s (%s)" % label, 2.0 * TICK)
		check(rad_to_deg(at_start.angle_to(aimed)) > 4.0, "control: he walked off its first line: %.1f°" % rad_to_deg(at_start.angle_to(aimed)))
		check(rad_to_deg(jump.angle_to(aimed)) < 2.0, "§7/60.9 p. 3: the jump along the strip as it stood at 0.3 s: %.1f° off it" % rad_to_deg(jump.angle_to(aimed)))
		check(jump.length() <= LEAP_LENGTH + 0.05 and jump.length() > 1.0, "§7/60.9 p. 3: a jump of 4 m at most: %.2f m" % jump.length())
		if step_aside:
			check_near(player.health.hp, hp, "§7/60.9 p. 3: the hero who stepped aside after the aim stood is not hit")
		else:
			check_near(hp - player.health.hp, LEAP_DAMAGE, "§7/60.9 p. 3: the hero in its strip takes 20", 0.001)
			if player_hits.size() > hits:
				check_near(player_hits[hits].knockback, LEAP_PUSH, "§7/60.9 p. 3: pushed at 10 m/s")
		var open_from := landed
		while _state_of(brute) == Brute.State.JAMMED and clock.now - open_from < 2.0:
			await physics_frames(1)
		check_near(clock.now - open_from, LEAP_OPEN, "§7/60.9 p. 3: then it stands open 0.8 s (%s)" % label, 3.0 * TICK)
		await _done()
	return true


## Task 60.11 (0e7b4059; the author on the code's poses: «ясен хуй нам нужна анимация», on the sheet of
## mixes: «4»): «Наскок» plays the author's mix - one clip through its windup, its jump and its open
## stand, going on (its position grows), never a code pose there; after the stand, his own movement.
func test_its_leap_is_the_author_s_clip() -> bool:
	await _setup(60107, SIZE.merged({&"brute/speed": 0.0}, true))
	var way := _open_way(6.0, 90)
	var brute := await _standing(_centre, way)
	place_player(_centre + way * 4.5)
	var look: CharacterVisual = null
	for node in brute.find_children("*", "", true, false):
		if node is CharacterVisual:
			look = node
	check(look != null and look.has_model(), "control: the brute's model")
	if look == null or not look.has_model():
		await _done()
		return true
	var phases := {_state_named("LEAP_WINDUP"): "the windup", _state_named("LEAP"): "the jump", Brute.State.JAMMED: "the open stand"}
	var seen := {}
	var after := -1
	var clip := ""
	var until := clock.now + 4.0
	while clock.now < until and after < 20:
		await physics_frames(1)
		var state := _state_of(brute)
		var action := look.current_action()
		if phases.has(state):
			if clip.is_empty():
				clip = action
			var row: Array = seen.get(state, [])
			row.append([action, look.animation_player.current_animation_position])
			seen[state] = row
		elif not seen.is_empty():
			after += 1
			if after == 20:
				check(action != clip, "§60.11 after its open stand he moves on his own: «%s»" % action)
	check(clip.contains("leap"), "§60.11 «Наскок» plays its clip: «%s»" % clip)
	var last := -1.0
	for state: int in phases:
		var rows: Array = seen.get(state, [])
		check(rows.size() >= 3, "control: %s seen (%d ticks)" % [phases[state], rows.size()])
		# Its last tick may be the clip's end (its stance back): all but the last.
		var through := rows.slice(0, maxi(rows.size() - 1, 1))
		check(through.all(func(r: Array) -> bool: return r[0] == clip), "§60.11 %s is the clip all through: %s" % [phases[state], rows.map(func(r: Array) -> String: return r[0])])
		if rows.size() >= 3:
			var top := 0.0
			for r: Array in rows:
				top = maxf(top, float(r[1]))
			check(top > float(rows[0][1]), "§60.11 %s: the clip goes on (%.2f -> %.2f)" % [phases[state], float(rows[0][1]), top])
			check(float(rows[0][1]) >= last - 0.01, "§60.11 %s takes the clip on from where the part before ended (%.2f after %.2f)" % [phases[state], float(rows[0][1]), last])
			last = top
	await _done()
	return true


func _done() -> void:
	await finish()
