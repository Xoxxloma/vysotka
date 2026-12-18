## Acceptance, rules §8яц.1 (task 59, the author on build task-58: «почти нет окон … будто бы нужно пару секунд
## окно … потом перегрев 2-3 секунды / ты можешь их бить и в кольце если грамотно уйдешь но и в перегреве»; «от 2
## до 5 атак потом перегрев»; on the critic's options «2 / 3 / 4 по фазе, в „досрочно“ +1»). Code b7ccf088,
## cf1a190e (its look), 032683f6 (its lines).
## - The Brigade in its hall of tier 2 through the director, phase 1: after its series' N formations the overheat in
##   place of the phase's break; the count from nought after it - the next one after its own N.
##   Task 78.6 (the author on task-77: «у бригады перегрев после каждой атаки»; 78.4 «делай везде какой то ренж»): N
##   a range by the seed - 3-6 in phase 1 (was 2), the overheat 4 s (was 2.5) and x1.5 (was x1.25), the break between
##   formations the gather's 0.3 s (was 1 s); a regroup on a hero out of the ring is not counted.
## - As it begins the foreman says one of his lines BOSS2_OVERHEAT_<N> (032683f6).
## - Under «ПЛАН N %» marks - task 78.6: the phase's least N (3 in phase 1), lit as formations end, white (the HUD's
##   text) - no signal colour.
## - In it the workers stand, no bottle is thrown at a hero 6 m and more off, the chain bites nobody.
## - In it the hero walks up to a worker (real move keys) and punches him (the real punch key): the bar takes
##   the punch x1.5.
## The code by name: Brigade (group brigades) signals formation_started, break_started, overheat_started, threw;
## its workers, health (the bar), held; the HUD's plan bar and its OverheatMarks (ColorRect children).
extends "res://tests/qa/qa_base.gd"

## §8яц.1: the overheat's seconds, formations before it in phase 1, its damage; the phase-1 break.
const OVERHEAT_SEC := 4.0
const AFTER_1 := 3
const MOST_1 := 6
const TAKES := 1.5
const BREAK_1 := 0.3
## «рабочие стоят»: none of them moves more than this over the overheat before its last 0.5 s (they straighten).
const STILL := 0.15
## Task 78.6: a formation torn by two stunned - its short window.
const TORN_SEC := 1.5
const WAKE := 0.5
const THROW_FROM := 4.0
const AT_IT := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
	&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
}

## What the Brigade did, by its signals: [time, what, seconds or form].
var _seen: Array = []


func test_after_2_formations_the_overheat_and_in_it_the_workers_are_hit() -> bool:
	var brigade := await _to_it(59101)
	check(brigade != null, "control: the Brigade in its hall")
	if brigade == null:
		await finish()
		return true
	_seen = []
	brigade.connect(&"formation_started", _on_formation)
	brigade.connect(&"break_started", _on_break)
	brigade.connect(&"overheat_started", _on_overheat)
	brigade.connect(&"threw", _on_threw)
	brigade.connect(&"line_said", _on_line)
	var points := _free_points()
	place_player(arena.to_global(_farthest(points, brigade)))
	brigade.set(&"held", false)
	# The first overheat: the hero far off, moved to the farthest free floor every 3 s.
	var next_move := clock.now + 3.0
	var marks_before := Vector2i(-1, -1)
	var until := clock.now + 45.0
	while clock.now < until and _overheats().is_empty():
		await physics_frames(1)
		_unhurt()
		if clock.now >= next_move:
			place_player(arena.to_global(_farthest(points, brigade)))
			next_move = clock.now + 3.0
		var heat := brigade.get(&"overheat") as Node
		if int(heat.get(&"done")) == AFTER_1 - 1 and not bool(heat.get(&"active")) and int(brigade.get(&"form")) != int(Brigade.Form.BREAK):
			marks_before = _marks()
	var first := _overheats()
	check(not first.is_empty(), "control: an overheat within 45 s")
	if first.is_empty():
		await finish()
		return true
	_check_first(brigade, first, marks_before)
	# In it: the hero 6 m and more off all - no bottle; the workers stand.
	place_player(arena.to_global(_farthest(points, brigade)))
	var started := float(first[0][0])
	var places := _places(brigade)
	var moved := 0.0
	while clock.now < started + OVERHEAT_SEC - WAKE - 2.0 * TICK:
		await physics_frames(1)
		_unhurt()
		var now := _places(brigade)
		for n in mini(now.size(), places.size()):
			moved = maxf(moved, flat_distance(now[n], places[n]))
	check(_nearest(brigade) >= THROW_FROM + 1.0, "control: the hero %.1f m off its nearest worker" % _nearest(brigade))
	check(moved <= STILL, "§8яц.1 in the overheat the workers stand: the most one moved %.2f m" % moved)
	until = clock.now + 3.0
	var formed := _formations().size()
	while clock.now < until and _formations().size() <= formed:
		await physics_frames(1)
		_unhurt()
	check_eq(_throws_within(started, OVERHEAT_SEC), 0, "§8яц.1 no bottle in the overheat at a hero 6 m off")
	var next := _formations().filter(func(t: float) -> bool: return t > started)
	check(not next.is_empty(), "control: its next formation")
	if not next.is_empty():
		check_near(float(next[0]) - started, OVERHEAT_SEC, "78.6 the overheat 4 s, then the next formation", 0.1)
	# The second overheat: its own N formations after the first (the count from nought).
	until = clock.now + 45.0
	while clock.now < until and _overheats().size() < 2:
		await physics_frames(1)
		_unhurt()
		if clock.now >= next_move:
			place_player(arena.to_global(_farthest(points, brigade)))
			next_move = clock.now + 3.0
	var both := _overheats()
	check(both.size() >= 2, "control: a second overheat")
	if both.size() < 2:
		await finish()
		return true
	_check_second(brigade, both)
	await _punch_in_it(brigade, float(both[1][0]))
	await finish()
	return true


