## An augmentation's container dropped by a tier's first two elites (§8б.7), or a boss's trophy (§8щ.1):
## the «Кассета» or «Ящик» look (FindLook) with its key hint, no word over it; `interact` within REACH emits `taken`,
## the RunDirector answers. Gone when the player leaves the room.
class_name AugmentPickup
extends Node3D

## The player pressed `interact` beside it.
signal taken(pickup: AugmentPickup)

const REACH := 1.5
const REACH_OF := preload("res://pickups/pickup_reach.gd")
const SPIN := 0.8
const BOB := 0.06
const COLOR := FindLook.COLD
## The floor its case and its key hide on the screen, about its place: the camera looks from the south, so the key
## over it lies on the floor behind it (2.3 m high, near 2.8 m back) and, off the screen's middle, aside.
const HIDES := Rect2(-1.6, -2.8, 3.2, 4.2)

## A boss's trophy (set before add_child).
var trophy: bool = false
## The run's chamber, whose passives it brings - its hologram (set before add_child, rules §8яяг).
var chamber: StringName = &""
## The pick after a tier's first fight (§8яяг.4): opened, it spends none of the elites' `aug/per_tier`.
var apart: bool = false

var _model: Node3D
var _hint: Label3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group(Groups.AUGMENT_PICKUPS)
	var shows: Array[String] = []
	var tints: Array[Color] = []
	var director := get_tree().get_first_node_in_group(Groups.RUN_DIRECTOR)
	if trophy:
		FindLook.trophy_shows(director, shows, tints)
	else:
		FindLook.augment_shows(chamber, shows, tints)
	var find := FindLook.build(self, FindLook.Kind.CASE if trophy else FindLook.Kind.CASSETTE, _color(), shows, tints)
	_model = find.get_node_or_null(^"Model") as Node3D
	if _model != null:
		_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(FindLook.BEAM.new(_color()))
	_hint = _make_hint()
	add_child(_hint)


func _physics_process(delta: float) -> void:
	_time += delta
	if _model != null:
		_model.rotate(Vector3.UP, SPIN * delta)
		_model.position.y = BOB + sin(_time * 2.0) * BOB
	var near := REACH_OF.hero_near(self, REACH)
	_hint.visible = near
	if near:
		_hint.text = _hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		taken.emit(self)


## The finds' cold white; a trophy's amber (its case's lock and ring; its cards keep the trophy's cold white,
## §8щ.4).
func _color() -> Color:
	return FindLook.AMBER if trophy else COLOR


func is_hint_visible() -> bool:
	return _hint.visible


## The key of taking it, the device's touched last.
func _hint_text() -> String:
	return Settings.key_name(&"interact", Settings.is_gamepad())


## The key over it, hidden till the hero is near.
func _make_hint() -> Label3D:
	var label := Label3D.new()
	label.name = "Hint"
	label.text = _hint_text()
	label.font_size = 64
	label.outline_size = 20
	label.pixel_size = 0.008
	label.modulate = _color()
	label.outline_modulate = Color.BLACK
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = Vector3(0.0, 2.05, 0.0)
	label.visible = false
	return label
