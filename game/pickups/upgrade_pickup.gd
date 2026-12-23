## An upgrade lying in a cleared room after every second cleared fighting room (§8б.13): the «Паёк» look
## (FindLook) with «УЛУЧШЕНИЕ» above it; `interact` within REACH emits `taken`, the RunDirector opens the choice.
## Gone when the player leaves the room; no signal colour.
class_name UpgradePickup
extends Node3D

## The player pressed `interact` beside it.
signal taken(pickup: UpgradePickup)

const REACH := 1.5
const REACH_OF := preload("res://pickups/pickup_reach.gd")
const TITLE := &"PICKUP_UPGRADE"
const HINT_TEXT := "E"
const HINT_TEXT_GAMEPAD := "Y"
## Its parcel turning slowly (rad/s).
const SPIN := 0.45
const COLOR := Palette.STEEL

## The upgrades its hologram's posters are of (FindLook.upgrade_shows): the ones the run may still draw, given by
## whoever lays it, before it enters the tree (RewardsPart.make_upgrade_pickup).
var poster_ids: Array[StringName] = []

var _model: Node3D
var _title: Label3D
var _hint: Label3D
## The hero, for the hint (engineering §11.2: no search of the tree in a tick).
var _heroes: GroupList


func _ready() -> void:
	add_to_group(Groups.UPGRADE_PICKUPS)
	_heroes = GroupList.new(get_tree(), Groups.PLAYER)
	var shows: Array[String] = []
	var tints: Array[Color] = []
	FindLook.upgrade_shows(poster_ids, shows, tints)
	var find := FindLook.build(self, FindLook.Kind.RATION, shows, tints)
	_model = find.get_node_or_null(^"Model") as Node3D
	if _model != null:
		_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_title = _label("Title", Strings.of(TITLE), 32, 1.55, Color.WHITE)
	_hint = _label("Hint", HINT_TEXT, 64, 2.15, COLOR)
	_hint.visible = false


func _physics_process(delta: float) -> void:
	if _model != null:
		_model.rotate(Vector3.UP, SPIN * delta)
	var near := REACH_OF.hero_near(self, REACH)
	_hint.visible = near
	if near:
		_hint.text = _hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		taken.emit(self)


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
