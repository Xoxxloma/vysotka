## Task 72 (design.md §8яэ.4, «Листы дела»; their base the typist's letters,
## TypistLetter/Rivet): a sheet of the Kadrovik's file flung off his desk in a fan.
## It flies and hurts as a rivet does (straight, through enemies on their feet,
## stopped by a wall, the hero or the enemy he holds; the dash goes through; gone
## with the room). Its look a prototype: a paper sheet turning flat as it flies,
## a short white streak behind it.
extends Rivet

const SHEET_GROUP := &"kadr_sheets"
const PAPER := Color(1.0, 0.97, 0.9)
const SIZE := Vector3(0.42, 0.02, 0.55)
const TURNS := 2.0

## Its material (the Kadrovik's, made once as his fight is built); its own with none.
var paper_material: StandardMaterial3D
var _sheet: MeshInstance3D
var _age: float = 0.0


## The paper's material (the Kadrovik makes it once, as his fight is built).
static func paper() -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.albedo_color = PAPER
	return made


func _ready() -> void:
	super._ready()
	name = "Sheet"
	add_to_group(SHEET_GROUP)
	var head := get_node_or_null(^"Head") as Node3D
	if head != null:
		head.visible = false
	var box := BoxMesh.new()
	box.size = SIZE
	if paper_material == null:
		paper_material = paper()
	box.material = paper_material
	_sheet = MeshInstance3D.new()
	_sheet.name = "Paper"
	_sheet.mesh = box
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheet)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_age += WorldTime.delta(self, delta)  # §8яо.2: the world's step (Четвёртое измерение)
	if _sheet != null:
		_sheet.rotation.y = _age * TAU * TURNS


func _hit_sound() -> StringName:
	return &"rivet_hit"
