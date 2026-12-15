## Rules §8ч.1 (task 21, idea 9): a note lying in a cleared room by its wall - a
## small sheet of paper on the floor, a warm light over it; near it «E —
## подобрать»; `interact` within REACH emits `taken` (RunDirector: the archive,
## the plaque «Записка: <title>»). No signal colour: a thing of the world.
## Rules §8ч.6 (the critic's play review): seen as it falls - one flash of its
## warm light (FLASH, down to LIGHT in FLASH_SEC) and «ЗАПИСКА» over it for
## TITLE_SEC; its steady light LIGHT_REACH round (on light tiles too).
class_name NotePickup
extends Node3D

## The player pressed `interact` beside it.
signal taken(pickup: NotePickup)

const GROUP := &"note_pickups"
const REACH := 1.4
const HINT := &"NOTE_HINT"
const HINT_TEXT := "{interact} — подобрать"
const SHEET := Vector3(0.24, 0.012, 0.32)
const PAPER := Color(0.92, 0.88, 0.76)
const WARM := Color(1.0, 0.82, 0.58)
const LIGHT := 1.2
const LIGHT_REACH := 2.3
const FLASH := 3.0
const FLASH_SEC := 0.6
const TITLE := &"PICKUP_NOTE"
const TITLE_SEC := 2.0

## The note it is (its number, Archive's); set before it enters the tree.
var note: int = 0
var _hint: Label3D
var _light: OmniLight3D
var _title: Label3D
var _age: float = 0.0


func _ready() -> void:
	add_to_group(GROUP)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = PAPER
	paper.emission_enabled = true
	paper.emission = PAPER
	paper.emission_energy_multiplier = 0.35
	paper.roughness = 0.9
	var sheet := MeshInstance3D.new()
	sheet.name = "Sheet"
	var box := BoxMesh.new()
	box.size = SHEET
	sheet.mesh = box
	sheet.material_override = paper
	sheet.position = Vector3(0.0, SHEET.y * 0.5 + 0.005, 0.0)
	sheet.rotation.y = deg_to_rad(17.0)
	add_child(sheet)
	_light = OmniLight3D.new()
	_light.name = "Light"
	_light.light_color = WARM
	_light.light_energy = FLASH
	_light.omni_range = LIGHT_REACH
	_light.light_specular = 0.0
	_light.position = Vector3(0.0, 0.8, 0.0)
	add_child(_light)
	_title = Label3D.new()
	_title.name = "Title"
	_title.text = Strings.of(TITLE)
	_title.font_size = 32
	_title.outline_size = 16
	_title.pixel_size = 0.008
	_title.modulate = PAPER
	_title.outline_modulate = Color.BLACK
	_title.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_title.no_depth_test = true
	_title.position = Vector3(0.0, 1.55, 0.0)
	add_child(_title)
	_hint = Label3D.new()
	_hint.name = "Hint"
	_hint.font_size = 40
	_hint.outline_size = 16
	_hint.pixel_size = 0.008
	_hint.modulate = PAPER
	_hint.outline_modulate = Color.BLACK
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.no_depth_test = true
	_hint.position = Vector3(0.0, 1.2, 0.0)
	_hint.visible = false
	add_child(_hint)


func _physics_process(delta: float) -> void:
	_age += delta
	# §8ч.6: the flash as it falls, then its steady light; its title a while.
	_light.light_energy = lerpf(FLASH, LIGHT, clampf(_age / FLASH_SEC, 0.0, 1.0))
	_title.visible = _age < TITLE_SEC
	var near := _player_in_reach()
	_hint.visible = near
	if near:
		_hint.text = _hint_text()
	if near and Input.is_action_just_pressed(&"interact"):
		Events.sfx.emit(&"note_pick", Vector3.INF)  # Task 47.7b, No. 17.
		taken.emit(self)


func is_hint_visible() -> bool:
	return _hint.visible


## «ЗАПИСКА» over it still (its first TITLE_SEC).
func is_title_visible() -> bool:
	return _title.visible


func light_energy() -> float:
	return _light.light_energy


func _hint_text() -> String:
	var text := String(TranslationServer.translate(HINT))
	if text == String(HINT) or text.is_empty():
		text = HINT_TEXT
	var player := get_tree().get_first_node_in_group(&"player")
	var gamepad: bool = player != null and player.has_method(&"is_gamepad_mode") and bool(player.call(&"is_gamepad_mode"))
	return Settings.hint(text, gamepad)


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
