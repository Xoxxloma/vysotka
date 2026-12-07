## Rules §8яи, the author's plan 26 (the lead; QA's seed 5, room 1.11: a brute stood at the
## end of its way in with no way on, the next one in pressed it into the wall):
## every way in of every fighting form of both tiers, both ways round, dressed
## on SEEDS of the assemblies - its walk clear for the widest body of the waves
## (EntryPoints.WIDE_BODY), the walk's end an open cell of that body's nav, and
## from there the nav reaches the hero's way in. The generated ways in hold it
## by their rule (EntryPoints.walk_clear); the hand-laid ones are looked at the same.
extends TestCase

const SEEDS: Array[int] = [0, 1, 2]
## The forms with no way in clear for the widest body (the net of ducts: none
## clear 4 m) - their wide ones come by the one clear the farthest (WaveDirector).
const NO_CLEAR_WAY: Array[StringName] = [&"vent_ducts", &"t2_vent_ducts"]
## Every kind a wave sends (Tiers' roles, tier 1's and tier 2's).
const WAVE_SCENES: Array[String] = [
	"res://enemies/creep.tscn", "res://enemies/brute.tscn", "res://enemies/shooter.tscn",
	"res://enemies/jumper.tscn", "res://enemies/kamikaze.tscn", "res://enemies/support.tscn",
	"res://enemies/shock.tscn", "res://enemies/welder.tscn", "res://enemies/loader.tscn",
	"res://enemies/fixer.tscn", "res://enemies/inspector.tscn",
	# The Brigade's, sent in by the ways in (WaveDirector.send_in).
	"res://enemies/brigade_worker.tscn",
]


func test_the_rule_holds_the_widest_wave_body() -> bool:
	# As they come in the game: grown (§8ж.4, Enemy._grown_scale; QA: a brute's
	# scene says 0.65, it comes 0.78) - WaveDirector._body_width.
	var director := WaveDirector.new()
	var widest := 0.0
	var who := ""
	for path in WAVE_SCENES:
		var width := director._body_width(load(path) as PackedScene)
		check(width > 0.0, "control: %s has a body" % path)
		if width > widest:
			widest = width
			who = path.get_file()
	check(widest <= EntryPoints.WIDE_BODY + 0.001, "the widest wave body as it comes (%s, %.3f) fits EntryPoints.WIDE_BODY %.2f" % [who, widest, EntryPoints.WIDE_BODY])
	# An elite brute's wider still: the best way in there is for it (WaveDirector).
	var elite := director._body_width(load("res://enemies/brute.tscn") as PackedScene, true)
	check(elite > EntryPoints.WIDE_BODY, "control: an elite brute comes wider (%.3f)" % elite)
	director.free()
	return true


func test_every_way_in_walks_on_for_the_widest_body() -> bool:
	var ids: Array[StringName] = []
	ids.append_array(RoomTemplates.FIGHT_IDS)
	ids.append(RoomTemplates.TIER_BOSS)
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.TIER2_POOL[path]:
			if not ids.has(id):
				ids.append(id)
	var ways := 0
	var bad: Array[String] = []
	var hand: Array[String] = []
	var no_clear: Array[String] = []
	var thin := {}
	for id in ids:
		for mirrored: bool in [false, true]:
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, mirrored, null, seed)
				var label := "%s%s seed %d" % [id, " (mirrored)" if mirrored else "", seed]
				if layout.entry_points.size() < 2:
					thin[label] = layout.entry_points.size()
				var nav := RoomNav.new(layout, EntryPoints.WIDE_BODY + Enemy.NAV_MARGIN)
				var clear_ways := 0
				for index in layout.entry_points.size():
					var way_at := layout.entry_points[index]
					var way_in := layout.inward_normal(way_at)
					if EntryPoints.walk_clear(layout, way_at, way_in) and _goes_on(nav, layout, EntryPoints.walk_end(way_at, way_in)):
						clear_ways += 1
				if clear_ways == 0 and not layout.entry_points.is_empty():
					print("      NO CLEAR WAY: %s (%d ways in)" % [label, layout.entry_points.size()])
					if not NO_CLEAR_WAY.has(id):
						no_clear.append(label)
				for index in layout.entry_points.size():
					ways += 1
					var at := layout.entry_points[index]
					var inward := layout.inward_normal(at)
					var why := ""
					var line_blocked := false
					if not EntryPoints.walk_clear(layout, at, inward):
						why = "its walk or its line to %.1f m blocked" % EntryPoints.LINE_REACH
						line_blocked = true
					elif not _goes_on(nav, layout, EntryPoints.walk_end(at, inward)):
						why = "no way on from its walk's end for that body"
					# A generated way's fault: its line. No way on: the wide go by another (WaveDirector).
					var list := bad if _generated(id) and line_blocked else hand
					if why != "" and list.size() < 40:
						list.append("%s: way in %d at %s (%s): %s; in the way %s; shift along the wall %s" % [label, index, at, layout.entry_kinds[index], why, _in_the_way(layout, at, inward), _shift(layout, at, inward)])
	check(ways > 200, "control: ways in looked at: %d" % ways)
	check(thin.is_empty(), "two ways in at least: %s" % thin)
	check(bad.is_empty(), "every generated way in walks on for the widest body: %d\n%s" % [bad.size(), "\n".join(bad)])
	check(no_clear.is_empty(), "a way in clear for the wide in every room but the known ones: %s" % [no_clear])
	# The ones the wide never take (WaveDirector._wide_ways): told, no fault.
	for line in hand:
		print("      the wide go by another: " + line)
	return true


