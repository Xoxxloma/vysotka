## The props of the workers' tier in the art test. A prop is the model
## `assets/props/tier1_workers/<name>/model.glb` when it is there, brought to the
## height it should have; otherwise a grey box of its size. Each has a caption
## (name, triangles, budget).
##
## make() builds one; place() lines them all up along the walls (the old arena);
## the gutted flat stands them by its own table (art_flat.gd).
extends RefCounted

const ArtGlb := preload("res://art_test/art_glb.gd")
const ArtRoom := preload("res://art_test/art_room.gd")
const FOLDER := "assets/props/tier1_workers"
const MODEL_FILE := "model.glb"
const COLOR_BOX := Color(0.5, 0.5, 0.52)
## Height a model of a name that is not on the list is brought to.
const UNKNOWN_HEIGHT := 1.0
## A model is brought to its height, unless its footprint would then outgrow
## the box of the list by more than this: a model lying on its side, or much
## wider than thought, stays the size of its place.
const FOOTPRINT_SLACK := 1.3

## The props of the workers' tier: name -> budget of triangles, size of its box
## (width, height, depth; facing +Z), lift off the floor (things on a wall, the
## lamp under the ceiling) where place() puts them.
const LIST: Dictionary[String, Dictionary] = {
	"stove_gas": {"budget": 3000, "size": Vector3(0.6, 0.85, 0.6), "lift": 0.0},
	"fridge_old": {"budget": 3000, "size": Vector3(0.7, 1.6, 0.65), "lift": 0.0},
	"table_communal": {"budget": 3000, "size": Vector3(1.2, 0.75, 0.8), "lift": 0.0},
	"rubble_pile": {"budget": 3000, "size": Vector3(1.6, 0.6, 1.2), "lift": 0.0},
	"door_communal": {"budget": 3000, "size": Vector3(1.0, 2.1, 0.25), "lift": 0.0},
	"door_communal_worn": {"budget": 3000, "size": Vector3(1.0, 2.1, 0.25), "lift": 0.0},
	"door_communal_wrecked": {"budget": 3000, "size": Vector3(1.0, 2.1, 0.3), "lift": 0.0},
	"door_iron": {"budget": 3000, "size": Vector3(1.0, 2.1, 0.25), "lift": 0.0},
	"crate_scrap": {"budget": 1500, "size": Vector3(0.8, 0.6, 0.6), "lift": 0.0},
	"car_seat_bench": {"budget": 1500, "size": Vector3(1.8, 1.0, 0.75), "lift": 0.0},
	"radiator": {"budget": 1500, "size": Vector3(1.0, 0.6, 0.15), "lift": 0.15},
	"cardboard_stack": {"budget": 1500, "size": Vector3(0.9, 1.0, 0.7), "lift": 0.0},
	"barrel": {"budget": 1500, "size": Vector3(0.6, 0.9, 0.6), "lift": 0.0},
	"trash_bags": {"budget": 1500, "size": Vector3(1.0, 0.7, 0.8), "lift": 0.0},
	"electrical_panel": {"budget": 1500, "size": Vector3(0.6, 0.8, 0.2), "lift": 1.0},
	"house_ai_terminal": {"budget": 1500, "size": Vector3(0.6, 0.7, 0.25), "lift": 1.2},
	"wall_monitor": {"budget": 1500, "size": Vector3(0.9, 0.55, 0.1), "lift": 1.6},
	"ceiling_lamp": {"budget": 1500, "size": Vector3(1.4, 0.3, 0.3), "lift": 2.6},
	# Eight more; their boxes keep the proportions of their files.
	"mattress": {"budget": 1500, "size": Vector3(1.9, 0.4, 1.15), "lift": 0.0},
	"tire_stack": {"budget": 1500, "size": Vector3(0.95, 0.9, 0.65), "lift": 0.0},
	"pipe_cluster": {"budget": 1500, "size": Vector3(0.6, 3.0, 0.63), "lift": 0.0},
	"bench": {"budget": 1500, "size": Vector3(1.05, 0.45, 0.27), "lift": 0.0},
	"door_iron_worn": {"budget": 1500, "size": Vector3(1.3, 2.1, 0.25), "lift": 0.0},
	"door_iron_wrecked": {"budget": 1500, "size": Vector3(1.4, 2.1, 0.35), "lift": 0.0},
	"door_bricked": {"budget": 1500, "size": Vector3(1.6, 2.1, 0.25), "lift": 0.0},
	"door_bricked_broken": {"budget": 1500, "size": Vector3(1.5, 2.1, 0.62), "lift": 0.0},
}
## What kind of door each door is (art bible, "Двери"): padded 60 %, iron 30 %,
## bricked up 10 %.
const DOOR_KINDS: Dictionary[String, String] = {
	"door_communal": "padded",
	"door_communal_worn": "padded",
	"door_communal_wrecked": "padded",
	"door_iron": "iron",
	"door_iron_worn": "iron",
	"door_iron_wrecked": "iron",
	"door_bricked": "bricked",
	"door_bricked_broken": "bricked",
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


## One prop of `name`, `height` metres tall (0: the height of its box), its
## bottom at the holder's origin, centred, facing +Z. Returns {name, node,
## model (true: the GLB, false: a box), triangles, budget (0 when the name is
## not on the list), size (of what stands there, in metres)}.
static func make(name: String, height: float = 0.0) -> Dictionary:
	var spec: Dictionary = LIST.get(name, {"budget": 0, "size": Vector3.ONE * UNKNOWN_HEIGHT, "lift": 0.0})
	var box: Vector3 = spec["size"]
	if height > 0.0:
		box = box * (height / box.y)
	var node: Node3D = null
	var size := box
	var path := ArtGlb.asset_path(FOLDER).path_join(name).path_join(MODEL_FILE)
	if ArtGlb.is_glb(path):
		var built := _model(path, box)
		if not built.is_empty():
			node = built["node"]
			size = built["size"]
	var has_model := node != null
	if node == null:
		node = _box(box)
	node.name = name
	return {
		"name": name, "node": node, "model": has_model, "triangles": ArtGlb.triangle_count(node),
		"budget": spec["budget"], "size": size,
	}


## A caption over a prop: name, triangles, budget.
static func caption(row: Dictionary) -> Label3D:
	var label := Label3D.new()
	label.name = "Caption_" + String(row["name"])
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.005
	label.font_size = 36
	label.outline_size = 9
	label.modulate = Color(0.85, 0.9, 1.0)
	var budget: int = row["budget"]
	var budget_text := ("бюджет %d" % budget) if budget > 0 else "не из списка"
	if row["model"]:
		label.text = "%s\n%d тр. · %s" % [row["name"], row["triangles"], budget_text]
	else:
		label.text = "%s\nнет модели · %s тр." % [row["name"], budget_text]
	return label


## Every prop of the list (and any other model that is there) at the next place
## of `slots` (ArtRoom.prop_slots()). Returns the rows of make(), each with its
## `caption`.
static func place(parent: Node3D, slots: Array[Dictionary]) -> Array[Dictionary]:
	var holder := Node3D.new()
	holder.name = "Props"
	parent.add_child(holder)
	var names := PackedStringArray(LIST.keys())
	for name in found_models():
		if not names.has(name):
			names.append(name)
	var rows: Array[Dictionary] = []
	for index in names.size():
		var name := names[index]
		var slot := slots[index % slots.size()]
		# More props than places: a second row further from the wall.
		var row_offset := 1.6 * floorf(index / float(slots.size()))
		var row := make(name)
		var node: Node3D = row["node"]
		var size: Vector3 = row["size"]
		var spec: Dictionary = LIST.get(name, {"lift": 0.0})
		node.position = ArtRoom.slot_point(slot, size.z + row_offset * 2.0) + Vector3(0.0, spec["lift"], 0.0)
		node.rotation.y = slot["facing"]
		holder.add_child(node)
		var label := caption(row)
		label.position = node.position + Vector3(0.0, size.y + 0.35, 0.0)
		holder.add_child(label)
		row["caption"] = label
		rows.append(row)
	return rows


## The model at `path` brought to the height of `box` (see FOOTPRINT_SLACK).
## {node, size}; empty when it cannot be read.
static func _model(path: String, box: Vector3) -> Dictionary:
	var scene := ArtGlb.load_glb(path)
	if scene == null:
		return {}
	var bounds := ArtGlb.bounds(scene)
	if bounds.size.y < 0.001:
		bounds.size.y = 0.001
	var scale := box.y / bounds.size.y
	var footprint := maxf(bounds.size.x, bounds.size.z)
	var room := maxf(box.x, box.z) * FOOTPRINT_SLACK
	if footprint * scale > room and footprint > 0.001:
		scale = room / footprint
	var holder := Node3D.new()
	scene.scale = Vector3.ONE * scale
	scene.position = Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z) * scale
	holder.add_child(scene)
	return {"node": holder, "size": bounds.size * scale}


static func _box(size: Vector3) -> Node3D:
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
