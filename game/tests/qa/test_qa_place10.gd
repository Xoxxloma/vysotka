## Acceptance, rules 8c.16v (task 10, c52b3f3; the author's finds of 2 December in
## docs/tasks/polish_backlog.md): in every room of a tier walked as the game builds it
## - no covering of the floor lies over a hole of it (a chute hatch, a drop, the
## shaft: «Покрытия не должны заходить на опасности пола»); no thing of a wall over
## an open door of the run («Убранство стен не должно заходить на проёмы дверей»);
## an open door of the run stands dark («тёмный проём»), not the white of its panel.
## Rules §8б.19 (task 47.4, the author: «двери… сейчас просто чёрные дыры»; game-developer2's
## 79a70d09): a doorway cut through the wall (Door.through) shows its way beyond (DoorLook
## shows_beyond(), its dark quad off), not a black hole; a door with no doorway cut stays dark.
##
## The doorway is taken from the room's own Door nodes (Door.WIDTH), from 1 m up to
## the door's top and 0.3 m more, 0.35 m either side of the wall; the holes from the
## layout. The code (game-developer2's 9c0512b): the look's FloorPatch* pieces, Kit
## and KitItem, the door's Look (is_dark(), its Dark quad). Until the code holds
## `func floor_holes`, PENDING.
extends "res://tests/qa/qa_base.gd"

## Doorways cut through the wall looked at (§8б.19).
var _beyond_seen: int = 0

const TIER := {
	&"run/structure": 1.0, &"creep/damage": 0.0, &"player/max_hp": 100000.0, &"shooter/rivet_damage": 0.0,
	&"brute/damage": 0.0, &"wave/spawn_telegraph": 0.0,
}
const PROBE_STEP := 0.2
## Inside a hole, off its rim.
const INSIDE := 0.05
## The door's top (the iron door's model) and the clearance over it.
const DOOR_TOP := 2.4 + 0.3
const LOW_THING := 1.0
const DOORWAY_DEPTH := 0.35


func _look() -> Node3D:
	return arena.get_node(^"Geometry").get_node_or_null(^"Look") as Node3D


## Points inside the room's holes covered by a piece of a covering.
func _covered() -> Array:
	var look := _look()
	var out: Array = []
	if look == null:
		return out
	var holes: Array[Rect2] = []
	for hatch in arena.layout.hatches:
		holes.append(hatch.grow(-INSIDE))
	for drop in arena.layout.drops:
		holes.append(drop.grow(-INSIDE))
	if arena.layout.has_shaft():
		holes.append(arena.layout.shaft.grow(-INSIDE))
	var triangles: Array[PackedVector2Array] = []
	for patch in look.find_children("FloorPatch*", "", false, false):
		for node in patch.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			var faces := mesh.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var tri := PackedVector2Array()
				for k in 3:
					var at := arena.to_local(mesh.global_transform * faces[i + k])
					tri.append(Vector2(at.x, at.z))
				triangles.append(tri)
	for hole in holes:
		var x := hole.position.x + PROBE_STEP * 0.5
		while x < hole.end.x:
			var z := hole.position.y + PROBE_STEP * 0.5
			while z < hole.end.y:
				for tri in triangles:
					if Geometry2D.point_is_inside_triangle(Vector2(x, z), tri[0], tri[1], tri[2]):
						out.append(Vector2(x, z))
						break
				z += PROBE_STEP
			x += PROBE_STEP
	return out


## The things of a wall (a kit with no body) whose box reaches into the doorway
## of an open door of the run, above LOW_THING.
func _over_doors() -> Array:
	var look := _look()
	var out: Array = []
	if look == null:
		return out
	var doorway := AABB(Vector3(-Door.WIDTH * 0.5, LOW_THING, -DOORWAY_DEPTH), Vector3(Door.WIDTH, DOOR_TOP - LOW_THING, DOORWAY_DEPTH * 2.0))
	for door in arena.get_doors():
		if not door.is_open():
			continue
		var into_door := door.global_transform.affine_inverse()
		for kit in look.get_children():
			if kit.get_script() == null or kit.get_script().get_global_name() != &"Kit" or kit.get(&"block") != Vector2.ZERO:
				continue
			for node in kit.find_children("*", "Node3D", true, false):
				if node.get_script() == null or node.get_script().get_global_name() != &"KitItem" or not (node as Node3D).is_visible_in_tree():
					continue
				var size: Vector3 = node.get(&"size")
				var box := into_door * (node as Node3D).global_transform * AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
				if box.position.y + box.size.y > LOW_THING and box.intersects(doorway):
					out.append("%s by the door %s" % [node.name, door.kind])
	return out


