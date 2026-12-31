## Extension probe «a place's own look» (docs/engineering.md §14 П4): a dress draws a place of its own through
## TierDress alone. Green means, with no file of the game edited:
## 1. the walls and the floor are of its paints;
## 2. the obstacle it draws has its look and no grey block, the one it leaves the house's;
## 3. the way in it draws is its own at the way's size, the one it leaves the house's;
## 4. an exit's grate is its door;
## 5. a shaft without railings wears its lift's edge - no torn hole, no landing (no lift runs there);
## 6. its things of no body are there once the room is dressed;
## 7. its loop is heard there under the house's hum;
## 8. a dress with none of it leaves all to the house.
extends TestCase

const DRESS := "res://tests/extension/probe_place_dress.gd"
const ProbeDress := preload("res://tests/extension/probe_place_dress.gd")
const ProbeLift := preload("res://tests/extension/probe_lift.gd")
const HERO_WORLD := preload("res://audio/hero_world_sounds.gd")
const PILLAR := Rect2(-6.0, -1.0, 1.2, 1.2)
const MASS := Rect2(3.0, 2.0, 4.0, 1.6)


func _arena(dress: String) -> Arena:
	var layout := RoomLayout.new()
	layout.id = &"probe_place"
	layout.size = Vector2(24.0, 16.0)
	layout.railings = false
	layout.shaft = Rect2(2.0, -8.0, 4.0, 3.0)
	layout.obstacles = [PILLAR, MASS] as Array[Rect2]
	layout.obstacle_kinds = [PlaceKit.PILLAR, PlaceKit.DUCT] as Array[StringName]
	layout.obstacle_breaks = [RoomLayout.BREAK_BEARING, RoomLayout.BREAK_BEARING] as Array[StringName]
	layout.entry_points = PackedVector2Array([Vector2(-6.0, -8.0), Vector2(12.0, 3.0)])
	layout.entry_kinds = [RoomLayout.ENTRY_BREACH, RoomLayout.ENTRY_VENT] as Array[StringName]
	layout.doors = PackedVector2Array([Vector2(-1.0, -8.0)])
	layout.exit_look = RoomLayout.EXIT_GRATE
	layout.dress = dress
	var arena := Arena.new()
	arena.layout = layout
	return add_node(arena) as Arena


func _named(root: Node, node_name: String) -> int:
	return root.find_children(node_name, "", true, false).size()


func test_a_dress_draws_a_place_of_its_own() -> bool:
	var arena := _arena(DRESS)
	await physics_frames(2)
	var own := TierDress.of(arena.layout) as ProbeDress
	check(RoomLook.wall_material_of(arena.layout) == own.wall_paint, "its wall")
	check(RoomLook.floor_material(arena.layout) == own.floor_paint, "its floor")
	check_eq(HERO_WORLD.ambience_of(arena.layout)[0], ProbeDress.AMBIENCE, "its loop")
	check_eq(_named(arena, ProbeDress.COLUMN), 1, "its column, once: the mass is the house's")
	check_eq(_named(arena, "DuctWall*"), 1, "control: the mass the house's")
	check_eq(_named(arena, ProbeDress.THING), 1, "its thing")
	check_eq(_named(arena, ProbeLift.RIM), 1, "its edge round the shaft with no railings")
	check_eq(_named(arena, ProbeLift.SIGN), 0, "no landing: no lift runs there")
	var ways := EntryPoint.all_of(arena)
	check_eq(ways.size(), 2, "control: two ways in")
	for way in ways:
		var leaf := way.get_node_or_null("Leaf")
		var is_own: bool = leaf != null and leaf.get_meta(&"probe", "") == ProbeDress.WAY
		check_eq(is_own, way.kind == RoomLayout.ENTRY_BREACH, "its own opening for the hole alone: %s" % way.kind)
		if is_own:
			check_eq(leaf.get_meta(&"size"), RoomLayout.ENTRY_SIZES[RoomLayout.ENTRY_BREACH], "at the hole's size")
	var looks := arena.find_children(DoorLook.NAME, "", true, false).filter(func(node: Node) -> bool: return node.has_meta(DoorLook.LOOK_META))
	check_eq(looks.size(), 1, "control: one way out")
	check(looks.all(func(look: Node) -> bool: return look.get_meta(DoorLook.LOOK_META, "") == ProbeDress.EXIT), "its door for the grate")
	return true


func test_a_dress_with_none_leaves_the_place_to_the_house() -> bool:
	var arena := _arena("")
	await physics_frames(2)
	check_eq(_named(arena, ProbeDress.COLUMN) + _named(arena, ProbeDress.THING) + _named(arena, ProbeLift.RIM), 0, "nothing of the probe's")
	check_eq(_named(arena, ShaftLook.EDGE_NAME), 1, "the edge of the shaft the house's")
	check(not HERO_WORLD.ambience_of(arena.layout).has(ProbeDress.AMBIENCE), "the loop the house's")
	return true
