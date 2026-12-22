## Acceptance, rules 8yal.8 (task 31, the author on build task-30: «босс вообще нерабочий: медленный, особо
## ничего не делает; ускорять минимум раза в три; круговая атака должна цеплять почти всё помещение; ...
## он 40 % времени стоит в углу»). Changes 8u; game-developer2's rework, switched on by its knob
## t2boss/speed (the marker):
##   - t2boss/speed 3 (one knob on all its moves), t2boss/break_sec 1 (its phases 1 / 0.75 / 0.5 s; task 78.6: 0.3 s,
##     the gather's between two formations - the shares as before);
##   - out of its break the Brigade is never without a move longer than 1.5 s (the rule's test): the hero
##     moved about the hall (put down at a free point every 2.5 s, as a player on the move) for 40 s, its
##     workers' places read every frame - standing is all of them within 0.15 m;
##   - its break: as long as its phase says (1 s in phase 1); §8яц.1 (task 59, the author on build task-58:
##     «потом перегрев 2-3 секунды», «от 2 до 5 атак потом перегрев»; changes task 33.3's long break 1.5 s after
##     2-3 formations): after N formations (task 78.6: N a range by the seed, 3-6 / 4-7 / 5-8, one more in «досрочно»)
##     the overheat t2boss/overheat_sec 4 s (78.6; was 2.5) in place of the phase's break, the count from nought after it;
##   - the ring over the whole hall: at its run's start the workers round the hero hold most of the open
##     floor inside (at least 60 % of the room's free floor, every 1 m), squeezed to 2 m round him.
##   - 4c56865 (the author on 1dc062a's gifs: «быстрее ещё», 33d1dc2): the billets at a hero 4 m off, 0.6 s in
##     the air, a throw every 1 s, two at once from phase 2, thrown in a formation too but only by a worker
##     holding no taut chain (a line's two ends throw); before it as follows.
##   - the billets (test_the_billets_fly_at_a_hero_kept_off): the hero farther than t2boss/throw_from 6 m from
##     its nearest worker - a hot billet thrown in an arc at his point, the red circle 1.5 m on the floor
##     0.8 s before it lands; 15 damage and a knock-back; one throw every 2.2 s a Brigade; none in its
##     break; a hero nearer than 6 m draws none. §8яц.9 (task 59.8: «они бросают гранату и горит огонь»): the
##     billet is the shooter's bottle - where it breaks a fire on the shooter's knobs (5 s, a tick 0.5 s, 4),
##     burning the hero (a landed billet cooling 2 s, harmless, before). The hero
##     put at the free floor farthest from the workers after each billet (or every 3 s), 25 s. Read by
##     game-developer2's names (strings only - none of them on HEAD): the Brigade's signal threw(billet),
##     the billet's at, radius, flight, is_landed(), its child Telegraph; the hit's tag brigade_billet.
extends "res://tests/qa/qa_base.gd"

const BILLET_TAG := &"brigade_billet"
const THROW_FROM := 6.0
const BILLET_DAMAGE := 15.0
const THROW_FROM_31 := 4.0
const THROW_WARN_31 := 0.6
## §8у.15 (task 68.5, the author: «заготовок летит многовато»): a third fewer - 1 → 1.5 s.
const THROW_PERIOD_31 := 1.5
const PAIR_FROM := 2

const SPEED := 3.0
## Task 78.6: the gather's break between formations (was 1 s).
const BREAK_SEC := 0.3
const NO_MOVE := 1.5
## §8яц.1: the overheat's seconds (task 78.6: 4, was 2.5); its series' N (task 78.6: a range by the seed, 3 to 8 over
## the phases, one more in «досрочно»; a torn one counted, its window TORN_SEC). Task 33.3's long break is gone.
const OVERHEAT_SEC := 4.0
const SERIES_LEAST := 3
const SERIES_MOST := 9
const TORN_SEC := 1.5
## §8яц.9: the fire where a bottle breaks (the shooter's shooter/puddle_*): its seconds, tick, damage - 4 by the rule,
## x t2/enemy_dmg 1.2 on tier 2 as the shooter's own (§8с: every damage of a tier-2 enemy's knob), where the bottle's
## t2boss/throw_damage 15 is not scaled (R-99 to the lead: the Brigade's fire 4 or 4.8). The test holds 4.8.
## §8у.17: the Brigade's fire burns `t2boss/fire_sec` 3 s (the shooter's own 5), in the throw's circle.
const FIRE_SEC := 3.0
const FIRE_RADIUS := 1.2
const FIRE_TICK := 0.5
const FIRE_DAMAGE := 4.0 * 1.2
const STILL := 0.15
const MOVE_EVERY := 2.5
const WATCH := 40.0
const RING_SHARE := 0.6
const RING_TO := 2.0
const AT_IT := {
	&"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
	&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0,
}


