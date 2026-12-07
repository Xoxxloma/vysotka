## Task 28 (the lead): tier 2's props, batch A, on their models (assets/props/
## tier2/<name>/model.glb -> art/props/<name>/model.glb; the author's notes,
## tier2.md §4) in place of their stand-ins in the kits: each thing of a kit drawn
## by its model, not a box; the whole inside the kit's block (its body as it was:
## the ways of R-55 unchanged), its foot on the floor. The lathe shop: the CNC
## lathe with its control cabinet and the robot arm on its bed; the conveyor of
## two parts (Nos. 4 and 5: their belts one width at one height, joined with no
## gap - fitted in Blender, tools/models/props/conveyor.py).
extends TestCase

## The kits of the lathe shop and their things drawn by models.
const LATHE_SHOP: Dictionary[String, Array] = {
	"cnc_lathe": ["cnc_lathe", "control_cabinet", "robot_arm"],
	"assembly_line": ["assembly_line", "conveyor_end"],
}
const SLACK := 0.02


## The kit's things by their prop: KitItem -> drawn node.
func _drawn(kit: Kit) -> Dictionary:
	var out := {}
	for node in kit.find_children("*", "KitItem", true, false):
		var item := node as KitItem
		if item.visible and not item.prop.is_empty():
			out[item.prop] = item
	return out


## The box of every mesh under `node` in `kit`'s space.
func _box(kit: Kit, node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var local := kit.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		box = local if first else box.merge(local)
		first = false
	return box


func test_the_lathe_shop_on_its_models() -> bool:
	for kit_name: String in LATHE_SHOP:
		var kit := Kit.make(kit_name, 7)
		check(kit != null, "control: the kit %s" % kit_name)
		if kit == null:
			continue
		add_node(kit)
		await frames(1)
		var drawn := _drawn(kit)
		var half := Vector2(kit.block.x, kit.block.y) * 0.5
		for prop: String in LATHE_SHOP[kit_name]:
			check(drawn.has(prop), "%s: its %s" % [kit_name, prop])
			if not drawn.has(prop):
				continue
			var item := drawn[prop] as KitItem
			if ObstacleLook.scene_of(prop) == null:
				check(not ResourceLoader.exists(ObstacleLook.model_path(prop)), "%s's model is there: it loads" % prop)
				continue
			check(item.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return not ((m as MeshInstance3D).mesh is BoxMesh)), "%s drawn by its model, no box" % prop)
			var box := _box(kit, item)
			check(box.position.x >= -half.x - SLACK and box.end.x <= half.x + SLACK and box.position.z >= -half.y - SLACK and box.end.z <= half.y + SLACK,
				"%s inside its kit's block %s: %s" % [prop, kit.block, box])
		var whole := AABB()
		var first := true
		for prop: String in LATHE_SHOP[kit_name]:
			if drawn.has(prop) and ObstacleLook.scene_of(prop) != null:
				var box := _box(kit, drawn[prop] as KitItem)
				whole = box if first else whole.merge(box)
				first = false
		if not first:
			check(absf(whole.position.y) < 0.03, "%s on the floor: %.3f" % [kit_name, whole.position.y])
	return true


func test_the_conveyor_s_two_parts_join() -> bool:
	var kit := Kit.make("assembly_line", 3)
	if kit == null or ObstacleLook.scene_of("assembly_line") == null or ObstacleLook.scene_of("conveyor_end") == null:
		return true
	add_node(kit)
	await frames(1)
	var drawn := _drawn(kit)
	var line := _box(kit, drawn["assembly_line"] as KitItem)
	var end := _box(kit, drawn["conveyor_end"] as KitItem)
	check(line.end.x >= end.position.x, "No. 4 and No. 5 meet (no gap along): %.3f / %.3f" % [line.end.x, end.position.x])
	check(absf(line.end.y - 0.72) < 0.02, "No. 4's belt at the stand-in's height, 0.72 m: %.3f" % line.end.y)
	check(is_equal_approx(snappedf((drawn["assembly_line"] as KitItem).size.x, 0.001), 2.735) and is_equal_approx(snappedf(end.size.x, 0.01), snappedf((drawn["conveyor_end"] as KitItem).size.x, 0.01)), "drawn at the scale Blender fitted them to (1:1)")
	return true
