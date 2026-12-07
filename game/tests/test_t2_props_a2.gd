## Tier-2 props, batch A, its second half (the lead; dev3's scheme for both
## halves): the author's Meshy models in place of the stand-ins' primitives - the
## sewing hall (four machines of sewing_row along its table, three mannequins,
## the cloth rolls, the cutting table, the overalls' rack), the dormitory (the
## bunk bed: a kit of its own, basement_bed's block, tier 1's beds kept) and the
## checkpoint (three turnstiles in a row, the guard's booth, the lockers, the
## bench). Each thing a model, no box; drawn within its block but its overhangs
## (an open locker's door, a turnstile's arms: OVERHANG); its body (block), its
## breaking and its theme as the stand-in's.
extends TestCase

const OVERHANG := 0.3
## kit -> [its model, how many of it].
const KITS := {
	"sewing_row": ["sewing_row", 4], "mannequins": ["mannequin", 3], "cloth_rolls": ["cloth_rolls", 1],
	"cutting_table": ["cutting_table", 1], "overall_rack": ["overall_rack", 1],
	"bunk_bed": ["bunk_bed", 1],
	"turnstiles": ["turnstiles", 3], "guard_booth": ["guard_booth", 1], "lockers": ["lockers", 1], "locker_bench": ["locker_bench", 1],
}
## The stand-ins' blocks and breaking (their bodies kept: R-55's ways as they were).
const BLOCKS := {
	"sewing_row": Vector2(4.0, 1.2), "mannequins": Vector2(1.4, 0.6), "cloth_rolls": Vector2(1.8, 0.9),
	"cutting_table": Vector2(3.0, 1.4), "overall_rack": Vector2(2.4, 0.6), "bunk_bed": Vector2(2.6, 1.7),
	"turnstiles": Vector2(3.1, 0.5), "guard_booth": Vector2(2.65, 1.8), "lockers": Vector2(3.0, 0.6), "locker_bench": Vector2(1.8, 0.34),
}


func test_each_thing_a_model_within_its_block() -> bool:
	for kit_name: String in KITS:
		var model: String = KITS[kit_name][0]
		check(ObstacleLook.scene_of(model) != null, "%s: its model game/art/props/%s/model.glb" % [kit_name, model])
		check(Kit.block_of(kit_name).is_equal_approx(BLOCKS[kit_name]), "%s: its block as the stand-in's: %s" % [kit_name, Kit.block_of(kit_name)])
		var kit := Kit.make(kit_name, 3)
		check(kit != null, "%s: its kit" % kit_name)
		if kit == null:
			continue
		add_node(kit)
		await frames(1)
		var models := 0
		var boxes := 0
		for node in kit.find_children("*", "", true, false):
			if not node.has_meta(&"prop") or node.get_parent() is Kit:
				continue
			if String(node.get_meta(&"prop")) == model:
				models += 1
			# A screen's glow is a box by design (the stand-ins' amber screens kept).
			if node is MeshInstance3D and (node as MeshInstance3D).mesh is BoxMesh and not bool(node.get_parent().get(&"screen")):
				boxes += 1
		check_eq(models, int(KITS[kit_name][1]), "%s: its %s models" % [kit_name, model])
		check_eq(boxes, 0, "%s: no stand-in's box left" % kit_name)
		var drawn := AABB()
		var first := true
		for node in kit.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			# Its contact shade under it (Kit's "Contact") is no thing of it.
			if mesh.mesh == null or not mesh.is_visible_in_tree() or mesh.name == &"Contact":
				continue
			var box := mesh.global_transform * mesh.get_aabb()
			drawn = box if first else drawn.merge(box)
			first = false
		var block: Vector2 = BLOCKS[kit_name]
		check(drawn.size.x <= block.x + OVERHANG and drawn.size.z <= block.y + OVERHANG, "%s: drawn within its block %s (+%.1f): %.2f x %.2f" % [kit_name, block, OVERHANG, drawn.size.x, drawn.size.z])
		kit.queue_free()
		await frames(1)
	return true


## The dormitory's beds the bunk beds; tier 1's basement and flats keep theirs.
func test_the_dormitory_s_bunk_beds() -> bool:
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(&"t2_dormitory", mirrored)
		var bunks := 0
		var basement_beds := 0
		for index in layout.obstacles.size():
			var kind := String(layout.obstacle_kind(index))
			bunks += 1 if kind == ObstacleLook.KIT_PREFIX + "bunk_bed" else 0
			basement_beds += 1 if kind == ObstacleLook.KIT_PREFIX + "basement_bed" else 0
		check_eq(bunks, 6, "the dormitory%s: its six bunk beds" % (" mirrored" if mirrored else ""))
		check_eq(basement_beds, 0, "no basement bed in it")
	check(Kit.scene_of("basement_bed") != null and Kit.block_of("basement_bed") == Kit.block_of("bunk_bed"), "tier 1's basement_bed kept, the bunk bed in its block")
	return true
