## Task 27, §5 (the author's bugs/1_columns.png): every room's columns keep the
## rule (Columns.check) - square, Columns.SIDE_MIN a side at least, one size a
## room; in pairs or rows symmetric about an axis or on a grid, a lone one at the
## middle only; no pocket of R-55 by them; in a corridor (R-56) against a wall or
## a place, the way past them 2.5 m. Every fighting form of both tiers and the
## boss's arena, both ways round.
extends TestCase

## The corridors of tier 1 whose columns stand in the corridor itself.
const CORRIDORS: Array[StringName] = [&"corridor_l", &"corridor_t", &"t2_corridor_l", &"t2_corridor_t"]
## Tier 2's forms laid out in task 27's §4 (its geometry by docs/levels/tier2.md).
const PENDING: Array[StringName] = [&"t2_cable_tunnel"]


func test_every_room_keeps_the_columns_rule() -> bool:
	var ids: Array[StringName] = []
	ids.append_array(RoomTemplates.FIGHT_IDS)
	ids.append(RoomTemplates.TIER_BOSS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not ids.has(id):
				ids.append(id)
	var with_columns := 0
	var broken: Array[String] = []
	for id in ids:
		if PENDING.has(id):
			continue
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored, null, 1)
			if not Columns.of(layout).is_empty():
				with_columns += 1
			var middle := CorridorTemplate.HALL_MIDDLE if RoomTemplates.form_of(id) == CorridorTemplate.ID else Vector2.ZERO
			if mirrored:
				middle.x = -middle.x
			for line in Columns.check(layout, CORRIDORS.has(id), middle):
				broken.append("%s%s: %s" % [id, " (mirrored)" if mirrored else "", line])
	check(with_columns >= 10, "control: rooms with columns looked at: %d" % with_columns)
	check(broken.is_empty(), "§5 the columns' rule: %d\n%s" % [broken.size(), "\n".join(broken)])
	return true


func test_the_rule_catches_what_it_should() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(24.0, 18.0)
	layout.obstacle_kinds = [RoomTemplates.PILLAR, RoomTemplates.PILLAR] as Array[StringName]
	# Two of two sizes out of line: the author's screen.
	layout.obstacles = [Rect2(3.0, -2.0, 1.0, 1.0), Rect2(-7.0, 4.0, 1.6, 1.6)] as Array[Rect2]
	var lines := Columns.check(layout)
	check(lines.size() >= 3, "two sizes, under 1.2, out of line: %s" % [lines])
	# A pair of 1.2 about x = 0: kept.
	layout.obstacles = [Rect2(-5.6, -0.6, 1.2, 1.2), Rect2(4.4, -0.6, 1.2, 1.2)] as Array[Rect2]
	check(Columns.check(layout).is_empty(), "a pair about x = 0 kept: %s" % [Columns.check(layout)])
	# A lone one off the middle.
	layout.obstacle_kinds = [RoomTemplates.PILLAR] as Array[StringName]
	layout.obstacles = [Rect2(4.4, -0.6, 1.2, 1.2)] as Array[Rect2]
	check(not Columns.check(layout).is_empty(), "a lone one off the middle caught")
	# A pocket of 1.0 m to the wall.
	layout.obstacles = [Rect2(-0.6, -9.0 + 1.0, 1.2, 1.2)] as Array[Rect2]
	check(Array(Columns.check(layout)).any(func(line: String) -> bool: return line.contains("pocket")), "a pocket to the wall caught")
	return true
