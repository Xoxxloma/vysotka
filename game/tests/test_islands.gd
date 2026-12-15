## Rules §8г.2-5 (task 12, the author's playtest: the things small, scattered,
## on dark rectangles) with task 13 (§8д.3-4, R-56, R-68): the rooms of the
## flats as islands - the medium and large assemblies set into the places of
## their templates: 2-4 in the kitchen, the hall and the gallery, 1-2 by the
## walls of the corridors; between two things or a thing and a wall either a
## touch or a full way of 2.5 m (across free floor); one island hides the hero
## whole; the ways in, the doors out, the hazards and the shaft clear; no dark
## patch under them. On several seeds, plain and mirrored.
extends TestCase

const ROOMS: Array[StringName] = [&"kitchen_v2", &"pillar_hall_v2", &"gallery_v2"]
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_kitchen", &"corridor_t"]
const SEEDS := 6
## §8г.2: a way between two things, or a thing and a wall, at least this wide.
const WAY := 2.5
## Closer than this they touch.
const TOUCH := 0.5
## The island that hides the hero: its longer side at least this.
const SHIELD := 2.0


func _layouts(ids: Array[StringName]) -> Array[RoomLayout]:
	var out: Array[RoomLayout] = []
	for id in ids:
		for seed in SEEDS:
			out.append(RoomTemplates.make(id, false, null, seed))
			out.append(RoomTemplates.make(id, true, null, seed))
	return out


func test_the_rooms_are_islands() -> bool:
	for layout in _layouts(ROOMS):
		check(layout.islands.size() >= 2 and layout.islands.size() <= 4, "§8г.4 %s: 2-4 islands: %d" % [layout.id, layout.islands.size()])
	for layout in _layouts(CORRIDORS):
		check(layout.islands.size() >= 1 and layout.islands.size() <= 2, "R-56 %s: 1-2 islands: %d" % [layout.id, layout.islands.size()])
		for index in layout.islands.size():
			var rect := layout.island_rect(index)
			var half := layout.size * 0.5
			var by_wall := rect.position.x + half.x < TOUCH or half.x - rect.end.x < TOUCH or rect.position.y + half.y < TOUCH or half.y - rect.end.y < TOUCH
			check(by_wall or _by_a_wall_of_its(layout, rect), "R-56 %s island %d by a wall" % [layout.id, index])
	for layout in _layouts(ROOMS + CORRIDORS):
		for index in layout.islands.size():
			var members: PackedInt32Array = layout.islands[index]["members"]
			check_eq(members.size(), 1, "§8д.3 %s island %d: one assembly" % [layout.id, index])
			check(Assemblies.THEMES.has(layout.islands[index]["theme"]), "%s island %d of an assembly's theme: %s" % [layout.id, index, layout.islands[index]["theme"]])
	return true


## A corridor's island may stand against one of its inner walls.
static func _by_a_wall_of_its(layout: RoomLayout, rect: Rect2) -> bool:
	for index in layout.obstacles.size():
		if layout.obstacle_kind(index) == PlaceRooms.WALL and Assemblies.apart(layout.obstacles[index], rect) < TOUCH:
			return true
	return false


func test_a_way_or_a_touch_between_things() -> bool:
	for layout in _layouts(ROOMS + CORRIDORS):
		var solids: Array[Rect2] = []
		solids.append_array(Assemblies.walls_of(layout))
		solids.append_array(layout.obstacles)
		for index in layout.obstacles.size():
			var rect := layout.obstacles[index]
			for other in solids:
				if other == rect:
					continue
				var apart := Assemblies.apart(rect, other)
				check(apart < TOUCH or apart >= WAY - 0.001 or Assemblies.shielded(rect, other, solids), "§8г.2 %s: %s to %s %.2f m" % [layout.id, layout.obstacle_kind(index), other, apart])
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


## §8г.3 with the author's word of 11 Dec (the polish backlog: «пол яруса 1 — можно
## чуть больше изменить»): the worn floor's patches (FloorWear) on the open floor
## only - none of their torn pieces' reach under an island's thing.
func test_no_patch_under_them() -> bool:
	for layout in _layouts(ROOMS + CORRIDORS):
		var under := []
		for patch in layout.floor_patches:
			var rect: Rect2 = patch["rect"]
			var reach := rect.size.length() * RoomTemplates.FLOOR_WEAR.REACH
			for island in layout.islands:
				for member: int in island["members"]:
					if layout.obstacles[member].grow(reach).has_point(rect.get_center()):
						under.append(rect)
		check(under.is_empty(), "§8г.3 %s: no patch under the islands: %s" % [layout.id, under])
	return true
