## Acceptance, rules 8yam.9 «Затопление»: water over the floor but the islands slows everyone (decree/flood_slow), the
## dashes recharge slower in it; «Разрядник» strikes every enemy in the water; the record. By F1 (decree/force at
## the flood's place in the game's order) in tier 2's first fighting room; the chain cast by the hero's effects as the
## drum casts it, its bolt reaching nobody (module/chain/first_range 0): what is struck is the water's.
extends "res://tests/qa/qa_base.gd"

const COLORS := preload("res://tests/qa/test_qa_colors.gd")
const FLOOD := preload("res://run/decrees/flood.gd")
const SLOW := 0.8
const ISLAND := 2.5
const KNOBS := {
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"wave/spawn_telegraph": 0.0,
	&"decree/force": 4.0, &"run/tiers": 2.0, &"run/start_tier": 2.0,
	# The chain's own bolt reaches nobody: the blows on the enemies are the water's (§8ям.9).
	&"module/chain/first_range": 0.0,
}


## The islands; the hero's run in the water x0.8 of his run on an island; no dash back in the water, back on an
## island; the record's counters.
func test_the_flood_slows_and_holds_the_dashes() -> bool:
	var flood: FLOOD = await _to_the_flood(31901)
	if flood == null:
		await finish()
		return true
	var islands: Array = flood.islands
	await _quiet()
	check(islands.size() >= 3 and islands.size() <= 5, "§8ям.9 3-5 islands: %d" % islands.size())
	for rect: Rect2 in islands:
		check(absf(rect.size.x - ISLAND) <= 0.3 and absf(rect.size.y - ISLAND) <= 0.3, "§8ям.9 an island ~2.5 x 2.5 m: %s" % rect.size)
		var middle := arena.to_global(Vector3(rect.get_center().x, 0.0, rect.get_center().y))
		check(not player.body_blocked_at(middle) and not arena.over_pit(middle, 0.5), "§8ям.9 an island on the free floor, stepped onto: %s" % rect)
		check(not flood.in_water(middle), "§8ям.9 an island is dry: %s" % rect)
	# His run: across an island (from its edge) against the same in the water.
	var island: Rect2 = islands[0]
	var dry := await _run_speed(arena.to_global(Vector3(island.position.x + 0.2, 0.0, island.get_center().y)), Vector3.RIGHT)
	var wet_at := _water_point(flood, islands, 6.0)
	check(wet_at.is_finite(), "control: open water 6 m clear of the islands")
	if wet_at.is_finite():
		var wet := await _run_speed(wet_at, Vector3.RIGHT)
		check(dry > 0.0 and absf(wet / dry - SLOW) <= 0.05, "§8ям.9 the hero's run in the water x0.8: %.2f against %.2f m/s on an island" % [wet, dry])
		# §8ям.9: in the water a charge comes back at decree/flood_water_recharge 0.25 of its pace
		# (player/dash_cooldown over it), on an island all at once; before the game reads that knob,
		# the older reading: none in the water, on an island as usual.
		var rate := game_knob(&"decree/flood_water_recharge")
		# From the press: the dash's own time first (no charge builds while it lasts), then
		# the cooldown at the water's rate.
		var back := game_knob(&"player/dash_duration") + game_knob(&"player/dash_cooldown") / rate if not is_nan(rate) and rate > 0.0 else INF
		place_player(wet_at)
		await game_seconds(2.0)
		var full := player.get_dash_charges()
		hold(&"move_right")
		await physics_frames(2)
		var dashed := clock.now
		await press_key(KEY_SPACE)
		await physics_frames(20)
		release(&"move_right")
		var after := player.get_dash_charges()
		check(after < full, "control: the dash took a charge: %d -> %d" % [full, after])
		if flood.in_water(player.global_position):
			if is_nan(rate):
				await game_seconds(2.0)
				check_eq(player.get_dash_charges(), after, "§8ям.9 in the water the dashes do not recharge (2 s)")
			else:
				check_near(rate, 0.25, "§8ям.9 decree/flood_water_recharge 0.25", 0.001)
				await game_seconds(maxf(dashed + back - 0.3 - clock.now, 0.0))
				check_eq(player.get_dash_charges(), after, "§8ям.9 in the water no charge back before %.1f s (x%.2f)" % [back, rate])
				await game_seconds(0.6)
				check_eq(player.get_dash_charges(), after + 1, "§8ям.9 in the water a charge back after %.1f s (x%.2f of its pace)" % [back, rate])
		# On an island: all at once (the new rule: both charges spent first, in 2 frames full); as usual before.
		if not is_nan(rate):
			# Back and forth (left, right) from the open water: never onto an island on the way.
			for i in player.get_dash_charges():
				var way := &"move_left" if i % 2 == 0 else &"move_right"
				hold(way)
				await physics_frames(2)
				await press_key(KEY_SPACE)
				await physics_frames(20)
				release(way)
			check(player.get_dash_charges() < player.get_max_dash_charges(), "control: charges spent before the island: %d" % player.get_dash_charges())
			var spent := player.get_dash_charges()
			place_player(arena.to_global(Vector3(island.get_center().x, 0.0, island.get_center().y)))
			await physics_frames(2)
			# On an island the dashes come back at their usual pace.
			check_eq(player.get_dash_charges(), spent, "§8ям.9 (task 51) stepped onto an island: no charge at once")
			await game_seconds(game_knob(&"player/dash_cooldown") * (player.get_max_dash_charges() - spent) + 0.3)
			check_eq(player.get_dash_charges(), player.get_max_dash_charges(), "§8ям.9 (task 51) on an island the dashes back at their usual pace")
		else:
			place_player(arena.to_global(Vector3(island.get_center().x, 0.0, island.get_center().y)))
			await game_seconds(1.5)
			check_eq(player.get_dash_charges(), player.get_max_dash_charges(), "§8ям.9 on an island the dashes recharge as usual")
	var stats: Dictionary = flood.counters
	check(stats.has("island_share") and stats.has("dashes"), "§8ям.9 the record: the share on the islands and the dashes: %s" % [stats.keys()])
	_no_signal_in_the_flood()
	await finish()
	return true


