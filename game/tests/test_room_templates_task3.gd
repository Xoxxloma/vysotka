## The rooms of task 3 (rules §8 «Комнаты», D-040): the hall of pillars and the
## communal kitchen each have 3-6 covers, an open middle, at least one narrow
## way, 3 or more ways in from the world, and room for 10-15 enemies; the hall's
## covers are thick columns, the kitchen's rows of tables split it into lanes;
## the gallery runs along an edge with no railing, pits by it, niches on its
## far side.
extends TestCase

const TASK3_IDS: Array[StringName] = [&"pillar_hall", &"kitchen", &"gallery"]
## The rooms set 2 fights in: those and the long corridor (game-developer's,
## its own tests in test_corridor).
const STREAM_IDS: Array[StringName] = [&"pillar_hall", &"kitchen", &"gallery", &"corridor"]
## An open middle: a free circle this wide round the middle of the room.
const OPEN_RADIUS := 3.0
## A narrow way: a free gap between an obstacle and a wall or another obstacle,
## wide enough to walk, narrow enough to meet a crowd one by one.
const NARROW_MIN := 1.2
const NARROW_MAX := 3.0
## Room for 10-15 enemies: this much floor at least, m².
const FLOOR_MIN := 500.0


## The free gaps across which a body walks between `rect` and the walls or other
## obstacles that face it (overlapping it along the other axis).
static func _gaps(layout: RoomLayout, rect: Rect2) -> Array[float]:
	var half := layout.size * 0.5
	var out: Array[float] = [rect.position.x + half.x, half.x - rect.end.x, rect.position.y + half.y, half.y - rect.end.y]
	for other in layout.obstacles:
		if other == rect:
			continue
		if other.position.y < rect.end.y and other.end.y > rect.position.y:
			out.append(maxf(other.position.x - rect.end.x, rect.position.x - other.end.x))
		if other.position.x < rect.end.x and other.end.x > rect.position.x:
			out.append(maxf(other.position.y - rect.end.y, rect.position.y - other.end.y))
	return out


func test_each_room_of_task_3_has_what_the_rules_ask() -> bool:
	for id in TASK3_IDS:
		check(RoomTemplates.FIGHT_IDS.has(id), "%s is a fight room" % id)
		for mirrored: bool in [false, true]:
			var label := "%s%s" % [id, " mirrored" if mirrored else ""]
			var layout := RoomTemplates.make(id, mirrored)
			var covers := layout.obstacles.size()
			check(covers >= 3 and covers <= 6, "%s: §8 3-6 covers: %d" % [label, covers])
			check(layout.is_free(Vector2.ZERO, OPEN_RADIUS), "%s: §8 an open middle" % label)
			var narrow := false
			for rect in layout.obstacles:
				for gap in _gaps(layout, rect):
					if gap >= NARROW_MIN and gap <= NARROW_MAX:
						narrow = true
			check(narrow, "%s: §8 a narrow way at least" % label)
			check(layout.entry_points.size() >= 3, "%s: §8 3 ways in or more: %d" % [label, layout.entry_points.size()])
			check(layout.size.x * layout.size.y >= FLOOR_MIN, "%s: room for 10-15 enemies: %.0f m²" % [label, layout.size.x * layout.size.y])
			check(layout.has_shaft(), "%s: a lift shaft" % label)
	return true


