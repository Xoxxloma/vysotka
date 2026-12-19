## A reward of the tier lying in a room (rules §8а.9): a thing of a choice - the
## room puts two (three on the stairs) out, taking one takes the others away.
## A pale block with the reward's name and number above it; near it the key's
## hint; `interact` within REACH emits `taken`. The RunDirector applies it.
## No signal colour: a reward is the world's, not the hero's or an enemy's.
class_name RewardPickup
extends Node3D

## The player pressed `interact` beside it.
signal taken(pickup: RewardPickup)

const GROUP := &"reward_pickups"
const REACH := 1.4
const HINT_TEXT := "E"
const HINT_TEXT_GAMEPAD := "Y"
const BLOCK_SIZE := Vector3(0.55, 0.55, 0.55)
const SPIN := 0.9
## Warm white: a thing to take, not a signal.
const COLOR := Color(0.95, 0.9, 0.78)

## Set before it enters the tree.
var reward: StringName = &""
var amount: float = 0.0
## Task 49.P3: its title's key (`%d` its amount) in place of its reward's - the
## stash's medkit («Аптечка +50»).
var title_key: StringName = &""
## Task 49.P3 (the author on the stash: «сделай такую же модель, как у карты»): an
## upgrade's look (FindLook's ration, its ring and light, UpgradePickup's turn, title
## and hint) in place of the pale block, its hologram card its amount («+50»).
var parcel: bool = false

var _block: MeshInstance3D
## What turns: the block, or the parcel's model.
var _spin: Node3D
var _title: Label3D
var _hint: Label3D


func _ready() -> void:
	add_to_group(GROUP)
	if parcel:
		var shows: Array[String] = [FindLook.HOLO.TEXT + "+%d" % roundi(amount)]
		var tints: Array[Color] = [FindLook.AMBER]
		_spin = FindLook.build(self, FindLook.Kind.RATION, shows, tints).get_node_or_null(^"Model") as Node3D
		if _spin != null:
			_spin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_title = _label("Title", title(), 32, 1.55, Color.WHITE)
		_hint = _label("Hint", HINT_TEXT, 64, 2.15, UpgradePickup.COLOR)
		_hint.visible = false
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = COLOR
	material.emission_enabled = true
	material.emission = COLOR
	material.emission_energy_multiplier = 0.8
	var mesh := BoxMesh.new()
	mesh.size = BLOCK_SIZE
	mesh.material = material
	_block = MeshInstance3D.new()
	_block.name = "Block"
	_block.mesh = mesh
	_block.position = Vector3(0.0, 0.5, 0.0)
	_block.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_block)
	_spin = _block
	_title = _label("Title", title(), 30, 1.5, Color.WHITE)
	_hint = _label("Hint", HINT_TEXT, 64, 2.1, COLOR)
	_hint.visible = false


func _physics_process(delta: float) -> void:
	if _spin != null:
		_spin.rotate_y((UpgradePickup.SPIN if parcel else SPIN) * delta)
	var near := _player_in_reach()
	_hint.visible = near
	if near:
		_hint.text = _hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		Events.sfx.emit(&"scrap_pick", Vector3.INF)  # Task 47.7b, No. 16.
		taken.emit(self)


## What it says above it: the reward and its number.
func title() -> String:
	if title_key != &"":
		# Task 83.2: a title with no number («Настоящее желание») as it is.
		var text := Strings.of(title_key)
		return text % roundi(amount) if text.contains("%") else text
	return TierRewards.title(reward, amount)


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
