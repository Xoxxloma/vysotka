## Tier-2 props, batches A and B, their second half (the lead; dev3's scheme for
## both halves): the author's Meshy models in place of the stand-ins' primitives -
## the sewing hall (its rows: three machines of sewing_row and the fabric feeder
## fabric_arm; two rows of the nine with the middle machine tipped over, No. 29,
## its cloth by it; three mannequins, the cloth rolls, the cutting table, the
## overalls' rack), the dormitory (the bunk bed: a kit of its own, basement_bed's
## block, tier 1's beds kept; the helmets' shelf, the batteries' rack) and the
## checkpoint (three turnstiles in a row, the guard's booth, the lockers, the
## bench, the soda machine, the board of honour). Each thing a model, no box but
## a screen's; drawn within its block but its overhangs (an open locker's door, a
## turnstile's arms: OVERHANG); its body (block), its breaking and its theme as
## the stand-in's.
extends TestCase

const OVERHANG := 0.3
## kit -> {its models: how many of each}.
const KITS := {
	"sewing_row": {"sewing_row": 3, "fabric_arm": 1}, "sewing_row_fallen": {"sewing_row": 2, "sewing_fallen": 1, "cloth_rolls": 1, "fabric_arm": 1},
	"mannequins": {"mannequin": 3}, "cloth_rolls": {"cloth_rolls": 1}, "cutting_table": {"cutting_table": 1}, "overall_rack": {"overall_rack": 1},
	"bunk_bed": {"bunk_bed": 1}, "helmet_shelf": {"helmet_shelf": 1}, "battery_rack": {"battery_rack": 1},
	"turnstiles": {"turnstiles": 3}, "guard_booth": {"guard_booth": 1}, "lockers": {"lockers": 1}, "locker_bench": {"locker_bench": 1},
	"soda_machine": {"soda_machine": 1}, "honor_empty": {"honor_empty": 1}, "punch_clock": {"punch_clock": 1},
}
## The stand-ins' blocks and breaking (their bodies kept: R-55's ways as they were).
const BLOCKS := {
	"sewing_row": Vector2(4.0, 1.2), "sewing_row_fallen": Vector2(4.0, 1.2), "mannequins": Vector2(1.4, 0.6), "cloth_rolls": Vector2(1.8, 0.9),
	"cutting_table": Vector2(3.0, 1.4), "overall_rack": Vector2(2.4, 0.6), "bunk_bed": Vector2(2.6, 1.7),
	"helmet_shelf": Vector2(1.6, 0.5), "battery_rack": Vector2(1.6, 0.6),
	"turnstiles": Vector2(3.1, 0.5), "guard_booth": Vector2(2.65, 1.8), "lockers": Vector2(3.0, 0.6), "locker_bench": Vector2(1.8, 0.34),
	"soda_machine": Vector2(1.0, 0.8), "honor_empty": Vector2.ZERO, "punch_clock": Vector2(1.2, 0.6),
}
## A wall's kit with no block: drawn within its stand-in's measure (the board's).
const MEASURES := {"honor_empty": Vector2(2.6, 0.05)}


func test_each_thing_a_model_within_its_block() -> bool:
	for kit_name: String in KITS:
		var wanted: Dictionary = KITS[kit_name]
		for model: String in wanted:
			check(ObstacleLook.scene_of(model) != null, "%s: its model game/art/props/%s/model.glb" % [kit_name, model])
		check(Kit.block_of(kit_name).is_equal_approx(BLOCKS[kit_name]), "%s: its block as the stand-in's: %s" % [kit_name, Kit.block_of(kit_name)])
		var kit := Kit.make(kit_name, 3)
		check(kit != null, "%s: its kit" % kit_name)
		if kit == null:
			continue
		add_node(kit)
		await frames(1)
		var models := {}
		var boxes := 0
		for node in kit.find_children("*", "", true, false):
			if not node.has_meta(&"prop") or node.get_parent() is Kit:
				continue
			var prop := String(node.get_meta(&"prop"))
			if prop != "":
				models[prop] = int(models.get(prop, 0)) + 1
			# A screen's glow is a box by design (the stand-ins' amber screens kept).
			if node is MeshInstance3D and (node as MeshInstance3D).mesh is BoxMesh and not bool(node.get_parent().get(&"screen")):
				boxes += 1
		for model: String in wanted:
			check_eq(int(models.get(model, 0)), int(wanted[model]), "%s: its %s models" % [kit_name, model])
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
		var block: Vector2 = MEASURES.get(kit_name, BLOCKS[kit_name])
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


## No. 29 (tier2.md §6): two rows of the sewing hall's nine with the tipped machine.
func test_the_sewing_hall_s_tipped_machines() -> bool:
	for mirrored: bool in [false, true]:
		var layout := RoomTemplates.make(&"t2_sewing_hall", mirrored)
		var rows := 0
		var fallen := 0
		for index in layout.obstacles.size():
			var kind := String(layout.obstacle_kind(index))
			rows += 1 if kind == ObstacleLook.KIT_PREFIX + "sewing_row" else 0
			fallen += 1 if kind == ObstacleLook.KIT_PREFIX + "sewing_row_fallen" else 0
		check_eq(rows + fallen, 9, "the sewing hall%s: its nine rows" % (" mirrored" if mirrored else ""))
		check_eq(fallen, 2, "two of them with a machine tipped over")
	check(Kit.block_of("sewing_row_fallen") == Kit.block_of("sewing_row"), "its row's block (R-55's ways as they were)")
	return true


## The checkpoint (Stairway): the punch clock flush with the east turnstiles and
## the wall (R-55 by the rooms' own check); No. 58's stand on the north wall -
## Godot's board and frames, the tier-1 workers' posters on it (pictures, not
## boxes), two goosenecks' lamps of cold white (tier2.md §7: no neon box).
func test_the_checkpoint_s_clock_and_stand() -> bool:
	var layout := RoomTemplates.make(Stairway.ID)
	var clocks: Array[Rect2] = []
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)) == ObstacleLook.KIT_PREFIX + "punch_clock":
			clocks.append(layout.obstacles[index])
	check_eq(clocks.size(), 1, "the checkpoint's punch clock")
	if clocks.size() == 1:
		var others := Assemblies.solids_of(layout)
		others.erase(clocks[0])
		check(Assemblies.keeps_the_ways(clocks[0], layout, others), "R-55: the clock a touch or a way off the rest: %s" % clocks[0])
	var stands := layout.decor.filter(func(item: Dictionary) -> bool: return String(item.get("kit", "")) == "shop_stand")
	check_eq(stands.size(), 1, "No. 58: the stand on the checkpoint's wall")
	var stand := Kit.make("shop_stand", 5)
	check(stand != null, "its kit")
	if stand == null:
		return true
	add_node(stand)
	await frames(1)
	var posters := 0
	var lamps := 0
	for node in stand.find_children("*", "", true, false):
		var item := node as KitItem
		if item != null and item.flat and String(item.prop).begins_with("poster_worker"):
			var plane := item.get_child(0) as MeshInstance3D if item.get_child_count() > 0 else null
			var picture := ((plane.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture if plane != null and plane.mesh is QuadMesh else null
			check(picture != null, "%s: its poster's picture (%s)" % [item.name, item.prop])
			posters += 1
		if node is OmniLight3D:
			var light := node as OmniLight3D
			check(light.light_color.b >= light.light_color.r and light.light_color.r > 0.8, "a lamp's light cold white: %s" % light.light_color)
			lamps += 1
	check_eq(posters, 3, "the tier-1 workers' three posters on it")
	check_eq(lamps, 2, "two goosenecks' lamps over it")
	return true
