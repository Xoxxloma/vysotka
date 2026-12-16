## Acceptance, rules §8у.15 (task 68.5, `[АВТОР]` 16.12: «возьми маятник и ножницы и добавь обе, а там
## посмотрим»): the Brigade's «Маятник» and «Ножницы» in its real hall (res://main.tscn, tier 2's boss room, the
## real hero and his hurtbox), their safe places:
##   - «Маятник»: the foreman at the middle of the long wall nearer the hero, the chain out 11.5 m swinging 150°;
##     safe - by the foreman himself (his circle ~1.8 m: the first piece, 2.5 m, slack, «у бригадира цепь не
##     бьёт»), farther than the chain's end; control - a hero in the middle of its arc 7 m out is struck;
##   - «Ножницы»: the foreman on the hero's spot, two blades of 6 m crosswise shutting 90° → 10°, each turning half;
##     two opposite quarters swept, the two the blades leave («треугольники, куда можно встать») safe - the hero
##     3 m out in either of them is never struck, a hero 3 m out in a swept quarter is; each time a new turn to
##     the hall, 25° off the last at least.
## The hits counted are the chain's (HitInfo.tag `brigade_chain`, §8у.14: its own attack in the record); the
## billets off (`t2boss/throw_from` 1000) - one subject. The formation is forced by the Brigade's test hook
## (next_override), as its developer's tests force it; its gathering, its telegraph and its run are the game's.
extends "res://tests/qa/qa_base.gd"

const CHAIN_TAG := &"brigade_chain"
const AT_IT := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
	&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"t2boss/throw_from": 1000.0,
}
## §8у.15: the pendulum's chain 2.5 + 3 × 3 m; the foreman's circle ~1.8 m; the arc 150°.
const PENDULUM_END := 11.5
const FOREMAN_CIRCLE := 1.8
const PENDULUM_ARC := 150.0
## §8у.15: the scissors' blade 6 m; the angle 90° → 10°; a new turn 25° off the last at least.
const SCISSORS_ARM := 6.0
const SCISSORS_FROM := 90.0
const SCISSORS_TO := 10.0
const TURN_APART := 25.0
const OUT := 3.0


func _brigade() -> Brigade:
	for node in tree.get_nodes_in_group(&"brigades"):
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
	brigade.set(&"_left", 0.0)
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

## §8у.15 «Маятник»: in the real hall, three runs - the hero 1.2 m off the foreman (into the hall), the hero
## 13 m off him inside the arc (past the chain's 11.5 m), and (control) the hero in the arc's middle 7 m out.
func test_the_pendulum_spares_the_foreman_s_circle_and_past_its_end() -> bool:
	var cases := [["by the foreman", 1.2, false], ["past the chain's end", PENDULUM_END + 1.5, false], ["control: in its arc", 7.0, true]]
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
		# on free floor (the arc spans 150°: 75° each side of inward).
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
		elif out < FOREMAN_CIRCLE:
			check_eq(hits, 0, "§8у.15 safe by the foreman (%.1f m off him, his circle ~1.8 m): no hit of the chain" % away)
		else:
			check_eq(hits, 0, "§8у.15 safe past the chain's end (%.1f m off the foreman, the end at 11.5 m): no hit" % away)
		seen += 1
		await finish()
	check_eq(seen, 3, "control: three runs")
	return true


func _on_floor(at: Vector3) -> bool:
	var local := arena.to_local(at)
	var half: Vector2 = arena.layout.size * 0.5
	return absf(local.x) < half.x - 0.6 and absf(local.z) < half.y - 0.6 and not player.body_blocked_at(at) and not arena.over_pit(at, Player.BODY_RADIUS)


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
