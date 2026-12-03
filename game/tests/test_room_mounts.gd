## Task 13 (rules §8д.12, §8д.17, R-64, §8д.27): the mounts of a room's walls the
## neon and the hologram hang at (RoomMounts, layout.mounts; game-developer
## hangs them). On the walls the camera sees - north, east, west, the faces of
## the inner walls and the ducts' masses - never on a doorway, a way in, a
## hazard on the wall, the shaft or behind a column; the mirrored room's the
## plain one's mirrored; the signs and posters of the templates on mounts; the
## middle of each seen from the game's camera past every body before it, the
## tallest assembly (2.6 m, §8д.27) standing anywhere in front.
extends TestCase

## The places, the boss's arena and the rest's room.
const IDS: Array[StringName] = [
	&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2", &"corridor_l", &"corridor_kitchen", &"corridor_t",
	&"vent_ducts", &"vent_box", &"tech_floor", &"boss_lobby", &"hall",
]
const SIDES: Array[StringName] = [RoomMounts.NORTH, RoomMounts.EAST, RoomMounts.WEST]
## A sign hangs this high (NeonLook.SIGN_HEIGHT); on a mass's face under its cut.
const HANG := 2.3


func _layouts() -> Array[RoomLayout]:
	var out: Array[RoomLayout] = []
	for id in IDS:
		out.append(RoomTemplates.make(id, false))
		if RoomTemplates.can_mirror(id):
			out.append(RoomTemplates.make(id, true))
	return out


static func _ends(mount: Dictionary) -> Array[Vector2]:
	var inward: Vector2 = mount["inward"]
	var along := Vector2(absf(inward.y), absf(inward.x))
	var at: Vector2 = mount["at"]
	var half := float(mount["width"]) * 0.5
	return [at - along * half, at + along * half]


## The least distance from `point` to the mount's run.
static func _to_run(mount: Dictionary, point: Vector2) -> float:
	var ends := _ends(mount)
	return Geometry2D.get_closest_point_to_segment(point, ends[0], ends[1]).distance_to(point)


func test_every_room_has_mounts_on_the_walls_seen() -> bool:
	for layout in _layouts():
		check(not layout.mounts.is_empty(), "%s: mounts on its walls" % layout.id)
		var north := false
		for mount in layout.mounts:
			check(SIDES.has(mount["side"]), "%s: a mount on a wall seen: %s" % [layout.id, mount["side"]])
			check(float(mount["width"]) >= RoomMounts.MIN_WIDTH, "%s: a run of %.2f m" % [layout.id, mount["width"]])
			check(float(mount["top"]) > 0.0 and float(mount["depth"]) >= 0.0, "%s: its top and depth" % layout.id)
			check_eq(mount["over"], &"", "%s: no assembly before it yet" % layout.id)
			var inward: Vector2 = mount["inward"]
			match mount["side"]:
				RoomMounts.NORTH:
					north = true
					check(inward.is_equal_approx(Vector2(0.0, 1.0)), "%s: a north wall looks south" % layout.id)
				RoomMounts.EAST:
					check(inward.is_equal_approx(Vector2(-1.0, 0.0)), "%s: an east wall looks west" % layout.id)
				RoomMounts.WEST:
					check(inward.is_equal_approx(Vector2(1.0, 0.0)), "%s: a west wall looks east" % layout.id)
		check(north, "§8д.17 %s: a mount on a north wall (the hologram's)" % layout.id)
	return true


func test_no_mount_on_a_doorway_a_way_in_a_hazard_the_shaft_or_a_column() -> bool:
	for layout in _layouts():
		for mount in layout.mounts:
			var label := "%s %s at %s" % [layout.id, mount["side"], mount["at"]]
			for door in layout.doors:
				check(_to_run(mount, door) >= PlaceRooms.DOOR_HALF, "%s: off the doorway %s" % [label, door])
			for at in layout.entry_points:
				check(_to_run(mount, at) >= RoomMounts.WAY_CLEAR - 0.01, "%s: off the way in %s" % [label, at])
			for at in Array(layout.panels) + Array(layout.pipes):
				check(_to_run(mount, at) >= RoomMounts.HAZARD_CLEAR - 0.01, "%s: off the hazard %s" % [label, at])
			var ends := _ends(mount)
			var run := Rect2(ends[0], Vector2.ZERO).expand(ends[1]).grow(0.05)
			# Over the shaft the neon may hang; the hologram finds no floor there.
			if layout.has_shaft() and layout.shaft.has_point(mount["at"] + mount["inward"] * 0.2):
				check(float(mount["depth"]) < 0.5, "%s: no floor before it over the shaft" % label)
			for index in layout.obstacles.size():
				if layout.obstacle_kind(index) == RoomTemplates.PILLAR:
					check(not layout.obstacles[index].intersects(run.grow(0.1)), "%s: not behind a column" % label)
	return true


