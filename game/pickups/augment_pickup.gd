## The container of an augmentation (rules §8б.7, task 8): the first two elites
## of a tier drop it where they die (in front of the shaft's edge when they went
## down it, as a module does, §8.9). A box glowing the hero's teal - the
## augmentation goes into his drum - with «АУГМЕНТАЦИЯ» above it and the key's
## hint near it; `interact` within REACH emits `taken`. The RunDirector answers:
## in a fight «Аугментация — после боя», in a cleared room the choice of three.
## Gone when the player leaves the room.
## Rules §8щ.1 (task 21, idea 11): `trophy` - a boss's trophy where it fell (the
## run going on): «ТРОФЕЙ»; the RunDirector offers its three.
## Task 35.8, slice 1 (FindLook): its look «Кассета» - a steel cylinder, its core
## the colour of the card its hologram shows (teal an active one, dim white a
## passive one), a teal ring of light under it; a trophy's «Ящик» - a heavy case,
## its lock, ring and light amber (the author's file, art-bible §2's exception), its
## hologram its tier's trophies.
class_name AugmentPickup
extends Node3D

## The player pressed `interact` beside it.
signal taken(pickup: AugmentPickup)

const GROUP := &"augment_pickups"
const REACH := 1.5
const TITLE := &"PICKUP_AUGMENT"
const HINT_TEXT := "E"
const HINT_TEXT_GAMEPAD := "Y"
const SPIN := 0.8
const BOB := 0.06
const COLOR := Palette.HERO
const TROPHY_TITLE := &"PICKUP_TROPHY"

## A boss's trophy (set before add_child).
var trophy: bool = false

var _model: Node3D
var _title: Label3D
var _hint: Label3D
var _time: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	var shows: Array[String] = []
	var tints: Array[Color] = []
	var director := get_tree().get_first_node_in_group(RunDirector.GROUP)
	if trophy:
		FindLook.trophy_shows(director, shows, tints)
	else:
		FindLook.augment_shows(director, shows, tints)
	var find := FindLook.build(self, FindLook.Kind.CASE if trophy else FindLook.Kind.CASSETTE, shows, tints)
	_model = find.get_node_or_null(^"Model") as Node3D
	if _model != null:
		_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = _color()
	glow.light_energy = 0.8
	glow.omni_range = 2.2
	glow.shadow_enabled = false
	glow.position = Vector3(0.0, 0.7, 0.0)
	add_child(glow)
	_title = _label("Title", Strings.of(TROPHY_TITLE if trophy else TITLE), 32, 1.45, Color.WHITE)
	_hint = _label("Hint", HINT_TEXT, 64, 2.05, _color())
	_hint.visible = false


func _physics_process(delta: float) -> void:
	_time += delta
	if _model != null:
		_model.rotate(Vector3.UP, SPIN * delta)
		_model.position.y = BOB + sin(_time * 2.0) * BOB
	var near := _player_in_reach()
	_hint.visible = near
	if near:
		_hint.text = _hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		taken.emit(self)


## The hero's teal; a trophy's amber (task 35.8: its case's lock and ring; its
## cards keep the trophy's cold white, §8щ.4).
func _color() -> Color:
	return FindLook.AMBER if trophy else COLOR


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
