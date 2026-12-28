## Acceptance, rules §8у.15 (and the star by the walls, §8яц.2): the Brigade's «Маятник» (nowhere safe
## by the foreman but by a dash; safe past the chain's 11.5 m) and
## «Ножницы» (safe in the two quarters the blades leave, each shutting 25°+ off the last) in its real hall; the chain's
## hits counted (tag `brigade_chain`, §8у.14), the billets off; the form forced by next_override.
extends "res://tests/qa/qa_base.gd"

const PENDULUM := preload("res://enemies/brigade_pendulum.gd")
const CHAIN_TAG := &"brigade_chain"
const AT_IT := {
	&"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
	&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"t2boss/throw_from": 1000.0,
}
## §8у.15: the pendulum's chain 2.5 + 3 × 3 m, three passes of 150°.
const PENDULUM_END := 11.5
const PENDULUM_SIDE := 75.0
const PENDULUM_PASSES := 3
## §8у.15: the rod's workers this near its straight line; a tick's leap of its tip past a thing's corner a little more.
const STRAIGHT := 0.1
const TIP_STRAIGHT := 0.3
## The hero's stands off the foreman: along the wall, into the hall (0 - by the wall itself), the fewest hits there.
const STANDS: Array[Vector3] = [
	Vector3(0.0, 1.3, PENDULUM_PASSES), Vector3(0.0, 1.8, PENDULUM_PASSES), Vector3(0.0, 2.5, PENDULUM_PASSES),
	Vector3(-1.2, 0.0, 1), Vector3(1.2, 0.0, 1), Vector3(-1.8, 0.0, 1), Vector3(1.8, 0.0, 1), Vector3(-2.6, 0.0, 1), Vector3(2.6, 0.0, 1),
]
## The star's stands (the hall's space), the hero pressed to its long walls, its short ones, its corners.
const STAR_STANDS: Array[Vector3] = [
	Vector3(0.0, 0.0, 7.55), Vector3(3.0, 0.0, 7.55), Vector3(0.0, 0.0, -7.55), Vector3(-2.0, 0.0, -7.55),
	Vector3(-10.45, 0.0, 4.4), Vector3(10.45, 0.0, -4.0),
	Vector3(-10.45, 0.0, -7.45), Vector3(10.45, 0.0, 7.45), Vector3(-10.45, 0.0, 7.45), Vector3(10.45, 0.0, -7.45),
]
## The hero's middle this far off the wall he stands by (§8у.15: pressed flat to it he is out of the chain's reach).
const BY_WALL := 0.7
## The dash through the rod: begun with the rod's line this near him and coming.
const DASH_FROM := 1.2
## §8у.15: a new turn of the scissors 25° off the last at least.
const TURN_APART := 25.0
const OUT := 3.0


func _brigade() -> Brigade:
	for node in tree.get_nodes_in_group(Brigade.GROUP):
		if main.is_ancestor_of(node):
			return node as Brigade
	return null


## The Brigade's hall, the Brigade in and running; null without it.
func _to_it(run_seed: int) -> Brigade:
	MetaStore.reach_tier(2)
	await start_main(run_seed, AT_IT)
	no_hit_stop()
	var brigade: Brigade = null
	var until := clock.now + 6.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		brigade = _brigade()
	if brigade != null:
		brigade.set(&"held", false)
		await physics_frames(3)
	return brigade


## `form` next and now (its break cut); true once it gathers.
func _force(brigade: Brigade, form: Brigade.Form) -> bool:
	brigade.next_override = form
	brigade.end_break()
	var until := clock.now + 6.0
	while clock.now < until and not (brigade.form == form and not brigade.running):
		await physics_frames(1)
	return brigade.form == form


## The chain's hits on the hero since `from` (player_hits' index).
func _chain_hits(from: int) -> int:
	var count := 0
	for i in range(from, player_hits.size()):
		if player_hits[i].tag == CHAIN_TAG:
			count += 1
	return count


## The free floor point of the hall nearest `at` (the hero's body fits; no pit); `at` itself if free.
func _free_near(at: Vector3) -> Vector3:
	var best := at
	var best_d := INF
	for dx in range(-8, 9):
		for dz in range(-8, 9):
			var p := at + Vector3(dx * 0.25, 0.0, dz * 0.25)
			if not player.body_blocked_at(p) and not arena.over_pit(p, Player.BODY_RADIUS) and flat_distance(p, at) < best_d:
				best = p
				best_d = flat_distance(p, at)
	return best