## The places (the old rest's room lays its ways in and hazards by its id's
## seed: its mirrored room is no mirror of it).
func test_the_mirrored_room_has_the_mounts_mirrored() -> bool:
	for id in PlaceRooms.IDS:
		var plain := RoomTemplates.make(id, false)
		var mirrored := RoomTemplates.make(id, true)
		check_eq(mirrored.mounts.size(), plain.mounts.size(), "%s: as many mounts mirrored" % id)
		for mount in plain.mounts:
			var at: Vector2 = mount["at"]
			var side: StringName = {RoomMounts.EAST: RoomMounts.WEST, RoomMounts.WEST: RoomMounts.EAST}.get(mount["side"], mount["side"])
			var twin := mirrored.mounts.any(func(other: Dictionary) -> bool:
				return other["side"] == side and (other["at"] as Vector2).distance_to(Vector2(-at.x, at.y)) < 0.15 					and absf(float(other["width"]) - float(mount["width"])) < 0.25)
			check(twin, "%s: the %s mount at %s mirrored" % [id, mount["side"], at])
	return true


## The signs and posters written by hand into the templates (§8г.18, R-64) are
## on mounts: the neon's generator takes their places.
func test_the_templates_signs_and_posters_on_mounts() -> bool:
	var seen := 0
	for layout in _layouts():
		for item in layout.decor:
			if not ["sign", "poster"].has(String(item.get("kind", ""))):
				continue
			seen += 1
			var at: Vector2 = item["at"]
			var on := layout.mounts.any(func(mount: Dictionary) -> bool: return _to_run(mount, at) <= 0.1)
			check(on, "%s: its %s at %s on a mount" % [layout.id, item["kind"], at])
	check(seen > 0, "control: the templates' signs and posters")
	return true


## R-64 with §8д.27: the middle of each mount, at a sign's height (a mass's just
## under its cut), seen from the game's camera wherever its bounds hold its
## focus near it - the ray hits no body as high as it is drawn (RoomMounts.
## height_of: columns, inner walls, masses, scaffolds, kits, props).
func test_each_mount_seen_from_the_camera() -> bool:
	var pitch := deg_to_rad(Tuning.f(&"camera/pitch_deg", CameraRig.TUNING_DEFAULTS[&"camera/pitch_deg"]))
	var distance := Tuning.f(&"camera/distance", CameraRig.TUNING_DEFAULTS[&"camera/distance"])
	var lens := Vector3(0.0, sin(pitch), cos(pitch)) * distance
	for layout in _layouts():
		var bounds := Stage.camera_bounds(layout.bounds())
		var solids: Array[AABB] = []
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			var height := RoomMounts.height_of(layout, index)
			solids.append(AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, height, rect.size.y)))
		for mount in layout.mounts:
			var at: Vector2 = mount["at"]
			var inward: Vector2 = mount["inward"]
			var point := Vector3(at.x, minf(HANG, float(mount["top"]) - 0.15), at.y) + Vector3(inward.x, 0.0, inward.y) * 0.05
			var focuses: Array[Vector3] = []
			for z: float in [at.y, bounds.end.y]:
				focuses.append(Vector3(clampf(at.x, bounds.position.x, bounds.end.x), 0.0, clampf(z, bounds.position.y, bounds.end.y)))
			for focus in focuses:
				var eye := focus + lens
				var blocked := -1
				for index in solids.size():
					# Its own wall is not before it.
					if solids[index].grow(0.01).has_point(point - Vector3(inward.x, 0.0, inward.y) * 0.1):
						continue
					if solids[index].intersects_segment(eye, point) != null:
						blocked = index
						break
				check(blocked < 0, "R-64 %s: the %s mount at %s seen (the camera's focus %s; in the way %s)" % [layout.id, mount["side"], at, focus, "" if blocked < 0 else String(layout.obstacle_kind(blocked))])
	return true
