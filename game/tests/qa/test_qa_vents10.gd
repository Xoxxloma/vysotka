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
## only (mirrored too); switched on game-developer2's pool line (4d45789).
const VENT_ROOMS_8G: Array[StringName] = [&"vent_ducts", &"vent_box", &"tech_floor"]
const VENT_POOL_8G := "PATH_VENT: [&\"vent_ducts\", &\"vent_box\", &\"tech_floor\"],"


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
				if code_holds(VENT_POOL_8G):
					# Rules 8g.20 (R-57, 6fe838d): the L corridor out of the vents' pool.
					check(VENT_ROOMS_8G.has(template), "§8g.20 (R-57) the vent's door leads into the ducts, the vent box or the tech floor only: %s" % template)
				else:
					check(PlaceRooms.VENTS.has(template) or template == &"corridor_l", "§8a.7 the vent's door leads into a room of the vents' pool: %s" % template)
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