## 8yam.9: the water dark and murky, no teal and no red - the water's colour (its shader's water_color), the
## islands' decks, the splashes: none a signal (red, teal, violet, our ochre), as test_qa_colors reads them.
## Arena/Geometry/Flood - Water, Island<N>, the splashes' CPUParticles3D.
func _no_signal_in_the_flood() -> void:
	var root := arena.get_node_or_null(^"Geometry/Flood")
	check(root != null, "control: the flood's nodes (Arena/Geometry/Flood)")
	if root == null:
		return
	var colours: Array[Array] = []
	var water := root.get_node_or_null(^"Water") as MeshInstance3D
	check(water != null and water.material_override is ShaderMaterial, "control: the water's shader")
	if water != null and water.material_override is ShaderMaterial:
		# The game's water, the one the Trio's puddles are made of (test_qa_water47).
		var shader := (water.material_override as ShaderMaterial).shader
		check(shader != null and shader.resource_path == "res://art/water.gdshader", "47.5 the flood's water is res://art/water.gdshader, the Trio's puddles' too: %s" % [shader.resource_path if shader != null else "none"])
		var tint: Variant = (water.material_override as ShaderMaterial).get_shader_parameter(&"water_color")
		check(tint is Color, "control: the water's water_color")
		if tint is Color:
			colours.append(["the water", tint])
	for node in root.find_children("*", "", true, false):
		if node is MeshInstance3D and node != water:
			var mesh := node as MeshInstance3D
			var material: Material = mesh.material_override if mesh.material_override != null else (mesh.get_active_material(0) if mesh.mesh != null else null)
			if material is StandardMaterial3D:
				colours.append([String(node.name), (material as StandardMaterial3D).albedo_color])
		elif node is CPUParticles3D:
			colours.append([String(node.name), (node as CPUParticles3D).color])
	var wrong: Array[String] = []
	for pair: Array in colours:
		var kind: StringName = COLORS.signal_of(pair[1])
		if kind != &"":
			wrong.append("%s %s (%s)" % [pair[0], pair[1], kind])
	check(colours.size() >= 2, "control: the flood's colours read: %d" % colours.size())
	check(wrong.is_empty(), "§8ям.9 the water, the islands, the splashes - no signal colour: %s" % [wrong])


## One water for all: an enemy's pace in the water x0.8 of on an island; «Разрядник» strikes the ones in
## the water, not the one on an island.
func test_the_flood_slows_the_enemies_and_carries_the_chain() -> bool:
	var flood: FLOOD = await _to_the_flood(31902)
	if flood == null:
		await finish()
		return true
	var islands: Array = flood.islands
	await _quiet()
	var island: Rect2 = islands[0]
	var on_island := spawn(&"creep", arena.to_global(Vector3(island.get_center().x, 0.0, island.get_center().y)))
	var wet_at := _water_point(flood, islands, 4.0)
	check(wet_at.is_finite(), "control: open water clear of the islands")
	if not wet_at.is_finite():
		await finish()
		return true
	var in_water := spawn(&"creep", wet_at)
	var in_water_2 := spawn(&"creep", wet_at + Vector3(1.5, 0.0, 0.0))
	await physics_frames(5)
	var dry := on_island.pace()
	var wet := in_water.pace()
	check(dry > 0.0 and absf(wet / dry - SLOW) <= 0.02, "§8ям.9 an enemy's run in the water x0.8 (one water for all): %.3f against %.3f" % [wet, dry])
	# The current goes 10 m from the hero, in the water too.
	place_player(wet_at + Vector3(0.0, 0.0, 2.0))
	await physics_frames(1)
	var from := enemy_hits.size()
	(main.get(&"effects") as ModuleEffects).cast(&"chain")
	await physics_frames(5)
	var struck: Dictionary = {}
	for n in range(from, enemy_hits.size()):
		struck[enemy_hits[n]["enemy"]] = true
	check(struck.has(in_water) and struck.has(in_water_2), "§8ям.9 «Разрядник»: every enemy in the water struck (%d of 2)" % [int(struck.has(in_water)) + int(struck.has(in_water_2))])
	check(not struck.has(on_island), "§8ям.9 «Разрядник»: the one on an island not")
	await finish()
	return true


