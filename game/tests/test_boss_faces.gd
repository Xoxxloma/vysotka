## The boss of tier 1 (rules §7а), each persona's blows: the cook's ladle, boiling water and knives, the
## cleaner's sweep, collapse and charge (no chunk shuts the hero in), the loop's phantoms, the concierge's
## keys, whistle and check (her numbers, personas, phases and finale in test_boss).
extends "res://tests/boss_case.gd"

## The keys' flight line's half width and more - its end inside its drawn box.
const LINE_GROW := 0.15
const GLASS := preload("res://art/shield_glass.gd")
const SHIELD_WRECK := preload("res://art/shield_wreck.gd")

## No psychosis ladder (psychosis/ladder 0): this file's own numbers at a psychosis level; the ladder's steps are test_psychosis_ladder58's.
func pinned() -> Dictionary:
	return {&"psychosis/ladder": 0.0}


## §7а.4, the cook: the ladle's series of 3-4 blows and the blow from
## above, the ladle stuck in the floor after (the window); the boiling water
## thrown under the hero (§7а.12: red circles first, its puddles burn 6 s); the
## fan of 7 knives. She touches nothing of the arena. Her own moves off (each
## blow performed alone, with its pause).
func test_the_cook_s_ladle_boiling_water_and_knives() -> bool:
	var boss := await _begin(PackedVector2Array([Vector2(1.5, 6.5)]))
	var hero := AT + Vector3(0.0, 0.0, boss.body_radius + 1.2)
	_player.global_position = hero
	boss.become(Boss.COOK)
	boss.own_moves = false
	var windows: Array = []
	boss.window_opened.connect(func(blow: StringName, seconds: float) -> void: windows.append([blow, seconds]))
	check(boss.telegraph.ring_width > Telegraph.RING_WIDTH, "§7а.2 her outline thicker than the enemies'")
	boss.perform(Boss.LADLE)
	# 0.3 s before the first blow, then 0.2 s between the rest.
	var series := boss.tune(&"boss/cook/ladle_windup") + boss.tune(&"boss/cook/ladle_between") * (boss.tune(&"boss/cook/ladle_hits_max") - 1.0) + boss.tune(&"boss/cook/slam_windup")
	await _run(series + 0.1, false)
	_player.global_position = hero
	# Each ladle blow steps her on to the hero - back to her
	# spot, so the boiling water and the knives below start as before.
	boss.global_position = AT
	var blows := roundi(float(_taken.get(Boss.LADLE_TAG, 0.0)) / boss.tune(&"boss/cook/ladle_damage"))
	check(blows >= 3 and blows <= 4, "§7а.4 the ladle: 3-4 quick blows: %d" % blows)
	check_near(float(_taken.get(Boss.SLAM_TAG, 0.0)), boss.tune(&"boss/cook/slam_damage"), "§7а.4 and one from above: 12", 0.01)
	check(not boss.is_stunned() and boss.windup_left() == 0.0, "the ladle stuck: no blow")
	check(windows.size() == 1 and windows[0][0] == Boss.SLAM and is_equal_approx(float(windows[0][1]), boss.tune(&"boss/cook/slam_stuck")), "§7а.11 the window after the blow from above: %s" % [windows])
	await _run(1.0)
	_taken.clear()
	_player.global_position = hero
	boss.perform(Boss.BOIL)
	await _run(boss.tune(&"boss/cook/boil_windup") + 0.05, false)
	var drops := _player.get_tree().get_nodes_in_group(Boss.BOILING.DROP_GROUP)
	check(drops.size() >= 3 and drops.size() <= 4, "§7а.12 3-4 drops of boiling water thrown: %d" % drops.size())
	check(float(_taken.get(Boss.BOIL_TAG, 0.0)) == 0.0, "§7а.12 their red circles first: no harm yet")
	await _run(boss.tune(&"boss/cook/boil_warn") + 0.05, false)
	check_near(float(_taken.get(Boss.BOIL_TAG, 0.0)), boss.tune(&"boss/cook/boil_damage"), "§7а.12 the boiling water under the hero: 12", 0.01)
	var puddles := WaterPuddle.all(boss)
	check(puddles.size() >= 3 and puddles.size() <= 4, "§7а.4 3-4 boiling puddles: %d" % puddles.size())
	if not puddles.is_empty():
		_player.global_position = puddles[0].centre
		var before := float(_taken.get(Boss.BOIL_PUDDLE_TAG, 0.0))
		var waited := 0.0
		while waited < 0.6:
			await physics_frames(1)
			waited += 1.0 / 60.0
			_player.global_position = puddles[0].centre
			_player.health.heal(1000.0)
		check(float(_taken.get(Boss.BOIL_PUDDLE_TAG, 0.0)) - before >= boss.tune(&"boss/cook/boil_puddle_damage"), "§7а.4 a step into one burns")
	await _run(boss.tune(&"boss/cook/boil_puddle_sec") + 0.2)
	check(WaterPuddle.all(boss).is_empty(), "§7а.12 the puddles go after 6 s")
	# Her ladle's steps took her on to the hero.
	boss.global_position = AT
	boss.perform(Boss.KNIVES)
	# QA Q-26: each knife starts in front of her, beyond her body, on its line.
	var centre := Flat.of(boss.global_position)
	for direction: Vector3 in boss.ladle.knife_directions(boss.aim()):
		var start := boss.ladle.knife_start(direction) - centre
		check(start.dot(direction) >= boss.body_radius + Boss.LADLE_PART.KNIFE_FRONT - 0.01 and start.dot(boss.aim()) > 0.0, "Q-26 a knife starts in front of her: %s" % start)
	await _run(boss.tune(&"boss/cook/knives_windup") + 0.02)
	var knives := _player.get_tree().get_nodes_in_group(BossKnife.KNIFE_GROUP)
	check_eq(knives.size(), roundi(boss.tune(&"boss/cook/knives_count")), "§7а.4 a fan of 7 knives")
	var widest := 0.0
	for a: BossKnife in knives:
		check_near(a.speed, boss.tune(&"boss/cook/knives_speed"), "§7а.4 at 18 m/s", 0.01)
		for b: BossKnife in knives:
			widest = maxf(widest, rad_to_deg(a.direction.angle_to(b.direction)))
	check_near(widest, boss.tune(&"boss/cook/knives_fan"), "§7а.4 in a fan of 70°", 0.5)
	if PropModels.scene_of(BossKnife.MODEL) != null:
		# The author: a knife, not an arrow - the three of the model, cut apart.
		check_eq(BossKnife.knife_meshes().size(), 3, "the three knives of boss_knives")
		for knife: BossKnife in knives:
			var blade := knife.get_node_or_null(^"Blade") as MeshInstance3D
			check(blade != null and blade.mesh != null and blade.visible, "§7а.4 the knife is a knife of the model")
			if blade != null and blade.mesh != null:
				var box := blade.mesh.get_aabb()
				check(box.size.z > box.size.x * 1.5 and box.size.z > box.size.y * 3.0, "its blade along its flight, flat: %s" % box.size)
	await _run(1.5)
	var barrel := _player.get_tree().get_nodes_in_group(EnvTarget.GROUP)[0] as EnvTarget
	check(barrel.is_breakable(), "§7а.2 she touches nothing of the arena")
	_end()
	return true


