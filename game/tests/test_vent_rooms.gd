## Task 6 (rules §8а.6-7), the rooms of the way through the ventilation made
## «place first»: the shaft-box with its branches and the technical floor with
## its pipes. They are on the vent path of the pool; fight rooms (2-4 hazards,
## 3 ways in or more, a narrow way, a part open to dodge in, the floor's
## patches, every spawn reaches the hero); narrow (no way wider than 6 m between
## their ducts and mains); the ambush comes out of a vent inside the room,
## nearer the hero's way in than the far wall; dark (no neon, no tubes, three
## weak lamps).
extends TestCase

## The weak lamps of a dark room: no more than this energy in all.
const DARK_ENERGY := 15.0


static func _hazards(layout: RoomLayout) -> int:
	return layout.panels.size() + layout.pipes.size() + layout.hatches.size() + layout.barrels.size() + layout.drops.size()


func test_the_vent_path_has_its_new_rooms() -> bool:
	var pool := RoomTemplates.tier_pool(RoomTemplates.PATH_VENT)
	for id: StringName in PlaceRooms.VENTS:
		check(pool.has(id), "§8а.7 the vents: %s" % id)
		check(RoomTemplates.FIGHT_IDS.has(id) and RoomTemplates.IDS.has(id), "%s is a fight room of the pool" % id)
	check(not pool.has(&"corridor_l"), "§8г.20 R-57: no L corridor (its flats' doors)")
	return true


func test_each_is_a_fight_room() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var hazards := _hazards(layout)
			check(hazards >= 2 and hazards <= 4, "%s: 2-4 hazards: %d" % [label, hazards])
			check(layout.entry_points.size() >= 3, "%s: 3 ways in or more" % label)
			check(layout.has_shaft(), "%s: the open well" % label)
			var open := false
			var half := layout.size * 0.5
			for x in range(roundi(-half.x) + 3, roundi(half.x) - 2):
				for y in range(roundi(-half.y) + 3, roundi(half.y) - 2):
					if layout.is_free(Vector2(x, y), 2.5):
						open = true
			check(open, "%s: a part open to dodge in" % label)
			# The lead (task 10): a duct has no coverings, only its steel and grates.
			if layout.surface == RoomLayout.SURFACE_DUCT:
				check(layout.floor_patches.is_empty() and layout.decor.any(func(item: Dictionary) -> bool: return item.get("kind") == "duct_ribs"), "%s: no coverings, the joints of its ducts" % label)
			else:
				# §8г.20: the bare concrete itself - its patches read as tiles.
				check(layout.floor_patches.is_empty() and not layout.decals.is_empty(), "%s: no patches, the floor's decals" % label)
			var nav := RoomNav.new(layout)
			for spawn in layout.enemy_spawns:
				check(layout.is_free(spawn, 0.7), "%s: the spawn %s is free" % [label, spawn])
				var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
				check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
	return true


## §8а.6: narrow - the ducts and the mains stand no more than 6 m from the next
## thing across; and some way between them is narrow (1.2-4 m).
func test_they_are_narrow() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		var layout := RoomTemplates.make(id, false)
		var narrow := false
		var rows := 0
		for index in layout.obstacles.size():
			var kind := layout.obstacle_kind(index)
			if kind != PlaceRooms.DUCT and kind != PlaceRooms.MAINS and kind != PlaceRooms.DUCT_WALL:
				continue
			rows += 1
			var rect := layout.obstacles[index]
			for other in layout.obstacles:
				if other == rect:
					continue
				if other.position.y < rect.end.y and other.end.y > rect.position.y:
					var gap := maxf(other.position.x - rect.end.x, rect.position.x - other.end.x)
					narrow = narrow or (gap >= 1.2 and gap <= 4.0)
				if other.position.x < rect.end.x and other.end.x > rect.position.x:
					var gap := maxf(other.position.y - rect.end.y, rect.position.y - other.end.y)
					narrow = narrow or (gap >= 1.2 and gap <= 4.0)
		check(rows >= 4, "%s: its ducts or mains: %d" % [id, rows])
		check(narrow, "%s: a narrow way between them" % id)
	return true