## True for a form whose ways in are laid by EntryPoints (not by its hand).
static func _generated(id: StringName) -> bool:
	var form := RoomTemplates.form_of(id)
	return not (form == CorridorTemplate.ID or PlaceRooms.IDS.has(form) or form == PlaceRooms.BOSS
		or WorkshopRooms.IDS.has(form) or id == RoomTemplates.TIER_BOSS)



## What stands in the walk's lane of the way in at `at` for the widest body: each
## thing's kind and rect (the room's walls, its holes too).
func _in_the_way(layout: RoomLayout, at: Vector2, inward: Vector2) -> String:
	var start := at + inward * maxf(EntryPoint.DEPTH, EntryPoints.WIDE_BODY + Enemy.ENTRY_CLEAR)
	var end := at + inward * EntryPoints.LINE_REACH
	var lane := Rect2(start, Vector2.ZERO).expand(end).grow(EntryPoints.WIDE_BODY)
	var found: Array[String] = []
	for index in layout.obstacles.size():
		if layout.obstacles[index].intersects(lane):
			found.append("%s %s" % [layout.obstacle_kind(index), layout.obstacles[index]])
	for block in layout.blocks:
		if block.intersects(lane):
			found.append("block %s" % block)
	for hole in Assemblies.holes_of(layout):
		if hole.intersects(lane):
			found.append("hole %s" % hole)
	return "[" + ", ".join(found) + "]" if not found.is_empty() else "[the room's wall]"


## The nearest shift of the way in along its wall (0.25 m steps, 4 m each way)
## whose walk and line are clear and that keeps 2 m off the other ways in and
## the doors out; "none" when there is none.
func _shift(layout: RoomLayout, at: Vector2, inward: Vector2) -> String:
	var along := Vector2(-inward.y, inward.x)
	for step in range(1, 17):
		for side: float in [1.0, -1.0]:
			var moved := at + along * side * step * 0.25
			if layout.inward_normal(moved) != inward:
				continue
			if not EntryPoints.walk_clear(layout, moved, inward):
				continue
			var apart := true
			for other in layout.entry_points:
				if other != at and other.distance_to(moved) < 2.0:
					apart = false
			for door in layout.doors:
				if door.distance_to(moved) < 2.0:
					apart = false
			if apart:
				return "%+.2f m to %s" % [side * step * 0.25, moved]
	return "none in 4 m"



## From `end` that body's nav goes on to the hero's way in: an open cell within
## half a metre of it (the nav's 0.5 m grid), a route from there.
static func _goes_on(nav: RoomNav, layout: RoomLayout, end: Vector2) -> bool:
	var cell := nav._nearest_open_cell(nav._to_cell(end))
	if cell.x < 0 or nav._cell_centre(cell).distance_to(end) > 0.5:
		return false
	var from := nav._cell_centre(cell)
	return not nav.find_path(Vector3(from.x, 0.0, from.y), Vector3(layout.player_spawn.x, 0.0, layout.player_spawn.y)).is_empty()