## The open doors of the run that are wrong: one cut through the wall not showing its
## way beyond, or dark (§8б.19, 47.4); one with no doorway cut not dark - the doors of the
## ways up (the stairs, the vent, the flats) show their way beyond the doorway (8a.5).
func _white_doors() -> Array:
	var out: Array = []
	for door in arena.get_doors():
		if not door.is_open():
			continue
		var look := door.get_node_or_null(^"Look")
		if look == null:
			continue
		if door.through and look.has_method(&"shows_beyond"):
			_beyond_seen += 1
			if not bool(look.call(&"shows_beyond")) or bool(look.call(&"is_dark")):
				out.append("%s through the wall (beyond %s, dark %s)" % [door.kind, look.call(&"shows_beyond"), look.call(&"is_dark")])
			continue
		if Door.PATHS.has(door.kind):
			continue
		var dark := look.get_node_or_null(^"Dark") as MeshInstance3D
		var lum := 1.0
		if dark != null and dark.mesh is QuadMesh and (dark.mesh as QuadMesh).material is StandardMaterial3D:
			lum = ((dark.mesh as QuadMesh).material as StandardMaterial3D).albedo_color.get_luminance()
		if not bool(look.call(&"is_dark")) or dark == null or not dark.is_visible_in_tree() or lum >= 0.1:
			out.append("%s (dark %s, luminance %.2f)" % [door.kind, look.call(&"is_dark"), lum])
	return out


func _a_door() -> StringName:
	var names := (Door as Script).get_script_constant_map()
	for key: String in ["KIND_FIGHT", "KIND_NEXT", "KIND_STAIRS", "KIND_VENT", "KIND_FLATS", "KIND_REST"]:
		if names.has(key) and door_of(names[key]) != null:
			return names[key]
	return &""


## Two tiers walked to the boss's door: every room, cleared, by the author's three finds.
func test_the_rooms_of_a_tier_keep_their_holes_doorways_and_dark_doors() -> bool:
	var rooms := 0
	var holes := 0
	var doors := 0
	for run_seed: int in [10601, 10602]:
		await start_main(run_seed, TIER)
		no_hit_stop()
		for room in 14:
			await physics_frames(3)
			if director.state == RunDirector.State.FIGHT:
				await clear_room(120.0)
			await physics_frames(5)
			rooms += 1
			var label := "%s %s" % [room_label(), (director.call(&"room_info") as Dictionary).get("layout", "")]
			holes += arena.layout.hatches.size() + arena.layout.drops.size() + (1 if arena.layout.has_shaft() else 0)
			doors += arena.get_doors().filter(func(d: Door) -> bool: return d.is_open()).size()
			check_eq(_covered(), [], "§8c.16v room %s: no covering over a hole of the floor" % label)
			check_eq(_over_doors(), [], "§8c.16v room %s: no thing of a wall over an open doorway" % label)
			check_eq(_white_doors(), [], "§8c.16v, §8б.19 (47.4) room %s: an open doorway shows its way beyond, a door with none cut stands dark" % label)
			if (director.call(&"room_info") as Dictionary).get("type") == &"rest_boss":
				break
			var kind := _a_door()
			if kind == &"" or not await walk_through(kind):
				break
		await finish()
	check(rooms >= 16, "control: rooms looked at: %d" % rooms)
	check(holes >= 8, "control: holes of the floor seen: %d" % holes)
	check(doors >= 16, "control: open doors seen: %d" % doors)
	check(_beyond_seen >= 8, "control: doorways through the wall seen: %d" % _beyond_seen)
	return true
