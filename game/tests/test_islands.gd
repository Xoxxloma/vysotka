## Rules §8г.2-5 (task 12, the author's playtest: the things small, scattered,
## on dark rectangles): the rooms of the flats as islands of things set tight -
## 2-4 in the kitchen, the hall and the gallery, 1-2 by the walls of the
## corridors (R-56); each by its sense (the stoves along a wall, the tables in
## the middle, the junk in a corner), its litter and stains at its edges, no
## patch under it; between two things or a thing and a wall either touch or a
## full way of 2.5 m; one island hides the hero whole; the ways in, the doors
## out, the hazards and the shaft clear. Not the ventilation (§8г.5).
extends TestCase

const ROOMS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2"]
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_kitchen", &"corridor_t"]
## §8г.2: a way between two things, or a thing and a wall, at least this wide.
const WAY := 2.5
## Closer than this they touch.
const TOUCH := 0.5
## §8г.4, R-60: an island in the middle has its short side 2.5-5 m, one by a
## wall is 2-5 m deep, its long side up to 6.5 m (a corridor's by the place).
const SIDE_MIN := 2.5
const DEPTH_MIN := 2.0
const SHORT_MAX := 5.0
const SIDE_MAX := 6.5
## The litter of an island lies this near its edge.
const LITTER_NEAR := 1.5
## The island that hides the hero: its longer side at least this.
const SHIELD := 2.0


func _layouts(ids: Array[StringName]) -> Array[RoomLayout]:
	var out: Array[RoomLayout] = []
	for id in ids:
		out.append(RoomTemplates.make(id, false))
		out.append(RoomTemplates.make(id, true))
	return out


static func _label(layout: RoomLayout) -> String:
	return "%s%s" % [layout.id, " mirrored" if layout.obstacles.size() > 0 and layout.player_spawn.x < 0.0 and false else ""]


## The least distance between two rects (0 when they touch or overlap).
static func _apart(a: Rect2, b: Rect2) -> float:
	var dx := maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dy := maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dy).length()


func test_the_rooms_are_islands() -> bool:
	for layout in _layouts(ROOMS):
		check(layout.islands.size() >= 2 and layout.islands.size() <= 4, "§8г.4 %s: 2-4 islands: %d" % [layout.id, layout.islands.size()])
		var half := layout.size * 0.5
		for index in layout.islands.size():
			# R-60: by its things - in the middle its short side 2.5-5 m, by a wall
			# 2-5 m deep; its long side up to 6.5 m.
			var rect := layout.island_rect(index)
			var short := minf(rect.size.x, rect.size.y)
			var by_wall := rect.position.x + half.x < TOUCH or half.x - rect.end.x < TOUCH or rect.position.y + half.y < TOUCH or half.y - rect.end.y < TOUCH
			check(short >= (DEPTH_MIN if by_wall else SIDE_MIN) and short <= SHORT_MAX, "R-60 %s island %d (%s, %s): its short side %.2f m" % [layout.id, index, layout.islands[index]["theme"], "by a wall" if by_wall else "in the middle", short])
			check(maxf(rect.size.x, rect.size.y) <= SIDE_MAX, "R-60 %s island %d: its long side %s" % [layout.id, index, rect.size])
	for layout in _layouts(CORRIDORS):
		check(layout.islands.size() >= 1 and layout.islands.size() <= 2, "R-56 %s: 1-2 islands: %d" % [layout.id, layout.islands.size()])
		for index in layout.islands.size():
			var rect := layout.island_rect(index)
			var half := layout.size * 0.5
			var by_wall := rect.position.x + half.x < TOUCH or half.x - rect.end.x < TOUCH or rect.position.y + half.y < TOUCH or half.y - rect.end.y < TOUCH
			check(by_wall or _by_a_wall_of_its(layout, rect), "R-56 %s island %d by a wall" % [layout.id, index])
	return true


## A corridor's island may stand against one of its inner walls.
static func _by_a_wall_of_its(layout: RoomLayout, rect: Rect2) -> bool:
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == PlaceRooms.WALL and _apart(layout.obstacles[index], rect) < TOUCH:
			return true
	return false


