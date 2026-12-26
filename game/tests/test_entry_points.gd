## The ways in from the world (rules §8, A4): 4-6 in every template, in two walls at least, doors and
## chutes in the side walls, a vent in the far one, the front door in the near; a glow and a sound; an
## enemy comes out invulnerable and idle for its entry time. Numbers are the rules', not the code's.
extends TestCase

const CREEP_SCENE := preload("res://enemies/creep.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")

var _announced: Array[StringName] = []


func _on_announced(_at: Vector3, kind: StringName) -> void:
	_announced.append(kind)


func test_every_template_has_four_to_six_ways_in() -> bool:
	for id in RoomTemplates.IDS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var count := layout.entry_points.size()
			check(count >= 4 and count <= 6, "%s: §8 4-6 ways in: %d" % [label, count])
			check_eq(layout.entry_kinds.size(), count, "%s: a kind for each" % label)
			var again := RoomTemplates.make(id, mirrored)
			check(again.entry_points == layout.entry_points and again.entry_kinds == layout.entry_kinds, "%s: the same in every run" % label)
			var walls := {}
			for index in count:
				var at := layout.entry_points[index]
				var kind: StringName = layout.entry_kinds[index]
				var inward := layout.inward_normal(at)
				check(inward != Vector2.ZERO, "%s: %s is on a wall" % [label, at])
				walls[str(inward)] = true
				if inward.y > 0.5:
					check_eq(kind, RoomLayout.ENTRY_VENT, "%s: the far wall's is a vent" % label)
				elif inward.y < -0.5:
					check_eq(kind, RoomLayout.ENTRY_FRONT, "%s: the near wall's is the front door" % label)
				else:
					check(kind == RoomLayout.ENTRY_DOOR or kind == RoomLayout.ENTRY_CHUTE or kind == RoomLayout.ENTRY_BREACH, "%s: a side wall's is a door, a chute or a breach (task 4)" % label)
				check(layout.is_free(at + inward * EntryPoints.DEPTH, 0.45), "%s: the floor in front of %s is free" % [label, at])
				for door in layout.doors:
					check(door.distance_to(at) >= 2.5, "%s: clear of the doors out" % label)
				for other in layout.entry_points:
					if other != at:
						check(other.distance_to(at) >= 3.9, "%s: the ways in are apart" % label)
			check(walls.size() >= 2, "%s: from two walls at least" % label)
	return true


func test_the_arena_lists_its_ways_in() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"pillars", false)
	add_node(arena)
	await physics_frames(1)
	var entries := arena.entry_points()
	check_eq(entries.size(), arena.layout.entry_points.size(), "one for each of the layout")
	for entry in entries:
		check(entry.has("at") and entry.has("inward") and entry.has("wall") and entry.has("kind"), "at, inward, wall, kind")
		var at: Vector3 = entry["at"]
		check(arena.layout.bounds().has_point(Vector2(at.x, at.z)), "%s comes out inside the room" % entry["kind"])
		check(["north", "south", "east", "west"].has(String(entry["wall"])), "the wall named")
	return true


func test_announcing_lights_the_way_in_and_sounds() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"open", false)
	add_node(arena)
	_announced = []
	Events.entry_announced.connect(_on_announced)
	await physics_frames(1)
	var entry := EntryPoint.all_of(arena)[0]
	check(not entry.is_lit(), "control: dark")
	arena.announce_entry(0, 1.0)
	check(entry.is_lit(), "§8 the opening is lit")
	check_eq(_announced, [entry.kind] as Array[StringName], "and sounds (Events.entry_announced)")
	await seconds(1.1)
	check(not entry.is_lit(), "for 1 s")
	Events.entry_announced.disconnect(_on_announced)
	return true


func test_an_enemy_comes_in_invulnerable_and_idle() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"open", false)
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0.0, 0.0, 3.0)
	add_node(player)
	await physics_frames(1)
	var entry: Dictionary = {}
	var vent: Dictionary = {}
	for found in arena.entry_points():
		if found["kind"] == RoomLayout.ENTRY_VENT:
			vent = found
		elif entry.is_empty():
			entry = found
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(player, arena.nav)
	add_node(creep)
	creep.enter_from(entry, 0.7)
	await physics_frames(1)
	var start: Vector3 = entry["at"]
	check(creep.is_entering(), "§8 it comes in")
	check(not creep.is_active(), "idle")
	check(not creep.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, player)), "and invulnerable")
	check(creep.get_node_or_null(^"SpawnMark") == null, "no mark on the floor")
	await seconds(0.75)
	check(creep.is_active() and not creep.is_entering(), "after 0.7 s it acts")
	var walked := Flat.of(creep.global_position - start).dot(entry["inward"] as Vector3)
	check(walked > 0.8, "it walked in: %.2f m" % walked)
	if not vent.is_empty():
		var dropper := CREEP_SCENE.instantiate() as Enemy
		dropper.setup(null, arena.nav)
		add_node(dropper)
		dropper.enter_from(vent, 0.7)
		await physics_frames(2)
		check(dropper.visual.position.y > 1.0, "§8 from a vent it drops: %.2f m up" % dropper.visual.position.y)
		await seconds(0.75)
		check_near(dropper.visual.position.y, 0.0, "and lands", 0.01)
	return true


## §8яр.1: a way in of the room's near wall is cut low as that wall is, its foot left - whole, its back hides the floor
## one comes in on; the ways in of the other walls stay whole.
func test_a_way_in_of_the_near_wall_is_cut_low_with_it() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var most := Arena.NEAR_WALL_VISUAL_HEIGHT + RoomKit.CUT_HEIGHT + 0.01
	var near := 0
	var far := 0
	for id: StringName in EventRoom.ids() + ([&"t4_auditorium", &"kitchen_v2"] as Array[StringName]):
		var arena := Arena.new()
		arena.layout = RoomTemplates.make(id)
		add_node(arena)
		await physics_frames(1)
		for entry in EntryPoint.all_of(arena):
			var top := 0.0
			for mesh: MeshInstance3D in entry.find_children("*", "MeshInstance3D", true, false):
				if not mesh.is_visible_in_tree():
					continue
				for point in mesh.mesh.get_faces():
					top = maxf(top, (mesh.global_transform * point).y)
			if entry.wall() == &"south":
				near += 1
				check(top <= most and top >= Arena.NEAR_WALL_VISUAL_HEIGHT, "%s: its near way in's foot alone stands: %.2f m" % [id, top])
			else:
				far += 1
				check(top > 1.0, "control: %s: the way in of the %s wall whole: %.2f m" % [id, entry.wall(), top])
		arena.queue_free()
		await physics_frames(1)
	check(near > 0 and far > 0, "control: near ways in %d, others %d" % [near, far])
	return true
