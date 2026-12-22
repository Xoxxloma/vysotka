## Acceptance, rules 7a.4 «Уборщица» (task 7, 145c5dd and 918a409; code b50b75f).
## The sweep: a windup of 0.9 s in phase 1 / 0.7 in phases 2-3, round her 3.5 m, 22
## and a push of 12 m/s, a window of 0.8 s after it; then 2-3 wet zones of 1.5 m - 6
## a second and the hero x0.6 slower in one - that live till her switch. The
## collapse: a windup of 0.9 / 0.8, 6-10 pieces of plaster, 3 of them at the hero, a
## shadow 0.6 s before; (4a3fc8f, the author's playtest) pieces of 0.5-1.5 m, 2-3 of
## them big, 15 a piece and 20 a big one, the fall the last 0.15 s of the shadow; a
## fallen piece an obstacle for 5 s. The general cleaning: a windup of 0.9 / 0.7,
## (4a3fc8f) 15 m/s across the arena, 25 and a push to all in
## the way; into a wall, a column or a fallen piece - stunned 2 s; twice in a row in
## phases 2 and 3. Her speed 0.6 of the hero's.
## Task 68.4 (the author 16.12, «правь, как написал»): her speed 0.8; the cleaning's windup
## 0.7 / 0.6 at 18 m/s; a wet zone 5 every 0.5 s and x0.45.
##
## The code (game-developer2): Boss, boss/cleaner/* knobs, the signal crashed,
## WaterPuddle (group water_puddles), BossChunk (group boss_chunks), Player.speed_scale.
## She is brought on as the cleaner by the early switch at 75 % (the next in turn).
extends "res://tests/qa/qa_base.gd"

## Rules 8yan.8 (task 33.10, the author: «камни, которые падают с потолка, должны исчезать достаточно быстро»): a
## fallen piece an obstacle boss/cleaner/collapse_block 2 s (was 5), then it crumbles to dust in 0.3 s - once the
## game's piece has is_crumbling() (game-developer-3), 7a.4's 5 s before it.
const BLOCK_7A := 5.0
const BLOCK_33 := 2.0

const HERO := Vector3(-3.0, 0.0, 0.75)
## Task 78.7: her waves pinned to one combo (each collapse apart, as before the waves; her waves - test_trio_waves78).
const CALM := {&"player/max_hp": 100000.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 1000.0,
	&"boss/wave_min_1": 1.0, &"boss/wave_max_1": 1.0, &"boss/wave_single_1": 1.0}

var _b: Enemy
var crashes: Array[float] = []


func _on_crashed() -> void:
	crashes.append(clock.now)


## The boss, brought to the cleaner by the early switch of 75 %, the hero `away` m off.
func _cleaner(run_seed: int, away: float = 2.5) -> Enemy:
	await start_main(run_seed, CALM)
	no_hit_stop()
	await stage()
	place_player(HERO)
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = HERO + Vector3(away, 0.0, 0.0)
	waves.add_child(boss)
	if waves.has_method(&"_track"):
		waves.call(&"_track", boss)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	boss.hurtbox.take_hit(HitInfo.make(boss.health.hp - boss.health.max_hp * 0.74, HitInfo.KIND_MELEE, player))
	until = clock.now + 4.0
	while clock.now < until and (boss.get(&"persona") != &"cleaner" or bool(boss.call(&"is_glitching"))):
		await physics_frames(1)
	crashes = []
	boss.connect(&"crashed", _on_crashed)
	_b = boss
	return boss


## The hero 5 m west of her on open floor (a nook between the room's things and her body is no test of hers).
func _off_her() -> Vector3:
	var want := _b.global_position + Vector3(-5.0, 0.0, 0.0)
	var open := open_spot_near(want, 1.5)
	return open if open.is_finite() else want


## Rules §7а.14 («на траектории ее бега чтобы камни не падали»): a piece that
## begins to fall in her run's windup or her run lands off her way - her strip along her aim and from
## her to the hero ahead of her; the aimed ones beside the hero there.
func _on_her_way() -> bool:
	var boss := _b as Boss
	return boss.state == Boss.State.CHARGE or (boss.state == Boss.State.WINDUP and boss.attack == Boss.CHARGE)


var _dodged := false


## A piece aimed at the hero (§7a.4: within 1.2 m of him) - or, begun on her way while he stands on it
## (§7а.14), set beside him across her strip: to its edge and +0.6 / +1.2 m further, the strip her body,
## the piece's lying half-diagonal and 0.3 m to each side.
func _at_the_hero(chunk: Node3D) -> bool:
	var off := flat_distance(chunk.global_position, player.global_position)
	if off < 1.2:
		return true
	var piece := chunk as BossChunk
	if piece == null or not _on_her_way():
		return false
	var half := _b.body_radius + piece.radius * BossChunk.FOOTPRINT * 0.5 * sqrt(2.0) + 0.3
	return off < 1.2 + half + 1.2


