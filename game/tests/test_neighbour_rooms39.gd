## §8яр.1: each neighbour in a room of his own, the old size, his things solid against the walls;
## the way on drawn as the way in, no dark in its doorway, no third door.
extends TestCase

const SOURCE := &"test_neighbour_rooms39"
const MAIN_SCENE := preload("res://main.tscn")
## A thing flush with its wall - under this far.
const FLUSH := 0.5
## The bot's trap (room layout lessons): a way between two things this narrow or
## wider is no way and no wall - none in his room but the one he stands in.
const TRAP_FROM := 0.5
const TRAP_TO := 1.6
## No dark in a doorway: no visible mesh of the door this dark (HSV value).
const DARK_V := 0.1

var _scene: Node


func cleanup() -> void:
	if _scene != null and is_instance_valid(_scene):
		if _scene.get_parent() != null:
			_scene.get_parent().remove_child(_scene)
		_scene.free()
	_scene = null
	Tuning.remove_modifiers(SOURCE)
	Tiers.clear_numbers()
	super()


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## Every neighbour's event and his tier, those not in a run yet too; the stray thing's on every tier: [tier, event].
static func _neighbours() -> Array:
	var out: Array = []
	for event in ResidentEvents.ids():
		var one := ResidentEvents.def(event)
		if one.tier > 0:
			out.append([one.tier, event])
			continue
		for tier in range(1, Tiers.MOST + 1):
			out.append([tier, event])
	return out


## The distance from `rect` to the nearest wall of `room`.
static func _to_wall(rect: Rect2, room: Rect2) -> float:
	return minf(minf(rect.position.x - room.position.x, room.end.x - rect.end.x), minf(rect.position.y - room.position.y, room.end.y - rect.end.y))


## The gap between two rects facing each other (overlapping along the other
## axis); -1 when they do not face each other.
static func _gap(a: Rect2, b: Rect2) -> float:
	var over_x := minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)
	var over_y := minf(a.end.y, b.end.y) - maxf(a.position.y, b.position.y)
	if over_x > 0.0 and over_y <= 0.0:
		return -over_y
	if over_y > 0.0 and over_x <= 0.0:
		return -over_x
	return -1.0