## §8а.6: the creeps come in from an ambush nearer the hero - a vent inside the
## room (on the face of a duct), nearer his way in than the far wall.
func test_the_ambush_comes_out_inside_the_room() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var half := layout.size * 0.5
			var far := absf(layout.player_spawn.y + half.y)
			var inside := 0
			for index in layout.entry_points.size():
				var at := layout.entry_points[index]
				var on_room_wall := absf(absf(at.x) - half.x) < 0.01 or absf(absf(at.y) - half.y) < 0.01
				if layout.entry_kinds[index] == EntryPoint.KIND_VENT and not on_room_wall:
					inside += 1
					check(at.distance_to(layout.player_spawn) < far, "%s: the vent %s is nearer the hero's way in than the far wall" % [label, at])
			check(inside >= 1, "%s: a vent inside the room: %d" % [label, inside])
	return true


## §8а.6: dark - lit by their own few weak lamps, no neon of the far wall, no
## tubes on their inner walls (the ducts are no corridor's walls).
func test_they_are_dark() -> bool:
	for id: StringName in PlaceRooms.VENTS:
		var layout := RoomTemplates.make(id, false)
		check(not layout.neon, "%s: no neon" % id)
		check(not layout.obstacle_kinds.has(CorridorTemplate.WALL), "%s: no wall that takes tubes" % id)
		var energy := 0.0
		var lamps := 0
		for item in layout.decor:
			if item.get("kind") == "lamp":
				lamps += 1
				energy += float(item.get("energy", 7.0))
		check(lamps >= 2 and energy <= DARK_ENERGY, "%s: a few weak lamps: %d, %.1f" % [id, lamps, energy])
	return true


## R-58, the lead after the eye pass (r07): the cables' amber in the ducts read
## from the game's camera - along the cut edge of a duct wall's side that faces
## it (+Z), under the cut, their light short of the floor (art bible 2.7).
func test_the_ducts_cables_on_the_cut_the_camera_sees() -> bool:
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(PlaceRooms.VENT_DUCTS, mirrored)
		var cables := layout.decor.filter(func(item: Dictionary) -> bool: return item.get("kit", "") == "wall_cables")
		check(cables.size() >= 2, "R-58 %s: cables in the ducts: %d" % [mirrored, cables.size()])
		for item: Dictionary in cables:
			var at: Vector2 = item["at"]
			var on_cut := false
			for i in layout.obstacles.size():
				var rect := layout.obstacles[i]
				if layout.obstacle_kind(i) == PlaceRooms.DUCT_WALL and absf(rect.end.y - at.y) < 0.05 and at.x - 1.5 >= rect.position.x - 0.01 and at.x + 1.5 <= rect.end.x + 0.01:
					on_cut = true
			check(on_cut, "%s: the cables at %s along a duct wall's side facing the camera" % [mirrored, at])
			check(is_zero_approx(float(item.get("yaw", 0.0))), "facing the camera (+Z)")
			check_near(float(item.get("lift", 0.0)), PlaceRooms.on_duct_cut(), "lowered to the cut", 0.001)
		var arena := Arena.new()
		arena.layout = layout
		add_node(arena)
		await physics_frames(2)
		var kits := arena.find_children("Kit*wall_cables", "", true, false)
		check_eq(kits.size(), cables.size(), "control: the cables built")
		for kit: Node in kits:
			for node in kit.find_children("*", "Node3D", true, false):
				var item := node as KitItem
				if item != null and item.is_visible_in_tree():
					# Its foot and its size up (KitItem): its top. (Was its middle: the
					# drop of the cables stood 0.3 m over the cut, task 13.)
					var top := item.global_position.y + item.size.y
					check(top <= ObstacleLook.mass_height() + 0.001, "%s under the cut: %.2f" % [item.name, top])
			var lights := kit.find_children("*", "OmniLight3D", true, false)
			check(not lights.is_empty(), "control: its LEDs light")
			for light: OmniLight3D in lights:
				check(light.omni_range < light.global_position.y, "2.7 its amber off the floor: reach %.2f from %.2f m" % [light.omni_range, light.global_position.y])
		arena.queue_free()
		await physics_frames(1)
	return true