## The hero kept out of her path (§7а.14): as her run's windup begins
## (aimed at him) he stands 4.5 m behind her, off her way, so her collapse's aimed pieces come at him
## as §7a.4 has them; between her collapses back to open floor 5 m off her once he is within 3 m of
## her body or past `far`.
func _keep_off_her(far: float) -> void:
	if not _on_her_way():
		_dodged = false
	elif not _dodged:
		_dodged = true
		var away := Enemy.flat(player.global_position - _b.global_position).normalized()
		var behind := open_spot_near(_b.global_position - away * 4.5, 1.5)
		if behind.is_finite():
			place_player(behind)
		return
	if not _group(&"boss_chunks").is_empty():
		return
	var off := flat_distance(player.global_position, _b.global_position)
	if off > far or off < 3.0:
		place_player(_off_her())


func _group(name: StringName) -> Array[Node]:
	return tree.get_nodes_in_group(name).filter(func(n: Node) -> bool: return main.is_ancestor_of(n))


func test_her_numbers_are_the_rules() -> bool:
	await _cleaner(7001)
	check_eq(_b.get(&"persona"), &"cleaner", "control: she is the cleaner (after the cook, by the switch at 75 %)")
	for row: Array in [
		[&"boss/cleaner/speed", 0.6], [&"boss/cleaner/sweep_windup", 0.75], [&"boss/cleaner/sweep_windup_late", 0.6],
		[&"boss/cleaner/sweep_radius", 3.5], [&"boss/cleaner/sweep_damage", 18.0], [&"boss/cleaner/sweep_push", 12.0],
		[&"boss/cleaner/sweep_recover", 0.6], [&"boss/cleaner/wet_min", 2.0], [&"boss/cleaner/wet_max", 3.0],
		[&"boss/cleaner/wet_radius", 1.5], [&"boss/cleaner/wet_damage", 4.0], [&"boss/cleaner/wet_every", 0.5],
		[&"boss/cleaner/wet_slow", 0.45], [&"boss/cleaner/wet_cap", 6.0], [&"boss/cleaner/collapse_windup", 0.9], [&"boss/cleaner/collapse_windup_late", 0.8],
		[&"boss/cleaner/collapse_min", 6.0], [&"boss/cleaner/collapse_max", 10.0], [&"boss/cleaner/collapse_aimed", 3.0],
		[&"boss/cleaner/collapse_shadow", 0.6], [&"boss/cleaner/collapse_damage", 12.0], [&"boss/cleaner/collapse_damage_big", 16.0],
		[&"boss/cleaner/collapse_radius_min", 0.5], [&"boss/cleaner/collapse_big_radius_max", 1.5],
		[&"boss/cleaner/collapse_big_min", 2.0], [&"boss/cleaner/collapse_big_max", 3.0],
		[&"boss/cleaner/collapse_block", _block()], [&"boss/cleaner/charge_windup", 0.7], [&"boss/cleaner/charge_windup_late", 0.6],
		[&"boss/cleaner/charge_speed", 18.0], [&"boss/cleaner/charge_damage", 20.0], [&"boss/cleaner/charge_stun", 2.0],
	]:
		check_near(Tuning.default_of(row[0]), row[1], "§7a.3-4 %s is %s" % [row[0], row[1]])
	await finish()
	return true