## Task 78.6: the first overheat (`first`, its row) after its series' N formations (the regroups not counted), N in
## phase 1's range, 4 s; the marks `marks_before` the phase's least, two lit while the 3rd formation ran; white; the line.
func _check_first(brigade: Node, first: Array, marks_before: Vector2i) -> void:
	var lengths: Array = (brigade.get(&"overheat") as Node).call(&"record")["lengths"]
	var counted := _formations_before(float(first[0][0])) - int(first[0][3])
	check(not lengths.is_empty() and counted == int(lengths[0]), "78.6 phase 1: the overheat after its series' N formations, regroups not counted: %d, N %s" % [counted, lengths])
	check(counted >= AFTER_1 and counted <= MOST_1, "78.6 phase 1's series 3-6: %d" % counted)
	check_near(float(first[0][2]), OVERHEAT_SEC, "78.6 its seconds 4", 0.01)
	check_eq(marks_before, Vector2i(AFTER_1, AFTER_1 - 1), "78.6 under «ПЛАН» the phase's least 3 marks, two lit while the 3rd formation runs")
	_check_marks_white()
	_check_line_at(float(first[0][0]))


## Task 78.6: the second overheat (`both`, the two rows) its own N formations after the first; between them only
## the gather's breaks (a torn one's window aside).
func _check_second(brigade: Node, both: Array) -> void:
	var lengths: Array = (brigade.get(&"overheat") as Node).call(&"record")["lengths"]
	var second := _formations_before(float(both[1][0])) - _formations_before(float(both[0][0])) - (int(both[1][3]) - int(both[0][3]))
	check(lengths.size() >= 2 and second == int(lengths[1]), "78.6 the count from nought: the next overheat its own N formations later: %d, N %s" % [second, lengths])
	for row: Array in _breaks():
		var after_first := float(row[0]) > float(both[0][0]) + 0.01 and float(row[0]) < float(both[1][0]) - 0.01
		if after_first and absf(float(row[2]) - TORN_SEC) > 0.01:
			check_near(float(row[2]), BREAK_1, "78.6 between the two only the gather's 0.3 s", 0.01)


