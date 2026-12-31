## Extension probe «a tier's own lift» (docs/engineering.md §14 П4): a dress brings a lift of its own and refuses the
## chute hatches through the extension point alone. Green means, with no file of the game edited:
## 1. a dress with lift_look() has its own rim, landing and cabin in the shaft - none of the freight lift's band,
##    railing and lamp - and FreightLift runs it by the house's knobs: its landing told of the way 0..1 through the
##    warning and the pass, calm after it, its light in the shaft, no cargo;
## 2. a clean drop of its rooms wears the same rim (PitEdge);
## 3. a dress without one keeps the freight lift;
## 4. a room whose dress takes no hatches has as many things to throw into, none of them a hole;
## 5. its enemies' doors are the dress's own, and a wall's chute gives way to a door in its place.
extends TestCase

const DRESS := "res://tests/extension/probe_lift_dress.gd"
const ProbeLift := preload("res://tests/extension/probe_lift.gd")
const ProbeDress := preload("res://tests/extension/probe_lift_dress.gd")
const PERIOD := 0.2
const WARN := 0.4
const PASS := 0.4
const DROP := Rect2(-9.0, 2.0, 3.0, 2.0)


## Short waits so one pass fits the test; the lift is off in tests unless asked for.
func pinned() -> Dictionary:
	return {&"lift/on": 1.0, &"lift/period_min": PERIOD, &"lift/period_max": PERIOD, &"lift/warn": WARN, &"lift/pass": PASS, &"lift/empty_chance": 0.0}


func _arena(dress: String, drops: Array[Rect2] = []) -> Arena:
	var arena := Arena.new()
	arena.layout = RoomTemplates.make(&"kitchen_v2")
	arena.layout.dress = dress
	arena.layout.drops = drops
	return add_node(arena) as Arena


func _named(root: Node, pattern: String) -> Array[Node]:
	return root.find_children(pattern, "", true, false)


func _marks_in(root: Node) -> int:
	return root.find_children("*", "MeshInstance3D", true, false).filter(func(node: Node) -> bool: return node.is_in_group(ShaftLook.MARKINGS_GROUP)).size()


func test_a_dress_brings_its_own_lift() -> bool:
	var arena := _arena(DRESS, [DROP] as Array[Rect2])
	await physics_frames(2)
	var rims := _named(arena, ProbeLift.RIM)
	check_eq(rims.size(), 2, "its rim round the shaft and round the clean drop")
	var holes := rims.map(func(node: Node) -> Rect2: return node.get_meta(&"hole"))
	check(holes.has(arena.layout.shaft) and holes.has(DROP), "each at its own hole: %s" % [holes])
	check(rims.all(func(node: Node) -> bool: return node.get_meta(&"railings")), "both fenced")
	check_eq(_marks_in(arena), 0, "no yellow-black band")
	check(_named(arena, ShaftLook.LAMP_NAME).is_empty() and _named(arena, ShaftLook.RAILING_NAME).is_empty(), "no freight lamp, no tube railing")
	var signs := _named(arena, ProbeLift.SIGN)
	check_eq(signs.size(), 1, "its landing by the shaft")
	var lift := arena.find_child(FreightLift.NAME, true, false) as FreightLift
	check(lift != null, "control: a lift runs through the shaft")
	if signs.is_empty() or lift == null:
		return true
	var told := signs[0] as ProbeLift.Sign
	await seconds(PERIOD + WARN + PASS * 0.5)
	check(lift.cabin != null and lift.cabin.name == ProbeLift.BODY and lift.cabin.visible, "its own cabin goes by")
	check(lift.loaded.is_empty(), "no cargo in it: %s" % [lift.loaded])
	var glow := lift.find_child("LiftGlow", false, false) as OmniLight3D
	check(glow != null and glow.light_color.is_equal_approx(ProbeLift.LIGHT), "its light rides with it")
	await seconds(PASS)
	check_eq(told.calmed, 1, "the landing let calm after the pass")
	var sorted := told.said.duplicate()
	sorted.sort()
	check(told.said == sorted and not told.said.is_empty() and told.said[0] < 0.2 and told.said[-1] > 0.9, "told the way 0..1 in order: %d times" % told.said.size())
	check_eq(told.up, lift.up, "and which way")
	return true


func test_a_dress_without_one_keeps_the_freight_lift() -> bool:
	var arena := _arena("")
	await physics_frames(2)
	check(_marks_in(arena) > 0, "the workshop band")
	check_eq(_named(arena, ShaftLook.LAMP_NAME).size(), 1, "the amber lamp")
	return true


func test_a_dress_brings_its_own_door_to_come_in_by() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(16.0, 12.0)
	layout.dress = DRESS
	layout.entry_points = PackedVector2Array([Vector2(-8.0, 1.0), Vector2(8.0, 2.0), Vector2(0.0, -6.0)])
	layout.entry_kinds = [RoomLayout.ENTRY_DOOR, RoomLayout.ENTRY_CHUTE, RoomLayout.ENTRY_VENT]
	EntryPoints.chutes_to_doors(layout)
	check_eq(layout.entry_kinds, [RoomLayout.ENTRY_DOOR, RoomLayout.ENTRY_DOOR, RoomLayout.ENTRY_VENT] as Array[StringName], "the chute a door, the others as they were")
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	await physics_frames(1)
	var ways := EntryPoint.all_of(arena)
	check_eq(ways.size(), 3, "control: its three ways in")
	for way in ways:
		var own: bool = way.get_meta(DoorLook.LOOK_META, "") == ProbeDress.DOOR
		check_eq(own, way.kind == RoomLayout.ENTRY_DOOR, "its own door on its doors alone: %s" % way.kind)
	return true


func test_no_hatches_as_many_things_to_throw_into() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(20.0, 16.0)
	layout.pipes = PackedVector2Array([Vector2(-10.0, 5.0)])
	# By the west wall, by the far one, out in the room.
	layout.hatches = [Rect2(-10.0, -2.0, 1.5, 1.5), Rect2(3.0, -8.0, 1.5, 1.5), Rect2(4.0, 3.0, 1.5, 1.5)] as Array[Rect2]
	EnvSpots.hatches_to_walls(layout)
	check(layout.hatches.is_empty(), "no hole left")
	check_eq(layout.panels.size() + layout.pipes.size() + layout.barrels.size(), 4, "a thing for each hatch")
	check(layout.panels.has(Vector2(-10.0, -1.25)), "the west one a switchboard on that wall (the room had a pipe): %s" % layout.panels)
	check(layout.pipes.has(Vector2(3.75, -8.0)), "the far one a pipe on that wall: %s" % layout.pipes)
	check_eq(layout.barrels, PackedVector2Array([Vector2(4.75, 3.75)]), "the one by no wall a barrel in its place")
	return true