## A long turn of the cleaner with the hero 2.5 m off: her blows on him are 22 (the
## sweep), 5 (a wet zone, 68.4), 15 or 20 (plaster), 25 (the cleaning) and nothing else; after a
## sweep 2-3 wet zones; in one the hero walks x0.45 (68.4); at her switch the wet zones go.
func test_a_turn_of_the_cleaner() -> bool:
	await _cleaner(7002)
	var amounts: Dictionary = {}
	# Each sweep's zones counted by the new ones that come with it (a cap may dry old ones).
	var zone_ids: Dictionary = {}
	var zone_steps: Array[int] = []
	var batch_at := -10.0
	var slowed := false
	var hits_seen := 0
	var until := clock.now + 40.0
	while clock.now < until:
		await physics_frames(1)
		# The hero stands; he is put back only when far from her (she must reach him).
		if flat_distance(player.global_position, _b.global_position) > 6.0:
			place_player(_b.global_position + Vector3(-2.5, 0.0, 0.0))
		while hits_seen < player_hits.size():
			var amount := snappedf(player_hits[hits_seen].amount, 0.01)
			amounts[amount] = int(amounts.get(amount, 0)) + 1
			hits_seen += 1
		var zones := _group(&"water_puddles")
		check(zones.size() <= 6, "§7a.4 (cd11872) never more than 6 wet zones on the floor: %d" % zones.size())
		for zone in zones:
			if zone_ids.has(zone.get_instance_id()):
				continue
			zone_ids[zone.get_instance_id()] = true
			if clock.now - batch_at > 0.5:
				zone_steps.append(0)
				batch_at = clock.now
			zone_steps[-1] += 1
		for zone in zones:
			if flat_distance((zone as Node3D).global_position, player.global_position) < 1.2:
				slowed = slowed or is_equal_approx(float(player.get(&"speed_scale")), 0.45)
	check(not amounts.is_empty(), "control: she struck the hero")
	for amount: float in amounts:
		check([18.0, 4.0, 12.0, 16.0, 20.0].has(amount), "§7a.4/68.4 (85.3: x0.8) her blows are 18, 4, 12, 16 or 20: %s" % [amounts])
	check(amounts.has(18.0), "§7a.4 the sweep of 18 (85.3) came: %s" % [amounts])
	check(not zone_steps.is_empty(), "control: a sweep left wet zones")
	for step in zone_steps:
		check(step >= 2 and step <= 3, "§7a.4 a sweep leaves 2-3 wet zones: %s" % [zone_steps])
	# §8яц.7 (task 59): her runs turn back after a miss, so the hero put back by her seldom stands in a
	# zone of seed 7002 by chance: after the watch he is put in the middle of one lying on the floor.
	var lying := _group(&"water_puddles").filter(func(zone: Node) -> bool: return bool(zone.call(&"is_wet")))
	if not slowed and not lying.is_empty():
		place_player(flat((lying[0] as Node3D).global_position))
		for frame in 4:
			await physics_frames(1)
			slowed = slowed or is_equal_approx(float(player.get(&"speed_scale")), 0.45)
	check(slowed, "§7a.4/68.4 in a wet zone the hero walks x0.45")
	# The switch: by the threshold of 35 % (phase 3) - the wet zones go.
	check(not _group(&"water_puddles").is_empty(), "control: wet zones lie before her switch")
	_b.hurtbox.take_hit(HitInfo.make(_b.health.hp - _b.health.max_hp * 0.34, HitInfo.KIND_MELEE, player))
	var gone_until := clock.now + 3.0
	while clock.now < gone_until and not _group(&"water_puddles").is_empty():
		await physics_frames(1)
	check(_group(&"water_puddles").is_empty(), "§7a.5 at her switch the wet zones go")
	await finish()
	return true


