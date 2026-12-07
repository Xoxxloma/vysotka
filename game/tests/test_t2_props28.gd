## Task 28 (the lead): tier 2's props, batch A, on their models (assets/props/
## tier2/<name>/model.glb -> art/props/<name>/model.glb; the author's notes,
## tier2.md §4) in place of their stand-ins in the kits: each thing of a kit drawn
## by its model, not a box; the whole inside the kit's block (its body as it was:
## the ways of R-55 unchanged), its foot on the floor. The lathe shop: the CNC
## lathe with its control cabinet and the robot arm on its bed; the conveyor of
## two parts (Nos. 4 and 5: their belts one width at one height, joined with no
## gap - fitted in Blender, tools/models/props/conveyor.py). The foundry: the
## cupola turned with its tapping spout to the front, the mould stacks, the ladle
## (its glued chains cut in Blender) hanging on Godot's chains of links from its
## trunnions (PlaceLook._ladle).
extends TestCase

## The kits of the lathe shop and their things drawn by models.
const LATHE_SHOP: Dictionary[String, Array] = {
	"cnc_lathe": ["cnc_lathe", "control_cabinet", "robot_arm"],
	"assembly_line": ["assembly_line", "conveyor_end"],
}
## The foundry's kits.
const FOUNDRY: Dictionary[String, Array] = {
	"cupola": ["cupola"],
	"mould_row": ["mould_row"],
	"ladle_hoist": ["ladle_hoist"],
}
## Batches B and C (the lead after batch A): the lathe hall's and the foundry's
## props in their kits - the stand-ins of the lathes the broken lathe (No. 2).
const BATCH_BC: Dictionary[String, Array] = {
	"machine_stub": ["lathe_broken"],
	"workbench": ["workbench"],
	"blank_rack": ["blank_rack"],
	"parts_pallet": ["parts_pallet"],
	"hand_cart": ["hand_cart"],
	"ingot_moulds": ["ingot_moulds"],
	"ingot_pallet": ["ingot_pallet"],
	"furnace_panel": ["furnace_panel"],
	"foundry_tools": ["foundry_tools"],
	"brick_stack": ["brick_stack"],
	"slag_heap": ["slag_heap"],
}
## The rooms' new kits (batches B, C): their rooms.
const BC_ROOMS: Dictionary[StringName, Array] = {
	&"t2_lathe_hall": ["forklift_broken", "hand_cart", "workbench", "blank_rack", "parts_pallet"],
	&"t2_foundry": ["furnace_panel", "brick_stack", "ingot_moulds", "ingot_pallet", "foundry_tools"],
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
	await _shop_on_models(LATHE_SHOP)
	return true


func test_the_foundry_on_its_models() -> bool:
	await _shop_on_models(FOUNDRY)
	return true


## Each kit of `shop` (kit -> its props): its things by their models, inside its
## block (a kit with none, the ladle's, unbounded), on the floor.
func _shop_on_models(shop: Dictionary[String, Array]) -> void:
	for kit_name: String in shop:
		var kit := Kit.make(kit_name, 7)
		check(kit != null, "control: the kit %s" % kit_name)
		if kit == null:
			continue
		add_node(kit)
		await frames(1)
		var drawn := _drawn(kit)
		var half := Vector2(kit.block.x, kit.block.y) * 0.5
		for prop: String in shop[kit_name]:
			check(drawn.has(prop), "%s: its %s" % [kit_name, prop])
			if not drawn.has(prop):
				continue
			var item := drawn[prop] as KitItem
			if ObstacleLook.scene_of(prop) == null:
				check(not ResourceLoader.exists(ObstacleLook.model_path(prop)), "%s's model is there: it loads" % prop)
				continue
			check(item.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return not ((m as MeshInstance3D).mesh is BoxMesh)), "%s drawn by its model, no box" % prop)
			if kit.block == Vector2.ZERO:
				continue
			for node in kit.find_children("*", "KitItem", true, false):
				var each := node as KitItem
				if not each.visible or each.prop != prop:
					continue
				var box := _box(kit, each)
				check(box.position.x >= -half.x - SLACK and box.end.x <= half.x + SLACK and box.position.z >= -half.y - SLACK and box.end.z <= half.y + SLACK,
					"%s's %s inside its kit's block %s: %s" % [kit_name, each.name, kit.block, box])
		var whole := AABB()
		var first := true
		for prop: String in shop[kit_name]:
			if drawn.has(prop) and ObstacleLook.scene_of(prop) != null:
				var box := _box(kit, drawn[prop] as KitItem)
				whole = box if first else whole.merge(box)
				first = false
		if not first:
			check(absf(whole.position.y) < 0.03, "%s on the floor: %.3f" % [kit_name, whole.position.y])