## §7а.4, the cleaner: the sweep of the mop round her and its 2-3 wet
## zones (damage, the hero slower in them, dry at her change); the collapse of
## the ceiling (6-10 chunks, some aimed under the hero, lying in the way after);
## the general cleaning - a charge through the hero to the wall, stunned after
## it; two charges in phases 2-3.
func test_the_cleaner_s_sweep_collapse_and_charge() -> bool:
	var boss := await _begin()
	boss.become(Boss.CLEANER)
	var near := AT + Vector3(0.0, 0.0, boss.body_radius + 2.0)
	_player.global_position = near
	boss.perform(Boss.MOP)
	await _run(boss.tune(&"boss/cleaner/sweep_windup") + 0.05, false)
	check_near(float(_taken.get(HitInfo.TAG_MOP, 0.0)), boss.tune(&"boss/cleaner/sweep_damage"), "§7а.4 the sweep: 22", 0.01)
	var wet := WaterPuddle.all(boss).filter(func(puddle: WaterPuddle) -> bool: return puddle.is_wet())
	check(wet.size() >= 2 and wet.size() <= 3, "§7а.4 2-3 wet zones after it: %d" % wet.size())
	if not wet.is_empty():
		var zone: WaterPuddle = wet[0]
		var slowest := 1.0
		var waited := 0.0
		while waited < 1.1:
			await physics_frames(1)
			waited += 1.0 / 60.0
			_player.global_position = zone.centre
			_player.health.heal(1000.0)
			slowest = minf(slowest, _player.speed_scale)
		check(float(_taken.get(Boss.WET_TAG, 0.0)) >= boss.tune(&"boss/cleaner/wet_damage"), "§7а.4 a step into one hurts")
		check_near(slowest, boss.tune(&"boss/cleaner/wet_slow"), "§7а.4 and slows: x0.6 (68.4: x0.45)", 0.01)
		var away := AT + Vector3(0.0, 0.0, -7.0)
		waited = 0.0
		while waited < 0.3:
			await physics_frames(1)
			waited += 1.0 / 60.0
			_player.global_position = away
		check_near(_player.speed_scale, 1.0, "out of it, his walk again", 0.01)
	boss.change_now(Boss.COOK)
	await _run(boss.glitch_seconds() + 0.2)
	check(WaterPuddle.all(boss).filter(func(puddle: WaterPuddle) -> bool: return puddle.is_wet()).is_empty(), "§7а.5 the wet zones dry at her change")
	boss.become(Boss.CLEANER)
	_taken.clear()
	boss.perform(Boss.COLLAPSE)
	var fall := boss.tune(&"boss/cleaner/collapse_windup") + boss.tune(&"boss/cleaner/collapse_shadow") + boss.tune(&"boss/cleaner/collapse_every") * boss.tune(&"boss/cleaner/collapse_max") + 0.4
	await _run(fall)
	var chunks := _player.get_tree().get_nodes_in_group(FallingChunk.GROUP)
	check(chunks.size() >= 6 and chunks.size() <= 10, "§7а.4 6-10 chunks of plaster: %d" % chunks.size())
	var big := 0
	for chunk: FallingChunk in chunks:
		check(chunk.radius >= 0.5 - 0.001 and chunk.radius <= 1.5 + 0.001, "§7а.4 a chunk of 0.5-1.5 m: %.2f" % chunk.radius)
		var is_big := chunk.radius >= boss.tune(&"boss/cleaner/collapse_big_radius_min")
		big += 1 if is_big else 0
		check_near(chunk.damage, boss.tune(&"boss/cleaner/collapse_damage_big") if is_big else boss.tune(&"boss/cleaner/collapse_damage"), "§7а.4 a big one 20, the rest 15", 0.01)
		if PropModels.scene_of("rubble_pile") != null:
			var piece := chunk.get_node_or_null(^"Piece")
			check(piece != null and piece.find_children("*", "MeshInstance3D", true, false).size() > 0 and piece.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return not ((m as MeshInstance3D).mesh is BoxMesh)), "§7а.4 debris of task 5, not a box")
	check(big >= 2 and big <= 3, "§7а.4 2-3 big ones: %d" % big)
	check(float(_taken.get(FallingChunk.TAG, 0.0)) >= boss.tune(&"boss/cleaner/collapse_damage"), "§7а.4 some aimed under the hero")
	check(not _arena.layout.blocks.is_empty(), "§7а.4 the fallen ones lie in the way")
	await _run(boss.tune(&"boss/cleaner/collapse_block") + 0.5)
	check(_player.get_tree().get_nodes_in_group(FallingChunk.GROUP).is_empty() and _arena.layout.blocks.is_empty(), "§8ян.8 gone after its 2 s")
	_taken.clear()
	var crashes := [0]
	boss.crashed.connect(func() -> void: crashes[0] += 1)
	boss.global_position = AT
	boss.perform(Boss.CHARGE)
	var charges := 0
	var charging := false
	var waited := 0.0
	# The author: she was gone through the charge - its clip's file stands its
	# armature otherwise, she lay in the floor. Her head stays at her height.
	var lowest_head := INF
	var head := boss.look.skeleton.find_bone("mixamorig_Head") if boss.look != null and boss.look.skeleton != null else -1
	while waited < 5.0 and crashes[0] == 0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = HERO
		_player.health.heal(1000.0)
		if boss.state == Boss.State.CHARGE and not charging:
			charges += 1
		charging = boss.state == Boss.State.CHARGE
		if charging and head >= 0:
			var at := boss.look.skeleton.to_global(boss.look.skeleton.get_bone_global_pose(head).origin)
			lowest_head = minf(lowest_head, at.y - boss.global_position.y)
			var off := Vector2(at.x - boss.global_position.x, at.z - boss.global_position.z).length()
			check(off < 1.0, "§7а.4 her model runs with her: %.2f m off" % off)
	if head >= 0:
		check(lowest_head > 1.6, "§7а.4 through the charge she stands: head at %.2f m" % lowest_head)
	check_near(float(_taken.get(HitInfo.TAG_CHARGE, 0.0)), boss.tune(&"boss/cleaner/charge_damage"), "§7а.4 the charge through the hero: 25", 0.01)
	check(crashes[0] == 1 and charges == 1, "§7а.4 phase 1: one charge, then the crash: %d, %d" % [charges, crashes[0]])
	check(boss.state == Boss.State.RECOVERY and absf(boss.state_left() - boss.tune(&"boss/cleaner/charge_stun")) < 0.2, "§7а.4 stunned 2 s after it")
	await _run(2.5)
	boss.phase = 2
	boss.runs.charges_left = 0  # As a change into phase 2 leaves it (no charge of phase 1's AI armed); a fresh turn.
	boss.become(Boss.CLEANER)
	boss.global_position = AT
	crashes[0] = 0
	charges = 0
	boss.perform(Boss.CHARGE)
	waited = 0.0
	while waited < 8.0 and crashes[0] == 0 and not boss.is_stunned():
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.health.heal(1000.0)
		if boss.state == Boss.State.CHARGE and not charging:
			charges += 1
		charging = boss.state == Boss.State.CHARGE
	check(charges >= 2 and charges <= roundi(boss.tune(&"boss/cleaner/charge_turns")), "§7а.4 phases 2-3: a charge again after her first crash, 4 at most; till a stun (§8яц.7): %d" % charges)
	_end()
	return true


