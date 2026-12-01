## A drum module lying on the floor: a block in the colour of its category with
## the first letter of its name on it and the whole name above it. Near it a hint
## shows the key (the button, when the player uses a gamepad); `interact` within
## REACH emits `picked`. What happens to the module is the RunDirector's business.
class_name ModulePickup
extends Node3D

## The player pressed `interact` beside the module.
signal picked(pickup: ModulePickup)

## Every module on the floor is in this group.
const GROUP := &"module_pickups"
const REACH := 1.6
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


func _ready() -> void:
	add_to_group(GROUP)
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
	var near := _player_in_reach()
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
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and player.has_method(&"is_gamepad_mode") and player.call(&"is_gamepad_mode"):
		return HINT_TEXT_GAMEPAD
	return HINT_TEXT


func is_hint_visible() -> bool:
	return _hint.visible


## True when a living player who has control stands within REACH.
func _player_in_reach() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var control: Variant = player.get(&"control_enabled")
	if control is bool and not control:
		return false
	if player.has_method(&"is_stunned") and player.call(&"is_stunned"):
		return false
	var health := player.get_node_or_null(^"Health") as Health
	if health != null and health.is_dead():
		return false
	var offset := player.global_position - global_position
	return Vector2(offset.x, offset.z).length() <= REACH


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
