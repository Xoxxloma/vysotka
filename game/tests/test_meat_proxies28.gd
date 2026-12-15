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
			check(Workshops.fused_lines(layout) == Workshops.fused_lines(bare), "%s: the fused's lines as they were" % label)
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
	await frames(6)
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
		check(look.animation_player.is_playing() and String(look.animation_player.current_animation).ends_with(String(_clip_of(figure))), "§5 in its stance (No. 62: seated in its chair): %s" % look.animation_player.current_animation)
		phases.append(look.animation_player.current_animation_position)
		if bool(figure.get(&"seated")):
			await _check_seated(figure)
		else:
			await _check_cable_and_twitch(figure)
	if phases.size() > 1:
		phases.sort()
		check(phases[-1] - phases[0] > 0.2, "§5 each at its own phase: %s" % [phases])
	# Still breathing a second on (slice A's stood still: the look's hold of its
	# walk's frame paused the stance a blend after it came).
	await seconds(1.0)
	for node in figures:
		var looks := (node as Node3D).find_children("*", "CharacterVisual", true, false)
		if not looks.is_empty() and (looks[0] as CharacterVisual).has_model():
			var player := (looks[0] as CharacterVisual).animation_player
			check(player.is_playing() and String(player.current_animation).ends_with(String(_clip_of(node))), "§5 breathing on, a second later: %s" % player.current_animation)
	return true


func _clip_of(figure: Node) -> StringName:
	return MeatProxies.SEATED_NAME if bool(figure.get(&"seated")) else MeatProxies.STANCE_NAME


## No. 62 (the lead): 1-2 of each workshop's seated, each at a machine - its
## chair's back to it (under FLUSH), facing the room, its body the chair's and its
## legs' (SEATED_SIZE along its facing); none seated in the checkpoint nor where
## no machine is (the shaft room's winches and trunks are none).
func test_the_seated_at_machines() -> bool:
	var seen := 0
	for id in _places():
		var form := _form(id)
		if MeatProxies.count_range(form).y == 0:
			continue
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), seed)
				var label := "%s%s seed %d" % [id, " mirrored" if mirrored else "", seed]
				var seated: Array[int] = []
				for index in MeatProxies.of(layout):
					if MeatProxies.is_seated(layout, index):
						seated.append(index)
				if not Workshops.FACTORY_FORMS.has(form) or Workshops.fused_machines(layout).is_empty():
					check(seated.is_empty(), "No. 62 %s: none seated here (no machines)" % label)
					continue
				# The shaft room's four small machines stand flush by its walls and its
				# shaft: a chair and the legs before it leave no 2.5 m way (R-55) - none
				# seated there may be (the probe: every spot of theirs fails it).
				var least := 0 if id == &"t2_shaft_room" else MeatProxies.SEATED_COUNT.x
				check(seated.size() >= least and seated.size() <= MeatProxies.SEATED_COUNT.y, "No. 62 %s: %d-%d seated (%d)" % [label, least, MeatProxies.SEATED_COUNT.y, seated.size()])
				for index in seated:
					seen += 1
					var rect := layout.obstacles[index]
					check(is_equal_approx(maxf(rect.size.x, rect.size.y), MeatProxies.SEATED_SIZE.y) and is_equal_approx(minf(rect.size.x, rect.size.y), MeatProxies.SEATED_SIZE.x), "%s: its body the chair's and its legs': %s" % [label, rect.size])
					var yaw := deg_to_rad(-layout.obstacle_yaw(index))
					# Its front (a look's -Z) turned by its yaw; its back the other way.
					var front := Vector2(-sin(yaw), -cos(yaw))
					var back_edge := rect.get_center() - front * (MeatProxies.SEATED_SIZE.y * 0.5 + MeatProxies.BACK_GAP)
					var at_machine := false
					for machine in Workshops.fused_machines(layout):
						at_machine = at_machine or machine.grow(0.05).has_point(back_edge)
					check(at_machine, "No. 62 %s: its chair's back to a machine (%s)" % [label, back_edge])
	check(seen > 0, "control: seated proxies seen")
	return true