## No. 17: the ladle on its model hangs on Godot's chains of links from its
## trunnions' tops (its points), no bucket of primitives.
func test_the_ladle_hangs_from_its_trunnions() -> bool:
	if ObstacleLook.scene_of(PlaceLook.LADLE_MODEL) == null:
		return true
	var kit := Kit.make("ladle_hoist", 5)
	add_node(kit)
	await frames(1)
	PlaceLook._ladle(kit)
	var ladle := kit.get_node(^"Ladle") as KitItem
	check(ladle.visible and kit.find_child("LadleBody", true, false) == null, "on its model, no bucket of primitives")
	var links := kit.find_children("Link*", "MeshInstance3D", false, false)
	check(links.size() >= 30, "its chains of links: %d" % links.size())
	var anchors := PlaceLook._ladle_anchors(kit, ladle)
	check_eq(anchors.size(), 2, "control: its two chain points")
	for chain in anchors.size():
		var first := kit.get_node_or_null(NodePath("Link%d_0" % chain)) as Node3D
		check(first != null and first.position.distance_to(anchors[chain]) < 0.01, "chain %d from its trunnion's top: %s" % [chain, anchors[chain]])
		check(absf(anchors[chain].x) > 0.5 and anchors[chain].y > 1.7, "a trunnion's top beside the ladle, near its top: %s" % anchors[chain])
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


## No. 6 and No. 55 (the lead's variant A): the press on its model - its frame
## still, its posts outside the plate (no bodies), the die its head at HEAD_REST,
## the ram from the head's top to the crown; no amber lamp; the beacon on its
## crown clear glass and dark, red with its light turning while the outline is lit.
func test_the_press_on_its_model_and_its_beacon() -> bool:
	if ObstacleLook.scene_of(MachinePress.MODEL) == null:
		check(not ResourceLoader.exists(ObstacleLook.model_path(MachinePress.MODEL)), "the press's model is there: it loads")
		return true
	var press := MachinePress.new().setup(Rect2(-1.0, -1.0, 2.0, 2.0), 0.0)
	add_node(press)
	await physics_frames(2)
	check(press.find_child("Model", false, false) != null, "No. 6 on its model")
	check(press.find_children("Post*", "MeshInstance3D", false, false).is_empty() and press.get_node(^"Head").find_child("Lamp", true, false) == null, "no posts of boxes, no amber lamp on the head (one signal)")
	check(press.find_children("*", "CollisionObject3D", true, false).is_empty(), "no bodies: the plate is walked over")
	var head := press.get_node(^"Head") as Node3D
	check(head.find_children("*", "MeshInstance3D", true, false).size() >= 1, "the die its head")
	check_near(head.position.y, MachinePress.HEAD_REST, "resting at HEAD_REST", 0.01)
	var ram := press.get_node(^"Ram") as Node3D
	check(ram.position.y > head.position.y and ram.scale.y > 0.0 and ram.scale.y < 1.0, "the ram from the head's top up to the crown: %.2f long" % ram.scale.y)
	var beacon := press.find_child("Beacon", false, false) as Node3D
	check(beacon != null and beacon.global_position.y > MachinePress.HEAD_REST, "No. 55 on its crown")
	var beam := press.find_child("Beam", true, false) as SpotLight3D
	var cap := press.find_child("Cap", true, false) as MeshInstance3D
	var glass := cap.material_override as StandardMaterial3D if cap != null else null
	check(beam != null and glass != null, "control: its light and its dome's glass")
	if beam == null or glass == null:
		return true
	check(not press.is_warning() and not beam.visible and not glass.emission_enabled and glass.albedo_color.s < 0.2, "idle: clear glass, dark")
	press.clock = MachinePress.period() - MachinePress.warn_sec() * 0.5
	await physics_frames(2)
	var turned := beam.rotation.y
	await physics_frames(5)
	check(press.is_warning() and beam.visible and glass.emission_enabled and glass.albedo_color.r > 0.8 and glass.albedo_color.g < 0.3, "the outline lit: red, lit")
	check(not is_equal_approx(beam.rotation.y, turned), "its light turning")
	return true


