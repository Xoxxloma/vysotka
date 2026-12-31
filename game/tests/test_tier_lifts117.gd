## The lifts of tiers 3 and 4 (docs/levels/tier3.md, tier4.md; design.md §2.12): the Institution's and the Palace's
## own in every place of theirs with a shaft - no yellow-black markings, no blinking lamp, no cargo; the floor's
## arrow says a lift is coming; the doors on the wall are never by a way out; the cabin goes by clear of them. And no
## chute hatch in their floors, with as many places to throw into (§2.16), no chute in their walls: enemies come in by doors.
extends TestCase

const PERIOD := 0.2
const WARN := 0.5
const PASS := 0.5
const DIAL := preload("res://art/lift_dial.gd")
## Doors that look like a way out stand off one by this (m), edge to edge.
const FROM_WAYS := 2.0


## Short waits so one pass fits the test; the lift is off in tests unless asked for.
func pinned() -> Dictionary:
	return {&"lift/on": 1.0, &"lift/period_min": PERIOD, &"lift/period_max": PERIOD, &"lift/warn": WARN, &"lift/pass": PASS, &"lift/empty_chance": 0.0}


## The places of `tier` that wear its own dress, with a shaft (the ventilation is tier 2's places: a torn hole).
func _places(tier: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_FLATS]:
		for id in RoomTemplates.tier_pool(path, tier):
			if RoomTemplates.make(id).has_shaft():
				out.append(id)
	return out


func _arena(id: StringName, mirrored: bool) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(id, mirrored)
	return add_node(arena) as Arena


## A mesh's box in the room.
func _box(node: Node3D) -> AABB:
	var out := AABB()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.global_transform * mesh.get_aabb()
		out = box if out.size == Vector3.ZERO else out.merge(box)
	return out


func test_every_shaft_of_theirs_is_a_lift_for_people() -> bool:
	var doors_seen := 0
	for tier: int in [3, 4]:
		var places := _places(tier)
		check(places.size() >= 5, "control: tier %d's places with a shaft: %s" % [tier, places])
		for id in places:
			for mirrored: bool in [false, true]:
				var arena := _arena(id, mirrored)
				await physics_frames(1)
				doors_seen += _check_room(arena, "%s%s" % [id, " mirrored" if mirrored else ""])
				arena.queue_free()
				await physics_frames(1)
	check(doors_seen >= 12, "the doors stand in most of them: %d" % doors_seen)
	return true


func _check_room(arena: Arena, label: String) -> int:
	var layout := arena.layout
	var marks := arena.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node.is_in_group(ShaftLook.MARKINGS_GROUP))
	check(marks.is_empty(), "%s: no yellow-black round a hole: %d" % [label, marks.size()])
	check(arena.find_children(ShaftLook.LAMP_NAME, "", true, false).is_empty(), "%s: no work lamp" % label)
	var landing := arena.find_child("Landing", true, false) as Node3D
	check(landing != null and landing.get_node_or_null(^"Dial") is DIAL, "%s: the floor's arrow over its shaft" % label)
	var doors := landing.get_node_or_null(^"Doors") as Node3D if landing != null else null
	if doors == null:
		return 0
	var box := _box(doors)
	for at: Vector2 in Array(layout.doors) + Array(layout.entry_points):
		if absf(at.y + layout.size.y * 0.5) > 0.5:
			continue
		var gap := maxf(box.position.x - at.x, at.x - box.end.x) - Door.WIDTH * 0.5
		check(gap >= FROM_WAYS - 0.01, "%s: its doors %.2f m off the way at %s" % [label, gap, at])
	check(box.end.z <= layout.shaft.position.y + 0.15, "%s: flat on the wall: %.2f m out" % [label, box.end.z - layout.shaft.position.y])
	return 1


## Where the arrow of `dial` stands: -1 the lowest floor .. 1 the highest.
func _pointed(dial: DIAL) -> float:
	return -(dial.get_node(DIAL.ARROW) as Node3D).rotation.z / DIAL.LEAN


## The places to throw into that are the room's own things (RoomThings): its footlights' live sections, its chandeliers.
func _own_places(layout: RoomLayout) -> int:
	var out := 0
	for lights: Dictionary in layout.things.get(RoomThings.FOOTLIGHTS, []):
		out += (lights["live"] as PackedInt32Array).size()
	return out + (layout.things.get(RoomThings.CHANDELIER, []) as Array).size()