## No. 62 in a room: its chair at its back, the sitter's hips over the chair's
## seat, its feet over the floor, its nape's cable to the chair's socket, the
## chair's own over the floor to its end (to the machine).
func _check_seated(figure: Node3D) -> void:
	var chair := figure.get(&"chair") as Node3D
	check(chair != null and not chair.find_children("*", "MeshInstance3D", true, false).is_empty(), "No. 62 its chair (No. 9)")
	if chair == null:
		return
	var look := figure.get(&"look") as CharacterVisual
	var skeleton := look.skeleton
	var hips := skeleton.find_bone(MixamoClip.HIPS)
	var drawn := figure.to_local(skeleton.global_transform * skeleton.get_bone_global_pose(hips).origin)
	var seat: Vector3 = figure.call(&"chair_point", "Seat")
	check(absf(drawn.y - seat.y - MeatProxies.SEAT_HIPS_UP) < 0.04, "No. 62 its hips on the seat: %.2f over it" % (drawn.y - seat.y))
	check(Vector2(drawn.x - seat.x, drawn.z - seat.z).length() < 0.06, "and over its middle: %s" % (drawn - seat))
	check(seat.z > -MeatProxies.SEATED_SIZE.y * 0.5 and chair.position.z > 0.0, "the chair behind, the sitter facing out (its -Z)")
	for bone_name: String in ["LeftToeBase", "RightToeBase"]:
		var toe := skeleton.find_bone(MixamoClip.BONE_PREFIX + bone_name)
		if toe >= 0:
			var at := figure.to_local(skeleton.global_transform * skeleton.get_bone_global_pose(toe).origin)
			check(at.y > -0.03 and at.y < 0.15, "its %s over the floor, not in it: %.2f" % [bone_name, at.y])
			check(at.z > -MeatProxies.SEATED_SIZE.y * 0.5 - 0.05, "its feet in its body: %.2f" % at.z)
	var socket := figure.call(&"port") as Node3D
	var cable := figure.get(&"cable") as MeshInstance3D
	check(socket != null and cable != null and cable.mesh != null, "its nape's cable")
	if socket != null:
		_check_socket_light(socket)
	if socket != null and cable != null and cable.mesh != null:
		var box := cable.mesh.get_aabb()
		check(box.grow(0.05).has_point(cable.to_local(socket.global_transform * Vector3(0.0, 0.0, MeatProxies.CABLE_TOP * 0.8))), "from its socket")
		var port_at: Vector3 = figure.call(&"chair_point", "Port")
		check(box.grow(0.05).has_point(cable.to_local(figure.to_global(port_at))), "to the chair's socket (Port)")
	var chair_cable := figure.get(&"chair_cable") as MeshInstance3D
	check(chair_cable != null and chair_cable.mesh != null, "the chair's own cable")
	if chair_cable != null and chair_cable.mesh != null:
		var box := chair_cable.mesh.get_aabb()
		check(box.position.y <= MeatProxies.CABLE_FLOOR_Y + MeatProxies.CABLE_RADIUS + 0.01, "down on the floor: %.3f" % box.position.y)
		var to: Vector2 = figure.get(&"cable_to")
		var room := figure.get_parent() as Node3D
		check(box.grow(0.05).has_point(chair_cable.to_local(room.to_global(Vector3(to.x, MeatProxies.CABLE_FLOOR_Y, to.y)))), "to its end at the machine (later its port N1)")


## Slice B: its cable from its nape's socket - a piece on the socket, the rest
## down behind it to the floor and over the floor to its end; its head's twitch.
func _check_cable_and_twitch(figure: Node3D) -> void:
	var socket := figure.call(&"port") as Node3D
	check(socket != null, "§5 its socket (CablePort on its head)")
	if socket == null:
		return
	check(socket.find_child("CableTop", false, false) is MeshInstance3D, "§5 the cable's piece on the socket (it follows the head)")
	_check_socket_light(socket)
	var cable := figure.get(&"cable") as MeshInstance3D
	check(cable != null and cable.mesh != null, "§5 its cable")
	if cable == null or cable.mesh == null:
		return
	var box := cable.mesh.get_aabb()
	check(box.position.y <= MeatProxies.CABLE_FLOOR_Y + MeatProxies.CABLE_RADIUS + 0.01, "§5 its cable down on the floor: %.3f" % box.position.y)
	var start := cable.to_local(socket.global_transform * Vector3(0.0, 0.0, MeatProxies.CABLE_TOP * 0.8))
	check(box.grow(0.05).has_point(start), "§5 the cable from its socket")
	var to: Vector2 = figure.get(&"cable_to")
	var room := figure.get_parent() as Node3D
	var end := cable.to_local(room.to_global(Vector3(to.x, MeatProxies.CABLE_FLOOR_Y, to.y)))
	check(box.grow(0.05).has_point(end), "§5 the cable to what it stands against")
	var jerk := figure.get(&"jerk") as SkeletonModifier3D
	check(jerk != null and jerk.get_parent() is Skeleton3D, "§5 its head's twitch on its skeleton")
	if jerk == null:
		return
	check(float(jerk.get(&"period")) >= MeatProxies.TWITCH_SEC.x and float(jerk.get(&"period")) <= MeatProxies.TWITCH_SEC.y, "§5 a rare twitch: every %.1f s" % float(jerk.get(&"period")))
	var before := socket.global_basis
	jerk.set(&"into", MeatProxies.JERK_SEC * 0.5)
	await frames(2)
	var turned := rad_to_deg(before.get_rotation_quaternion().angle_to(socket.global_basis.get_rotation_quaternion()))
	check(turned > MeatProxies.JERK_DEG * 0.5, "§5 its head turned in the twitch (the socket with it): %.1f°" % turned)



## The lead (the author's concept): the socket's small amber light - steady, dim,
## the tech's amber (no signal's hue, not the allies' ochre).
func _check_socket_light(socket: Node3D) -> void:
	var ring := socket.find_child(MeatProxies.SOCKET_LIGHT, false, false) as MeshInstance3D
	check(ring != null, "its socket's amber light")
	if ring == null:
		return
	var glow := ring.material_override as StandardMaterial3D
	check(glow != null and glow.emission_enabled and glow.emission.is_equal_approx(NeonLook.AMBER), "the tech's amber, glowing")
	var hue := NeonLook.AMBER.h
	check(hue > 0.06 and hue < 0.1, "amber (hue %.3f), not the allies' ochre (0.10-0.145)" % hue)
	check(glow != null and glow.emission_energy_multiplier <= 2.0, "dim: %.1f" % (glow.emission_energy_multiplier if glow != null else -1.0))