## Rules §8в.12: no waves at the boss - the loop's
## phantoms come with the concierge's whistle (3-4 at psychosis 80), within her
## 8; the wave of her shield never brings one.
func test_the_loop_s_phantoms_come_with_her_whistle() -> bool:
	var boss := await _begin()
	for knob: StringName in [&"boss/switch_sec_1", &"boss/concierge/check_first", &"boss/concierge/check_every",
			&"boss/concierge/whistle_every_min", &"boss/concierge/whistle_every_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"drum/enabled", Tuning.Op.SET, 1.0)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var psychosis := PsychosisLoop.new()
	add_node(psychosis)
	psychosis.setup(controller)
	controller.setup(rng)
	controller.add_psychosis(80.0, false)
	check(controller.is_enabled() and controller.psychosis_total() >= 70.0, "the loop at psychosis 80")
	boss.become(Boss.CONCIERGE)
	boss.tenants.whistle_in(1000.0)
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	var mine := boss.tenants.my_creeps()
	var phantoms := mine.filter(func(creep: Node) -> bool: return Phantom.is_phantom(creep))
	check(phantoms.size() >= 3 and phantoms.size() <= 4, "§8в.12 3-4 phantoms with her whistle at 70+: %d" % phantoms.size())
	check(mine.size() - phantoms.size() >= 4 and mine.size() - phantoms.size() <= 5, "her 4-5 creeps as before")
	check(mine.size() <= 8, "§8в.12 within her 8: %d" % mine.size())
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	check(boss.tenants.my_creeps().size() <= 8, "§8в.12 a second whistle: still no more than 8: %d" % boss.tenants.my_creeps().size())
	for creep in boss.tenants.my_creeps():
		creep.queue_free()
	await _run(0.2)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	var wave := boss.tenants.shield_wave()
	check(not wave.is_empty() and wave.all(func(creep: Node) -> bool: return not Phantom.is_phantom(creep)), "§8в.12 never a phantom in her shield's wave")
	check(boss.tenants.my_creeps().all(func(creep: Node) -> bool: return not Phantom.is_phantom(creep)), "nor with it")
	_end()
	return true


## Rules §8в.16 (the hero never stuck in the stone): a chunk landing on
## the hero, standing still, sets him out of its footprint - free to walk - and
## by a wall not into the wall; a creep under one is set out too.
func test_a_chunk_does_not_shut_the_hero_in() -> bool:
	var boss := await _begin()
	boss.become(Boss.CLEANER)
	boss.global_position = AT + Vector3(-8.0, 0.0, -4.0)
	var spots := [HERO, Vector3(11.0, 0.0, 6.0), Vector3(-6.0, 0.0, 7.6)]
	for spot: Vector3 in spots:
		_player.global_position = spot
		_player.velocity = Vector3.ZERO
		var chunk := FallingChunk.new().setup(boss, spot, 0.3, 0.0, 1.5, 5.0)
		_arena.add_child(chunk)
		var waited := 0.0
		while waited < 1.0 and not chunk.is_lying():
			await physics_frames(1)
			waited += 1.0 / 60.0
		await physics_frames(2)
		var half := chunk.radius * FallingChunk.FOOTPRINT * 0.5
		var off := _player.global_position - spot
		check(chunk.is_lying() and (absf(off.x) >= half + 0.4 or absf(off.z) >= half + 0.4),
			"§8в.16 set out of the stone from %s: %.2f, %.2f off" % [spot, off.x, off.z])
		var room := _arena.layout.bounds().grow(-0.4 + 0.001)
		var local := _arena.to_local(_player.global_position)
		check(room.has_point(Vector2(local.x, local.z)), "§8в.16 not into the wall: %s" % _player.global_position)
		var away := Vector3(off.x, 0.0, off.z).normalized()
		check(not _player.test_move(_player.global_transform, away * 0.5), "§8в.16 free to walk away from %s" % spot)
		chunk.queue_free()
		await physics_frames(2)
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(4.0, 0.0, -3.0)
	add_node(creep)
	await physics_frames(2)
	var under := creep.global_position
	var fallen := FallingChunk.new().setup(boss, under, 0.3, 0.0, 1.2, 5.0)
	_arena.add_child(fallen)
	var left := 1.0
	while left > 0.0 and not fallen.is_lying():
		await physics_frames(1)
		left -= 1.0 / 60.0
	var gone := creep.global_position - under
	var reach := 1.2 * FallingChunk.FOOTPRINT * 0.5 + creep.body_radius
	check(absf(gone.x) >= reach or absf(gone.z) >= reach, "§8в.16 a creep set out too: %.2f, %.2f" % [gone.x, gone.z])
	fallen.queue_free()
	creep.queue_free()
	_end()
	return true



## Seed 86 (boss_lobby): two chunks on one spot - a small one, then a big
## one - with three lying round, the hero standing there at a dash's end (his
## body off PLAYER_BODY): each sets him out of its footprint, never inside one
## lying - free to walk.
func test_two_chunks_on_one_spot_never_shut_him_in() -> bool:
	var boss := await _begin()
	boss.become(Boss.CLEANER)
	boss.global_position = AT + Vector3(-8.0, 0.0, -4.0)
	var spot := Vector3(0.5, 0.0, 4.0)
	# The three lying round, as at seed 86 (from the hero: +0.6/+1.8, -0.9/+1.5).
	for lying_at: Array in [[Vector3(1.13, 0.0, 5.79), 1.39], [Vector3(1.13, 0.0, 5.79), 0.75], [Vector3(-0.43, 0.0, 5.51), 1.38]]:
		var lying := FallingChunk.new().setup(boss, lying_at[0], 0.05, 0.0, lying_at[1], 30.0)
		_arena.add_child(lying)
	await physics_frames(30)
	_player.global_position = spot
	_player.velocity = Vector3.ZERO
	await physics_frames(2)
	var small := FallingChunk.new().setup(boss, spot, 0.2, 0.0, 0.74, 30.0)
	var big := FallingChunk.new().setup(boss, spot, 0.5, 0.0, 1.48, 30.0)
	_arena.add_child(small)
	_arena.add_child(big)
	# At a dash's end held by a body near: his body off PLAYER_BODY.
	_player.collision_layer = _player.collision_layer & ~Layers.PLAYER_BODY
	var waited := 0.0
	while waited < 1.0 and not small.is_lying():
		await physics_frames(1)
		waited += 1.0 / 60.0
	await physics_frames(2)
	# As at seed 86: the small one down, the big one still to come - he is out of it now.
	check(small.is_lying() and not big.is_lying(), "control: the small one lies first")
	var small_half := small.radius * FallingChunk.FOOTPRINT * 0.5
	var first := _player.global_position - spot
	check(absf(first.x) >= small_half + 0.3 or absf(first.z) >= small_half + 0.3, "out of the small one as it lands: %.2f, %.2f off" % [first.x, first.z])
	check(_player.blocking_body(_player.global_position) == null, "inside nothing as it lands: %s" % _player.blocking_body(_player.global_position))
	_player.collision_layer = _player.collision_layer | Layers.PLAYER_BODY
	while waited < 2.0 and not big.is_lying():
		await physics_frames(1)
		waited += 1.0 / 60.0
	await physics_frames(2)
	check(small.is_lying() and big.is_lying(), "control: both lie")
	for chunk: FallingChunk in [small, big]:
		var half := chunk.radius * FallingChunk.FOOTPRINT * 0.5
		var off := _player.global_position - spot
		check(absf(off.x) >= half + 0.3 or absf(off.z) >= half + 0.3, "out of the r %.2f one: %.2f, %.2f off" % [chunk.radius, off.x, off.z])
	check(_player.blocking_body(_player.global_position) == null, "inside nothing: %s in %s" % [_player.global_position, _player.blocking_body(_player.global_position)])
	_end()
	return true


## Seed 6 (boss_lobby): no way out free even further (a corner of
## things) - the last way out is the nav's open cell for the body's radius, out
## of the chunk's square, free in the layout; never the nearest taken one.
func test_the_last_way_out_is_an_open_cell_out_of_the_square() -> bool:
	var boss := await _begin()
	var spot := Vector3(-9.0, 0.0, -6.0)
	var chunk := FallingChunk.new().setup(boss, spot, 5.0, 0.0, 1.48, 30.0)
	_arena.add_child(chunk)
	await physics_frames(2)
	var half := chunk.radius * FallingChunk.FOOTPRINT * 0.5
	var radius := boss.body_radius
	var reach := half + radius + FallingChunk.SET_OUT_GAP
	var way := chunk.nav_way(chunk.ways_round(Vector2.ZERO, reach), reach, radius)
	check(way.is_finite(), "an open cell found")
	if way.is_finite():
		check(absf(way.x) >= reach - 0.01 or absf(way.y) >= reach - 0.01, "out of the square: %s (reach %.2f)" % [way, reach])
		var local := _arena.to_local(Vector3(spot.x + way.x, 0.0, spot.z + way.y))
		check(_arena.layout.is_free(Vector2(local.x, local.z), radius), "free in the layout for her: %s" % local)
	chunk.queue_free()
	_end()
	return true


## §7: each blow its red telegraph, the keys' way back too: in flight a live thin red line from the keys to
## where they go - the turn out, her hand back, where she stands now even moved - paler and thinner than her
## windup's strip; gone with the keys. They fly bigger, a red trail.
func test_the_keys_flight_drawn_to_where_they_go() -> bool:
	var boss := await _begin()
	for knob: StringName in [&"boss/switch_sec_1", &"boss/concierge/check_first", &"boss/concierge/check_every",
			&"boss/concierge/whistle_every_min", &"boss/concierge/whistle_every_max", &"boss/concierge/keys_pause_min",
			&"boss/concierge/keys_pause_max", &"boss/concierge/keys_pause_crowd"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	boss.become(Boss.CONCIERGE)
	boss.tenants.whistle_in(1000.0)
	_player.global_position = AT + Vector3(0.0, 0.0, 5.0)
	boss.perform(Boss.KEYS)
	var keys: BossKeysThrow = null
	var out_ends: Array[float] = []
	var back_misses: Array[float] = []
	var moved := false
	var line: Telegraph = null
	var seen := false
	var frames := 0
	while frames < 300:
		await physics_frames(1)
		frames += 1
		_player.health.heal(1000.0)
		var flying := _player.get_tree().get_nodes_in_group(BossKeysThrow.GROUP)
		if flying.is_empty():
			if seen:
				break
			continue
		seen = true
		keys = flying[0] as BossKeysThrow
		line = keys.line()
		if out_ends.is_empty() and back_misses.is_empty():
			check(line.visible, "47 a line as they leave her hand")
		var far := Vector2(keys.line_end.x, keys.line_end.z)
		if keys.going_out():
			out_ends.append(far.distance_to(Vector2(keys.turn_point().x, keys.turn_point().z)))
		else:
			if not moved:
				# She steps aside as they come back: the line follows her.
				boss.global_position += Vector3(2.5, 0.0, 0.0)
				moved = true
				continue
			var her := Vector2(boss.global_position.x, boss.global_position.z)
			back_misses.append(far.distance_to(her))
			var drawn := line.mesh.get_aabb().grow(LINE_GROW)
			if back_misses.size() == 2:
				check(drawn.has_point(Vector3(her.x, Telegraph.FLOOR_Y, her.y)), "47 the line drawn to her, moved: %s" % her)
	check(not out_ends.is_empty() and out_ends.max() < 0.01, "47 out: to their turn")
	check(back_misses.size() >= 2 and back_misses.max() < 0.01, "47 back: to her, where she stands now (moved 2.5 m): %s" % [back_misses.slice(0, 3)])
	check(seen and frames < 300 and not is_instance_valid(line), "47 the keys in her hand: no line")
	check(BossKeysThrow.LINE_WIDTH < Telegraph.LINE_MAX_WIDTH and BossKeysThrow.LINE_ALPHA < Telegraph.ALPHA_ZONE, "47 thinner and paler than her windup's strip")
	_end()
	return true


## §7а.4, the concierge: her keys out and back (hit twice); her whistle
## (4-5 of her creeps, no more than 8 on the floor); her check of documents -
## her shield while its amber wave lives, nothing hurts her, broken by the wave
## dead (stunned 2 s) or by a creep flung into her; at her change her shield
## falls and her creeps go out through the doors.
func test_the_concierge_s_keys_whistle_and_check() -> bool:
	var boss := await _begin()
	# Her own blows held off: the test calls each.
	for knob: StringName in [&"boss/switch_sec_1", &"boss/concierge/check_first", &"boss/concierge/check_every",
			&"boss/concierge/whistle_every_min", &"boss/concierge/whistle_every_max", &"boss/concierge/keys_pause_min",
			&"boss/concierge/keys_pause_max", &"boss/concierge/keys_pause_crowd"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	boss.become(Boss.CONCIERGE)
	# Her waves' keys wait for no pause between keys - her own moves off.
	boss.own_moves = false
	boss.tenants.whistle_in(1000.0)
	var line := AT + Vector3(0.0, 0.0, 5.0)
	_player.global_position = line
	boss.perform(Boss.KEYS)
	var waited := 0.0
	while waited < boss.tune(&"boss/concierge/keys_windup") + 2.5:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = line
		_player.health.heal(1000.0)
	check_near(float(_taken.get(BossKeysThrow.TAG, 0.0)), boss.tune(&"boss/concierge/keys_damage") * 2.0, "§7а.4 the keys hit him out and back: 2 x 10", 0.01)
	check(_player.get_tree().get_nodes_in_group(BossKeysThrow.GROUP).is_empty(), "and are back in her hand")
	var shields: Array = []
	boss.shield_broken.connect(func(cause: StringName) -> void: shields.append(cause))
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	var mine := boss.tenants.my_creeps().size()
	check(mine >= 4 and mine <= 5, "§7а.4 the whistle: 4-5 creeps of hers: %d" % mine)
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	check(boss.tenants.my_creeps().size() <= 8, "§7а.4 no more than 8 on the floor: %d" % boss.tenants.my_creeps().size())
	for creep in boss.tenants.my_creeps():
		creep.queue_free()
	await _run(0.2)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	check(boss.tenants.shielded, "§7а.4 the check: her shield")
	var wave := boss.tenants.shield_wave()
	check(wave.size() >= 4 and wave.size() <= 6, "its own wave of 4-6: %d" % wave.size())
	check(wave.all(func(creep: Enemy) -> bool: return creep.get_node_or_null(^"Armband") != null), "with amber armbands")
	var hp := boss.health.hp
	_hit(boss, 50.0)
	check_near(boss.health.hp, hp, "§7а.4 under the shield nothing hurts her", 0.01)
	for creep in wave:
		creep.hurtbox.take_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE, _player))
	await _run(0.2)
	check(not boss.tenants.shielded and shields == [&"wave"], "§7а.4 its wave dead: the shield broken: %s" % [shields])
	check(boss.state == Boss.State.RECOVERY and boss.state_left() > boss.tune(&"boss/concierge/check_stun") - 0.4, "§7а.4 stunned 2 s")
	await _run(2.5)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	check(boss.tenants.shielded, "control: the shield again")
	await _run(2.5)
	for creep in boss.tenants.my_creeps():
		creep.queue_free()
	await _run(0.2)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	boss.change_now(Boss.COOK)
	check(not boss.tenants.shielded and shields.back() == &"change", "§7а.5 her change: the shield falls: %s" % [shields])
	var going := boss.tenants.leaving_count()
	check(going >= 4, "§7а.5 her creeps go: %d" % going)
	await _run(boss.tune(&"boss/concierge/leave_sec") + 0.3)
	var left := _player.get_tree().get_nodes_in_group(Groups.ENEMIES).filter(func(n: Node) -> bool: return n.has_meta(Boss.TENANT_META) and not n.is_queued_for_deletion())
	check(left.is_empty(), "§7а.5 out through the doors in 2 s: %d left" % left.size())
	_end()
	return true


## The broken glasses lying in the room.
func _wrecks() -> int:
	return tree.root.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is SHIELD_WRECK).size()


