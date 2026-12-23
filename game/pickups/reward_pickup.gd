## A reward of the tier lying in a room (§8а.9): one of a choice, taking one takes the others away;
## `interact` within REACH emits `taken`, the RunDirector applies it. No signal colour: a thing of the world.
class_name RewardPickup
extends Node3D

## The player pressed `interact` beside it.
signal taken(pickup: RewardPickup)

const REACH := 1.4
const REACH_OF := preload("res://pickups/pickup_reach.gd")
const HINT_TEXT := "E"
const HINT_TEXT_GAMEPAD := "Y"
const BLOCK_SIZE := Vector3(0.55, 0.55, 0.55)
const SPIN := 0.9
## Warm white: a thing to take, not a signal.
const COLOR := Color(0.95, 0.9, 0.78)

## Set before it enters the tree.
var reward: StringName = &""
var amount: float = 0.0
## What it says above it, set by who lays it (the reward and its number: director/rewards.gd, director/easter.gd).
var caption: String = ""
## The stash's look: an upgrade's (FindLook's ration, its ring and light, UpgradePickup's turn, title and hint)
## in place of the pale block, its hologram card its amount («+50»).
var parcel: bool = false

var _block: MeshInstance3D
## What turns: the block, or the parcel's model.
var _spin: Node3D
var _title: Label3D
var _hint: Label3D
## The hero, for the hint (engineering §11.2: no search of the tree in a tick).
var _heroes: GroupList


func _ready() -> void:
	add_to_group(Groups.REWARD_PICKUPS)
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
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
	var near := REACH_OF.hero_near(self, REACH)
	_hint.visible = near
	if near:
		_hint.text = _hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		Events.sfx.emit(&"scrap_pick", Vector3.INF)
		taken.emit(self)


## What it says above it (its caption).
func title() -> String:
	return caption


func is_hint_visible() -> bool:
	return _hint.visible


func _hint_text() -> String:
	var player := _heroes.first() as Hero
	if player != null and player.is_gamepad_mode():
		return HINT_TEXT_GAMEPAD
	return HINT_TEXT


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