## The collapse and the cleaning by themselves: she is given only that attack's turn
## by knob (the others' weights to nothing is not a knob - so the turn is long and the
## numbers checked when they come).
func test_the_collapse_drops_6_to_10_pieces_3_at_the_hero_each_an_obstacle_5_s() -> bool:
	await _cleaner(7003, 5.0)
	var waves_of_pieces: Array[int] = []
	var aimed: Array[int] = []
	var lifetimes: Array[float] = []
	var crumbled := 0
	var born: Dictionary = {}
	# Each collapse's pieces [radius, damage]; each piece's fall: id -> [in the air at, down at].
	var sizes: Array = []
	var batch_sizes: Array = []
	var falls: Dictionary = {}
	var since := -1.0
	var batch := 0
	var near := 0
	var until := clock.now + 60.0
	while clock.now < until and waves_of_pieces.size() < 2:
		await physics_frames(1)
		_keep_off_her(8.0)
		var chunks := _group(&"boss_chunks")
		for chunk in chunks:
			var id := chunk.get_instance_id()
			if not born.has(id):
				born[id] = clock.now
				falls[id] = [-1.0, -1.0, clock.now]
				batch += 1
				batch_sizes.append([float(chunk.get(&"radius")), float(chunk.get(&"damage"))])
				since = clock.now
				if _at_the_hero(chunk as Node3D):
					near += 1
			var fall: Array = falls[id]
			if float(fall[0]) < 0.0 and chunk.get_node_or_null(^"Piece") != null:
				fall[0] = clock.now - float(fall[2])
			if float(fall[1]) < 0.0 and bool(chunk.call(&"is_lying")):
				fall[1] = clock.now - float(fall[2])
		for id: int in born.keys():
			if not chunks.any(func(c: Node) -> bool: return c.get_instance_id() == id) and float(born[id]) > 0.0:
				crumbled += _went(id, born, lifetimes, falls)
		# A collapse ends when no piece has come for 1.5 s.
		if batch > 0 and clock.now - since > 1.5:
			waves_of_pieces.append(batch)
			aimed.append(near)
			sizes.append(batch_sizes)
			batch_sizes = []
			batch = 0
			near = 0
	# Its pieces watched till they go (5 s an obstacle - 8yan.8: 2 s, then dust - after 0.6 s of shadow).
	crumbled += await _watch_them_go(born, lifetimes, falls)
	check(not waves_of_pieces.is_empty(), "control: she brought the ceiling down")
	check(not lifetimes.is_empty(), "control: the fallen pieces were seen go")
	for i in waves_of_pieces.size():
		check(waves_of_pieces[i] >= 6 and waves_of_pieces[i] <= 10, "§7a.4 a collapse drops 6-10 pieces: %d" % waves_of_pieces[i])
		check(aimed[i] >= 3, "§7a.4 3 of them at the hero (within 1.2 m of him; §7а.14 beside him off her way): %d" % aimed[i])
	var block := _block()
	for life in lifetimes:
		check(life >= block - 0.1 and life <= block + 0.6 + 0.2, "§7a.4/§8ян.8 a fallen piece lies %.0f s (with its 0.6 s of shadow): %.2f" % [block, life])
	if block == BLOCK_33:
		check(crumbled == lifetimes.size(), "§8ян.8 each piece off the floor crumbles (dust): %d of %d" % [crumbled, lifetimes.size()])
	# 4a3fc8f: pieces of 0.5-1.5 m, 2-3 big ones a collapse, 15 a piece and 20 a big one.
	for pieces: Array in sizes:
		var big: Array = pieces.filter(func(r: Array) -> bool: return is_equal_approx(float(r[1]), 16.0))
		var small: Array = pieces.filter(func(r: Array) -> bool: return is_equal_approx(float(r[1]), 12.0))
		check_eq(big.size() + small.size(), pieces.size(), "§7a.4 (85.3) a piece hurts 12, a big one 16: %s" % [pieces])
		check(big.size() >= 2 and big.size() <= 3, "§7a.4 2-3 big pieces a collapse: %d of %d" % [big.size(), pieces.size()])
		for r: Array in pieces:
			check(float(r[0]) >= 0.5 - 0.001 and float(r[0]) <= 1.5 + 0.001, "§7a.4 a piece of 0.5-1.5 m: %.2f" % float(r[0]))
		var smallest_big := 10.0
		for r: Array in big:
			smallest_big = minf(smallest_big, float(r[0]))
		for r: Array in small:
			check(float(r[0]) < smallest_big, "§7a.4 the big ones (16) are the larger pieces: %.2f vs %.2f" % [float(r[0]), smallest_big])
	# 4a3fc8f: the shadow 0.6 s, the fall its last 0.15 s - nothing in the air before.
	var fell_seen := 0
	for id: int in falls:
		var fall: Array = falls[id]
		if float(fall[0]) < 0.0 or float(fall[1]) < 0.0:
			continue
		fell_seen += 1
		check(float(fall[0]) >= 0.6 - 0.15 - 2.0 * TICK, "§7a.4 a piece is in the air only the last 0.15 s of its shadow: from %.2f s" % float(fall[0]))
		check_near(float(fall[1]), 0.6, "§7a.4 a piece comes down at the end of its 0.6 s shadow", 2.0 * TICK)
		check_near(float(fall[1]) - float(fall[0]), 0.15, "§7a.4 a piece is seen falling 0.15 s", 2.0 * TICK)
	check(fell_seen > 0, "control: pieces seen fall and land")
	await finish()
	return true


## Rules 8c.16 (task 10, the author: the hero stuck in the stone of her arena): the
## hero standing still under three collapses - 3 pieces of each at him - is never
## shut in a piece: after each collapse he walks off at least 1 m one way or another
## in 0.3 s, and he is never in a wall.
## The pieces of `born` ({id: when it was seen}) watched till they leave the group boss_chunks (7 s at most):
## each one's time into `lifetimes`; how many of them were crumbling as they left (8yan.8's dust).
func _watch_them_go(born: Dictionary, lifetimes: Array[float], falls: Dictionary) -> int:
	var crumbling := 0
	var till := clock.now + 7.0
	while clock.now < till and born.values().any(func(t: float) -> bool: return t > 0.0):
		await physics_frames(1)
		var chunks := _group(&"boss_chunks")
		for id: int in born.keys():
			if float(born[id]) > 0.0 and not chunks.any(func(c: Node) -> bool: return c.get_instance_id() == id):
				crumbling += _went(id, born, lifetimes, falls)
	return crumbling