## Tier 2 with decree/force 4: up the stairs, to the first room the flood takes; the flood, or null.
func _to_the_flood(run_seed: int) -> FLOOD:
	MetaStore.reach_tier(2)
	await start_main(run_seed, KNOBS.merged({&"decree/force": _force_of(&"flood")}, true))
	no_hit_stop()
	keyboard_device()
	await physics_frames(5)
	if int(director.run.room) == 0:
		await _up_the_stairs()
	for step in 5:
		if director.decree_id() == &"flood":
			break
		await clear_room()
		await physics_frames(8)
		var kind := &""
		RunSteps.answer_finds(director)
		for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS]:
			if kind == &"" and door_of(k) != null:
				kind = k
		if kind == &"" or not await walk_through(kind):
			break
		await physics_frames(3)
	check_eq(director.decree_id(), &"flood", "control: the flood in a fighting room of tier 2 (room %d)" % int(director.run.room))
	var flood := director.decree() as FLOOD
	var until := clock.now + 6.0
	while flood != null and flood.islands.is_empty() and clock.now < until:
		await physics_frames(1)
	return flood


## The room quiet but its fight on (the flood ends with the room): a creep standing in its far corner,
## the rest killed, no more waves.
func _quiet() -> void:
	var size: Vector2 = arena.layout.size
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at := arena.to_global(Vector3(corner.x * (size.x / 2.0 - 1.5), 0.0, corner.y * (size.y / 2.0 - 1.5)))
		if not player.body_blocked_at(at) and not arena.over_pit(at, 0.6):
			var keeper := spawn(&"creep", at)
			waves.stop()
			for enemy in waves.get_enemies():
				if enemy != keeper:
					kill(enemy)
			await physics_frames(5)
			return
	check(false, "control: a free corner for the creep that keeps the fight on")


## His speed running `way` from `at` by the keys: its distance over 8 frames after 4 to get going.
func _run_speed(at: Vector3, way: Vector3) -> float:
	place_player(at)
	await physics_frames(3)
	var key := move_action(way)
	hold(key)
	await physics_frames(4)
	var from := player.global_position
	await physics_frames(8)
	var speed := flat_distance(player.global_position, from) / (8.0 * TICK)
	release(key)
	await physics_frames(3)
	return speed


## A free point in the water with `clear` m of water to its east (no island, no body, no pit), the room's
## middle outwards; INF with none.
func _water_point(flood: FLOOD, islands: Array, clear: float) -> Vector3:
	var size: Vector2 = arena.layout.size
	var x := -size.x / 2.0 + 1.0
	while x <= size.x / 2.0 - 1.0 - clear:
		var z := -size.y / 2.0 + 1.5
		while z <= size.y / 2.0 - 1.5:
			var ok := true
			var step := 0.0
			while ok and step <= clear:
				var at := arena.to_global(Vector3(x + step, 0.0, z))
				ok = flood.in_water(at) and not player.body_blocked_at(at) and not arena.over_pit(at, 0.6)
				for rect: Rect2 in islands:
					ok = ok and not rect.grow(0.6).has_point(Vector2(x + step, z))
				step += 0.5
			if ok:
				return arena.to_global(Vector3(x, 0.0, z))
			z += 1.0
		x += 1.0
	return Vector3.INF


## From the basement's stairs to the tier's room 1 (as test_qa_enemies21).
func _up_the_stairs() -> bool:
	RunSteps.answer_finds(director)
	var exit: Node3D = director.basement_exit()
	if exit == null:
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and clock.now < until:
		await physics_frames(1)
	await room_built()
	return int(director.run.room) == 1


## F1's decree/force for `id`: its place in the game's own order (8yap.1 took «Очередь» out of it).
static func _force_of(id: StringName) -> float:
	return float(Decree.in_order().find(id) + 1)
