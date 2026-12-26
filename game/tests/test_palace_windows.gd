## Tier 4's windows (docs/levels/tier4.md §1.0; engineering П4): each in the palace's frame with the night city in its
## glass, none a lit white pane.
extends TestCase

const TIER := 4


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


## Every window as drawn: the night city's picture in its glass.
func test_the_city_in_every_window() -> bool:
	if not RoomLook.available():
		check(not RoomLook.available(), "no art in this clone")
		return true
	var seen := 0
	for id in _places():
		for mirrored: bool in [false, true]:
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored, AssemblyPicks.new(), 1)
			var laid := 0
			for middles: Array in ClassicHall.windows_of(arena.layout).values():
				laid += middles.size()
			if laid == 0:
				arena.free()
				continue
			add_node(arena)
			await physics_frames(1)
			var drawn := 0
			for node in arena.find_children("Window*", "Node3D", true, false):
				for pane in node.find_children("*", "MeshInstance3D", false, false):
					var quad := (pane as MeshInstance3D).mesh as QuadMesh
					if quad == null:
						continue
					drawn += 1
					var glass := quad.material as StandardMaterial3D
					check(glass != null and glass.albedo_texture == ClassicHall.city(), "%s: the city in %s's glass" % [arena.layout.id, node.name])
			check(drawn >= laid, "%s: its windows drawn: %d of %d" % [arena.layout.id, drawn, laid])
			seen += drawn
			arena.queue_free()
			await physics_frames(1)
	check(seen > 0, "control: windows seen: %d" % seen)
	return true
