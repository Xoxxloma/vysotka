## Tier-2 props, batch C, my half (the lead; tier2.md §7): the sewing hall's steam
## ironing press (No. 37) and two baskets of scraps (No. 36: Meshy refused it - the
## parts bin smaller, a stack of the cloth rolls and scraps of cloth in it), the
## checkpoint's scanning gate (No. 49, the lead's A2: over the whole cargo gate,
## its posts flush with the turnstiles' rows, its bar alone stretched) and a sand
## box against a wall of each workshop (No. 57: «по цехам у стен, 1 на цех»).
## Each a model (the scraps boxes by design), within its block; R-55 kept.
extends TestCase

const OVERHANG := 0.3
## kit -> {its models: how many of each}.
const KITS := {
	"steam_press": {"steam_press": 1}, "sand_box": {"sand_box": 1},
	"scrap_basket": {"parts_bin": 1, "cloth_rolls": 1},
	"scan_gate": {"scan_gate": 1}, "scan_gate_post": {"scan_gate_post": 1},
}
## What a kit draws past its block: the scanning gate's bar over the cargo gate.
const DRAWN := {"scan_gate": Vector2(4.6, 0.4)}
const SEEDS: Array[int] = [0, 7, 31]


func test_each_thing_a_model_within_its_block() -> bool:
	for kit_name: String in KITS:
		var wanted: Dictionary = KITS[kit_name]
		for model: String in wanted:
			check(ObstacleLook.scene_of(model) != null, "%s: its model game/art/props/%s/model.glb" % [kit_name, model])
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
			if node is MeshInstance3D and (node as MeshInstance3D).mesh is BoxMesh:
				boxes += 1
		for model: String in wanted:
			check_eq(int(models.get(model, 0)), int(wanted[model]), "%s: its %s models" % [kit_name, model])
		# The basket's scraps are boxes of cloth by design; nothing else a box.
		check_eq(boxes, 3 if kit_name == "scrap_basket" else 0, "%s: no stand-in's box" % kit_name)
		var drawn := AABB()
		var first := true
		for node in kit.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree() or mesh.name == &"Contact":
				continue
			var box := mesh.global_transform * mesh.get_aabb()
			drawn = box if first else drawn.merge(box)
			first = false
		var block: Vector2 = DRAWN.get(kit_name, Kit.block_of(kit_name))
		check(drawn.size.x <= block.x + OVERHANG and drawn.size.z <= block.y + OVERHANG, "%s: drawn within its block %s (+%.1f): %.2f x %.2f" % [kit_name, block, OVERHANG, drawn.size.x, drawn.size.z])
		kit.queue_free()
		await frames(1)
	return true


func _kits_of(layout: RoomLayout, name: String) -> Array[int]:
	var out: Array[int] = []
	for index in layout.obstacles.size():
		if String(layout.obstacle_kind(index)) == ObstacleLook.KIT_PREFIX + name:
			out.append(index)
	return out


func _keeps_the_ways(layout: RoomLayout, index: int) -> bool:
	var others := Assemblies.solids_of(layout)
	others.erase(layout.obstacles[index])
	return Assemblies.keeps_the_ways(layout.obstacles[index], layout, others)


## No. 37, No. 36: the press and two baskets at the sewing hall's near wall, each
## flush with its neighbour (R-55).
func test_the_sewing_hall_s_press_and_baskets() -> bool:
	var id := StringName(RoomTemplates.T2_PREFIX + "sewing_hall")
	var layout := RoomTemplates.make(id, false, AssemblyPicks.new(), 0)
	check_eq(_kits_of(layout, "steam_press").size(), 1, "No. 37 the steam press")
	check_eq(_kits_of(layout, "scrap_basket").size(), 2, "No. 36 two baskets of scraps")
	for name in ["steam_press", "scrap_basket"]:
		for index in _kits_of(layout, name):
			check(_keeps_the_ways(layout, index), "R-55 %s %s flush or a way off the rest" % [name, layout.obstacles[index]])
	return true


