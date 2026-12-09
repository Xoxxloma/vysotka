## Acceptance, rules 8yal.8 (task 31, the author on build task-30: «босс вообще нерабочий: медленный, особо
## ничего не делает; ускорять минимум раза в три; круговая атака должна цеплять почти всё помещение; ...
## он 40 % времени стоит в углу»). Changes 8u; game-developer2's rework, switched on by its knob
## t2boss/speed (the marker):
##   - t2boss/speed 3 (one knob on all its moves), t2boss/break_sec 1 (its phases 1 / 0.75 / 0.5 s);
##   - out of its break the Brigade is never without a move longer than 1.5 s (the rule's test): the hero
##     moved about the hall (put down at a free point every 2.5 s, as a player on the move) for 40 s, its
##     workers' places read every frame - standing is all of them within 0.15 m;
##   - its break: as long as its phase says (1 s in phase 1); task 33.3 (the author on build task-31: «окно для
##     атаки», docs/tasks/33_playtest_9dec.md): after every 2-3 formations (drawn again after each) a long one,
##     t2boss/long_break 1.5 s in every phase, never shorter than the phase's - by the game's knob, every break
##     its phase's before it has one;
##   - the ring over the whole hall: at its run's start the workers round the hero hold most of the open
##     floor inside (at least 60 % of the room's free floor, every 1 m), squeezed to 2 m round him.
##   - 4c56865 (the author on 1dc062a's gifs: «быстрее ещё», 33d1dc2): the billets at a hero 4 m off, 0.6 s in
##     the air, a throw every 1 s, two at once from phase 2, thrown in a formation too but only by a worker
##     holding no taut chain (a line's two ends throw); before it as follows.
##   - the billets (test_the_billets_fly_at_a_hero_kept_off): the hero farther than t2boss/throw_from 6 m from
##     its nearest worker - a hot billet thrown in an arc at his point, the red circle 1.5 m on the floor
##     0.8 s before it lands; 15 damage and a knock-back; one throw every 2.2 s a Brigade; none in its
##     break; a hero nearer than 6 m draws none; a landed billet cools 2 s, harmless, and goes. The hero
##     put at the free floor farthest from the workers after each billet (or every 3 s), 25 s. Read by
##     game-developer2's names (strings only - none of them on HEAD): the Brigade's signal threw(billet),
##     the billet's at, radius, flight, is_landed(), its child Telegraph; the hit's tag brigade_billet.
extends "res://tests/qa/qa_base.gd"

const BILLET_TAG := &"brigade_billet"
const THROW_FROM := 6.0
const THROW_WARN := 0.8
const THROW_PERIOD := 2.2
const BILLET_DAMAGE := 15.0
const THROW_FROM_31 := 4.0
const THROW_WARN_31 := 0.6
const THROW_PERIOD_31 := 1.0
const PAIR_FROM := 2

const SPEED := 3.0
const BREAK_SEC := 1.0
const NO_MOVE := 1.5
## Task 33.3: the long break and how many formations apart (a torn one counted; each formation ends in a break).
const LONG_BREAK := 1.5
const LONG_EVERY := Vector2i(2, 3)
const STILL := 0.15
const MOVE_EVERY := 2.5
const WATCH := 40.0
const RING_SHARE := 0.6
const RING_TO := 2.0
const AT_IT := {
	&"run/structure": 1.0, &"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
	&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
}


