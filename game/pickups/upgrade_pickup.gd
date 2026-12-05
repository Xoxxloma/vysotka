## An upgrade lying in a cleared room (rules §8б.13, task 8): after every second
## cleared fighting room, at the free point nearest the room's centre. A steel
## ring standing on its edge (the upgrade's frame of the catalog: a circle, a thin
## steel rim, cold white) with «УЛУЧШЕНИЕ» above it; near it the key's hint;
## `interact` within REACH emits `taken`. The RunDirector opens the choice of
## three. Gone when the player leaves the room.
## No signal colour: an upgrade is cold steel, not the hero's, not an enemy's.
class_name UpgradePickup
extends Node3D

## The player pressed `interact` beside it.
signal taken(pickup: UpgradePickup)

const GROUP := &"upgrade_pickups"
const REACH := 1.5
const TITLE := &"PICKUP_UPGRADE"
const HINT_TEXT := "E"
const HINT_TEXT_GAMEPAD := "Y"
## Thick and lit enough to read on the dark floors of the gallery and the L
## corridor (the review of 8.1 at 1600 x 900).
const RING_RADIUS := 0.46
const RING_THICKNESS := 0.12
const SPIN := 1.1
const COLOR := CardFrame.STEEL

var _ring: MeshInstance3D
var _title: Label3D
var _hint: Label3D


func _ready() -> void:
	add_to_group(GROUP)
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
	material.metallic = 0.6
	material.roughness = 0.35
	material.emission_enabled = true
	material.emission = COLOR
	material.emission_energy_multiplier = 1.6
	var mesh := TorusMesh.new()
	mesh.inner_radius = RING_RADIUS - RING_THICKNESS
	mesh.outer_radius = RING_RADIUS
	mesh.material = material
	_ring = MeshInstance3D.new()
	_ring.name = "Ring"
	_ring.mesh = mesh
	# On its edge, like a coin: the torus lies in XZ, turned up onto XY.
	_ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_ring.position = Vector3(0.0, 0.75, 0.0)
	_ring.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ring)
	_title = _label("Title", Strings.of(TITLE), 32, 1.55, Color.WHITE)
	_hint = _label("Hint", HINT_TEXT, 64, 2.15, COLOR)
	_hint.visible = false


func _physics_process(delta: float) -> void:
	_ring.rotate(Vector3.UP, SPIN * delta)
	var near := _player_in_reach()
	_hint.visible = near
	if near:
		_hint.text = _hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		taken.emit(self)


func is_hint_visible() -> bool:
	return _hint.visible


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
	label.outline_size = 20
	label.pixel_size = 0.008
	label.modulate = color
	label.outline_modulate = Color.BLACK
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, height, 0.0)
	add_child(label)
	return label
