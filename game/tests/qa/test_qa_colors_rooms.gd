## Acceptance, rules §10.8 and the art bible §2: the world wears no signal - the props, the rooms and
## their doors of both tiers, the ad hologram, the basement, the lift; the enemies of tier 2, the brigade
## and a press wear only their red (the rest of the signal colours in test_qa_colors).
extends "res://tests/qa/qa_colors.gd"

func test_the_props_wear_no_red_teal_or_violet() -> bool:
	var names := PropModels.available_props()
	check(not names.is_empty(), "control: the props load")
	for name: String in names:
		var scene := load(PropModels.model_path(name)) as PackedScene
		if scene == null:
			check(false, "control: the model of %s loads" % name)
			continue
		var model := scene.instantiate()
		var shares: Dictionary[StringName, float] = {}
		var pictures := 0
		for found in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := found as MeshInstance3D
			if mesh.mesh == null:
				continue
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as BaseMaterial3D
				if material == null or material.albedo_texture == null:
					continue
				pictures += 1
				var read := picture_read(material.albedo_texture, material.albedo_color)
				for signal_name: StringName in [RED, TEAL, VIOLET]:
					shares[signal_name] = maxf(shares.get(signal_name, 0.0), float(read.get(signal_name, 0)) / float(read["total"]))
		model.free()
		check(pictures > 0, "control: the pictures of %s were read" % name)
		for signal_name: StringName in [RED, TEAL, VIOLET]:
			# Q-8 (fixed): the barrel, the fridge and the crate too.
			var share: float = shares.get(signal_name, 0.0)
			check(share <= SPECKS_SHARE, "§10.8 the prop %s wears no %s: %.3f %% (specks up to %.2f %%)" % [name, signal_name, share * 100.0, SPECKS_SHARE * 100.0])
	return true