func test_the_brigade_never_stands_out_of_its_break() -> bool:
	var brigade := await _to_it(31801)
	check(brigade != null, "control: the Brigade in its room")
	if brigade == null:
		await finish()
		return true
	check_near(game_knob(&"t2boss/speed"), SPEED, "§8ял.8 t2boss/speed 3", 0.001)
	check_near(game_knob(&"t2boss/break_sec"), BREAK_SEC, "§8ял.8 t2boss/break_sec (78.6: 0.3)", 0.001)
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
	var breaks: Array[Dictionary] = []
	var break_from := -1.0
	var phase_at_break := 1
	var rush_at_break := false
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
			rush_at_break = float(brigade.get(&"hurry")) > 1.0
		elif not on_break and break_from >= 0.0:
			breaks.append({"sec": clock.now - break_from, "phase": phase_at_break, "rush": rush_at_break})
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
	_check_breaks(breaks, brigade)
	print("NOTE §8ял.8 breaks: %s; the longest stand %.2f s" % [breaks.map(func(b: Dictionary) -> String: return "%.2f/%d%s" % [float(b["sec"]), int(b["phase"]), "r" if bool(b["rush"]) else ""]), longest])
	await finish()
	return true


## §8яц.1 (task 59), task 78.6: each break of `breaks` ({sec, phase, rush}) its phase's gather (1 / 0.75 / 0.5 x
## BREAK_SEC), a torn formation's window TORN_SEC or the overheat 4 s; the fight's first break comes before any
## formation. Each series (the Brigade's Overheat record) of SERIES_LEAST to SERIES_MOST formations. No break of
## another length.
func _check_breaks(breaks: Array[Dictionary], brigade: Node) -> void:
	check_near(game_knob(&"t2boss/overheat_sec"), OVERHEAT_SEC, "78.6 t2boss/overheat_sec 4", 0.001)
	var overheats := 0
	for i in breaks.size():
		var b := breaks[i]
		var phase := clampi(int(b["phase"]), 1, 3)
		var short: float = [1.0, 0.75, 0.5][phase - 1] * BREAK_SEC
		var sec := float(b["sec"])
		if i == 0:
			check_near(sec, short, "§8ял.8 the fight's first break, before any formation: its phase's %.2f s" % short, 0.1)
			continue
		if absf(sec - OVERHEAT_SEC) <= 0.1:
			overheats += 1
			continue
		if absf(sec - TORN_SEC) <= 0.1:
			continue
		check_near(sec, short, "78.6 between formations in phase %d the gather's break %.2f s (break %d)" % [phase, short, i + 1], 0.1)
	check(overheats >= 1, "control: an overheat in 40 s: %d of %d breaks" % [overheats, breaks.size()])
	var record: Dictionary = (brigade.get(&"overheat") as Node).call(&"record") if is_instance_valid(brigade) else {}
	for n: int in record.get("lengths", []):
		check(n >= SERIES_LEAST and n <= SERIES_MOST, "78.6 a series of %d-%d formations (+1 «досрочно»): %d" % [SERIES_LEAST, SERIES_MOST, n])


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
	var knobs_now: Array = [[&"t2boss/throw_from", from], [&"t2boss/throw_radius", 1.2], [&"t2boss/throw_warn", warn], [&"t2boss/throw_period", period]]
	knobs_now.append([&"t2boss/throw_pair_from", float(PAIR_FROM)])
	for pair: Array in knobs_now:
		check_near(game_knob(pair[0]), float(pair[1]), "§8ял.8 %s %s" % [pair[0], pair[1]], 0.001)
	# Its damage as the rule's (tier 2's multiplier off), the hero in reach of it.
	knob(&"t2/enemy_dmg", 1.0)
	# Task 78.6: the combos' foreman's billets (at any distance, his chain taut) their own rule - test_brigade78.
	knob(&"t2boss/combo_share", 0.0)
	player.health.invulnerable = false
	var points := _free_points()
	# Each throw: {t, billet, nearest (the hero's distance to the nearest worker), on_break, shown, landed}.
	var throws: Array[Dictionary] = []
	# Task 78.6: the gather's throws - each by an end of the chain.
	var gathered: Array[bool] = []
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
		# Task 78.6: the gather's billets (the chain's two ends, in the break between formations) their own rule.
		if form == int(Brigade.Form.BREAK):
			var ends: Array = brigade.get(&"workers")
			gathered.append(not ends.is_empty() and (ends[0] == thrower or ends[-1] == thrower))
			return
		throws.append({"t": clock.now, "billet": billet, "nearest": nearest, "on_break": form == int(Brigade.Form.BREAK), "shown": false, "landed": -1.0, "hidden": false, "radius": float(billet.get(&"radius")),
			"taut": taut and not line_end, "phase": int(brigade.get(&"phase"))})
	brigade.connect(&"threw", on_threw)
	brigade.set(&"held", false)
	var started := clock.now
	var next_move := clock.now
	var hits: Array[HitInfo] = []
	var hit_times: Array[float] = []
	var seen := player_hits.size()
	# §8яц.9: the first bottle landed after 10 s - [its fire, landed at, its point]; the watch of the throws ends there.
	var burnt: Array = []
	while clock.now < started + 25.0 and is_instance_valid(brigade) and burnt.is_empty():
		if clock.now >= next_move and not points.is_empty():
			place_player(arena.to_global(_farthest(points, brigade)))
			next_move = clock.now + 3.0
		await physics_frames(1)
		for row in throws:
			# A landed bottle is freed: checked before it is typed (game-developer2).
			var held: Variant = row["billet"]
			if not is_instance_valid(held) or float(row["landed"]) >= 0.0:
				continue
			var billet := held as Node
			var circle := billet.get_node_or_null(^"Telegraph") as Node3D
			row["shown"] = bool(row["shown"]) or (circle != null and circle.is_visible_in_tree())
			if bool(billet.call(&"is_landed")):
				row["landed"] = clock.now
				row["hidden"] = circle == null or not circle.is_visible_in_tree()
				if burnt.is_empty() and clock.now > started + 10.0:
					burnt = [billet.call(&"fire"), clock.now, flat(billet.get(&"at"))]
		while seen < player_hits.size():
			var hit: HitInfo = player_hits[seen]
			seen += 1
			if hit.tag != BILLET_TAG:
				continue
			hits.append(hit)
			hit_times.append(clock.now)
			next_move = clock.now + 0.3
	brigade.disconnect(&"threw", on_threw)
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
		check_near(float(row["radius"]), 1.2, "§8ял.8, 79.4: its circle t2boss/throw_radius 1.2 m (throw %d)" % (n + 1), 0.01)
	print("NOTE §8ял.8 throws at %s s" % [throws.map(func(r: Dictionary) -> String: return "%.2f" % (float(r["t"]) - started))])
	check(gathered.all(func(end: bool) -> bool: return end), "78.6 in the gather only the chain's ends throw: %s" % [gathered])
	check(not burnt.is_empty(), "control: a bottle landed after 10 s")
	if not burnt.is_empty():
		await _fire_on_the_spot(brigade, burnt)
	unknob(&"t2/enemy_dmg")
	unknob(&"t2boss/combo_share")
	await finish()
	return true


