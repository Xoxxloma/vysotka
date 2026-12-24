## Tier 3's cyberpunk furniture (tools/models/props/bureau_props.py, docs/levels/tier3.md §1.0) - every
## thing a whole model at its size on the floor, light enough to draw, in no signal's colour, its light parts lit;
## it breaks as the institution's furniture does and stops the way where it stands.
extends TestCase

const QA := preload("res://tests/qa/test_qa_colors.gd")
const SPECKS := 0.0005
const TRIANGLES := 9000
## Its picture's material, its liquid's, its glass.
const MATERIALS := 3
## So far a thing may hang over its block (the tree's cables, the typist's paper lie on the floor).
const OVER := 0.4
## Its width, metres; or its height (minus).
const SIZES: Dictionary[String, float] = {
	"bureau_scan_bench": 3.2, "bureau_chip_vault": -1.5, "bureau_holo_table": 3.2, "bureau_plug_chair": -1.5,
	"bureau_sedative": -2.1, "bureau_tree": -2.4, "bureau_chip_copier": -2.0, "bureau_chip_catalogue": 2.8,
	"bureau_auto_typist": 1.8, "bureau_ration_counter": 4.0,
}
## Its model shows no light of its own: the chair none, the dispenser's is its liquid.
const UNLIT: Array[String] = ["bureau_plug_chair", "bureau_sedative"]


func _meshes(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in root.find_children("*", "MeshInstance3D", true, false):
		if node.owner != null and (node as MeshInstance3D).mesh is ArrayMesh:
			out.append(node as MeshInstance3D)
	return out


func _box(root: Node) -> AABB:
	var out := AABB()
	for mesh in _meshes(root):
		var box := mesh.global_transform * mesh.get_aabb()
		out = box if out.size == Vector3.ZERO else out.merge(box)
	return out


func test_each_stands_at_its_size_on_its_block() -> bool:
	for name in SIZES:
		var kit := Kit.make(name, 1) as Kit
		check(kit != null and PropScale.KITS.has(name), "%s: a kit with its category" % name)
		if kit == null:
			continue
		add_node(kit)
		var box := _box(kit)
		var measure := box.size.x if SIZES[name] > 0.0 else -box.size.y
		check(absf(measure - SIZES[name]) < 0.05, "%s: %.2f m of %.2f" % [name, measure, SIZES[name]])
		check(absf(box.position.y) < 0.02, "%s: on the floor: %.3f" % [name, box.position.y])
		var half := kit.block * 0.5
		check(-box.position.x <= half.x + 0.05 and box.end.x <= half.x + 0.05, "%s: its block as wide as it: %s" % [name, box])
		check(-box.position.z <= half.y + 0.05 and box.end.z <= half.y + OVER, "%s: its back in its block: %s" % [name, box])
		check(Kit.break_class_of(name) != RoomLayout.BREAK_BEARING, "%s breaks" % name)
	return true


func test_each_is_light_to_draw_and_its_lamps_are_lit() -> bool:
	for name in SIZES:
		var kit := Kit.make(name, 1) as Kit
		add_node(kit)
		var triangles := 0
		var surfaces := 0
		var lit := 0
		for mesh in _meshes(kit):
			for surface in mesh.mesh.get_surface_count():
				surfaces += 1
				var arrays := mesh.mesh.surface_get_arrays(surface)
				triangles += floori((arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3.0)
				var material := mesh.get_active_material(surface) as StandardMaterial3D
				if material != null and material.emission_enabled and material.emission_texture != null:
					lit += 1
		check(triangles > 0 and triangles <= TRIANGLES, "%s: %d triangles" % [name, triangles])
		check(surfaces <= MATERIALS, "%s: %d materials" % [name, surfaces])
		check_eq(lit > 0, not UNLIT.has(name), "%s: its lamps lit" % name)
	return true


## The glass is seen through and the liquid behind it glows the world's amber.
func test_the_tree_and_the_vials_stand_behind_glass() -> bool:
	for name: String in ["bureau_tree", "bureau_sedative"]:
		var kit := Kit.make(name, 1) as Kit
		add_node(kit)
		var clear := 0
		var amber := 0
		for mesh in _meshes(kit):
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as StandardMaterial3D
				if material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED and material.albedo_color.a < 0.5:
					clear += 1
				if material.albedo_texture == null and material.emission_enabled:
					amber += int(absf(material.emission.h - NeonLook.AMBER.h) < 0.03)
		check_eq(clear, 1, "%s: its glass" % name)
		check_eq(amber, int(name == "bureau_sedative"), "%s: its liquid" % name)
	return true


func test_they_wear_no_signal() -> bool:
	for name in SIZES:
		var kit := Kit.make(name, 1) as Kit
		add_node(kit)
		for mesh in _meshes(kit):
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_active_material(surface) as StandardMaterial3D
				if material.albedo_texture == null:
					check_eq(QA.signal_of(material.albedo_color), &"", "%s: no signal in %s" % [name, material.albedo_color])
					continue
				var share := _signals(material)
				check(share <= SPECKS, "%s: no signal in its picture: %.3f %%" % [name, share * 100.0])
	return true


## The share of a material's picture, as drawn, that reads as a signal.
func _signals(material: StandardMaterial3D) -> float:
	var image := material.albedo_texture.get_image()
	if image.is_compressed():
		image.decompress()
	var tint := material.albedo_color
	var seen := 0
	var total := 0
	for y in range(0, image.get_height(), 6):
		for x in range(0, image.get_width(), 6):
			var pixel := image.get_pixel(x, y)
			total += 1
			seen += int(QA.signal_of(Color(pixel.r * tint.r, pixel.g * tint.g, pixel.b * tint.b)) != &"")
	return float(seen) / maxf(float(total), 1.0)