## Runs `form` with the hero kept at `spot` (put back each frame until it runs - the gathering walks past him -
## then left alone) to its end; the chain's hits on him.
func _run_with_hero_at(brigade: Brigade, form: Brigade.Form, spot: Vector3) -> int:
	var from := player_hits.size()
	var until := clock.now + 8.0
	while clock.now < until and brigade.form == form and not brigade.running:
		place_player(spot)
		await physics_frames(1)
	check(brigade.running, "control: the formation runs")
	until = clock.now + 8.0
	while clock.now < until and brigade.form == form:
		await physics_frames(1)
	check(brigade.form != form, "control: the formation ended in 8 s")
	return _chain_hits(from)


# --- «Маятник» --------------------------------------------------------------------------------------------

## `form` run to its end with the hero standing at `spot` from its gathering on, walking back as he is thrown off it;
## the chain's hits on him.
func _stand_at(brigade: Brigade, form: Brigade.Form, spot: Vector3) -> int:
	var from := player_hits.size()
	var until := clock.now + 12.0
	place_player(spot)
	while clock.now < until and brigade.form == form:
		_walk_to(spot)
		await physics_frames(1)
	release_all()
	check(brigade.form != form, "control: the formation ended")
	return _chain_hits(from)


## §8у.15: the rod swings straight from the foreman's hands to its tip to both ends of its sweep, at either long wall:
## what stands by that wall (the gates, the machines) neither bends nor folds it; its tip alone may be drawn in, by the
## short walls.
func test_the_pendulum_swings_straight_to_its_ends() -> bool:
	var brigade := await _to_it(68523)
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	for north: bool in [true, false]:
		var wall := "north" if north else "south"
		var into := Vector3.BACK if north else Vector3.FORWARD
		place_player(arena.to_global(into * -2.0))
		await physics_frames(2)
		check(await _force(brigade, Brigade.Form.PENDULUM), "control: the pendulum gathers")
		# Out of its sweep: his body would stop its workers.
		place_player(_free_near(arena.to_global(into * 7.0)))
		var shape: PENDULUM = brigade.shapes[Brigade.Form.PENDULUM]
		var aside: Array[float] = [0.0, 0.0, 0.0, 0.0]
		var short: Array[float] = [0.0, 0.0, 0.0, 0.0]
		var ends := Vector2.ZERO
		while brigade.form == Brigade.Form.PENDULUM:
			await physics_frames(1)
			if not brigade.running or brigade.form != Brigade.Form.PENDULUM:
				continue
			var swing := rad_to_deg(shape.swing)
			ends = Vector2(minf(ends.x, swing), maxf(ends.y, swing))
			var along := PENDULUM.way(PENDULUM.angle_of(shape.inward) + shape.swing)
			for slot in PENDULUM.ROD.size():
				var off := flat(brigade.workers[PENDULUM.ROD[slot]].global_position - brigade.foreman().global_position)
				aside[slot] = maxf(aside[slot], absf(off.dot(along.cross(Vector3.UP))))
				short[slot] = maxf(short[slot], PENDULUM.reach_of(slot) - off.dot(along))
		check(ends.x < 1.0 - PENDULUM_SIDE and ends.y > PENDULUM_SIDE - 1.0, "§8у.15 the %s wall: 75° each side, %s" % [wall, ends])
		for slot in PENDULUM.ROD.size():
			var tip := slot == PENDULUM.ROD.size() - 1
			check(aside[slot] < (TIP_STRAIGHT if tip else STRAIGHT), "§8у.15 the %s wall: worker %d on the rod's straight line, %.2f m aside" % [wall, slot + 1, aside[slot]])
			check(tip or short[slot] < STRAIGHT, "§8у.15 the %s wall: worker %d at his full reach, %.2f m short" % [wall, slot + 1, short[slot]])
	await finish()
	return true


## §8у.15: the hero in reach of the foreman and standing is struck wherever he stands - each pass in the open, by the
## wall on either side of him (the north wall's gates on one) as the rod comes to that end.
func test_the_pendulum_leaves_no_stand_by_the_foreman() -> bool:
	var brigade := await _to_it(68521)
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	for north: bool in [true, false]:
		var into := Vector3.BACK if north else Vector3.FORWARD
		for spot in STANDS:
			place_player(arena.to_global(into * -2.0))
			await physics_frames(2)
			check(await _force(brigade, Brigade.Form.PENDULUM), "control: the pendulum gathers")
			var shape: PENDULUM = brigade.shapes[Brigade.Form.PENDULUM]
			var pivot := shape.pivot
			var at := pivot + Vector3(spot.x, 0.0, 0.0) + into * spot.y
			if is_zero_approx(spot.y):
				at.z = arena.to_global(into * -(arena.layout.size.y * 0.5 - BY_WALL)).z
			var hits := await _stand_at(brigade, Brigade.Form.PENDULUM, at)
			check(hits >= int(spot.z), "§8у.15 standing %.1f m off the foreman (%s): %d hits, at least %d" % [flat_distance(at, pivot), at, hits, spot.z])
	await finish()
	return true


