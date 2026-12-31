## The room's things by kind (docs/engineering.md §14 П4): a layout lays entries of a kind, the arena makes one thing
## per entry by the kind's row of RoomThings - set from its entry before it goes in, in the layout's order - and a
## room with none of a kind has none of its things.
extends TestCase

const KIND := &"test_thing"
const OTHER := &"test_thing_other"
const PROBE := "res://tests/stubs/thing_probe.gd"
const ThingProbe := preload("res://tests/stubs/thing_probe.gd")


func _arena_with(layout: RoomLayout) -> Arena:
	var arena := Arena.new()
	arena.layout = layout
	add_node(arena)
	return arena


func _probes(arena: Arena) -> Array[ThingProbe]:
	var out: Array[ThingProbe] = []
	for child in arena.get_node(^"Geometry").get_children():
		if child is ThingProbe:
			out.append(child as ThingProbe)
	return out


func test_each_entry_is_a_thing_set_from_it_in_the_layout_s_order() -> bool:
	RoomThings.add(KIND, PROBE)
	RoomThings.add(OTHER, PROBE)
	var layout := Arena.default_layout()
	layout.add_thing(KIND, {"at": Vector2(-3.0, 1.0), "n": 0})
	layout.add_thing(OTHER, {"at": Vector2(0.0, -2.0), "n": 1})
	layout.add_thing(KIND, {"at": Vector2(3.0, 1.0), "n": 2})
	var probes := _probes(_arena_with(layout))
	RoomThings.remove(KIND)
	RoomThings.remove(OTHER)
	check_eq(probes.size(), 3, "a thing per entry")
	if probes.size() != 3:
		return true
	# The layout's order of kinds (KIND laid first), each kind's entries in turn.
	var order: Array = []
	for probe in probes:
		order.append(probe.entry["n"])
	check_eq(order, [0, 2, 1], "kind by kind as the layout laid them, its entries in turn")
	check_eq(probes[1].position, Vector3(3.0, 0.0, 1.0), "set from its entry before it went in")
	check_eq(probes[0].laid_in, layout.id, "the layout it was laid in")
	return true


func test_a_room_that_lays_none_has_none() -> bool:
	RoomThings.add(KIND, PROBE)
	var probes := _probes(_arena_with(Arena.default_layout()))
	RoomThings.remove(KIND)
	check(probes.is_empty(), "no entry, no thing")
	check_eq(RoomThings.path_of(KIND), "", "the run's row taken out")
	return true