## Piece `id` gone off the group boss_chunks now: its time since `born` into `lifetimes`, born marked; 1 when it
## was crumbling as it went (8yan.8's dust), else 0. A shadow called off on her run's way (§7а.14, no fall) is
## no fallen piece: neither counted.
func _went(id: int, born: Dictionary, lifetimes: Array[float], falls: Dictionary) -> int:
	var fall: Array = falls.get(id, [-1.0, -1.0])
	var down: float = fall[1]
	var landed := down >= 0.0
	if landed:
		lifetimes.append(clock.now - float(born[id]))
	born[id] = -1.0
	if not landed:
		return 0
	var piece := instance_from_id(id) as Node
	return 1 if piece != null and piece.has_method(&"is_crumbling") and bool(piece.call(&"is_crumbling")) else 0


## The obstacle's seconds by the rule the game plays: 8yan.8's 2 once its piece has is_crumbling(), 7a.4's 5.
static func _block() -> float:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == &"BossChunk":
			for method: Dictionary in (load(entry["path"]) as Script).get_script_method_list():
				if String(method.get("name", "")) == "is_crumbling":
					return BLOCK_33
	return BLOCK_7A


func test_the_hero_under_her_collapse_is_never_shut_in_a_piece() -> bool:
	await _cleaner(7010, 5.0)
	var collapses := 0
	var landed_near := 0
	var seen: Dictionary = {}
	var since := -1.0
	var until := clock.now + 70.0
	while clock.now < until and collapses < 3:
		await physics_frames(1)
		_keep_off_her(9.0)
		for chunk in _group(&"boss_chunks"):
			var id := chunk.get_instance_id()
			if not seen.has(id):
				seen[id] = false
				since = clock.now
			if not bool(seen[id]) and bool(chunk.call(&"is_lying")):
				seen[id] = true
				if flat_distance((chunk as Node3D).global_position, player.global_position) < 1.5:
					landed_near += 1
		if since > 0.0 and clock.now - since > 1.5:
			since = -1.0
			collapses += 1
			var best := await _walk_off()
			check(best >= 1.0, "§8c.16 after collapse %d the hero walks off (best of four ways %.2f m in 0.3 s)" % [collapses, best])
			var room := arena.get_bounds().grow(-0.3)
			check(room.has_point(Vector2(player.global_position.x, player.global_position.z)), "§8c.16 the hero is not set into a wall: %s" % player.global_position)
	check_eq(collapses, 3, "control: she brought the ceiling down three times")
	check(landed_near >= 3, "control: pieces landed on the hero standing still (%d within 1.5 m)" % landed_near)
	await finish()
	return true


## The hero tries the four ways for 0.3 s each from where he stands; the farthest he got.
func _walk_off() -> float:
	var from := player.global_position
	var best := 0.0
	for action: StringName in MOVES:
		place_player(from)
		await physics_frames(1)
		hold(action)
		await game_seconds(0.3)
		release(action)
		best = maxf(best, flat_distance(player.global_position, from))
	place_player(from)
	await physics_frames(1)
	return best


## The cleaning: into a wall, a column or a piece - stunned 2 s.
func test_the_cleaning_crashes_and_stuns_her_2_s() -> bool:
	await _cleaner(7004, 7.0)
	var spans: Array[float] = []
	var charge := int((_b.get_script().get_script_constant_map().get("State", {}) as Dictionary).get("CHARGE", -1))
	var top := 0.0
	var until := clock.now + 45.0
	while clock.now < until and spans.size() < 1:
		await physics_frames(1)
		if int(_b.get(&"state")) == charge:
			top = maxf(top, Vector2(_b.velocity.x, _b.velocity.z).length())
		if not crashes.is_empty():
			var at := crashes[0]
			crashes.clear()
			# Stunned: is_stunned(), or her RECOVERY in code that had no stun of its own.
			var recovery := int((_b.get_script().get_script_constant_map().get("State", {}) as Dictionary).get("RECOVERY", -1))
			var from := at
			while clock.now - from < 4.0 and (_b.is_stunned() or int(_b.get(&"state")) == recovery):
				await physics_frames(1)
			spans.append(clock.now - from)
	check(not spans.is_empty(), "control: she crashed in a cleaning")
	check_near(top, 18.0, "§7a.4/68.4 the cleaning runs at 18 m/s (was 15)", 0.3)
	for span in spans:
		check_near(span, 2.0, "§7a.4 a crash stuns her 2 s", 3.0 * TICK)
	await finish()
	return true