func test_the_press_s_ram_follows_its_head_down() -> bool:
	if ObstacleLook.scene_of(MachinePress.MODEL) == null:
		return true
	var press := MachinePress.new().setup(Rect2(-1.0, -1.0, 2.0, 2.0), 0.0)
	add_node(press)
	await physics_frames(2)
	var rest_length := (press.get_node(^"Ram") as Node3D).scale.y
	press.clock = MachinePress.period() - 0.01
	await physics_frames(8)
	var head := press.get_node(^"Head") as Node3D
	var ram := press.get_node(^"Ram") as Node3D
	check(head.position.y < 0.5, "the head down at the blow: %.2f" % head.position.y)
	check(ram.scale.y > rest_length + 2.0, "the ram stretched with it to the crown: %.2f (at rest %.2f)" % [ram.scale.y, rest_length])
	return true


## Nos. 50, 52, 53, 54 - the Housekeeper's things: the loudspeaker on its model;
## the house's camera (a kit of its own on a column, and on the crane's bridge);
## the workshops' LED board in the plan board's model (its dots its panel's, the
## screen in front of its frame); the pendant lamp's shade the shop lamp's model
## (no cone; the rod from its top; the light as before).
func test_the_housekeeper_s_things_on_their_models() -> bool:
	for pair: Array in [["loudspeaker", "loudspeaker"], ["house_camera", "house_camera"], ["crane_bridge", "house_camera"]]:
		var prop: String = pair[1]
		if ObstacleLook.scene_of(prop) == null:
			continue
		var kit := Kit.make(pair[0], 3)
		add_node(kit)
		await frames(1)
		var drawn := _drawn(kit)
		check(drawn.has(prop), "%s: its %s" % [pair[0], prop])
		if drawn.has(prop):
			var item := drawn[prop] as KitItem
			check(item.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return not ((m as MeshInstance3D).mesh is BoxMesh)), "%s's %s drawn by its model" % [pair[0], prop])
	if ObstacleLook.scene_of(LedBoard.PLAN_MODEL) != null:
		var board := LedBoard.new()
		board.breakthroughs = 0
		board.plan_case = true
		add_node(board)
		await frames(1)
		var case_model := board.get_node_or_null(^"PlanCase")
		check(case_model != null and board.get_node_or_null(^"Case") == null, "No. 50: the board in the plan board's model, no black case")
		var panel := LedBoard.PLAN_PANEL.size * LedBoard.PLAN_SCALE
		check(absf(board.columns * LedBoard.PITCH - panel.x) < LedBoard.PITCH * 1.5, "its dots across its panel: %d columns" % board.columns)
		var screen := board.get_node(^"Screen") as MeshInstance3D
		check(screen.position.z > (LedBoard.PLAN_FRONT - LedBoard.PLAN_BACK) * LedBoard.PLAN_SCALE, "the screen in front of its frame")
		var plain := LedBoard.new()
		plain.breakthroughs = 0
		add_node(plain)
		await frames(1)
		check(plain.get_node_or_null(^"Case") != null and plain.get_node_or_null(^"PlanCase") == null, "tier 1's board its black case as ever")
	if ObstacleLook.scene_of(PlaceLook.SHADE_LAMP) != null:
		var shade := PlaceLook._shade(Color.WHITE)
		add_node(shade)
		check(shade.get_node_or_null(^"Lamp") != null and shade.get_node_or_null(^"Cone") == null, "No. 54: the shade the shop lamp's model")
		var lamp := shade.get_node(^"Lamp") as Node3D
		var rod := shade.get_node(^"Rod") as Node3D
		check(rod.position.y - PlaceLook.SHADE_ROD * 0.5 > lamp.position.y, "the rod from its top up")
		check(shade.get_node_or_null(^"Face") != null, "its glowing face as before")
	return true