## In the overheat begun at `started`: the hero 3 m off the nearest worker walks to him on the move keys and
## punches him; the bar takes the punch x1.5; nothing of the Brigade bites him in it.
func _punch_in_it(brigade: Node, started: float) -> void:
	player.health.invulnerable = false
	var worker := _nearest_worker(brigade)
	var from: Vector3 = flat(worker.global_position)
	var away := flat(player.global_position) - from
	away = away.normalized() if away.length() > 0.1 else Vector3.BACK
	place_player(from + away * 3.0)
	await physics_frames(2)
	var hurt_from := player_hits.size()
	# The two move keys of the way to him (a diagonal), held till 1.6 m or 1 s.
	var way := from - flat(player.global_position)
	var keys: Array[StringName] = [move_action(Vector3(way.x, 0.0, 0.0)), move_action(Vector3(0.0, 0.0, way.z))]
	for key in keys:
		hold(key)
	var until := clock.now + 1.0
	while clock.now < until and flat_distance(player.global_position, worker.global_position) > 1.6:
		await physics_frames(1)
	for key in keys:
		release(key)
	check(flat_distance(player.global_position, worker.global_position) <= 2.4, "control: he walked up to the worker: %.2f m" % flat_distance(player.global_position, worker.global_position))
	check(bool(brigade.get(&"overheat").get(&"active")), "control: still the overheat when he punches (%.2f s in)" % (clock.now - started))
	aim_at(worker.global_position)
	var bar := (brigade.get(&"health") as Health).hp
	var hits_from := enemy_hits.size()
	await tap(&"punch")
	await physics_frames(12)
	var landed := hits_on(worker, hits_from)
	check(not landed.is_empty(), "§8яц.1 his punch lands on the worker in the overheat")
	if not landed.is_empty():
		var amount := float(landed[0]["amount"])
		check_near(bar - (brigade.get(&"health") as Health).hp, amount * TAKES, "78.6 the bar takes his punch %.1f x1.5" % amount, 0.01)
	while clock.now < started + OVERHEAT_SEC - 2.0 * TICK:
		await physics_frames(1)
	var bitten := 0
	for n in range(hurt_from, player_hits.size()):
		if player_hits[n].tag != FirePuddle.FIRE_TAG:
			bitten += 1
	check_eq(bitten, 0, "§8яц.1 in the overheat by a worker the chain bites nobody (a fire left of a bottle aside)")


## The hero untouched (no bottle lands on him): no hit fills the plan to «досрочно» (§8у.4, +10 a hit), which
## adds a formation to the count (§8яц.1, +1) - that rule is held by test_qa_brigade31's breaks.
func _unhurt() -> void:
	player.health.invulnerable = true


## The marks lit in a white of the HUD's text: no red, no teal.
func _check_marks_white() -> void:
	var hud := tree.get_first_node_in_group(GameHud.GROUP) as GameHud
	var bar := hud.get_plan_bar() if hud != null else null
	var marks := bar.get_parent().get_node_or_null(^"OverheatMarks") if bar != null else null
	check(marks != null and (marks as Control).is_visible_in_tree(), "§8яц.1 the marks under «ПЛАН» seen in the overheat")
	if marks == null:
		return
	var lit := 0
	for mark in marks.get_children():
		var colour := (mark as ColorRect).color
		if colour.a > 0.5:
			lit += 1
			check(colour.s <= 0.2 and colour.v >= 0.8, "§8яц.1 a lit mark white, no signal colour: %s" % colour)
	check_eq(lit, AFTER_1, "§8яц.1 in the overheat all its marks lit")


func _on_formation(form: int) -> void:
	_seen.append([clock.now, "form", form])


func _on_break(seconds: float) -> void:
	_seen.append([clock.now, "break", seconds])


func _on_overheat(seconds: float) -> void:
	var brigade := _brigade()
	# Task 78.6: the regroups so far (not counted in a series) with it.
	var series: Node = brigade.get(&"series") if brigade != null else null
	_seen.append([clock.now, "overheat", seconds, int(series.get(&"regrouped")) if series != null else 0])
	if brigade != null:
		print("NOTE §8яц.1 an overheat at %.2f s: phase %d, hurry %.2f, need %d" % [clock.now, int(brigade.get(&"phase")), float(brigade.get(&"hurry")), int(brigade.get(&"overheat").call(&"need"))])


func _on_line(text: String) -> void:
	_seen.append([clock.now, "line", text])


## A line of the foreman's BOSS2_OVERHEAT_<N> said as the overheat began at `at`.
func _check_line_at(at: float) -> void:
	var said := _rows("line").filter(func(row: Array) -> bool: return absf(float(row[0]) - at) <= 2.0 * TICK)
	check(not said.is_empty() and _overheat_lines().has(String(said[-1][2])), "§8яц.1 the foreman says a line BOSS2_OVERHEAT_<N> as it begins: %s" % [said])


