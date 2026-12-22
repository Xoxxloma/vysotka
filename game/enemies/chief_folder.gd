## Task 73.4 (design.md «Начальник отдела»): a folder of «Начальник отдела»'s
## papers flung in a fan («Папки веером»). It flies and hurts as a rivet does
## (straight, through enemies on their feet, stopped by a wall, the hero or the
## enemy he holds; the dash goes through; gone with the room). Its look a
## prototype: a flat cardboard folder turning as it flies. No class_name:
## preload("res://enemies/chief_folder.gd").
extends Rivet

const FOLDER_GROUP := &"chief_folders"
## Cardboard: no signal colour (red is the warning lines', not the folder's).
const CARDBOARD := Color(0.56, 0.47, 0.34)
const SIZE := Vector3(0.5, 0.05, 0.38)
const TURNS := 1.5

## Its material (the chief's, made once as his fight is built); its own with none.
var folder_material: StandardMaterial3D
var _folder: MeshInstance3D
var _age: float = 0.0


## The folder's material (the chief makes it once, as his fight is built).
static func cardboard() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = CARDBOARD
	return made


func _ready() -> void:
	super._ready()
	name = "Folder"
	add_to_group(FOLDER_GROUP)
	var head := get_node_or_null(^"Head") as Node3D
	if head != null:
		head.visible = false
	var box := BoxMesh.new()
	box.size = SIZE
	if folder_material == null:
		folder_material = cardboard()
	box.material = folder_material
	_folder = MeshInstance3D.new()
	_folder.name = "Cardboard"
	_folder.mesh = box
	_folder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_folder)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_age += WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _folder != null:
		_folder.rotation.y = _age * TAU * TURNS


func _hit_sound() -> StringName:
	return &"rivet_hit"