## The author after task 12 («дыры с перилами»): the ribs of the ducts' joints
## run up the ducts' walls short of their cut - nothing stands over its edge
## like a railing's post.
func test_the_ducts_ribs_short_of_the_cut() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(PlaceRooms.VENT_DUCTS, false)
	add_node(arena)
	await physics_frames(2)
	var ribs := 0
	var highest := 0.0
	for holder in arena.find_children("DuctRibs*", "", true, false):
		for node in holder.find_children("*", "MeshInstance3D", false, false):
			var mesh := node as MeshInstance3D
			if not mesh.mesh is BoxMesh:
				continue
			ribs += 1
			highest = maxf(highest, (mesh.global_transform * mesh.get_aabb()).end.y)
	check(ribs > 0, "control: the ribs")
	check(highest <= ObstacleLook.mass_height() - PlaceLook.RIB_UNDER_CUT + 0.001, "under the cut's edge: %.2f of %.2f" % [highest, ObstacleLook.mass_height()])
	return true


## Rules §8г.20 (the author: no railings in the ventilation; the lead: rows of
## pipes on metre-high posts read from above as a fence): the technical
## floor's mains lie low on saddles - nothing of them over MAINS_LOW.
const MAINS_LOW := 0.8


func test_the_mains_lie_low() -> bool:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(PlaceRooms.TECH_FLOOR, false)
	add_node(arena)
	await physics_frames(2)
	var rows := arena.find_children("Mains", "", true, false)
	check(rows.size() >= 3, "control: its rows of mains: %d" % rows.size())
	var highest := 0.0
	for row in rows:
		for node in row.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			highest = maxf(highest, (mesh.global_transform * mesh.get_aabb()).end.y)
	check(highest > 0.3 and highest <= MAINS_LOW, "low on their saddles, no fence of posts: %.2f m" % highest)
	return true


## Rules §8д.8 with R-67 (task 13): the ducts' masses cut at vent/mass_height,
## not see-through. One standing close behind a mass - his side touching its
## north face, the far side from the camera - is seen from the game's camera
## from his waist (0.9 m) and his crown (1.7 m): the rays to them hit no mass
## and no column. The camera as the game holds it: its knobs' pitch and
## distance, its focus on him or led a metre south of him by his aim, held in
## the room's bounds (Stage.camera_bounds). Along every mass, every half metre,
## in every place of the vents, plain and mirrored.
const WAIST := 0.9
const CROWN := 1.7
## The hero's radius: «close behind», his side on the face.
const BODY := 0.4
const ALONG := 0.5
const AIM_LEAD := 1.0