func test_no_chute_hatch_in_their_floors() -> bool:
	for tier: int in [3, 4]:
		for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
			for id in RoomTemplates.tier_pool(path, tier):
				for mirrored: bool in [false, true]:
					var layout := RoomTemplates.make(id, mirrored)
					check(layout.hatches.is_empty(), "%s: no chute hatch in its floor" % id)
					var into := layout.panels.size() + layout.pipes.size() + layout.barrels.size() + layout.drops.size() + _own_places(layout)
					check(into >= 2, "%s: two places or more to throw into besides the shaft: %d" % [id, into])
	return true


func test_no_enemy_comes_out_of_a_chute() -> bool:
	for tier: int in [3, 4]:
		for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
			for id in RoomTemplates.tier_pool(path, tier):
				for mirrored: bool in [false, true]:
					var layout := RoomTemplates.make(id, mirrored)
					check(not layout.entry_kinds.has(RoomLayout.ENTRY_CHUTE), "%s: no chute in its walls" % id)
					check(layout.entry_points.size() >= EntryPoints.ENTRIES_MIN, "%s: its ways in, four or more: %d" % [id, layout.entry_points.size()])
	return true


## A tier 4 room's door for its enemies: the staff's, clear of the ways on, of the lift's doors and of the things
## beside it, on the floor; the near wall's cut low with that wall.
func test_the_palace_s_enemies_come_in_by_its_service_doors() -> bool:
	for id: StringName in _places(4):
		var arena := _arena(id, false)
		await physics_frames(1)
		var lift_doors := arena.find_child("Doors", true, false) as Node3D
		for way in EntryPoint.all_of(arena):
			if way.kind != RoomLayout.ENTRY_DOOR:
				continue
			var at := "%s %s" % [id, way.point]
			check_eq(way.get_meta(DoorLook.LOOK_META, ""), "palace_service_door", "%s: the staff's door" % at)
			var box := _box(way.get_node(^"Leaf") as Node3D)
			var floor_plan := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
			var high := box.end.y > 2.2 if way.wall() != &"south" else box.end.y <= Arena.NEAR_WALL_VISUAL_HEIGHT + 0.01
			check(box.position.y < 0.0 and high, "%s: it stands on the floor, over a head or cut with the near wall: %s" % [at, box])
			check(arena.layout.obstacles.all(func(thing: Rect2) -> bool: return not thing.intersects(floor_plan)), "%s: clear of the things" % at)
			for door in arena.layout.doors:
				check(door.distance_to(way.point) - (Door.WIDTH + maxf(box.size.x, box.size.z)) * 0.5 >= FROM_WAYS, "%s: off the way on at %s" % [at, door])
			if lift_doors != null:
				check(not _box(lift_doors).grow(FROM_WAYS).intersects(box), "%s: off the lift's doors" % at)
		arena.queue_free()
		await physics_frames(1)
	return true


func test_the_arrow_crawls_before_the_pass() -> bool:
	for id: StringName in [&"t3_meeting_hall", &"t4_pillar_hall_v2"]:
		var arena := _arena(id, false)
		await physics_frames(2)
		var lift := arena.find_child(FreightLift.NAME, true, false) as FreightLift
		var dial := arena.find_child("Dial", true, false) as DIAL
		check(lift != null and dial != null, "control: %s has both" % id)
		if lift == null or dial == null:
			continue
		await seconds(PERIOD + WARN * 0.4)
		check_eq(lift.phase, FreightLift.Phase.WARN, "%s: the warning" % id)
		var first := _pointed(dial)
		await seconds(WARN * 0.4)
		var way := 1.0 if lift.up else -1.0
		check((_pointed(dial) - first) * way > 0.1, "%s: the arrow crawls the way it goes: %.2f -> %.2f" % [id, first, _pointed(dial)])
		check(lift.loaded.is_empty(), "%s: no cargo" % id)
		await seconds(WARN * 0.2 + PASS * 0.5)
		check(absf(_pointed(dial)) < 0.35, "%s: this floor in the middle as it goes by: %.2f" % [id, _pointed(dial)])
		_check_cabin(arena, lift, id)
		arena.queue_free()
		await physics_frames(1)
	return true


func _check_cabin(arena: Arena, lift: FreightLift, id: StringName) -> void:
	var box := _box(lift.cabin)
	var shaft := arena.layout.shaft
	check(lift.cabin.visible and box.size.x > shaft.size.x * 0.7, "%s: its cabin goes by" % id)
	check(shaft.encloses(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)), "%s: within the shaft: %s" % [id, box])
	var doors := arena.find_child("Doors", true, false) as Node3D
	check(doors != null and _box(doors).end.z < box.position.z, "%s: clear of the doors on the wall" % id)
	check(lift.cabin.find_children("*", "CollisionObject3D", true, false).is_empty(), "%s: no body" % id)