## §8яц.9 (task 59.8): the bottle [its fire, landed at, its point] left the shooter's fire where it broke - a
## circle of 1.2 m round its point (79.4: the throw's); the hero put in it (the Brigade held: no more bottles, those
## in the air down first) takes 4 a tick every 0.5 s (one fire on the spot) with the fire's tag, never the bottle's
## 15 again; no burn later than 3 s after it broke (79.4). Before task 59 a landed billet cooled 2 s, harmless.
func _fire_on_the_spot(brigade: Node, burnt: Array) -> void:
	brigade.set(&"held", true)
	var fire := burnt[0] as FirePuddle
	var landed := float(burnt[1])
	var at: Vector3 = burnt[2]
	check(fire != null, "§8яц.9 a fire where the bottle broke")
	if fire == null:
		brigade.set(&"held", false)
		return
	check(flat_distance(fire.centre, at) < 0.05, "§8яц.9 the fire on the bottle's point: %.2f m off" % flat_distance(fire.centre, at))
	check_near(fire.radius, FIRE_RADIUS, "§8яц.9 with 79.4: the fire's circle the throw's, 1.2 m", 0.01)
	await game_seconds(0.7)
	var others := tree.get_nodes_in_group(FirePuddle.GROUP).filter(func(f: Node) -> bool: return f != fire and (f as FirePuddle).covers(at)).size()
	var seen := player_hits.size()
	var ticks: Array[float] = []
	var amounts: Dictionary = {}
	var struck := 0
	while clock.now < landed + FIRE_SEC + 1.0:
		place_player(at)
		await physics_frames(1)
		while seen < player_hits.size():
			var hit: HitInfo = player_hits[seen]
			seen += 1
			if hit.tag == FirePuddle.FIRE_TAG:
				ticks.append(clock.now - landed)
				amounts[snappedf(hit.amount, 0.01)] = int(amounts.get(snappedf(hit.amount, 0.01), 0)) + 1
			elif hit.tag == BILLET_TAG:
				struck += 1
	check(not ticks.is_empty(), "§8яц.9 the hero in the fire burns")
	check(amounts.keys() == [snappedf(FIRE_DAMAGE, 0.01)], "§8яц.9 the fire's tick 4 x 1.2 of tier 2 (shooter/puddle_damage; R-99): %s" % [amounts])
	check_eq(struck, 0, "§8яц.9 the broken bottle strikes no more")
	if not ticks.is_empty():
		check(ticks[-1] <= FIRE_SEC + 2.0 * TICK, "§8яц.9 with 79.4: the fire out 3 s after the bottle broke: the last tick %.2f s" % ticks[-1])
		check(ticks[-1] >= FIRE_SEC - FIRE_TICK - 0.1, "§8яц.9 it burns to its end: the last tick %.2f s" % ticks[-1])
	if others == 0:
		for n in range(1, ticks.size()):
			check_near(ticks[n] - ticks[n - 1], FIRE_TICK, "§8яц.9 a tick every 0.5 s (%d)" % n, 2.0 * TICK)
	print("NOTE §8яц.9 fire ticks %s s after it broke; other fires on the spot %d" % [ticks.map(func(t: float) -> String: return "%.2f" % t), others])
	brigade.set(&"held", false)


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
