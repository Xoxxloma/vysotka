## The props' models (§1.1 sublayers: the room's kit): game/art/props/<name>/model.glb, each scene loaded once a
## process with the box it is drawn in; the junk a room's obstacles are heaped of. Names nothing of the world.
class_name PropModels
extends RefCounted

const PROPS_DIR := "res://art/props"
const MODEL_FILE := "model.glb"
## The junk: name -> height it really has (m), how often it is chosen, how
## many stacked (the least and the most), barrels in pairs. A prop is brought to
## its height unless its cell is narrower: then it fits the cell. Stacks make
## the barricade read as one: a body cannot get over it.
const PROPS: Dictionary[String, Dictionary] = {
	"crate_scrap": {"height": 0.6, "weight": 3, "stack": [2, 3]},
	"cardboard_stack": {"height": 1.0, "weight": 2, "stack": [1, 2]},
	"trash_bags": {"height": 0.7, "weight": 2, "stack": [1, 1]},
	"stove_gas": {"height": 0.85, "weight": 1, "stack": [1, 1]},
	"fridge_old": {"height": 1.6, "weight": 1, "stack": [1, 1]},
	"tire_stack": {"height": 0.9, "weight": 2, "stack": [1, 2]},
	"rubble_pile": {"height": 0.6, "weight": 1, "stack": [1, 1]},
}

## name -> PackedScene (null: not there), and the model's box as drawn.
static var _scenes: Dictionary[String, PackedScene] = {}
static var _bounds: Dictionary[String, AABB] = {}


## The path of the model of prop `name`.
static func model_path(name: String) -> String:
	return PROPS_DIR.path_join(name).path_join(MODEL_FILE)


## Props whose model loads, in the order of PROPS.
static func available_props() -> PackedStringArray:
	var out := PackedStringArray()
	for name: String in PROPS:
		if scene_of(name) != null:
			out.append(name)
	return out


## The scene of prop `name`, loaded once; null when the model is not there.
static func scene_of(name: String) -> PackedScene:
	if _scenes.has(name):
		return _scenes[name]
	var scene: PackedScene = null
	var path := model_path(name)
	if ResourceLoader.exists(path):
		scene = load(path) as PackedScene
	_scenes[name] = scene
	if scene != null:
		_bounds[name] = _measure(scene)
	return scene


## The model at `path` held no more, if it is a prop's of here: the next to ask loads it again. Its box stays.
static func let_go(path: String) -> void:
	if path.begins_with(PROPS_DIR) and path.get_file() == MODEL_FILE:
		_scenes.erase(path.get_base_dir().get_file())


## The box of prop `name` as it is drawn, in the space of its root (the model
## must load: scene_of() is not null).
static func bounds_of(name: String) -> AABB:
	scene_of(name)
	return _bounds.get(name, AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE))


## The box of every mesh of `scene` as it is drawn, in the space of its root.
static func _measure(scene: PackedScene) -> AABB:
	var root := scene.instantiate() as Node3D
	var box := AABB()
	var first := true
	if root != null:
		for node in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			var transform := Transform3D.IDENTITY
			var at: Node = mesh
			while at != null and at != root:
				if at is Node3D:
					transform = (at as Node3D).transform * transform
				at = at.get_parent()
			var drawn := transform * mesh.get_aabb()
			box = drawn if first else box.merge(drawn)
			first = false
		root.free()
	if first:
		box = AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
	return box
