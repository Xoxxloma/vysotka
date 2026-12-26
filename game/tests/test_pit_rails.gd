## The railing round a pit of a room's floor keeps off its lift's shaft (docs/levels/tier4.md §1.1): in every place of
## every tier, plain and mirrored, nothing that stands round a pit reaches over the shaft's edge.
extends TestCase

## What stands round a pit: a clean opening's edge (PitEdge), a broken one's rim, tier 1's makeshift fence.
const ROUND_PITS: Array[String] = ["PitEdge*", "Rim*", "CollapseFence*"]
## Touching is not reaching over.
const TOUCH := 0.02


## Every place of every tier's pools with both a pit and a shaft.
func _places() -> Array[StringName]:
	var out: Array[StringName] = []
	for tier in range(1, Tiers.levels() + 1):
		for path: StringName in Tiers.PATHS:
			for id: StringName in RoomTemplates.tier_pool(path, tier):
				var layout := RoomTemplates.make(id)
				if not out.has(id) and layout.has_shaft() and not layout.drops.is_empty():
					out.append(id)
	return out


## The floor under what is drawn of `node`.
func _under(node: Node3D) -> Rect2:
	var box := AABB()
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		var own := mesh.global_transform * mesh.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)


func test_no_railing_of_a_pit_over_the_shaft() -> bool:
	var places := _places()
	check(places.size() >= 2, "control: places with a pit and a shaft: %s" % [places])
	for id in places:
		for mirrored: bool in [false, true]:
			if mirrored and not RoomTemplates.can_mirror(id):
				continue
			var arena := Arena.new()
			arena.layout = RoomTemplates.make(id, mirrored)
			add_node(arena)
			await physics_frames(1)
			var seen := 0
			for pattern in ROUND_PITS:
				for node in arena.find_children(pattern, "Node3D", true, false):
					var under := _under(node as Node3D)
					if not under.has_area():
						continue
					seen += 1
					check(not under.grow(-TOUCH).intersects(arena.layout.shaft), "%s%s: %s %s over the shaft %s" % [id, " mirrored" if mirrored else "", node.name, under, arena.layout.shaft])
			check(seen > 0, "control: %s has something round its pits" % id)
			arena.queue_free()
			await physics_frames(1)
	return true