## No. 9 (for dev1's seated meat proxy): the worker's chair's points - Seat (its
## seat's top, at about 0.4 of its height), Port (its head unit's socket, near
## its top), Floor (its back's foot).
func test_the_worker_chair_s_points() -> bool:
	var scene := ObstacleLook.scene_of("worker_chair")
	if scene == null:
		return true
	var chair := scene.instantiate() as Node3D
	add_node(chair)
	var box := ObstacleLook.bounds_of("worker_chair")
	for name: String in ["Seat", "Port", "Floor"]:
		check(chair.find_child(name, true, false) != null, "No. 9 its point %s" % name)
	var seat := chair.find_child("Seat", true, false) as Node3D
	var port := chair.find_child("Port", true, false) as Node3D
	if seat != null and port != null:
		var seat_at := (seat.position.y - box.position.y) / box.size.y
		var port_at := (port.position.y - box.position.y) / box.size.y
		check(seat_at > 0.3 and seat_at < 0.55, "the seat at %.2f of its height" % seat_at)
		check(port_at > 0.8, "the socket near its top: %.2f" % port_at)
	return true


## Batches B and C: their kits' things on their models, inside their blocks, on
## the floor (the forklift apart: it leans on its flat wheel).
func test_batches_b_and_c_on_their_models() -> bool:
	await _shop_on_models(BATCH_BC)
	return true


## No. 14: the broken forklift leans on its flat wheel - one corner sunk into the
## floor (the floor cuts its tyre flat), the others on it or over it.
func test_the_forklift_leans_on_its_flat_wheel() -> bool:
	if ObstacleLook.scene_of("forklift_broken") == null:
		return true
	var kit := Kit.make("forklift_broken", 3)
	add_node(kit)
	await frames(1)
	var item := kit.get_node(^"Forklift") as KitItem
	var box := _box(kit, item)
	check(box.position.y < -0.02 and box.position.y > -0.09, "a corner sunk 2-9 cm: %.3f" % box.position.y)
	check(absf(item.rotation.x) > 0.03 or absf(item.rotation.z) > 0.03, "tilted")
	var half := Vector2(kit.block.x, kit.block.y) * 0.5
	check(box.position.x >= -half.x - 0.15 and box.end.x <= half.x + 0.15 and box.position.z >= -half.y - 0.15 and box.end.z <= half.y + 0.15, "in its block but for its mast's lean: %s" % box)
	return true


## No. 7: the crane's hook with its crate on its model - its rope and hook of
## boxes hidden, a chain of links from its block's shackle up to the bridge.
func test_the_crane_s_hook_hangs_on_its_chain() -> bool:
	if ObstacleLook.scene_of("crane_bridge") == null:
		return true
	var kit := Kit.make("crane_bridge", 5)
	add_node(kit)
	await frames(1)
	PlaceLook._crane(kit)
	check(not (kit.get_node(^"Rope") as Node3D).visible and not (kit.get_node(^"Hook") as Node3D).visible, "no rope, no hook of boxes")
	var anchors := PlaceLook._points_in(kit, kit.get_node(^"Load") as Node3D, PlaceLook.CRANE_POINT)
	check_eq(anchors.size(), 1, "control: its chain's point")
	if anchors.is_empty():
		return true
	var links := kit.find_children("Link*", "MeshInstance3D", false, false)
	check(links.size() >= 3, "its chain: %d links" % links.size())
	var first := kit.get_node_or_null(^"Link0_0") as Node3D
	check(first != null and first.position.distance_to(anchors[0]) < 0.01, "from its shackle: %s" % anchors[0])
	var top := 0.0
	for link in links:
		top = maxf(top, (link as Node3D).position.y)
	check(top <= 0.01 and top > -PlaceLook.LINK * 1.5, "up to the bridge: %.2f" % top)
	var crate := _box(kit, kit.get_node(^"Load") as KitItem)
	check(absf(crate.position.y + 2.6) < 0.05, "its crate where the box was: %.2f" % crate.position.y)
	return true