## The foreman's overheat lines (the scriptwriter's BOSS2_OVERHEAT_1, _2 … in the table of strings).
static func _overheat_lines() -> Array[String]:
	var out: Array[String] = []
	for n in range(1, 20):
		var key := "BOSS2_OVERHEAT_%d" % n
		if Strings.of(StringName(key)) != key:
			out.append(Strings.of(StringName(key)))
	return out


func _on_threw(_billet: Node) -> void:
	_seen.append([clock.now, "threw", 0.0])


func _rows(what: String) -> Array:
	return _seen.filter(func(row: Array) -> bool: return row[1] == what)


func _overheats() -> Array:
	return _rows("overheat")


## The breaks that are not the overheat (an overheat comes with its own break_started in the same frame).
func _breaks() -> Array:
	var heats := _overheats().map(func(row: Array) -> float: return float(row[0]))
	return _rows("break").filter(func(row: Array) -> bool: return not heats.has(float(row[0])))


func _formations() -> Array:
	return _rows("form").map(func(row: Array) -> float: return float(row[0]))


func _formations_before(at: float) -> int:
	return _formations().filter(func(t: float) -> bool: return t < at).size()


func _throws_within(from: float, seconds: float) -> int:
	return _rows("threw").filter(func(row: Array) -> bool: return float(row[0]) >= from and float(row[0]) <= from + seconds).size()


## The marks under the plan now: [how many, how many lit].
func _marks() -> Vector2i:
	var hud := tree.get_first_node_in_group(GameHud.GROUP) as GameHud
	var bar := hud.get_plan_bar() if hud != null else null
	var marks := bar.get_parent().get_node_or_null(^"OverheatMarks") if bar != null else null
	if marks == null:
		return Vector2i(-1, -1)
	var lit := 0
	for mark in marks.get_children():
		if (mark as ColorRect).color.a > 0.5:
			lit += 1
	return Vector2i(marks.get_child_count(), lit)


func _brigade() -> Node:
	for node in tree.get_nodes_in_group(&"brigades"):
		if main.is_ancestor_of(node):
			return node
	return null


## The Brigade's hall of tier 2, the Brigade in and held; null without it (as test_qa_brigade31).
func _to_it(run_seed: int) -> Node:
	MetaStore.reach_tier(2)
	await start_main(run_seed, AT_IT)
	no_hit_stop()
	player.health.invulnerable = true
	var brigade: Node = null
	var until := clock.now + 6.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		brigade = _brigade()
	if brigade != null:
		brigade.set(&"held", true)
		await physics_frames(3)
	return brigade


func _places(brigade: Node) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for worker: Variant in brigade.get(&"workers"):
		if is_instance_valid(worker):
			out.append((worker as Node3D).global_position)
	return out


func _nearest_worker(brigade: Node) -> Node3D:
	var best: Node3D = null
	for worker: Variant in brigade.get(&"workers"):
		if is_instance_valid(worker) and (best == null or flat_distance((worker as Node3D).global_position, player.global_position) < flat_distance(best.global_position, player.global_position)):
			best = worker
	return best


func _nearest(brigade: Node) -> float:
	var best := INF
	for at in _places(brigade):
		best = minf(best, flat_distance(at, player.global_position))
	return best


## The room's free floor every 1 m (its coordinates): no body, no pit.
func _free_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	if arena.layout == null:
		return out
	var size: Vector2 = arena.layout.size
	var x := -size.x / 2.0 + 1.0
	while x <= size.x / 2.0 - 1.0:
		var z := -size.y / 2.0 + 1.0
		while z <= size.y / 2.0 - 1.0:
			var at := Vector3(x, 0.0, z)
			var global := arena.to_global(at)
			if not player.body_blocked_at(global) and not arena.over_pit(global, Player.BODY_RADIUS):
				out.append(at)
			z += 1.0
		x += 1.0
	return out


## The free point farthest from the Brigade's nearest worker (the room's coordinates).
func _farthest(points: Array[Vector3], brigade: Node) -> Vector3:
	var best := points[0] if not points.is_empty() else Vector3.ZERO
	var best_gap := -1.0
	var places := _places(brigade)
	for p in points:
		var gap := INF
		for at in places:
			gap = minf(gap, flat_distance(arena.to_global(p), at))
		if gap > best_gap:
			best_gap = gap
			best = p
	return best
