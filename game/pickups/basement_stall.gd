## A place in the basement where the hero buys before the climb (rules §8з.3,
## §8в.16в): by the engineer's bench the module, by the doctor's seat the health.
## Near it (within REACH) what it sells and the price over it, and the key's
## hint «E — купить» while it sells; from afar its ring alone (the lead: the two
## lines over the ambulance ran into each other). `interact` within REACH emits
## `taken` and the RunDirector buys. Spent, short of scrap or with no purchase
## left, its line says so and it takes no key.
## A faint steel ring on the floor marks it: no signal colour (cold steel, as the
## upgrade's frame).
class_name BasementStall
extends Node3D

## The player pressed `interact` beside it while it sells.
signal taken(stall: BasementStall)

const GROUP := &"basement_stalls"
const MODULE := &"module"
const HP := &"hp"
const REACH := 1.6
const COLOR := CardFrame.STEEL
const HINT_TEXT := "E — купить"
const HINT_TEXT_GAMEPAD := "Y — купить"
const RING_RADIUS := 0.55
const RING_THICKNESS := 0.04

## What it sells: MODULE or HP.
var what: StringName = MODULE
var _open: bool = false
var _title: Label3D
var _hint: Label3D


func _ready() -> void:
	add_to_group(GROUP)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(COLOR, 0.7)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mesh := TorusMesh.new()
	mesh.inner_radius = RING_RADIUS - RING_THICKNESS
	mesh.outer_radius = RING_RADIUS
	mesh.material = material
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = mesh
	ring.position = Vector3(0.0, 0.02, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	if _title == null:
		_title = _label("Title", "", 30, 1.9, Color.WHITE)
	_title.visible = false
	_hint = _label("Hint", HINT_TEXT, 40, 2.35, COLOR)
	_hint.visible = false


## Its line over it and whether it sells now.
func set_offer(text: String, open: bool) -> void:
	if _title == null:
		_title = _label("Title", "", 30, 1.9, Color.WHITE)
		_title.visible = false
	_title.text = text
	_title.modulate = Color.WHITE if open else Color(0.6, 0.62, 0.66)
	_open = open


func title_text() -> String:
	return _title.text if _title != null else ""


func is_open() -> bool:
	return _open


func is_hint_visible() -> bool:
	return _hint != null and _hint.visible


## True while its line is shown: the hero near it.
func is_title_visible() -> bool:
	return _title != null and _title.visible


func _physics_process(_delta: float) -> void:
	var near := _player_in_reach()
	_title.visible = near
	var sells := _open and near
	_hint.visible = sells
	if sells:
		_hint.text = _hint_text()
	if sells and Input.is_action_just_pressed(&"interact"):
		taken.emit(self)


func _hint_text() -> String:
	var player := get_tree().get_first_node_in_group(&"player")
	if player != null and player.has_method(&"is_gamepad_mode") and player.call(&"is_gamepad_mode"):
		return HINT_TEXT_GAMEPAD
	return HINT_TEXT


func _player_in_reach() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var control: Variant = player.get(&"control_enabled")
	if control is bool and not control:
		return false
	var health := player.get_node_or_null(^"Health") as Health
	if health != null and health.is_dead():
		return false
	var offset := player.global_position - global_position
	return Vector2(offset.x, offset.z).length() <= REACH


func _label(label_name: String, text: String, font_size: int, height: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.name = label_name
	label.text = text
	label.font_size = font_size
	label.outline_size = 18
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_modulate = Color.BLACK
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, height, 0.0)
	add_child(label)
	return label