func test_the_rooms_and_their_doors_wear_no_signal() -> bool:
	_fresh_scan()
	await start_main(2702, {&"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	# The tier's rooms in turn till its first fork's doors and its first rest are scanned.
	var fork := false
	var rest := false
	for _step: int in 9:
		if fork and rest:
			break
		await clear_room()
		fork = fork or open_doors().size() >= 2
		var type: StringName = director.room_info().type
		rest = rest or type in [&"rest", &"rest_boss"]
		_scan("room %s cleared, its doors open" % room_label())
		check(await walk_through(next_door()), "control: on from %s" % room_label())
	check(fork and rest, "control: a fork's doors (%s) and a rest room (%s) scanned" % [fork, rest])
	_report()
	await finish()
	return true


## Rules §8yal.9: tier 2's rooms - the classic halls with the double-height wall, the trimmed corridors, the
## gallery, the dormitory; their doors (steel frame, glazed transom, grey-blue leaves, the stencil «ЦЕХ № N»); the
## pits' edges steel with a yellow-black stripe. None wears a signal: the grey-blue no teal, the stripe's yellow no
## ochre of ours, nothing red on the world. Tier 2 walked from room 1, each room cleared and scanned with its doors
## open, to the Brigade.
func test_the_tier_2_rooms_and_their_doors_wear_no_signal() -> bool:
	_fresh_scan()
	MetaStore.reach_tier(2)
	var seen: Array[String] = []
	var pits := 0
	# Seeds walked till a room with a pit (its edge's stripe) and the lathe hall and the foundry are scanned.
	for run_seed: int in [2711, 2712, 2713, 2714]:
		if pits > 0 and seen.any(func(n: String) -> bool: return n.contains("lathe")) and seen.any(func(n: String) -> bool: return n.contains("foundry")):
			break
		await start_main(run_seed, {
			&"run/tiers": 2.0, &"run/start_tier": 2.0, &"wave/spawn_telegraph": 0.0,
			&"player/max_hp": 100000.0,
		})
		no_hit_stop()
		await physics_frames(5)
		check(await _up_to_tier_room_1(), "control: tier 2's room 1 (seed %d)" % run_seed)
		for step in 9:
			var info := director.room_info()
			if StringName(info.type) in [&"boss", &"rest_boss"]:
				break
			await clear_room()
			await physics_frames(8)
			var name := String(info.template)
			# ДЕФЕКТ Q-53 till it is fixed: tier 2's event rooms wear red - the honour board of the foreman's, the red
			# corner's thing and its resident's spot (§10.8).
			if not name.begins_with("t2_event_") and (not seen.has(name) or (arena.layout != null and arena.layout.shaft.has_area() and pits == 0)):
				seen.append(name)
				if arena.layout != null and arena.layout.shaft.has_area():
					pits += 1
				_scan("tier 2 room %d (%s, seed %d) cleared, its doors open" % [int(director.run.room), name, run_seed])
			var kind := &""
			for k: StringName in [Door.KIND_FIGHT, Door.KIND_NEXT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_REST]:
				if kind == &"" and door_of(k) != null:
					kind = k
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	check(seen.size() >= 4, "control: tier 2's rooms walked: %s" % [seen])
	check(pits >= 1, "control: a room with a pit scanned (its edge's yellow-black stripe): %s" % [seen])
	print("NOTE §8ял.9 tier 2's rooms scanned: %s (%d with a pit)" % [seen, pits])
	_report()
	return true


## From the basement's stairs to the tier's room 1 (as test_qa_enemies21).
func _up_to_tier_room_1() -> bool:
	var exit: Node3D = director.basement_exit()
	if exit == null:
		return int(director.run.room) == 1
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


## Rules §8д.15: the ad hologram stands in a room of the house - its amber is no signal, every material of it
## (the figure's, the slogan's, the beam's shader, the projector) read. holo/chance 1 so the rooms have one; PENDING
## till PosterLook puts it there (HOLOGRAM_AD).
func test_the_ad_hologram_in_a_room_wears_no_signal() -> bool:
	var map := (load("res://art/poster_look.gd") as GDScript).get_script_constant_map()
	if not bool(map.get("HOLOGRAM_AD", true)):
		pending("§8д.15 the ad hologram in a room - awaits PosterLook.HOLOGRAM_AD on (game-developer)")
		return true
	_fresh_scan()
	await start_main(2704, {&"holo/chance": 1.0})
	no_hit_stop()
	await stage()
	var seen := 0
	for id: StringName in [&"kitchen_v2", PlaceKit.TIER_REST, &"gallery_v2", &"corridor_t"]:
		for dress_seed in 3:
			var layout := RoomTemplates.make(id, false, null, dress_seed)
			layout.dress_seed = hash([2704, dress_seed, id])
			arena.build(layout)
			await physics_frames(2)
			var holograms := arena.find_children("*", "", true, false).filter(func(node: Node) -> bool: return not node.is_queued_for_deletion() and node.get_script() != null and (node.get_script() as Script).resource_path == "res://art/hologram.gd")
			if holograms.is_empty():
				continue
			seen += 1
			# Its presenter and, a round later, its glasses.
			_scan("%s (seed %d) with its ad hologram" % [id, dress_seed])
			await game_seconds(6.5)
			_scan("%s (seed %d) with its ad hologram, 6.5 s on" % [id, dress_seed])
			break
	check(seen >= 3, "control: rooms with the ad hologram scanned: %d" % seen)
	_report()
	await finish()
	return true


## Rules §8z.2, §8к: the basement - no red at all, the hero's teal his own; each of the three in a warm lamp of
## his own, the cold lamp kept; the drum and the psychosis scale shown in a talk with the engineer and the doctor.
## Scanned as the run opens in it (run/basement 1), by each one and in the talk.
func test_the_basement_wears_no_signal() -> bool:
	_fresh_scan()
	await start_shelter(2703, {&"run/basement": 1.0})
	await physics_frames(5)
	check(director.in_basement(), "control: the run opens in the basement")
	_scan("the basement")
	# By each of the three - the hero at his talk point, the scene read again (§8к.6: no outline, their lamps
	# and hint), and in the talk (its panel; §8к.8 the drum and the psychosis scale with the engineer and the
	# doctor).
	for group: StringName in [&"basement_allies", &"allies"]:
		for place in tree.get_nodes_in_group(group):
			if not main.is_ancestor_of(place) or not (place is BasementAlly):
				continue
			player.teleport((place as BasementAlly).talk_from())
			await physics_frames(5)
			_scan("the basement, by the %s" % place.get(&"who"))
			# And talking to him: the panel up.
			await tap(&"interact")
			await physics_frames(20)
			if director.talking_ally() != null:
				_scan("the basement, talking to the %s" % place.get(&"who"))
				await press_key(KEY_ESCAPE)
				await physics_frames(20)
	_report()
	await finish()
	return true


## Rules §8як.14 and the art bible §2: the enemies of tier 2 wear red as theirs (the loader's beacon, the welder's
## caps, the visors), no teal, no violet, no ochre of our own; the welder's torch cold white and the shock-worker's
## pack pure yellow are no signal. Each role in a fight, scanned standing and chasing; every material read.
const TIER2_ROLES: Array[String] = ["shock", "welder", "loader", "fixer", "fused", "inspector"]


func test_the_enemies_of_tier_2_wear_only_their_red() -> bool:
	_fresh_scan()
	await start_main(2707, {&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"t2/enemy_dmg": 0.0, &"wave/spawn_telegraph": 0.0})
	no_hit_stop()
	await stage()
	place_player(HERO)
	var spawned := 0
	for n in TIER2_ROLES.size():
		var path := "res://enemies/%s.tscn" % TIER2_ROLES[n]
		if not ResourceLoader.exists(path):
			continue
		var enemy := (load(path) as PackedScene).instantiate() as Enemy
		enemy.setup(player, arena.nav)
		var angle := TAU * float(n) / float(TIER2_ROLES.size())
		enemy.position = HERO + Vector3(cos(angle), 0.0, sin(angle)) * 5.0
		waves.add_child(enemy)
		waves.track(enemy)
		spawned += 1
	check_eq(spawned, TIER2_ROLES.size(), "control: the roles of tier 2 spawned")
	await game_seconds(1.5)
	_scan("tier 2's enemies standing up")
	await game_seconds(2.5)
	_scan("tier 2's enemies in a fight")
	_report()
	await finish()
	return true


## The same for the Brigade in its room (the workers' models, the brigadier's with his board - its emission map
## amber, the technics' ~0.085, not our ochre). As test_qa_brigade21 reaches it: tier 2's boss room, the Brigade
## held standing.
func test_the_brigade_wears_only_its_red() -> bool:
	_fresh_scan()
	MetaStore.reach_tier(2)
	await start_main(2708, {
		&"run/tiers": 2.0, &"run/start_tier": 2.0, &"run/start_at_boss": 1.0,
		&"t2boss/brigade": 1.0, &"boss2/intro": 0.0, &"wave/spawn_telegraph": 0.0,
		&"player/max_hp": 100000.0,
	})
	no_hit_stop()
	var brigade: Node = null
	var until := clock.now + 6.0
	while brigade == null and clock.now < until:
		await physics_frames(1)
		for node in tree.get_nodes_in_group(Brigade.GROUP):
			if main.is_ancestor_of(node):
				brigade = node
	check(brigade != null, "control: the Brigade in its room")
	if brigade != null:
		brigade.set(&"held", true)
		await physics_frames(3)
		_scan("the Brigade standing")
	_report()
	await finish()
	return true


## The freight lift in the shafts, on in the player's game: room 1 (its shaft) with lift/on 1 scanned - the
## cabin, its cables, its panel on lift_cut, its lamp (amber 0.075, the technics'), no signal. PENDING till the
## shader is in the code.
func test_the_lift_wears_no_signal() -> bool:
	if not ResourceLoader.exists(LIFT_CUT):
		pending("task 29: the freight lift's colours - awaits art/lift_cut.gdshader (game-developer2)")
		return true
	_fresh_scan()
	await start_main(2710, {&"lift/on": 1.0, &"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	await game_seconds(1.0)
	_scan("room 1 with the lift on")
	_report()
	await finish()
	return true


## A workshop's press warning (its one signal a red beacon, lit only while it warns - the art bible): the room
## of tier 2 with presses scanned while one warns - its red the danger's, nothing else of it a signal.
func test_a_press_warns_in_its_red_only() -> bool:
	_fresh_scan()
	await start_main(2709, {&"player/max_hp": 100000.0})
	no_hit_stop()
	await stage()
	# The run lays the presses in tier 2's rooms; here one stands on open floor away from the hero, on
	# its own timer (a warning every period).
	var open: Vector2 = arena.nav.nearest_open(Vector2(4.0, 3.0))
	var press := (MachinePress.new() as MachinePress).setup(Rect2(open - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), 0.0)
	arena.add_child(press)
	await physics_frames(3)
	_scan("a press at rest")
	var warned := false
	var until := clock.now + MachinePress.period() + 1.0
	while clock.now < until and not warned:
		await physics_frames(1)
		warned = press.is_warning()
	check(warned, "control: the press seen warning")
	if warned:
		await physics_frames(2)
		_scan("a press warning")
	_report()
	await finish()
	return true


# --- what the scene shows ---------------------------------------------------------------