func test_the_brigade_never_stands_out_of_its_break() -> bool:
	var brigade := await _to_it(31801)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	check_near(game_knob(&"t2boss/speed"), SPEED, "§8ял.8 t2boss/speed 3", 0.001)
	check_near(game_knob(&"t2boss/break_sec"), BREAK_SEC, "§8ял.8 t2boss/break_sec 1", 0.001)
	var points := _free_points()
	check(points.size() >= 20, "control: the hall's free floor read: %d points" % points.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 31801
	brigade.set(&"held", false)
	var started := clock.now
	var next_move := clock.now
	var still_from := clock.now
	var still_at := _places(brigade)
	var longest := 0.0
	var longest_at := ""
	var breaks: Array[Vector2] = []
	var break_from := -1.0
	var phase_at_break := 1
	while clock.now < started + WATCH and is_instance_valid(brigade) and not brigade.is_queued_for_deletion():
		if clock.now >= next_move and not points.is_empty():
			var at: Vector3 = points[rng.randi_range(0, points.size() - 1)]
			place_player(arena.to_global(at))
			next_move = clock.now + MOVE_EVERY
		await physics_frames(1)
		var on_break := int(brigade.get(&"form")) == int(Brigade.Form.BREAK)
		if on_break and break_from < 0.0:
			break_from = clock.now
			phase_at_break = int(brigade.get(&"phase"))
		elif not on_break and break_from >= 0.0:
			breaks.append(Vector2(clock.now - break_from, phase_at_break))
			break_from = -1.0
		var now := _places(brigade)
		var moved := on_break or now.size() != still_at.size()
		for n in mini(now.size(), still_at.size()):
			moved = moved or flat_distance(now[n], still_at[n]) > STILL
		if moved:
			if clock.now - still_from > longest:
				longest = clock.now - still_from
				longest_at = "%.1f s in, form %d" % [still_from - started, int(brigade.get(&"form"))]
			still_from = clock.now
			still_at = now
	check(longest <= NO_MOVE, "§8ял.8 out of its break never without a move longer than 1.5 s: %.2f s (%s)" % [longest, longest_at])
	check(not breaks.is_empty(), "control: a break of the Brigade's in 40 s")
	_check_breaks(breaks)
	print("NOTE §8ял.8 breaks (s, phase): %s; the longest stand %.2f s" % [breaks, longest])
	await finish()
	return true


## Each break of `breaks` ([seconds, phase]) its phase's (1 / 0.75 / 0.5 x BREAK_SEC); with the game's
## t2boss/long_break (task 33.3) or the long one, max(1.5, its phase's), and the long ones 2-3 formations apart -
## 1 or 2 of the phase's between two of them (each formation ends in a break; the fight's first break before
## any).
func _check_breaks(breaks: Array[Vector2]) -> void:
	var long := game_knob(&"t2boss/long_break")
	if not is_nan(long):
		check_near(long, LONG_BREAK, "33.3 t2boss/long_break 1.5", 0.001)
	var longs: Array[int] = []
	for i in breaks.size():
		var b := breaks[i]
		var want: float = [1.0, 0.75, 0.5][clampi(int(b.y) - 1, 0, 2)] * BREAK_SEC
		var want_long := maxf(long, want) if not is_nan(long) else INF
		if absf(b.x - want_long) <= 0.1 and want_long - want > 0.2:
			longs.append(i)
			continue
		check_near(b.x, want, "§8ял.8 its break %.2f s in phase %d%s" % [want, int(b.y), " (or the long %.2f)" % want_long if is_finite(want_long) else ""], 0.1)
	if is_nan(long):
		return
	check(longs.size() >= 2, "33.3 long breaks in 40 s: %s of %d breaks" % [longs, breaks.size()])
	for n in range(1, longs.size()):
		var between := longs[n] - longs[n - 1] - 1
		check(between >= LONG_EVERY.x - 1 and between <= LONG_EVERY.y - 1, "33.3 a long break after every 2-3 formations: %d of the phase's between breaks %d and %d" % [between, longs[n - 1] + 1, longs[n] + 1])


## The author's «он 40 % времени стоит в углу» as game-developer2 found it on seed 920475: the hero still by a
## wall or in a corner while the ring gathers and runs - one worker's place behind him, the four others
## waiting out the gathering (3.6 s on 77b91c7). The hero put still at the bot's place in phase 3
## (-8.4, -6.0) and at the south wall (0, 6.8) of the hall, the ring its next form, watched to its end:
## out of its break no stand longer than 1.5 s.
const STILL_AT: Array[Vector3] = [Vector3(-8.4, 0.0, -6.0), Vector3(0.0, 0.0, 6.8)]


func test_the_ring_never_stalls_on_a_hero_by_the_wall() -> bool:
	for n in STILL_AT.size():
		var brigade := await _to_it(31804 + n)
		check(brigade != null, "control: the Brigade in its room")
		if brigade == null:
			await finish()
			return true
		place_player(arena.to_global(STILL_AT[n]))
		await physics_frames(3)
		var ringed := [false]
		var on_run := func(form: int) -> void:
			if form == int(Brigade.Form.RING):
				ringed[0] = true
		brigade.connect(&"formation_run", on_run)
		brigade.set(&"next_override", Brigade.Form.RING)
		brigade.set(&"held", false)
		var started := clock.now
		var still_from := clock.now
		var still_at := _places(brigade)
		var longest := 0.0
		var was_ring := false
		while clock.now < started + 15.0 and is_instance_valid(brigade):
			await physics_frames(1)
			var form := int(brigade.get(&"form"))
			# The ring's gathering and run seen through; its end ends the watch.
			if form == int(Brigade.Form.RING):
				was_ring = true
			elif was_ring and ringed[0]:
				break
			var now := _places(brigade)
			var moved := form == int(Brigade.Form.BREAK) or now.size() != still_at.size()
			for k in mini(now.size(), still_at.size()):
				moved = moved or flat_distance(now[k], still_at[k]) > STILL
			if moved:
				longest = maxf(longest, clock.now - still_from)
				still_from = clock.now
				still_at = now
		longest = maxf(longest, clock.now - still_from)
		check(ringed[0], "control: the ring ran round the hero at %s" % STILL_AT[n])
		check(longest <= NO_MOVE, "§8ял.8 the hero still at %s: the Brigade never without a move longer than 1.5 s: %.2f s" % [STILL_AT[n], longest])
		brigade.disconnect(&"formation_run", on_run)
		await finish()
	return true


func test_the_ring_takes_the_whole_hall() -> bool:
	var brigade := await _to_it(31802)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	var points := _free_points()
	var ring_run := [false]
	var on_run := func(form: int) -> void:
		if form == int(Brigade.Form.RING):
			ring_run[0] = true
	brigade.connect(&"formation_run", on_run)
	# Its next form a ring (the Brigade's own pick of the next).
	brigade.set(&"next_override", Brigade.Form.RING)
	brigade.set(&"held", false)
	var until := clock.now + 20.0
	while not ring_run[0] and clock.now < until:
		await physics_frames(1)
	check(ring_run[0], "control: the Brigade ran its ring within 20 s")
	if ring_run[0]:
		await physics_frames(1)
		var hero := arena.to_local(player.global_position)
		var corners := PackedVector2Array()
		var by_angle: Array = []
		for at: Vector3 in _places(brigade):
			var local := arena.to_local(at)
			by_angle.append([atan2(local.z - hero.z, local.x - hero.x), Vector2(local.x, local.z)])
		by_angle.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for item: Array in by_angle:
			corners.append(item[1])
		var inside := 0
		for p: Vector3 in points:
			if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), corners):
				inside += 1
		var share := float(inside) / float(maxi(points.size(), 1))
		check(share >= RING_SHARE, "§8ял.8 the ring at its start holds most of the hall: %.0f %% of its free floor (%d of %d points)" % [100.0 * share, inside, points.size()])
		# Squeezed to 2 m round him (his place at the ring's start).
		var closest := INF
		var squeeze_until := clock.now + 8.0
		while clock.now < squeeze_until and int(brigade.get(&"form")) == int(Brigade.Form.RING):
			await physics_frames(1)
			var far := 0.0
			for at: Vector3 in _places(brigade):
				far = maxf(far, flat_distance(arena.to_local(at), hero))
			closest = minf(closest, far)
		check(closest <= RING_TO + 0.6, "§8ял.8 the ring squeezed to 2 m: its farthest worker %.2f m off at the tightest" % closest)
	brigade.disconnect(&"formation_run", on_run)
	await finish()
	return true