func test_the_hall_has_columns_and_the_kitchen_rows_of_tables() -> bool:
	var hall := RoomTemplates.make(&"pillar_hall", false)
	var columns := 0
	for index in hall.obstacles.size():
		if hall.obstacle_kind(index) == RoomTemplates.PILLAR:
			columns += 1
			check(minf(hall.obstacles[index].size.x, hall.obstacles[index].size.y) >= 2.0, "the hall's columns are thick")
	check(columns >= 4 and columns <= 6, "§8 4-6 columns in the hall: %d" % columns)
	var kitchen := RoomTemplates.make(&"kitchen", false)
	var rows := 0
	for index in kitchen.obstacles.size():
		if kitchen.obstacle_kind(index) == RoomTemplates.TABLE:
			rows += 1
	check_eq(rows, kitchen.obstacles.size(), "the kitchen's covers are rows of tables")
	# Three or four lanes along the room: the rows stand at two or three places
	# across it; each row runs 60-70 % of the room's length, broken once by a
	# gap of 3 m (the door between two lanes).
	var lines := {}
	for rect in kitchen.obstacles:
		check(rect.size.x > rect.size.y, "the rows run along the room")
		var key := snappedf(rect.get_center().y, 0.5)
		if not lines.has(key):
			lines[key] = []
		(lines[key] as Array).append(rect)
	check(lines.size() >= 2 and lines.size() <= 3, "§8 the rows split the kitchen into 3-4 lanes: %d rows" % lines.size())
	for key: float in lines:
		var row: Array = lines[key]
		row.sort_custom(func(a: Rect2, b: Rect2) -> bool: return a.position.x < b.position.x)
		var span := ((row.back() as Rect2).end.x - (row.front() as Rect2).position.x) / kitchen.size.x
		check(span >= 0.6 and span <= 0.7, "the row at %.1f runs 60-70 %% of the room: %.0f %%" % [key, span * 100.0])
		check_eq(row.size(), 2, "the row at %.1f is broken once" % key)
		if row.size() == 2:
			check_near((row[1] as Rect2).position.x - (row[0] as Rect2).end.x, 3.0, "the row at %.1f: a gap of 3 m" % key, 0.01)
	var mirrored := RoomTemplates.make(&"kitchen", true)
	check_eq(mirrored.obstacle_kinds, kitchen.obstacle_kinds, "the kinds follow their obstacles when mirrored")
	return true


func test_the_gallery_runs_along_its_edge_with_pits_and_niches() -> bool:
	for mirrored: bool in [false, true]:
		var label := "gallery%s" % (" mirrored" if mirrored else "")
		var layout := RoomTemplates.make(&"gallery", mirrored)
		var half := layout.size * 0.5
		check(layout.size.x > layout.size.y * 2.0, "%s: §8 long" % label)
		var edge := false
		var pits := 0
		for drop in layout.drops:
			if is_equal_approx(drop.size.x, layout.size.x) and is_equal_approx(drop.end.y, half.y):
				edge = true
			elif layout.bounds().encloses(drop):
				pits += 1
		check(edge, "%s: §8 one long side is an edge with no railing" % label)
		check(pits >= 1, "%s: §8 pits here and there: %d" % [label, pits])
		# Niches: blocks of the wall against the far side, 1.2-3 m apart.
		var blocks: Array[Rect2] = []
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			if layout.obstacle_kind(index) == CorridorTemplate.WALL and is_equal_approx(rect.position.y, -half.y):
				blocks.append(rect)
		var niches := 0
		for a in blocks:
			for b in blocks:
				var gap := b.position.x - a.end.x
				if gap >= 1.2 and gap <= 3.0:
					niches += 1
		check(niches >= 2, "%s: §8 niches on the far side for the shooters: %d" % [label, niches])
		for spawn in layout.enemy_spawns:
			check(layout.is_free(spawn, 0.4), "%s: the spawn %s keeps off the drops" % [label, spawn])
		check(layout.is_free(layout.player_spawn, 0.4), "%s: so does the hero's" % label)
		var nav := RoomNav.new(layout)
		for spawn in layout.enemy_spawns:
			var route := nav.find_path(Vector3(spawn.x, 0.0, spawn.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y))
			check(not route.is_empty(), "%s: the spawn %s reaches the hero" % [label, spawn])
			for point in route:
				for drop in layout.drops:
					check(not drop.has_point(Vector2(point.x, point.z)), "%s: no route over a drop" % label)
	return true


func test_the_stream_of_set_2_fights_in_the_rooms_of_task_3() -> bool:
	Tuning.set_value(LevelTable.SET_KEY, float(LevelTable.SET_TASK2))
	for level: int in [1, 2]:
		var seen := {}
		for index in range(1, 7):
			var room := LevelTable.room(level, index, true, 3)
			var template: StringName = room["template"]
			check(STREAM_IDS.has(template), "%d·%d: a room of task 3, not `%s`" % [level, index, template])
			seen[[template, room["mirrored"]]] = true
		check(seen.size() >= 3, "level %d: the rooms differ (layout or side): %d" % [level, seen.size()])
	Tuning.reset_all()
	return true