func test_an_island_is_tight_and_by_its_sense() -> bool:
	for layout in _layouts(ROOMS + CORRIDORS):
		var half := layout.size * 0.5
		for index in layout.islands.size():
			var members: PackedInt32Array = layout.islands[index]["members"]
			var theme: StringName = layout.islands[index]["theme"]
			check(not members.is_empty(), "%s island %d has things" % [layout.id, index])
			# Tight: every thing touches another of its island.
			for member in members:
				var near := members.size() == 1
				for other in members:
					if other != member and _apart(layout.obstacles[member], layout.obstacles[other]) < TOUCH:
						near = true
				check(near, "§8г.4 %s island %d: %s set tight" % [layout.id, index, layout.obstacle_kind(member)])
			var rect := layout.island_rect(index)
			var walls := 0
			for gap: float in [rect.position.x + half.x, half.x - rect.end.x, rect.position.y + half.y, half.y - rect.end.y]:
				if gap < TOUCH:
					walls += 1
			var kits := PackedStringArray()
			for member in members:
				kits.append(String(layout.obstacle_kind(member)).trim_prefix(PlaceRooms.KIT_PREFIX))
			match theme:
				PlaceRooms.ISLAND_STOVES:
					var stoves := 0
					for kit in kits:
						if kit.begins_with("family_corner") or kit == "stove_island":
							stoves += 1
					check(stoves >= 2, "§8г.4 %s: the stoves together, no lone stove: %s" % [layout.id, kits])
					check(walls >= 1, "§8г.4 %s: the stoves by a wall" % layout.id)
				PlaceRooms.ISLAND_TABLES:
					check(kits.has("dining_table"), "%s: the tables' island has its tables" % layout.id)
					check(walls == 0, "§8г.4 %s: the tables in the middle, off the walls" % layout.id)
				PlaceRooms.ISLAND_JUNK:
					if ROOMS.has(layout.id):
						check(walls >= 2, "§8г.4 %s: the junk in a corner" % layout.id)
	return true


func test_a_way_or_a_touch_between_things() -> bool:
	for layout in _layouts(ROOMS + CORRIDORS):
		var half := layout.size * 0.5
		# To a wall: an island as a whole (its back row fills the gap of its front one).
		var solids: Array[Rect2] = []
		var names: PackedStringArray = []
		for index in layout.islands.size():
			solids.append(layout.island_rect(index))
			names.append("island %d" % index)
		for index in layout.obstacles.size():
			if layout.island_of(index) < 0:
				solids.append(layout.obstacles[index])
				names.append(String(layout.obstacle_kind(index)))
		for at in solids.size():
			var rect := solids[at]
			for gap: float in [rect.position.x + half.x, half.x - rect.end.x, rect.position.y + half.y, half.y - rect.end.y]:
				check(gap < TOUCH or gap >= WAY, "§8г.2 %s: %s to a wall %.2f m" % [layout.id, names[at], gap])
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			var island := layout.island_of(index)
			for other in range(index + 1, layout.obstacles.size()):
				if island >= 0 and layout.island_of(other) == island:
					continue
				var apart := _apart(rect, layout.obstacles[other])
				check(apart < TOUCH or apart >= WAY, "§8г.2 %s: %s to %s %.2f m" % [layout.id, layout.obstacle_kind(index), layout.obstacle_kind(other), apart])
	return true


func test_one_island_hides_the_hero_and_none_stands_in_the_way() -> bool:
	for layout in _layouts(ROOMS + CORRIDORS):
		var shield := false
		for index in layout.islands.size():
			var rect := layout.island_rect(index)
			if maxf(rect.size.x, rect.size.y) >= SHIELD:
				shield = true
		check(shield, "§8г.4 %s: an island hides the hero whole" % layout.id)
		for index in layout.islands.size():
			var rect := layout.island_rect(index)
			for at in layout.entry_points:
				check(not rect.grow(0.3).has_point(at + layout.inward_normal(at) * EntryPoint.DEPTH), "§8г.5 %s: island %d off the way in %s" % [layout.id, index, at])
			for door in layout.doors:
				# The doorway and the floor before it, into the room from its wall.
				var inward := layout.inward_normal(door)
				var across := Vector2(absf(inward.y), absf(inward.x)) * PlaceRooms.DOOR_HALF
				var deep := door + inward * PlaceRooms.DOOR_FRONT
				var front := Rect2(door - across, Vector2.ZERO).expand(door + across).expand(deep - across).expand(deep + across)
				check(not rect.intersects(front), "§8г.5 %s: island %d off the door %s" % [layout.id, index, door])
			for at in Array(layout.panels) + Array(layout.pipes):
				check(not rect.grow(0.4).has_point(at), "§8г.5 %s: island %d off the hazard %s" % [layout.id, index, at])
			check(not layout.has_shaft() or not rect.intersects(layout.shaft), "§8г.5 %s: island %d off the shaft" % [layout.id, index])
	return true


func test_no_patch_and_the_litter_at_the_edges() -> bool:
	for layout in _layouts(ROOMS + CORRIDORS):
		check(layout.floor_patches.is_empty(), "§8г.3 %s: no dark patch under the islands" % layout.id)
		for index in layout.islands.size():
			var rect := layout.island_rect(index).grow(LITTER_NEAR)
			var litter := layout.decals.any(func(decal: Dictionary) -> bool: return rect.has_point(decal["at"]))
			check(litter, "§8г.4 %s island %d: litter or a stain at its edge" % [layout.id, index])
	return true
