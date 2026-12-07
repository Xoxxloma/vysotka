## Task 28 §5, docs/levels/tier2.md (61), the lead: the meat proxies - 3-5 a
## workshop, 1-2 in the checkpoint room, none elsewhere; each against a wall or a
## machine with R-55's ways kept, off the ways in (§8яи), the doors' fronts, the
## spawns, the hazards, the fused's rails; the hero's ways to the doors kept; by
## a seed of their own (the same room the same proxies). In the room: a figure
## (the model, its stance at its own phase), its box hidden, its body there; no
## enemy (no hurtbox, no red line).
extends TestCase

const SEEDS: Array[int] = [0, 7, 31]


func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.tier_pool(path, 2):
			if not out.has(id):
				out.append(id)
	out.append(RoomTemplates.TIER2_BOSS)
	out.append(StringName(RoomTemplates.T2_PREFIX + String(RoomTemplates.TIER_REST)))
	return out


func _form(id: StringName) -> StringName:
	return RoomTemplates.form_of(StringName(String(id).trim_prefix(RoomTemplates.T2_PREFIX)))


## `layout` without its proxies (a copy).
func _without(layout: RoomLayout) -> RoomLayout:
	var bare := layout.duplicate(true) as RoomLayout
	var kept: Array[Rect2] = []
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) != MeatProxies.KIND:
			kept.append(layout.obstacles[index])
	bare.obstacles = kept
	return bare


func test_how_many_and_where() -> bool:
	var workshops := 0
	for id in _places():
		var form := _form(id)
		var wanted := MeatProxies.count_range(form)
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), seed)
				var count := MeatProxies.of(layout).size()
				var label := "%s%s seed %d" % [id, " mirrored" if mirrored else "", seed]
				if wanted.y == 0:
					check_eq(count, 0, "§5 %s: none here" % label)
					continue
				workshops += 1
				check(count >= wanted.x and count <= wanted.y, "§5 %s: %d-%d proxies (%d)" % [label, wanted.x, wanted.y, count])
	check(workshops > 0, "control: workshops and the checkpoint among tier 2's places")
	return true


func test_each_stands_out_of_every_way() -> bool:
	for id in _places():
		if MeatProxies.count_range(_form(id)).y == 0:
			continue
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), SEEDS[1])
			var bare := _without(layout)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var solids := Assemblies.solids_of(layout)
			for index in MeatProxies.of(layout):
				var rect := layout.obstacles[index]
				var at := rect.get_center()
				var others := solids.duplicate()
				others.erase(rect)
				check(Assemblies.keeps_the_ways(rect, layout, others), "R-55 %s: proxy %s a touch or a way off the rest" % [label, rect])
				var against := false
				for solid: Rect2 in others + Assemblies.walls_of(layout):
					against = against or Assemblies.apart(rect, solid) < MeatProxies.FLUSH
				check(against, "%s: proxy %s against a wall or a thing" % [label, rect])
				for door in layout.doors:
					check(door.distance_to(at) >= MeatProxies.FROM_DOOR, "%s: proxy %s off a door's front" % [label, rect])
				check(at.distance_to(layout.player_spawn) >= MeatProxies.FROM_SPAWN, "%s: proxy %s off the hero's way in" % [label, rect])
				for point in layout.enemy_spawns:
					check(point.distance_to(at) >= MeatProxies.FROM_ENEMY_SPAWN, "%s: proxy %s off an enemy's spawn" % [label, rect])
				var cable := MeatProxies.cable_of(layout, index)
				check(not cable.is_empty(), "%s: proxy %s has its cable" % [label, rect])
				if not cable.is_empty():
					var to: Vector2 = cable["to"]
					check(to.distance_to(at) < 0.9, "%s: its cable to what it stands against (%.2f m)" % [label, to.distance_to(at)])
			# §8яи: a way in clear without them clear with them.
			for point in layout.entry_points:
				var inward := layout.inward_normal(point)
				if EntryPoints.walk_clear(bare, point, inward):
					check(EntryPoints.walk_clear(layout, point, inward), "§8яи %s: the way in at %s clear still" % [label, point])
			check(Workshops.rails(layout) == Workshops.rails(bare), "%s: the fused's rails as they were" % label)
			check(Workshops.doors_reached(layout) or not Workshops.doors_reached(bare), "§8с.13 %s: the hero reaches every door" % label)
	return true


func test_their_seed_their_own() -> bool:
	for id: StringName in [&"t2_lathe_hall", &"t2_foundry", StringName(RoomTemplates.T2_PREFIX + String(RoomTemplates.TIER_REST))]:
		var a := RoomTemplates.make(id, false, AssemblyPicks.new(), 11)
		var b := RoomTemplates.make(id, false, AssemblyPicks.new(), 11)
		check(a.obstacles == b.obstacles and a.decor == b.decor, "%s: the same room, the same proxies" % id)
		check(a.panels == b.panels and a.pipes == b.pipes and a.barrels == b.barrels and a.gas == b.gas, "%s: its hazards as ever" % id)
	return true


## In the room: a figure for each, its box hidden, its body there; no enemy.
func test_the_figures_in_the_room() -> bool:
	var layout := RoomTemplates.make(&"t2_lathe_hall", false, AssemblyPicks.new(), SEEDS[0])
	var proxies := MeatProxies.of(layout)
	check(not proxies.is_empty(), "control: proxies in the lathe hall")
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	await frames(4)
	var figures := arena.find_children("MeatProxy", "Node3D", true, false)
	check_eq(figures.size(), proxies.size(), "§5 a figure for each proxy")
	for index in proxies:
		var body := arena.find_child("Obstacle%d" % index, true, false)
		check(body is StaticBody3D, "its body (the hero stops at it)")
	var phases: Array[float] = []
	for node in figures:
		var figure := node as Node3D
		check(figure.find_children("*", "Hurtbox", true, false).is_empty(), "§5 no hurtbox: a blow passes through")
		var looks := figure.find_children("*", "CharacterVisual", true, false)
		if looks.is_empty() or not (looks[0] as CharacterVisual).has_model():
			check(not ArtModel.models_on(), "control: its model with the art on")
			continue
		var look := looks[0] as CharacterVisual
		check(not EnemyLine.is_lined(look.model), "§5 no enemy: no red line round it")
		check(look.animation_player.is_playing() and String(look.animation_player.current_animation).ends_with(String(MeatProxies.STANCE_NAME)), "§5 standing in its stance: %s" % look.animation_player.current_animation)
		phases.append(look.animation_player.current_animation_position)
	if phases.size() > 1:
		phases.sort()
		check(phases[-1] - phases[0] > 0.2, "§5 each at its own phase: %s" % [phases])
	return true