## §8у.15: one dash a pass through the rod as it comes, from 2 m off the foreman and back there: not a hit.
func test_a_dash_a_pass_beats_the_pendulum_by_the_foreman() -> bool:
	var brigade := await _to_it(68522)
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	for phase: int in [2, 3]:
		brigade.phase = phase
		place_player(arena.to_global(Vector3(1.0, 0.0, -2.0)))
		await physics_frames(2)
		check(await _force(brigade, Brigade.Form.PENDULUM), "control: the pendulum gathers")
		var shape: PENDULUM = brigade.shapes[Brigade.Form.PENDULUM]
		var home := shape.pivot + shape.inward * 2.0
		var from := player_hits.size()
		var dashes := 0
		var last := 0.0
		while brigade.form == Brigade.Form.PENDULUM:
			if not brigade.running:
				place_player(home)
			else:
				var off := _off_the_rod(brigade)
				if absf(off) < DASH_FROM and absf(off) < absf(last) and signf(off) == signf(last):
					var rod := flat(brigade.workers[1].global_position - brigade.foreman().global_position).normalized()
					dashes += 1 if player.dash_toward(-rod.cross(Vector3.UP) * signf(off)) else 0
				last = off
				_walk_to(home)
			await physics_frames(1)
		release_all()
		check_eq(_chain_hits(from), 0, "§8у.15 phase %d: a dash a pass by the foreman, no hit" % phase)
		check_eq(dashes, PENDULUM_PASSES, "§8у.15 phase %d: one dash for each pass" % phase)
	await finish()
	return true


## How far (m, signed by the side) the hero is off the line from the foreman to the rod's first worker.
func _off_the_rod(brigade: Brigade) -> float:
	var foreman := brigade.foreman().global_position
	var rod := flat(brigade.workers[1].global_position - foreman).normalized()
	return flat(player.global_position - foreman).dot(rod.cross(Vector3.UP))


## The move keys held toward `at`, let go once there.
func _walk_to(at: Vector3) -> void:
	var to := flat(at - player.global_position)
	for action: StringName in MOVES:
		if to.length() > 0.2 and MOVES[action].dot(to.normalized()) > 0.38:
			hold(action)
		else:
			release(action)


## §8у.15 «Маятник»: in the real hall, two runs - the hero 13 m off the foreman inside the arc (past the chain's
## 11.5 m), and (control) the hero in the arc's middle 7 m out.
func test_the_pendulum_spares_past_its_end() -> bool:
	var cases := [["past the chain's end", PENDULUM_END + 1.5, false], ["control: in its arc", 7.0, true]]
	var seen := 0
	for n in cases.size():
		var brigade := await _to_it(68501 + n)
		check(brigade != null, "control: the Brigade in its hall")
		if brigade == null:
			await finish()
			return true
		place_player(_free_near(arena.to_global(Vector3.ZERO)))
		await physics_frames(2)
		check(await _force(brigade, Brigade.Form.PENDULUM), "control: the pendulum gathers")
		var shape: Node3D = brigade.shapes[Brigade.Form.PENDULUM]
		var pivot: Vector3 = shape.get(&"pivot")
		var inward: Vector3 = shape.get(&"inward")
		var label: String = cases[n][0]
		var out: float = cases[n][1]
		var spot := pivot + inward.normalized() * out
		# Past the end: the far point of the arc's middle may be beyond the hall - along the arc, 13 m off him
		# on free floor.
		if not _on_floor(spot):
			for degrees in [20.0, -20.0, 40.0, -40.0, 60.0, -60.0, 70.0, -70.0]:
				var tried := pivot + inward.normalized().rotated(Vector3.UP, deg_to_rad(degrees)) * out
				if _on_floor(tried):
					spot = tried
					break
		check(_on_floor(spot), "control: %s - free floor at %.1f m off the foreman: %s" % [label, out, spot])
		var hits := await _run_with_hero_at(brigade, Brigade.Form.PENDULUM, spot)
		var away := flat_distance(spot, pivot)
		if bool(cases[n][2]):
			check(hits >= 1, "§8у.15 control: the hero in the arc's middle %.1f m out is struck by the swinging chain (%d hits)" % [away, hits])
		else:
			check_eq(hits, 0, "§8у.15 safe past the chain's end (%.1f m off the foreman, the end at 11.5 m): no hit" % away)
		seen += 1
		await finish()
	check_eq(seen, 2, "control: two runs")
	return true


func _on_floor(at: Vector3) -> bool:
	var local := arena.to_local(at)
	var half: Vector2 = arena.layout.size * 0.5
	return absf(local.x) < half.x - 0.6 and absf(local.z) < half.y - 0.6 and not player.body_blocked_at(at) and not arena.over_pit(at, Player.BODY_RADIUS)