## Her check of documents, till her shield stands; its glass.
func _her_glass(boss: Boss) -> GLASS:
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 0.1)
	check(boss.tenants.shielded, "control: her shield")
	return boss.get_node_or_null(^"Glass") as GLASS


## §7а.4: her shield is the enemies' armoured glass all round her: it rises, rings at a blow from any side and never
## wears down, falls in shards as it breaks; at her change it goes back in its rail whole.
func test_her_shield_s_glass_rises_rings_breaks_and_sinks() -> bool:
	var boss := _begin()
	Tuning.add_modifier(SOURCE, &"boss/switch_sec_1", Tuning.Op.SET, 1000.0)
	boss.become(Boss.CONCIERGE)
	boss.own_moves = false
	var glass := await _her_glass(boss)
	var sheet := glass.get_node(^"Sheet") as Node3D
	check(glass.visible and sheet.scale.y < 1.0, "it rises as it holds: %.2f" % sheet.scale.y)
	await _run(GLASS.RISE_SEC)
	check(is_equal_approx(sheet.scale.y, 1.0), "whole in a moment")
	for side: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT]:
		_player.global_position = boss.global_position + side * 2.5
		check(not glass.is_ringing(), "control: the glass still")
		_hit(boss, 50.0)
		check(glass.is_ringing(), "a blow from %s rings on it" % side)
		await _run(GLASS.RING_SEC + 0.1)
	check(boss.tenants.shielded and _wrecks() == 0, "whole after them")
	# All of her wave in from the doors: a blow lands on them now.
	await _run(1.0)
	for creep in boss.tenants.shield_wave():
		creep.hurtbox.take_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE, _player))
	await _run(0.2)
	check(not boss.tenants.shielded and not glass.visible, "its wave dead: the glass is gone")
	check_eq(_wrecks(), 1, "in shards on the floor")
	await _run(SHIELD_WRECK.CRACK_SEC + SHIELD_WRECK.GONE_SEC + 0.3)
	check_eq(_wrecks(), 0, "the shards go")
	check(await _her_glass(boss) == glass and glass.visible, "it stands again")
	await _run(GLASS.RISE_SEC)
	boss.change_now(Boss.COOK)
	await _run(GLASS.RISE_SEC * 0.5)
	check(glass.visible and sheet.scale.y < 1.0, "her change: it goes down")
	await _run(GLASS.RISE_SEC)
	check(not glass.visible and _wrecks() == 0, "whole into its rail, no shard")
	_end()
	return true