## No. 24: the chain hoist on its jib - its hook lowered HOIST_DROP under its
## body, a chain of links between; the hook over head height.
func test_the_chain_hoist_s_hook_on_its_chain() -> bool:
	if ObstacleLook.scene_of("chain_hoist") == null:
		return true
	var kit := Kit.make("chain_hoist", 5)
	add_node(kit)
	await frames(1)
	var hoist := kit.get_node(^"Hoist") as Node3D
	var hook := hoist.find_child("Hook", true, false) as Node3D
	check(hook != null, "control: its hook apart")
	if hook == null:
		return true
	var before := PlaceLook._in_kit(kit, hook).origin
	PlaceLook._chain_hoist(kit)
	var after := PlaceLook._in_kit(kit, hook).origin
	check(absf(before.y - after.y - PlaceLook.HOIST_DROP) < 0.01, "its hook lowered %.2f m: %.3f" % [PlaceLook.HOIST_DROP, before.y - after.y])
	var top := PlaceLook._points_in(kit, hoist, PlaceLook.HOIST_POINT)
	var links := kit.find_children("Link*", "MeshInstance3D", false, false)
	check(links.size() >= 4, "its chain: %d links" % links.size())
	for link in links:
		var y := (link as Node3D).position.y
		check(y >= after.y - 0.01 and y <= top[0].y + 0.01, "a link between its hook and its body: %.2f" % y)
	var bottom := INF
	for mesh in [hook] + hook.find_children("*", "MeshInstance3D", true, false):
		if mesh is MeshInstance3D:
			var box := kit.global_transform.affine_inverse() * (mesh as MeshInstance3D).global_transform * (mesh as MeshInstance3D).get_aabb()
			bottom = minf(bottom, box.position.y)
	check(bottom > 1.3 and bottom < 2.2, "its hook over head height, over the moulds: %.2f" % bottom)
	return true


## Batches B and C in their rooms: the lathe hall's and the foundry's new kits
## there, none on another, 1.3 m and more off the enemies' marks, the hero's, the
## ways in (1.0 on a wall); R-55 (Assemblies.keeps_the_ways: flush or a full way
## to the walls and the rest); each way in's line clear for the elite (the soak
## bot's audit). The chain hoist over the foundry's south moulds.
func test_batches_b_and_c_in_their_rooms() -> bool:
	for id: StringName in BC_ROOMS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			var tag := "%s%s" % [id, " mirrored" if mirrored else ""]
			var half := layout.size * 0.5
			for name: String in BC_ROOMS[id]:
				var mine: Array[Rect2] = []
				for index in layout.obstacles.size():
					if String(layout.obstacle_kind(index)) == "kit:" + name:
						mine.append(layout.obstacles[index])
				check_eq(mine.size(), 1, "%s: its %s" % [tag, name])
				for rect in mine:
					for index in layout.obstacles.size():
						var other := layout.obstacles[index]
						if other == rect:
							continue
						check(not other.grow(-0.01).intersects(rect), "%s: %s on %s" % [tag, name, layout.obstacle_kind(index)])
					var others := Assemblies.solids_of(layout)
					others.erase(rect)
					check(Assemblies.keeps_the_ways(rect, layout, others), "%s: R-55 %s %s flush or a way off the rest" % [tag, name, rect])
					var marks: Array[Vector2] = [layout.player_spawn]
					marks.append_array(Array(layout.enemy_spawns))
					marks.append_array(Array(layout.entry_points))
					for mark in marks:
						check(Assemblies.apart(rect, Rect2(mark, Vector2.ZERO)) >= 1.3 or _on_wall(mark, half) and Assemblies.apart(rect, Rect2(mark, Vector2.ZERO)) >= 1.0, "%s: %s off %s" % [tag, name, mark])
	# The soak bot's audit (way_in_elite_short): each way in's line clear for the
	# elite's body (r 0.9) as far as EntryPoints.LINE_REACH.
	for id: StringName in BC_ROOMS:
		for mirrored: bool in [false, true]:
			var layout := RoomTemplates.make(id, mirrored)
			for point in layout.entry_points:
				var reach := EntryPoints.clear_reach(layout, point, layout.inward_normal(point), 0.9)
				check(reach >= EntryPoints.line_end() - 0.001, "%s%s: the way in at %s clear for the elite: %.2f m" % [id, " mirrored" if mirrored else "", point, reach])
	var foundry := RoomTemplates.make(&"t2_foundry")
	check(foundry.decor.any(func(item: Dictionary) -> bool: return item.get("kit", "") == "chain_hoist"), "the foundry's chain hoist")
	return true


func _on_wall(mark: Vector2, half: Vector2) -> bool:
	return absf(absf(mark.x) - half.x) < 0.1 or absf(absf(mark.y) - half.y) < 0.1
