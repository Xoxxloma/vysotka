## The props of the workers' tier in the art test: every
## `assets/props/tier1_workers/<name>/model.glb` that is there, along the walls,
## each with a caption (name, triangles, budget). A prop of the list of task 1
## (docs/tasks/01_test_room.md) whose model is not there yet is a grey box of
## its size with its budget in the caption.
extends RefCounted

const ArtGlb := preload("res://art_test/art_glb.gd")
const ArtRoom := preload("res://art_test/art_room.gd")
const FOLDER := "assets/props/tier1_workers"
const MODEL_FILE := "model.glb"
const COLOR_BOX := Color(0.5, 0.5, 0.52)
## Height a model of a name that is not on the list is brought to.
const UNKNOWN_HEIGHT := 1.0

## Task 1: name -> budget of triangles, size of its box (width, height, depth),
## lift off the floor (things on a wall, the lamp under the ceiling).
const LIST: Dictionary[String, Dictionary] = {
	"door_communal": {"budget": 3000, "size": Vector3(1.0, 2.1, 0.25), "lift": 0.0},
	"trash_chute_hatch": {"budget": 1500, "size": Vector3(0.7, 0.9, 0.3), "lift": 0.6},
	"radiator": {"budget": 1500, "size": Vector3(1.0, 0.6, 0.15), "lift": 0.15},
	"pipe_cluster": {"budget": 3000, "size": Vector3(0.6, 3.0, 0.4), "lift": 0.0},
	"barrel": {"budget": 1500, "size": Vector3(0.6, 0.9, 0.6), "lift": 0.0},
	"crate_scrap": {"budget": 1500, "size": Vector3(0.8, 0.6, 0.6), "lift": 0.0},
	"bench": {"budget": 1500, "size": Vector3(2.0, 0.45, 0.45), "lift": 0.0},
	"table_communal": {"budget": 3000, "size": Vector3(1.2, 0.75, 0.8), "lift": 0.0},
	"stove_gas": {"budget": 3000, "size": Vector3(0.6, 0.85, 0.6), "lift": 0.0},
	"fridge_old": {"budget": 3000, "size": Vector3(0.7, 1.6, 0.65), "lift": 0.0},
	"electrical_panel": {"budget": 1500, "size": Vector3(0.6, 0.8, 0.2), "lift": 1.1},
	"ceiling_lamp": {"budget": 1500, "size": Vector3(0.4, 0.5, 0.4), "lift": 2.3},
	"rubble_pile": {"budget": 3000, "size": Vector3(1.6, 0.6, 1.2), "lift": 0.0},
}


## Names of the props whose model is there, in the order of the list, then the
## others alphabetically.
static func found_models() -> PackedStringArray:
	var folder := ArtGlb.asset_path(FOLDER)
	var found := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return found
	var names := DirAccess.get_directories_at(folder)
	for name: String in LIST:
		if names.has(name) and ArtGlb.is_glb(folder.path_join(name).path_join(MODEL_FILE)):
			found.append(name)
	var others := PackedStringArray()
	for name in names:
		if not LIST.has(name) and ArtGlb.is_glb(folder.path_join(name).path_join(MODEL_FILE)):
			others.append(name)
	others.sort()
	found.append_array(others)
	return found


## Puts every prop at the next place of `slots` (ArtRoom.prop_slots()). Returns a
## row per prop: {name, model (true: the GLB, false: a box), triangles, budget
## (0 when the name is not on the list), node, caption}.
static func place(parent: Node3D, slots: Array[Dictionary]) -> Array[Dictionary]:
	var holder := Node3D.new()
	holder.name = "Props"
	parent.add_child(holder)
	var found := found_models()
	var names := PackedStringArray(LIST.keys())
	for name in found:
		if not names.has(name):
			names.append(name)
	var rows: Array[Dictionary] = []
	for index in names.size():
		var name := names[index]
		var slot := slots[index % slots.size()]
		# More props than places: a second row further from the wall.
		var row_offset := 1.6 * floorf(index / float(slots.size()))
		var spec: Dictionary = LIST.get(name, {"budget": 0, "size": Vector3.ONE * UNKNOWN_HEIGHT, "lift": 0.0})
		var size: Vector3 = spec["size"]
		var node: Node3D = null
		var has_model := found.has(name)
		if has_model:
			node = _model(name, size.y)
		if node == null:
			has_model = false
			node = _box(name, size)
		node.name = name
		var depth := size.z + row_offset * 2.0
		node.position = ArtRoom.slot_point(slot, depth) + Vector3(0.0, spec["lift"], 0.0)
		node.rotation.y = slot["facing"]
		holder.add_child(node)
		var triangles := ArtGlb.triangle_count(node)
		var budget: int = spec["budget"]
		var caption := _caption(name, has_model, triangles, budget)
		caption.position = node.position + Vector3(0.0, size.y + 0.35, 0.0)
		holder.add_child(caption)
		rows.append({
			"name": name, "model": has_model, "triangles": triangles, "budget": budget,
			"node": node, "caption": caption,
		})
	return rows


## The model of `name`, its bottom on the floor of its own origin, centred,
## brought to `height` metres.
static func _model(name: String, height: float) -> Node3D:
	var scene := ArtGlb.load_glb(ArtGlb.asset_path(FOLDER).path_join(name).path_join(MODEL_FILE))
	if scene == null:
		return null
	var box := ArtGlb.bounds(scene)
	var scale := height / box.size.y if box.size.y > 0.001 else 1.0
	var holder := Node3D.new()
	scene.scale = Vector3.ONE * scale
	scene.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * scale
	holder.add_child(scene)
	return holder


static func _box(name: String, size: Vector3) -> Node3D:
	var holder := Node3D.new()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Box"
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR_BOX
	material.roughness = 0.8
	mesh_instance.material_override = material
	mesh_instance.position.y = size.y * 0.5
	holder.add_child(mesh_instance)
	return holder


static func _caption(name: String, has_model: bool, triangles: int, budget: int) -> Label3D:
	var label := Label3D.new()
	label.name = "Caption_" + name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.005
	label.font_size = 36
	label.outline_size = 9
	label.modulate = Color(0.85, 0.9, 1.0)
	var budget_text := ("бюджет %d" % budget) if budget > 0 else "не из списка"
	if has_model:
		label.text = "%s\n%d тр. · %s" % [name, triangles, budget_text]
	else:
		label.text = "%s\nнет модели · %s тр." % [name, budget_text]
	return label