# --- the star ---------------------------------------------------------------------------------------------

## §8яц.2: the star comes at a hero standing by a wall or in a corner and strikes him there: a worker his body stops
## short of him strikes as his spoke does.
func test_the_star_leaves_no_stand_by_a_wall() -> bool:
	var brigade := await _to_it(68531)
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	for stand in STAR_STANDS:
		var at := arena.to_global(stand)
		place_player(at)
		await physics_frames(2)
		check(await _force(brigade, Brigade.Form.STAR), "control: the star gathers")
		var hits := await _stand_at(brigade, Brigade.Form.STAR, at)
		check(hits >= 1, "§8яц.2 standing by the wall at %s: %d hits" % [stand, hits])
	await finish()
	return true


## §8яц.2: a dash saves from the star by the wall as in the open: not a hit of the chain while he dashes, at the
## spokes that come at him.
func test_a_dash_by_the_wall_saves_from_the_star() -> bool:
	var brigade := await _to_it(68532)
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	var dashes := 0
	for stand: Vector3 in STAR_STANDS.slice(0, 4):
		var home := arena.to_global(stand)
		place_player(home)
		await physics_frames(2)
		check(await _force(brigade, Brigade.Form.STAR), "control: the star gathers")
		while brigade.form == Brigade.Form.STAR:
			var to := _nearest_tip(brigade)
			if brigade.running and to.length() < DASH_FROM + brigade.foreman().body_radius and player.dash_toward(Vector3(to.x, 0.0, 0.0).normalized()):
				dashes += 1
				var from := player_hits.size()
				while player.is_dashing():
					await physics_frames(1)
				check_eq(_chain_hits(from), 0, "§8яц.2 dashing by the wall at %s: no hit" % stand)
			_walk_to(home)
			await physics_frames(1)
		release_all()
	check(dashes >= 4, "control: he dashed at the spokes (%d)" % dashes)
	await finish()
	return true


## From the hero (flat) to the nearest worker at a spoke's end.
func _nearest_tip(brigade: Brigade) -> Vector3:
	var nearest := Vector3.INF
	for worker in brigade.workers:
		var to := flat(worker.global_position - player.global_position)
		if worker != brigade.foreman() and to.length() < nearest.length():
			nearest = to
	return nearest


# --- «Ножницы» --------------------------------------------------------------------------------------------

## §8у.15 «Ножницы»: in the real hall, four shuttings in a row, the hero put 3 m off the cross's middle as it
## gathers - in each of the two quarters the blades leave (135° and 315° from blade 0's opening turn: safe), in
## a swept quarter (20°: blade 0 passes there, control) and again in a left one; each shutting at a new turn,
## 25° off the one before at least.
func test_the_scissors_spare_the_triangles() -> bool:
	var brigade := await _to_it(68511)
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	var cases := [["a left quarter (135°)", 135.0, false], ["the opposite left quarter (315°)", 315.0, false], ["control: a swept quarter (20°)", 20.0, true], ["a left quarter again (135°)", 135.0, false]]
	var turns: Array[float] = []
	for case: Array in cases:
		place_player(_free_near(arena.to_global(Vector3.ZERO)))
		await physics_frames(2)
		check(await _force(brigade, Brigade.Form.SCISSORS), "control: the scissors gather (%s)" % case[0])
		var shape: Node3D = brigade.shapes[Brigade.Form.SCISSORS]
		var middle: Vector3 = shape.get(&"middle")
		var turn: float = shape.get(&"turn")
		turns.append(turn)
		var angle := turn + deg_to_rad(float(case[1]))
		var spot := middle + Vector3(cos(angle), 0.0, sin(angle)) * OUT
		if not _on_floor(spot):
			print("NOTE §8у.15 scissors: %s off the floor at %s, skipped" % [case[0], spot])
			brigade.next_override = Brigade.Form.BREAK
			await _run_with_hero_at(brigade, Brigade.Form.SCISSORS, player.global_position)
			continue
		var hits := await _run_with_hero_at(brigade, Brigade.Form.SCISSORS, spot)
		if bool(case[2]):
			check(hits >= 1, "§8у.15 %s 3 m out: struck by the shutting blade (%d hits)" % [case[0], hits])
		else:
			check_eq(hits, 0, "§8у.15 %s 3 m out - «треугольники, куда можно встать»: no hit of the blades" % case[0])
		# Let its break pass before the next.
		await game_seconds(0.2)
	for i in range(1, turns.size()):
		var apart := absf(wrapf(rad_to_deg(turns[i] - turns[i - 1]), -90.0, 90.0))
		check(apart >= TURN_APART - 0.5, "§8у.15 shutting %d at a new turn: %.1f° off the one before (25° at least)" % [i + 1, apart])
	brigade.next_override = Brigade.Form.BREAK
	await finish()
	return true
