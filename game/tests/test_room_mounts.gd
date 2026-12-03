## Task 13 (rules §8д.12, §8д.17, R-64, §8д.27, R-69): the mounts of a room's
## walls the neon and the hologram hang at (RoomMounts, layout.mounts;
## game-developer hangs them). On the walls the camera sees - north, east,
## west, the faces of the inner walls and the ducts' masses - never on a
## doorway, a way in, a hazard on the wall, over the shaft (the lift's cable),
## on a room's cold tube (but the one north tube it yields, R-69) or behind a
## column; the mirrored room's the plain one's mirrored; the middle of each
## seen from the game's camera past every body before it as high as it is drawn.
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
			# Task 13: what stands at its wall - an assembly of the room's by a
			# wall facing as the mount ("over"), how high things there are drawn.
			var over: StringName = mount["over"]
			if over != &"":
				check(layout.assemblies.any(func(row: Dictionary) -> bool:
					return row["name"] == over and (layout.places[int(row["place"])]["wall"] as Vector2).is_equal_approx(mount["inward"])), "%s: %s by the mount's wall" % [layout.id, over])
				check(float(mount["above"]) > 0.0, "%s: %s drawn under the mount" % [layout.id, over])
			check(float(mount.get("above", -1.0)) >= 0.0, "%s: says how high what stands under it is" % layout.id)
			var yields := int(mount.get("yields", -2))
			check(yields >= -1, "%s: says the tube it yields (-1 none)" % layout.id)
			if yields >= 0:
				# R-69: only a tube of the north wall yields, and the mount is on it.
				var tube: Dictionary = RoomLook.tube_places(layout)[yields]
				var at3: Vector3 = tube["at"]
				check(tube["far"] and mount["side"] == RoomMounts.NORTH, "R-69 %s: a north tube yields" % layout.id)
				check(_to_run(mount, Vector2(at3.x, at3.z - 0.08)) < 0.05, "R-69 %s: the mount at %s on the tube it yields" % [layout.id, mount["at"]])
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
			# Not over the shaft: the lift's cable hangs before the wall there.
			check(not layout.has_shaft() or not layout.shaft.grow(-0.02).intersects(run), "%s: off the shaft" % label)
			# Not on a room's cold tube (game-developer's frames: a sign over one burnt white).
			var axis := (ends[1] - ends[0]).normalized()
			var tubes := RoomLook.tube_places(layout)
			for index in tubes.size():
				if index == int(mount["yields"]):
					continue
				var tube: Dictionary = tubes[index]
				var at3: Vector3 = tube["at"]
				var on_wall := Vector2(at3.x, at3.z) - (tube["normal"] as Vector2) * 0.08
				if absf((on_wall - ends[0]).dot(Vector2(axis.y, -axis.x))) > 0.1:
					continue
				var t := (on_wall - ends[0]).dot(axis)
				var half := RoomLook.TUBE_LENGTH * 0.5
				check(t + half <= 0.01 or t - half >= ends[0].distance_to(ends[1]) - 0.01, "%s: clear of the tube at %s" % [label, on_wall])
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
