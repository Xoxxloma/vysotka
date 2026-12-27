## Tier 4's windows (docs/levels/tier4.md §1.0): no tall thing by a wall and no door stands before one. (The night city
## in their glass: test_window_city.)
extends TestCase

const TIER := 4
## A thing over this covers a window (its sill at 0.83 m): a fireplace, a display case, an urn; a sofa does not.
const TALL := 1.2
## A thing this near its wall stands by it.
const BY_WALL := 1.0
const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6]


func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	for path: StringName in [RoomTemplates.PATH_STAIRS, RoomTemplates.PATH_VENT, RoomTemplates.PATH_FLATS]:
		for id: StringName in RoomTemplates.tier_pool(path, TIER):
			if not out.has(id):
				out.append(id)
	for id: StringName in EventRoom.ids():
		if String(id).begins_with(RoomTemplates.tier_prefix(TIER)):
			out.append(id)
	return out


## The stretch of `wall` that `rect` stands by; ZERO off it.
func _by_wall(layout: RoomLayout, wall: String, rect: Rect2) -> Vector2:
	var half := layout.size * 0.5
	match wall:
		"west":
			return Vector2(rect.position.y, rect.end.y) if rect.position.x + half.x < BY_WALL else Vector2.ZERO
		"east":
			return Vector2(rect.position.y, rect.end.y) if half.x - rect.end.x < BY_WALL else Vector2.ZERO
	return Vector2(rect.position.x, rect.end.x) if rect.position.y + half.y < BY_WALL else Vector2.ZERO


## The things and the doors of `layout` by `wall` that would cover a window: {name: stretch of the wall}.
func _covers(layout: RoomLayout, wall: String) -> Dictionary[String, Vector2]:
	var out: Dictionary[String, Vector2] = {}
	for index in layout.obstacles.size():
		var kind := String(layout.obstacle_kind(index))
		var kit := kind.trim_prefix(PropScale.KIT_PREFIX)
		if kind != kit and Kit.high_of(kit) <= TALL:
			continue
		var span := _by_wall(layout, wall, layout.obstacles[index])
		if span != Vector2.ZERO:
			out["%s #%d" % [kind, index]] = span
	for door in layout.doors:
		var doorway := Vector2(Door.WIDTH, Door.WIDTH)
		var span := _by_wall(layout, wall, Rect2(door - doorway * 0.5, doorway))
		if span != Vector2.ZERO:
			out["the door at %s" % door] = span
	return out


func test_no_tall_thing_and_no_door_before_a_window() -> bool:
	var windows := 0
	var tall := 0
	for id in _places():
		for mirrored: bool in [false, true]:
			for room_seed in SEEDS:
				for spread: bool in [false, true]:
					var layout := RoomTemplates.make(id, mirrored, AssemblyPicks.new(), room_seed, spread)
					var by_wall := ClassicHall.windows_of(layout)
					for wall: String in by_wall:
						var half := ClassicPlan.window_size(wall, layout).x * 0.5
						var covers := _covers(layout, wall)
						windows += (by_wall[wall] as Array).size()
						tall += covers.size()
						for at: float in by_wall[wall]:
							for thing in covers:
								var span := covers[thing]
								check(at + half <= span.x or at - half >= span.y,
										"%s seed %d%s: %s before the %s window at %.1f" % [layout.id, room_seed, " spread" if spread else "", thing, wall, at])
	check(windows > 0 and tall > 0, "control: windows %d, tall things and doors by their walls %d" % [windows, tall])
	return true


## The pillar hall keeps windows where nothing stands.
func test_the_pillar_hall_keeps_its_windows() -> bool:
	for room_seed in SEEDS:
		var count := 0
		for middles: Array in ClassicHall.windows_of(RoomTemplates.make(&"t4_pillar_hall_v2", false, AssemblyPicks.new(), room_seed)).values():
			count += middles.size()
		check(count >= 3, "seed %d: its windows: %d" % [room_seed, count])
	return true