func test_the_billets_fly_at_a_hero_kept_off() -> bool:
	var brigade := await _to_it(31803)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	# 8yal.8 since 4c56865 (the author's «быстрее», 33d1dc2) or as before it.
	var from := THROW_FROM_31
	var warn := THROW_WARN_31
	var period := THROW_PERIOD_31
	var knobs_now: Array = [[&"t2boss/throw_from", from], [&"t2boss/throw_radius", 1.5], [&"t2boss/throw_warn", warn], [&"t2boss/throw_period", period]]
	knobs_now.append([&"t2boss/throw_pair_from", float(PAIR_FROM)])
	for pair: Array in knobs_now:
		check_near(game_knob(pair[0]), float(pair[1]), "§8ял.8 %s %s" % [pair[0], pair[1]], 0.001)
	# Its damage as the rule's (tier 2's multiplier off), the hero in reach of it.
	knob(&"t2/enemy_dmg", 1.0)
	player.health.invulnerable = false
	var points := _free_points()
	# Each throw: {t, billet, nearest (the hero's distance to the nearest worker), on_break, shown, landed}.
	var throws: Array[Dictionary] = []
	var on_threw := func(billet: Node) -> void:
		var nearest := INF
		for at in _places(brigade):
			nearest = minf(nearest, flat_distance(at, player.global_position))
		var form := int(brigade.get(&"form"))
		# 8yal.8 (4c56865): thrown in a formation too, only by a worker with no taut chain - the line's two ends
		# throw. The thrower's chains as the billet leaves his hand.
		var thrower: Variant = billet.get(&"thrower")
		var taut := false
		for chain: Variant in brigade.get(&"chains"):
			if is_instance_valid(chain) and ((chain as Object).get(&"a") == thrower or (chain as Object).get(&"b") == thrower) and bool((chain as Object).call(&"is_taut")):
				taut = true
		var line_end := false
		if form == int(Brigade.Form.LINE):
			var order: Array = brigade.get(&"workers")
			line_end = not order.is_empty() and (order[0] == thrower or order[-1] == thrower)
		throws.append({"t": clock.now, "billet": billet, "nearest": nearest, "on_break": form == int(Brigade.Form.BREAK), "shown": false, "landed": -1.0, "hidden": false, "radius": float(billet.get(&"radius")),
			"taut": taut and not line_end, "phase": int(brigade.get(&"phase"))})
	brigade.connect(&"threw", on_threw)
	brigade.set(&"held", false)
	var started := clock.now
	var next_move := clock.now
	var hits: Array[HitInfo] = []
	var hit_times: Array[float] = []
	var seen := player_hits.size()
	# The cooled billet: the hero put on the first landed one after 10 s; [billet, landed at, its hits].
	var cooled: Array = []
	while clock.now < started + 25.0 and is_instance_valid(brigade):
		if cooled.is_empty() and clock.now >= next_move and not points.is_empty():
			place_player(arena.to_global(_farthest(points, brigade)))
			next_move = clock.now + 3.0
		await physics_frames(1)
		for row in throws:
			# A cooled billet is freed: checked before it is typed (game-developer2).
			var held: Variant = row["billet"]
			if not is_instance_valid(held) or float(row["landed"]) >= 0.0:
				continue
			var billet := held as Node
			var circle := billet.get_node_or_null(^"Telegraph") as Node3D
			row["shown"] = bool(row["shown"]) or (circle != null and circle.is_visible_in_tree())
			if bool(billet.call(&"is_landed")):
				row["landed"] = clock.now
				row["hidden"] = circle == null or not circle.is_visible_in_tree()
				if cooled.is_empty() and clock.now > started + 10.0:
					cooled = [billet, clock.now, 0]
					var at: Vector3 = billet.get(&"at")
					place_player(Vector3(at.x, 0.0, at.z))
		while seen < player_hits.size():
			var hit: HitInfo = player_hits[seen]
			seen += 1
			if hit.tag != BILLET_TAG:
				continue
			hits.append(hit)
			hit_times.append(clock.now)
			next_move = clock.now + 0.3
			# On the cooled one: a hit not from a fresh billet (none thrown within its flight before) is the cooled one's.
			if not cooled.is_empty() and clock.now > float(cooled[1]) + 0.05:
				var fresh := false
				for row in throws:
					fresh = fresh or (clock.now - float(row["t"]) <= warn + 0.2 and float(row["t"]) > float(cooled[1]))
				if not fresh:
					cooled[2] = int(cooled[2]) + 1
		if not cooled.is_empty() and clock.now > float(cooled[1]) + 2.4:
			break
	brigade.disconnect(&"threw", on_threw)
	unknob(&"t2/enemy_dmg")
	check(throws.size() >= 2, "control: billets thrown at the hero kept %.0f m and more off: %d" % [from, throws.size()])
	check(hits.size() >= 1, "control: a billet hit the hero: %d" % hits.size())
	for n in hits.size():
		check_near(hits[n].amount, BILLET_DAMAGE, "§8ял.8 a billet 15 damage (%d)" % (n + 1), 0.01)
		check(hits[n].knockback > 0.0, "§8ял.8 a billet knocks the hero back (%d): %.1f" % [n + 1, hits[n].knockback])
	# The throws in groups (one frame each - two at once from phase 2): one group a period.
	var groups: Array[Array] = []
	for row in throws:
		if not groups.is_empty() and float(row["t"]) - float((groups[-1][0] as Dictionary)["t"]) <= TICK * 0.5:
			groups[-1].append(row)
		else:
			groups.append([row])
	for n in groups.size():
		var first: Dictionary = groups[n][0]
		if n >= 1:
			var gap := float(first["t"]) - float((groups[n - 1][0] as Dictionary)["t"])
			check(gap >= period - 2.0 * TICK, "§8ял.8 one throw every %.1f s a Brigade: %.2f s (throws %d-%d)" % [period, gap, n, n + 1])
		var want := 2 if int(first["phase"]) >= PAIR_FROM else 1
		check_eq(groups[n].size(), want, "§8ял.8 in phase %d %d billet(s) at once (throw %d)" % [int(first["phase"]), want, n + 1])
	for n in throws.size():
		var row: Dictionary = throws[n]
		check(float(row["nearest"]) >= from - 0.3, "§8ял.8 thrown at a hero %.0f m and more off its nearest worker: %.2f m (throw %d)" % [from, float(row["nearest"]), n + 1])
		check(not bool(row["on_break"]), "§8ял.8 no billet thrown on its break (throw %d)" % (n + 1))
		check(not bool(row["taut"]), "§8ял.8 thrown only by a worker with no taut chain (a line's ends may) (throw %d)" % (n + 1))
		if float(row["landed"]) >= 0.0:
			check_near(float(row["landed"]) - float(row["t"]), warn, "§8ял.8 it lands %.1f s after the throw (throw %d)" % [warn, n + 1], 2.0 * TICK)
			check(bool(row["shown"]) and bool(row["hidden"]), "§8ял.8 its red circle on the floor while it flies, gone as it lands (throw %d): shown %s, hidden %s" % [n + 1, row["shown"], row["hidden"]])
		check_near(float(row["radius"]), 1.5, "§8ял.8 its circle t2boss/throw_radius 1.5 m (throw %d)" % (n + 1), 0.01)
	check(not cooled.is_empty(), "control: the hero put on a landed billet")
	if not cooled.is_empty():
		check(int(cooled[2]) == 0, "§8ял.8 a landed billet cools, harmless: %d hits from it" % int(cooled[2]))
		var billet: Variant = cooled[0]
		check(not is_instance_valid(billet) or not (billet as Node).is_inside_tree(), "§8ял.8 a landed billet gone in 2 s")
	print("NOTE §8ял.8 throws at %s s" % [throws.map(func(r: Dictionary) -> String: return "%.2f" % (float(r["t"]) - started))])
	await finish()
	return true


## The free point farthest from the Brigade's nearest worker (the room's coordinates).
func _farthest(points: Array[Vector3], brigade: Node) -> Vector3:
	var best := points[0]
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


func _brigade() -> Node:
	for node in tree.get_nodes_in_group(&"brigades"):
		if main.is_ancestor_of(node):
			return node
	return null


## The Brigade's room of tier 2, the Brigade in and held; null without it (as test_qa_brigade21).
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


## Its workers' places (the foreman's too), in order.
func _places(brigade: Node) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for worker: Variant in brigade.get(&"workers"):
		if is_instance_valid(worker):
			out.append((worker as Node3D).global_position)
	return out


## The room's free floor every 1 m (the room's coordinates): no body, no pit.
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