## No. 49 (the lead's A2): the scanning gate over the whole cargo gate - its posts
## flush with the turnstiles' rows, the way between them a full one (R-55) and
## the cargo gate's 2.2 m and more (the critic's 98c19c0); its bar over the way.
func test_the_checkpoint_s_scanning_gate() -> bool:
	var layout := RoomTemplates.make(RoomTemplates.STAIRWAY)
	var gates := _kits_of(layout, "scan_gate")
	var posts := _kits_of(layout, "scan_gate_post")
	check(gates.size() == 1 and posts.size() == 1, "No. 49 the scanning gate's two posts")
	if gates.size() != 1 or posts.size() != 1:
		return true
	var left := layout.obstacles[gates[0]]
	var right := layout.obstacles[posts[0]]
	var turnstiles := _kits_of(layout, "turnstiles")
	var flush := 0
	for index in turnstiles:
		for post: Rect2 in [left, right]:
			if Assemblies.apart(post, layout.obstacles[index]) < 0.05:
				flush += 1
	check_eq(flush, 2, "each post flush with a row of turnstiles")
	check(Assemblies.apart(left, right) >= Assemblies.WAY, "a full way between the posts: %.2f m" % Assemblies.apart(left, right))
	check(Stairway.GATE.size.x >= 2.2 and Stairway.GATE.position.x >= left.end.x - 0.01 and Stairway.GATE.end.x <= right.position.x + 0.01, "the cargo gate between them: %s" % Stairway.GATE)
	for index in [gates[0], posts[0]]:
		check(_keeps_the_ways(layout, index), "R-55 the post %s" % layout.obstacles[index])
	# Its bar over the way: drawn from the left post to the right one, over a head.
	var kit := Kit.make("scan_gate", 3)
	add_node(kit)
	await frames(1)
	var reach := -INF
	for node in kit.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or mesh.name == &"Contact":
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		reach = maxf(reach, box.end.x)
	check(reach > Stairway.SCAN_POST.x - Stairway.SCAN_GATE.x - 0.2, "its bar reaches the other post: %.2f m" % reach)
	return true


## No. 57: one sand box in each workshop, against a wall, facing in, R-55 kept;
## none in the other rooms of tier 2.
func test_a_sand_box_in_each_workshop() -> bool:
	var seen := 0
	for path: StringName in RoomTemplates.TIER2_POOL:
		for id: StringName in RoomTemplates.tier_pool(path, 2):
			var form := RoomTemplates.form_of(StringName(String(id).trim_prefix(RoomTemplates.T2_PREFIX)))
			for seed in SEEDS:
				var layout := RoomTemplates.make(id, seed == 7, AssemblyPicks.new(), seed)
				var boxes := _kits_of(layout, "sand_box")
				var label := "%s seed %d" % [id, seed]
				if not Workshops.FACTORY_FORMS.has(form):
					check(boxes.is_empty(), "No. 57 %s: none (no workshop)" % label)
					continue
				check_eq(boxes.size(), 1, "No. 57 %s: one sand box" % label)
				for index in boxes:
					seen += 1
					var rect := layout.obstacles[index]
					var walls := Assemblies.walls_of(layout)
					var against := false
					for wall in walls:
						against = against or Assemblies.apart(rect, wall) < 0.1
					check(against, "%s: against a wall: %s" % [label, rect])
					check(_keeps_the_ways(layout, index), "R-55 %s: %s" % [label, rect])
					# Its front (+Z, turned by minus its yaw) into the room.
					var yaw := deg_to_rad(-layout.obstacle_yaw(index))
					var front := Vector2(sin(yaw), cos(yaw))
					check(layout.bounds().has_point(rect.get_center() + front * 1.5), "%s: facing in" % label)
	check(seen > 0, "control: sand boxes seen")
	return true
