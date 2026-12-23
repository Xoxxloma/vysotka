## A drum module lying on the floor: a block in the colour of its category with
## the first letter of its name on it and the whole name above it. Near it a hint
## shows the key (the button, when the player uses a gamepad); `interact` within
## REACH emits `picked`. What happens to the module is the RunDirector's business.
class_name ModulePickup
extends Node3D

## The player pressed `interact` beside the module.
signal picked(pickup: ModulePickup)

const REACH := 1.6
const REACH_OF := preload("res://pickups/pickup_reach.gd")
const HINT_TEXT := "E"
const HINT_TEXT_GAMEPAD := "Y"
const BLOCK_SIZE := Vector3(0.7, 0.45, 0.7)
const SPIN := 1.2

## Set before the pickup enters the tree.
var module_id: StringName = &""

var _block: MeshInstance3D
var _letter: Label3D
var _title: Label3D
var _hint: Label3D
## The hero, for the hint (engineering §11.2: no search of the tree in a tick).
var _heroes: GroupList


func _ready() -> void:
	add_to_group(Groups.MODULE_PICKUPS)
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	var color := ModuleDb.color_of(module_id)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.4
	var mesh := BoxMesh.new()
	mesh.size = BLOCK_SIZE
	mesh.material = material
	_block = MeshInstance3D.new()
	_block.name = "Block"
	_block.mesh = mesh
	_block.position = Vector3(0.0, 0.5, 0.0)
	_block.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_block)

	_letter = _make_label("Letter", letter(), 96, 1.25, Color.WHITE)
	_title = _make_label("Title", title(), 40, 1.85, Color.WHITE)
	_hint = _make_label("Hint", HINT_TEXT, 64, 2.4, color)
	_hint.visible = false


func _physics_process(delta: float) -> void:
	_block.rotate_y(SPIN * delta)
	var near := REACH_OF.hero_near(self, REACH, true)
	_hint.visible = near
	if near:
		_hint.text = hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		picked.emit(self)


## The first letter of the module's name; "?" for a module the table does not know.
func letter() -> String:
	var def := ModuleDb.get_def(module_id)
	if def == null or def.title.is_empty():
		return "?"
	return def.title.substr(0, 1).to_upper()


## The module's name as the drum table writes it; "?" for a module the table does not know.
func title() -> String:
	var def := ModuleDb.get_def(module_id)
	if def == null or def.title.is_empty():
		return "?"
	return def.title


## What the hint says now: the key, or the button of the gamepad the player is using.
func hint_text() -> String:
	var player := _heroes.first() as Hero
	if player != null and player.is_gamepad_mode():
		return HINT_TEXT_GAMEPAD
	return HINT_TEXT


func is_hint_visible() -> bool:
	return _hint.visible


func _make_label(label_name: String, text: String, font_size: int, height: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = label_name
	label.text = text
	label.font_size = font_size
	label.outline_size = 20
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_modulate = Color.BLACK
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, height, 0.0)
	add_child(label)
	return label