## The rects of `layout`'s things that are his (EventRoom.OWN_META) and his
## thing's and second thing's bodies (where they stand).
static func _his(layout: RoomLayout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for index: int in layout.get_meta(EventRoom.OWN_META, PackedInt32Array()):
		out.append(layout.obstacles[index])
	for meta: StringName in [EventRoom.THING_META, EventRoom.BESIDE_META]:
		if layout.has_meta(meta):
			var at: Vector2 = layout.get_meta(meta)
			for rect: Rect2 in layout.obstacles:
				if rect.has_point(at):
					out.append(rect)
	return out


## Each his own room, the old size, of his tier; his room's things his own.
func test_each_neighbour_his_own_room() -> bool:
	var rooms: Array[StringName] = []
	for row: Array in _neighbours():
		var id := EventRoom.template(row[0], row[1])
		check(not rooms.has(id), "§8яр.1 %s: a room of his own, not another's: %s" % [row[1], id])
		rooms.append(id)
		var layout := RoomTemplates.make(id)
		check_eq(layout.id, id, "control: %s made" % id)
		check(layout.size.x <= 7.0 and layout.size.y <= 5.5 and layout.size.x * layout.size.y >= 25.0, "§8яр.1 %s: the old size: %s" % [id, layout.size])
		check(not _his(layout).is_empty() or row[1] == ResidentEvents.STRAY_THING, "§8яр.1 %s: things of his sense in it: %d" % [id, _his(layout).size()])
		var tier: int = row[0]
		check_eq(PlaceKit.prefix_of(id), Tiers.def(tier).prefix, "%s: tier %d's" % [id, tier])
		check_eq(layout.dress, Tiers.def(tier).dress, "%s: in its tier's dress" % id)
	return true


## §8яр.1: no event (every one met), or a neighbour from another tier: a room of the tier he is met on, its own look.
func test_a_tier_s_common_room_is_its_own() -> bool:
	for tier in range(1, Tiers.MOST + 1):
		var none := EventRoom.template(tier, &"")
		check_eq(PlaceKit.prefix_of(none), Tiers.def(tier).prefix, "tier %d: no event, a room of its own: %s" % [tier, none])
		var guest := ResidentEvents.FOREMAN if tier != 2 else ResidentEvents.MOONSHINE
		check_eq(EventRoom.template(tier, guest), none, "tier %d: %s met there, the same room" % [tier, guest])
		check_eq(RoomTemplates.make(none).dress, Tiers.def(tier).dress, "tier %d: in its dress" % tier)
	return true


## His things against a wall (flush), each a body; none of his room's things leaves a trap
## between them (0.5-1.6 m).
func test_his_things_by_the_walls_and_solid() -> bool:
	for row: Array in _neighbours():
		var id := EventRoom.template(row[0], row[1])
		var layout := RoomTemplates.make(id)
		var room := layout.bounds()
		for rect in _his(layout):
			check(_to_wall(rect, room) < FLUSH, "39.4 %s: his thing at %s flush with a wall: %.2f m" % [id, rect, _to_wall(rect, room)])
		for meta: StringName in [EventRoom.THING_META, EventRoom.BESIDE_META]:
			if layout.has_meta(meta):
				var at: Vector2 = layout.get_meta(meta)
				if not at.is_finite():
					continue  # the room's kits are his things: no other of his.
				check(not layout.is_free(at, 0.05), "39.4 %s: a body under his thing at %s" % [id, at])
		var spot: Vector2 = layout.get_meta(EventRoom.RESIDENT_META, Vector2.INF)
		if row[1] == ResidentEvents.STRAY_THING:
			check(not layout.is_free(spot, 0.05), "39.4 %s: a body under the stray thing" % id)
		for i in layout.obstacles.size():
			for j in range(i + 1, layout.obstacles.size()):
				var a := layout.obstacles[i]
				var b := layout.obstacles[j]
				var gap := _gap(a, b)
				if gap < TRAP_FROM or gap >= TRAP_TO or _between(spot, a, b) or _filled(layout.obstacles, a, b):
					continue
				check(false, "%s: no trap between %s and %s: %.2f m" % [id, a, b, gap])
	return true


## True when another of `rects` stands in the gap between `a` and `b` (no way there).
static func _filled(rects: Array[Rect2], a: Rect2, b: Rect2) -> bool:
	var lo := Vector2(minf(a.end.x, b.end.x), minf(a.end.y, b.end.y))
	var hi := Vector2(maxf(a.position.x, b.position.x), maxf(a.position.y, b.position.y))
	var gap := Rect2(Vector2(minf(lo.x, hi.x), minf(lo.y, hi.y)), (hi - lo).abs())
	for rect in rects:
		if rect != a and rect != b and rect.grow(0.01).intersects(gap):
			return true
	return false


## True when `spot` lies in the gap between `a` and `b` (his own nook: he stands there).
static func _between(spot: Vector2, a: Rect2, b: Rect2) -> bool:
	return a.merge(b).has_point(spot) and not a.has_point(spot) and not b.has_point(spot)


## In a built room: a body where his thing stands - the hero stops at it.
func test_the_hero_stops_at_his_thing() -> bool:
	for id: StringName in [&"event_moonshine", &"t2_event_red_corner"]:
		var arena := Arena.new()
		arena.layout = RoomTemplates.make(id)
		add_node(arena)
		await physics_frames(2)
		var at: Vector2 = arena.layout.get_meta(EventRoom.THING_META)
		var query := PhysicsPointQueryParameters3D.new()
		query.position = Vector3(at.x, 0.5, at.y)
		query.collision_mask = Layers.WORLD
		var hits := arena.get_world_3d().direct_space_state.intersect_point(query)
		check(not hits.is_empty(), "39.4 %s: a body at his thing %s" % [id, at])
		arena.queue_free()
		await physics_frames(1)
	return true


## In a run his room's way on drawn as its way in (the same leaf and doorway), no dark mesh in
## either doorway once it is open; one way on (no third door), two only before a fork.
func test_the_way_on_as_the_way_in() -> bool:
	_knob(&"event/tour", 1.0)
	_knob(&"tier/event_rooms", 1.0)
	_knob(&"run/tiers", 2.0)
	(load("res://main.gd") as GDScript).set(&"pending_seed", 3901)
	_scene = MAIN_SCENE.instantiate()
	add_node(_scene)
	await physics_frames(4)
	var director := _scene.get(&"director") as RunDirector
	for tier: int in [1, 2]:
		if tier == 2:
			director.services.f1.start_tour(2, 1)
			await physics_frames(4)
		var arena := _scene.get(&"arena") as Arena
		check_eq(arena.layout.id, EventRoom.room_of(tier, director.room_info().event), "control: tier %d, his own room" % tier)
		var doors := arena.get_doors()
		check_eq(doors.size(), 1, "39.5 tier %d: one way on, no third door" % tier)
		var ways := arena.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return node is EntryPoint)
		check_eq(ways.size(), 1, "control: tier %d, its way in" % tier)
		if doors.is_empty() or ways.is_empty():
			continue
		var door := doors[0]
		check(door.is_open(), "control: tier %d, its way on open" % tier)
		var look := door.get_node_or_null(^"Look")
		check(look != null and look.has_meta(DoorLook.LOOK_META), "39.5 tier %d: the way on's look said" % tier)
		if look != null:
			check_eq(look.get_meta(DoorLook.LOOK_META, ""), ways[0].get_meta(DoorLook.LOOK_META, "-"), "39.5 tier %d: the way on's leaf the way in's" % tier)
			check_eq(look.get_meta(DoorLook.SIZE_META, Vector2.ZERO), ways[0].get_meta(DoorLook.SIZE_META, Vector2.ONE), "39.5 tier %d: its doorway the way in's" % tier)
		for node: Node in [door, ways[0]]:
			var dark := _dark_meshes(node)
			check(dark.is_empty(), "39.5 tier %d: no dark in %s's doorway: %s" % [tier, node.name, dark])
	# Before a fork the room keeps its second way on (a fork's two places).
	var layout := RoomTemplates.make(&"event_radio")
	EventRoom.ways_on(layout, true)
	check_eq(layout.doors.size(), 2, "39.5: before a fork two ways on")
	EventRoom.ways_on(layout, false)
	check_eq(layout.doors.size(), 1, "39.5: else one")
	return true


## The visible meshes under `node` whose colour is near black (its own material,
## its surface's, its override's).
static func _dark_meshes(node: Node) -> Array[String]:
	var out: Array[String] = []
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if not mesh.is_visible_in_tree() or mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material != null and material.albedo_texture == null and material.albedo_color.v < DARK_V:
				out.append(String(mesh.name))
	return out