func test_one_behind_a_mass_is_seen_from_his_waist() -> bool:
	var pitch := deg_to_rad(Tuning.f(&"camera/pitch_deg", CameraRig.TUNING_DEFAULTS[&"camera/pitch_deg"]))
	var distance := Tuning.f(&"camera/distance", CameraRig.TUNING_DEFAULTS[&"camera/distance"])
	var lens := Vector3(0.0, sin(pitch), cos(pitch)) * distance
	var height := ObstacleLook.mass_height()
	for id in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var bounds := Stage.camera_bounds(layout.bounds())
			var room := layout.bounds().grow(-BODY)
			var solids: Array[AABB] = []
			var masses: Array[Rect2] = []
			for index in layout.obstacles.size():
				var rect := layout.obstacles[index]
				var kind := layout.obstacle_kind(index)
				if kind == PlaceRooms.DUCT_WALL or kind == PlaceRooms.DUCT:
					masses.append(rect)
					solids.append(AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, height, rect.size.y)))
				elif kind == RoomTemplates.PILLAR:
					solids.append(AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, ObstacleLook.PILLAR_HEIGHT, rect.size.y)))
			check(not masses.is_empty(), "control: %s has its masses" % id)
			var stood := 0
			for rect in masses:
				var x := rect.position.x + BODY
				while x <= rect.end.x - BODY + 0.001:
					var at := Vector2(x, rect.position.y - BODY)
					x += ALONG
					if not room.has_point(at) or layout.obstacles.any(func(other: Rect2) -> bool: return other.grow(BODY - 0.01).has_point(at)):
						continue
					stood += 1
					for lead: float in [0.0, AIM_LEAD]:
						var focus := Vector3(clampf(at.x, bounds.position.x, bounds.end.x), 0.0, clampf(at.y + lead, bounds.position.y, bounds.end.y))
						var eye := focus + lens
						for up: float in [WAIST, CROWN]:
							var point := Vector3(at.x, up, at.y)
							var blocked := solids.any(func(box: AABB) -> bool: return box.intersects_segment(eye, point) != null)
							check(not blocked, "§8д.8 %s%s: one behind the mass at %s seen at %.1f m (the camera's focus %s)" % [id, " mirrored" if mirrored else "", at, up, focus])
			check(stood > 0, "control: %s%s, places behind its masses" % [id, " mirrored" if mirrored else ""])
	return true


## Q-30 (QA on f155560, §8д.8): what hangs on a mass of the ducts - the
## enemies' ways in (a vent's grate and frame, a breach's broken edges), a
## wall kit (the Housekeeper's eye, the cables), a hazard with its beacon, a
## beacon's post by it - is drawn under the mass's cut (0.05 m slack), not hanging in the air over
## it. In every place of the vents, plain and mirrored.
func test_nothing_on_a_mass_stands_over_its_cut() -> bool:
	var cut := ObstacleLook.mass_height()
	for id in PlaceRooms.VENTS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var on_mass := func(at: Vector2) -> bool: return EntryPoints.top_at(layout, at) < INF
			for at in Array(layout.panels) + Array(layout.pipes):
				check(not on_mass.call(at), "Q-30 %s: no hazard on a mass (its beacon over the cut) at %s" % [label, at])
			var arena := Arena.new()
			arena.layout = layout
			add_node(arena)
			await physics_frames(2)
			var hung := 0
			var holders: Array[Node3D] = []
			for node in arena.find_children("*", "EntryPoint", true, false):
				var entry := node as EntryPoint
				if on_mass.call(entry.point):
					holders.append(entry)
			for node in arena.find_children("Kit*", "Node3D", true, false):
				var kit := node as Kit
				if kit != null and kit.block == Vector2.ZERO and on_mass.call(Vector2(kit.global_position.x, kit.global_position.z)):
					holders.append(kit)
			# A hazard's beacon on its post by a mass (the hatch's at its corner).
			for node in arena.find_children("Beacon*", "Node3D", true, false):
				var beacon := node as Node3D
				var foot := Vector2(beacon.global_position.x, beacon.global_position.z)
				for index in layout.obstacles.size():
					var kind := layout.obstacle_kind(index)
					if (kind == PlaceRooms.DUCT or kind == PlaceRooms.DUCT_WALL) and layout.obstacles[index].grow(0.3).has_point(foot):
						holders.append(beacon)
						break
			for holder in holders:
				hung += 1
				for node in holder.find_children("*", "MeshInstance3D", true, false):
					var mesh := node as MeshInstance3D
					if not mesh.is_visible_in_tree() or mesh.mesh == null:
						continue
					var top := (mesh.global_transform * mesh.get_aabb()).end.y
					check(top <= cut + 0.05, "Q-30 %s: %s/%s under the cut: %.2f of %.2f" % [label, holder.name, mesh.name, top, cut])
			check(hung > 0, "control: %s has things on its masses" % label)
			arena.queue_free()
			await physics_frames(1)
	return true
