## Acceptance, rules §8г.1-5 (8g): the flats' rooms - props x1.3 by default (props/scale), no dark underlay under a
## prop, the enemies' ways in and the doors' openings free, one island at least covering the hero from a shooter.
## Every template plain and mirrored, at the default knobs; the assemblies (§8д.3-5) are test_qa_assemblies13's.
extends "res://tests/qa/qa_base.gd"

const ROOMS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2"]
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_t", &"corridor_kitchen"]
const VENTS: Array[StringName] = [&"vent_ducts", &"vent_box", &"tech_floor"]
## A thing the player sees: this big at its biggest (a stove, a table, a chair, a crate,
## a seat, a shelf, a TV; not a pot, a kettle, bottles, a bucket).
const THING_SIZE := 0.6
## The hall's row of chairs (kit chair_row, node Row) is one model of four seats.
const SEATS_PER_ROW := 4
const FLUSH := 0.5
const PASSAGE := 2.5


static func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return sqrt(dx * dx + dy * dy)


static func _rects(layout: RoomLayout, island: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for m: int in layout.islands[island]["members"]:
		out.append(layout.obstacles[m])
	return out


## The island's footprint by its obstacles.
static func _bounds(layout: RoomLayout, island: int) -> Rect2:
	var rects := _rects(layout, island)
	var box := rects[0]
	for r in rects:
		box = box.merge(r)
	return box


static func _layouts(ids: Array) -> Array:
	var out: Array = []
	for id: StringName in ids:
		for mirrored: bool in [false, true]:
			out.append([id, mirrored, RoomTemplates.make(id, mirrored)])
	return out


static func _label(row: Array) -> String:
	return "%s%s" % [row[0], " mirrored" if row[1] else ""]


func test_the_props_scale_is_1_3_by_default() -> bool:
	await start_main(12201)
	# The knobs are known once a room of the flats is made (a category's on its first prop).
	for id: StringName in ROOMS:
		RoomTemplates.make(id, false)
	check_near(Tuning.default_of(&"props/scale"), 1.3, "§8g.1 props/scale 1.3 by default", 0.0001)
	for key: StringName in [&"props/scale_furniture", &"props/scale_appliance", &"props/scale_junk"]:
		check_near(Tuning.default_of(key), 1.0, "§8g.1 %s 1 by default" % key, 0.0001)
	await finish()
	return true


## The things of island `island` the player sees in the built room: each thing of a kit
## (a child of its Kit_ node, not litter), a single prop or a scaffold one; columns none.
func _things(layout: RoomLayout, island: int) -> int:
	var look := arena.get_node_or_null(^"Geometry/Look")
	var count := 0
	for m: int in layout.islands[island]["members"]:
		var kind := String(layout.obstacle_kind(m))
		if kind.contains("pillar") or kind.contains("wall"):
			continue
		var holder: Node = look.get_node_or_null("Obstacle%d" % m) if look != null else null
		var kits: Array = holder.find_children("Kit_*", "", false, false) if holder != null else []
		if kits.is_empty():
			count += maxi(kind.trim_prefix("props:").split(",").size(), 1)
			continue
		for thing: Node in (kits[0] as Node).get_children():
			if not thing is Node3D:
				continue
			var size := _size_of(thing)
			if maxf(size.y, maxf(size.x, size.z)) < THING_SIZE:
				continue
			# A row of chairs by its chairs - one model of SEATS_PER_ROW seats.
			count += SEATS_PER_ROW if String(thing.name).begins_with("Row") else 1
	return count


static func _size_of(node: Node) -> Vector3:
	var box := AABB()
	var first := true
	for m: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		if mesh.mesh == null:
			continue
		var world := mesh.global_transform * mesh.get_aabb()
		box = world if first else box.merge(world)
		first = false
	return box.size


## 3: no dark underlay under any prop of any place.
func test_no_underlay_under_any_prop() -> bool:
	await start_main(12206)
	await stage()
	for row: Array in _layouts(ROOMS + CORRIDORS + VENTS):
		arena.build(row[2])
		await physics_frames(1)
		var plinths := arena.find_children("Plinth*", "", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
		check(plinths.is_empty(), "§8g.3 %s: no underlay: %d" % [_label(row), plinths.size()])
	await finish()
	return true


## 5: the enemies' ways in and the doors' openings free - 1 m in from each, room for a body.
func test_the_ways_in_and_the_doors_are_free() -> bool:
	await start_main(12207)
	await stage()
	for row: Array in _layouts(ROOMS + CORRIDORS):
		var layout: RoomLayout = row[2]
		arena.build(layout)
		await physics_frames(1)
		var half := layout.size * 0.5
		for door: Vector2 in layout.doors:
			var inward := Vector2(-signf(door.x), 0.0) if absf(absf(door.x) - half.x) < 0.6 else Vector2(0.0, -signf(door.y))
			check(layout.is_free(door + inward * 1.2, 0.6), "§8g.5 %s: the door at %s opens onto free floor" % [_label(row), door])
		for entry: EntryPoint in EntryPoint.all_of(arena):
			# Its own inward (a way in on a corridor's inner wall faces away from the middle).
			var at := entry.point + entry.inward.normalized() * 1.0
			check(layout.is_free(at, 0.45), "§8g.5 %s: the enemies' way in at %s free 1 m in" % [_label(row), entry.point])
	await finish()
	return true


## 4: one island at least covers the hero from a shooter whole: from 6 m off an island's
## side, rays to the hero just behind it - his feet, middle, head - all stop on it.
func test_an_island_covers_the_hero_from_a_shooter() -> bool:
	await start_main(12208)
	await stage()
	for row: Array in _layouts(ROOMS):
		var layout: RoomLayout = row[2]
		arena.build(layout)
		await physics_frames(2)
		var space := player.get_world_3d().direct_space_state
		var covers := false
		for i in layout.islands.size():
			if covers:
				break
			var box := _bounds(layout, i)
			for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
				var centre := box.get_center()
				var reach := absf(way.x) * box.size.x * 0.5 + absf(way.y) * box.size.y * 0.5
				var hero := centre - way * (reach + 0.6)
				var shooter := centre + way * (reach + 6.0)
				if not layout.is_free(hero, 0.4) or not layout.is_free(shooter, 0.4):
					continue
				var all_blocked := true
				for height: float in [0.4, 0.9, 1.5]:
					var from := arena.to_global(Vector3(shooter.x, 1.2, shooter.y))
					var to := arena.to_global(Vector3(hero.x, height, hero.y))
					var ray := PhysicsRayQueryParameters3D.create(from, to, Layers.WORLD)
					if space.intersect_ray(ray).is_empty():
						all_blocked = false
						break
				if all_blocked:
					covers = true
					break
		check(covers, "§8g.4 %s: an island covers the hero from a shooter whole" % _label(row))
	await finish()
	return true
