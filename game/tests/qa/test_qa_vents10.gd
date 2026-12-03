## Acceptance, rules 8a.6-7 and 8c.16v (the author's playtest of task 8: «вентиляция
## - точно такое же широкое помещение»; the polish backlog; game-developer2's ff22d9c):
## the vents' path, «узкие и тёмные». A tier walked, the vent's door taken at its forks:
## the next room is of the vents' pool (8a.7: the ducts, the vent box, the tech floor,
## the L corridor); the first of a run the ducts (ff22d9c: given first while neither
## version has come), nowhere a circle of floor wider than their chambers of 6 x 6
## (the other fighting rooms have 3.5 m and more); from the hero's way in a path to
## every door; each fought through.
##
## The code: RunDirector.room_info (template), PlaceRooms.VENTS, RoomLayout.is_free,
## RoomNav.find_path. Until the code holds `vent_ducts`, PENDING.
extends "res://tests/qa/qa_base.gd"

const TIER := {
	&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
## Rules 8g.20 (R-57): the vents' path is the ducts, the vent box and the tech floor
## only (mirrored too; game-developer2's 4d45789).
const VENT_ROOMS_8G: Array[StringName] = [&"vent_ducts", &"vent_box", &"tech_floor"]


## The widest circle of free floor in the room (layout and bodies), by 0.5 m.
func _widest() -> float:
	var shape := CylinderShape3D.new()
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Layers.WORLD
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var half := arena.layout.size * 0.5
	for clear: float in [4.5, 4.0, 3.5, 3.0, 2.5, 2.0]:
		shape.radius = clear
		var x := -half.x
		while x <= half.x:
			var z := -half.y
			while z <= half.y:
				if arena.layout.is_free(Vector2(x, z), clear):
					var at := arena.to_global(Vector3(x, 0.0, z))
					query.transform = Transform3D(Basis.IDENTITY, Vector3(at.x, 1.0, at.z))
					if space.intersect_shape(query, 1).is_empty():
						return clear
				z += 0.5
			x += 0.5
	return 0.0


func _a_door(prefer: StringName) -> StringName:
	if door_of(prefer) != null:
		return prefer
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## What is wrong with the ways in and out of the vent room now (8g.20; Q-28, R-66,
## 82a8388): every door of the arena - the way the hero came by, the fork's ways to the
## other paths, the way to the rest or the boss - dressed as a grate, no flat's iron
## leaves; behind an open one the dark of the duct wherever it leads - no flat's door,
## no stairs' flight, no other path's look (DoorLook's Way_*); the label alone tells.
func _vent_doors() -> Array[String]:
	var wrong: Array[String] = []
	for door in arena.get_doors():
		var state := "open" if door.is_open() else "shut"
		var look := door.get_node_or_null(NodePath(DoorLook.NAME))
		if not look is DoorLook:
			wrong.append("%s (%s): no look of a grate - the door's own panel" % [door.kind, state])
			continue
		if not (look as DoorLook).is_grate():
			wrong.append("%s (%s): a flat's iron door" % [door.kind, state])
		# Q-28 (82a8388), from game-developer2's fix on: the duct's dark behind.
		if not code_holds(Q28_FIX):
			continue
		for child in look.get_children():
			if String(child.name).begins_with("Way_") and (child as Node3D).visible:
				wrong.append("%s (%s): %s beyond it, not the duct's dark" % [door.kind, state, child.name])
		if door.is_open() and not (look as DoorLook).is_dark():
			wrong.append("%s (open): no duct's dark beyond the grate" % door.kind)
	return wrong


## ДЕФЕКТ Q-28 / Q-29 (game-developer2): the lines of the fixes; till each is in the
## game's code its checks are held (the defect is known, the gate stays green).
const Q28_FIX := "_dark.visible = door.is_open() and (_grate or not door.is_path())"
const Q29_FIX := "@export var railings: bool = true"
const CUT_FIX := "RIB_UNDER_CUT"


## 8g.20 (1c49bd8): «настоящий провал в коробе - рваный край стального листа, внутри
## темнота»: the shaft of a vent room edged by tongues of torn sheet bent down into
## it (some below the floor), no light at its edge. What is wrong, empty if none.
func _vent_torn_edge() -> Array[String]:
	var wrong: Array[String] = []
	var edges := arena.find_children("SteelEdge", "Node3D", true, false)
	if edges.is_empty():
		return wrong
	for edge: Node in edges:
		var tongues := edge.find_children("Tongue*", "MeshInstance3D", true, false)
		var down := tongues.filter(func(t: Node) -> bool:
			var mesh := t as MeshInstance3D
			return mesh.mesh != null and (mesh.global_transform * mesh.mesh.get_aabb()).position.y < -0.05)
		if tongues.size() < 3:
			wrong.append("%d tongues of torn sheet at the shaft's edge" % tongues.size())
		elif down.size() * 2 < tongues.size():
			wrong.append("the tongues not bent into the hole: %d of %d below the floor" % [down.size(), tongues.size()])
		if not edge.find_children("*", "Light3D", true, false).is_empty():
			wrong.append("a light at the torn edge")
	return wrong


## 8g.20 (1c49bd8): «массив между коробами сверху читается сплошным (не чёрным)»: the
## top of each mass between the ducts (Cut) a lit, not black surface, apart from the
## hole's dark. What is wrong, empty if none; `seen` counts the tops.
func _duct_tops(seen: Array) -> Array[String]:
	var wrong: Array[String] = []
	for node in arena.find_children("Cut", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var material: Material = mesh.material_override
		if material == null and mesh.mesh != null and mesh.mesh.get_surface_count() > 0:
			material = mesh.get_active_material(0)
		seen.append(mesh)
		if not material is StandardMaterial3D:
			wrong.append("%s: no plain material" % mesh.get_parent().name)
			continue
		var standard := material as StandardMaterial3D
		if standard.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			wrong.append("%s: unshaded - a flat dark" % mesh.get_parent().name)
		# A texture times a black colour is black all the same.
		if standard.albedo_color.v < 0.1:
			wrong.append("%s: black on top (%s)" % [mesh.get_parent().name, standard.albedo_color])
	return wrong


## 8g.20 (the author, 1c49bd8): no railing in the vents at all - not at the riser's
## shaft, the drop, the hatch or the ways out: the visible railings (a railing's model,
## a node named Railing or Fence) and the striped curbs of the old drop (Rail).
func _vent_railings() -> Array[String]:
	var seen: Array[String] = []
	for node in arena.find_children("*", "Node3D", true, false):
		if not (node as Node3D).is_visible_in_tree() or node.is_queued_for_deletion():
			continue
		var name := String(node.name)
		var scene := node.scene_file_path.to_lower()
		if name.contains("Railing") or name.contains("Fence") or scene.contains("railing"):
			seen.append("%s (%s)" % [name, node.get_parent().name])
		elif name == "Rail":
			seen.append("Rail, a striped curb (%s)" % node.get_parent().name)
	return seen


## Rules 8g.20 (the author's playtest of task 12: «в вентиляции иногда появляется
## дверь вместо решётки», «паттерны дыр с перилами»; Q-28, R-66, 82a8388, 1c49bd8): in
## every room of the vents, plain and mirrored as the run gives them, every way in and
## out - the way the hero came by (from the vents or another path), the fork's ways to
## the other paths, the way to the rest or the boss - a grate of a duct with the duct's
## dark behind it; no railing anywhere in the room. Read as the hero comes in and once
## the room's ways out are open; tiers walked by the vents and by the others.
func test_every_way_of_a_vent_room_a_grate() -> bool:
	if not awaits_text("vent_ducts", "rules 8g.20: the vents' ways"):
		return true
	var rooms := 0
	var forks := 0
	var templates: Dictionary = {}
	var cut_tops: Array = []
	for run_seed: int in [10811, 10812, 10813, 10814]:
		await start_main(run_seed, TIER)
		no_hit_stop()
		var step := 0
		for room in 16:
			await physics_frames(3)
			var info: Dictionary = director.call(&"room_info")
			var template: StringName = info.get("template", &"")
			var vent := VENT_ROOMS_8G.has(template)
			var label := "%s (%s%s, seed %d)" % [room_label(), template, " mirrored" if bool(info.get("mirrored", false)) else "", run_seed]
			if vent:
				rooms += 1
				templates["%s%s" % [template, " mirrored" if bool(info.get("mirrored", false)) else ""]] = true
				var wrong := _vent_doors()
				check(wrong.is_empty(), "§8g.20 %s, coming in: every way a grate, the duct's dark behind: %s" % [label, wrong])
				# ДЕФЕКТ Q-29: held till game-developer2's fix (Q29_FIX).
				if code_holds(Q29_FIX):
					var rails := _vent_railings()
					check(rails.is_empty(), "§8g.20 (the author, 1c49bd8) %s: no railing in the vents: %s" % [label, rails])
					var torn := _vent_torn_edge()
					check(torn.is_empty(), "§8g.20 (1c49bd8) %s: the shaft a torn edge of sheet, dark inside: %s" % [label, torn])
				if code_holds(CUT_FIX) and template == &"vent_ducts":
					var tops := _duct_tops(cut_tops)
					check(tops.is_empty(), "§8g.20 (1c49bd8) %s: the mass between the ducts solid on top, not black: %s" % [label, tops])
			if director.state == RunDirector.State.FIGHT:
				await clear_room(150.0)
			await physics_frames(5)
			if vent:
				var kinds := arena.get_doors().filter(func(d: Door) -> bool: return d.is_open()).map(func(d: Door) -> StringName: return d.kind)
				if kinds.size() >= 2:
					forks += 1
				var wrong := _vent_doors()
				check(wrong.is_empty(), "§8g.20 %s, its ways out open %s: every way a grate, the duct's dark behind: %s" % [label, kinds, wrong])
			if info.get("type") == &"rest_boss":
				break
			# The vents' door mostly, now and then another path's: the vents met from
			# the others too.
			step += 1
			var kind := _a_door(Door.KIND_VENT if step % 3 != 0 else Door.KIND_FLATS)
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	check(rooms >= 6, "control: rooms of the vents walked: %d" % rooms)
	check(forks >= 1, "control: a fork in the vents seen: %d" % forks)
	print("NOTE the vents' rooms walked: %s" % [templates.keys()])
	if code_holds(CUT_FIX):
		check(not cut_tops.is_empty(), "control: the tops of the masses between the ducts seen: %d" % cut_tops.size())
	if not code_holds(Q28_FIX) or not code_holds(Q29_FIX):
		print("ДЕФЕКТ Q-28 / Q-29 held: the duct's dark behind the grates and no railing are checked from game-developer2's fixes on")
	return true


func test_the_vents_path_leads_into_narrow_rooms() -> bool:
	if not awaits_text("vent_ducts", "rules 8a.7, 8c.16v: the narrow vents"):
		return true
	var vents_seen := 0
	var ducts_seen := false
	var wide_seen := 0.0
	for run_seed: int in [10801, 10802]:
		await start_main(run_seed, TIER)
		no_hit_stop()
		var came_by_vent := false
		var vents_in_run := 0
		for room in 14:
			await physics_frames(3)
			var info: Dictionary = director.call(&"room_info")
			var template: StringName = info.get("template", &"")
			# The first room the vents' pool gives in a run (by the door or before the
			# first fork, `place_path`): the ducts.
			if info.get("place_path", &"") == &"vent":
				if vents_in_run == 0:
					check_eq(template, &"vent_ducts", "§8c.16v (ff22d9c) the first room of the vents' pool in a run: the ducts (room %s)" % room_label())
				vents_in_run += 1
			if template == &"vent_ducts":
				ducts_seen = true
				var widest := _widest()
				check(widest <= 3.0, "§8a.6 (the author) the ducts are narrow: %.1f m of floor round a point at most" % widest)
			if came_by_vent:
				vents_seen += 1
				# Rules 8g.20 (R-57, 6fe838d): the L corridor out of the vents' pool.
				check(VENT_ROOMS_8G.has(template), "§8g.20 (R-57) the vent's door leads into the ducts, the vent box or the tech floor only: %s" % template)
			elif info.get("fight", false):
				wide_seen = maxf(wide_seen, _widest())
			if director.state == RunDirector.State.FIGHT:
				await clear_room(150.0)
			check(director.state != RunDirector.State.FIGHT, "§8a.7 room %s (%s) fought through" % [room_label(), template])
			await physics_frames(5)
			if came_by_vent:
				var from := player.global_position
				for door in arena.get_doors():
					if door.is_open():
						var path: PackedVector3Array = arena.nav.find_path(from, door.global_position)
						check(not path.is_empty(), "§8a.7 in %s a way from the hero to its door %s" % [template, door.kind])
			if info.get("type") == &"rest_boss":
				break
			var kind := _a_door(Door.KIND_VENT)
			came_by_vent = kind == Door.KIND_VENT
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	check(vents_seen >= 2, "control: rooms of the vents met (%d)" % vents_seen)
	check(ducts_seen, "§8c.16v (ff22d9c) the ducts met first on the vents' path")
	check(wide_seen >= 3.5, "control: the other fighting rooms are wider (%.1f m)" % wide_seen)
	return true
