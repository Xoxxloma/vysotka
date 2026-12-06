## Rules §8ш.2 with the critic's §8ш.6 (task 21, idea 10): a resident of an
## event room - an enemy's model in a neutral grey (no red spot, its eyes out:
## the Housekeeper's light in him went out), standing by his thing. Not an
## enemy: no hurtbox, no count; a blow does him no harm - he flinches and steps
## back (the player is used to hitting that model). Over him «E — поговорить»
## while the hero is near and the talk not had; E asks for it (talk_asked).
class_name Resident
extends Node3D

signal talk_asked

const GROUP := &"residents"
## The hero this near: the hint and E (as the shelter's allies, ≤ 1.9 m).
const TALK_REACH := 1.9
const HINT_HEIGHT := 2.3
const HINT_FONT := 40
const COLOR_HINT := Color(0.86, 0.89, 0.93)
const COLOR_GREY := Color(0.42, 0.43, 0.45)
## A swing this near and in front of the hero: he flinches, steps back this far.
const FLINCH_REACH := 2.2
const FLINCH_STEP := 0.5
const FLINCH_SEC := 0.25
const BODY_RADIUS := 0.4
## The thing by his side, this far to his right.
const THING_SIDE := 0.9
## The models' walk and run (their enemies' scenes'; the brute's are the defaults).
const CLIPS: Dictionary[String, Array] = {
	"creep_blades": ["Sneaky_Walk", "Lean_Forward_Sprint"],
	"shooter": ["Unsteady_Walk", "RunFast"],
}

var id: StringName = &""
var model: String = "creep_blades"
var thing: Array = []
var hero: Node3D
## The talk had (no hint, no E after it).
var talked: bool = false
var flinches: int = 0
var _look: CharacterVisual
var _hint: Label3D
var _step_left: float = 0.0
var _step: Vector3 = Vector3.ZERO
var _gamepad: bool = false


func setup(p_id: StringName, p_model: String, p_thing: Array, p_hero: Node3D) -> Resident:
	id = p_id
	model = p_model
	thing = p_thing
	hero = p_hero
	return self


func _ready() -> void:
	add_to_group(GROUP)
	var body := StaticBody3D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = 1.8
	shape.shape = capsule
	shape.position = Vector3(0.0, 0.9, 0.0)
	body.add_child(shape)
	add_child(body)
	# §8ш.3: the stray thing - the thing alone, no one by it.
	if model.is_empty():
		_add_thing(Vector3.ZERO)
		_add_hint()
		return
	_look = CharacterVisual.new()
	_look.name = "Look"
	_look.model_name = StringName(model)
	_look.height = 2.3 if model == "brute" else 1.8
	_look.spot_strength = 0.0
	_look.spot_glow = 0.0
	_look.turn_self = true
	if CLIPS.has(model):
		_look.walk_animation = CLIPS[model][0]
		_look.run_animation = CLIPS[model][1]
	add_child(_look)
	_grey.call_deferred()
	_add_thing(Vector3(THING_SIDE, 0.0, 0.0))
	_add_hint()
	Events.player_swung.connect(_on_player_swung)


func _add_thing(at: Vector3) -> void:
	if thing.size() >= 2:
		var prop := EnvTarget._model(String(thing[0]), thing[1] as Vector3)
		if prop != null:
			prop.name = "Thing"
			prop.position = at
			add_child(prop)


func _add_hint() -> void:
	_hint = Label3D.new()
	_hint.name = "Hint"
	_hint.font_size = HINT_FONT
	_hint.outline_size = 12
	_hint.modulate = COLOR_HINT
	_hint.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hint.no_depth_test = true
	_hint.position = Vector3(0.0, HINT_HEIGHT, 0.0)
	_hint.visible = false
	add_child(_hint)


## Looks at `direction` (flat).
func face(direction: Vector3) -> void:
	if _look != null and direction.length_squared() > 0.0001:
		_look.face(direction.normalized())


## True while the hero may talk to him (near, the talk not had).
func can_talk() -> bool:
	return not talked and is_instance_valid(hero) and _flat(hero.global_position - global_position).length() <= TALK_REACH


func hint_shown() -> bool:
	return _hint != null and _hint.visible


func _process(delta: float) -> void:
	if _step_left > 0.0:
		var share := minf(delta, _step_left) / FLINCH_SEC
		global_position += _step * share
		_step_left = maxf(_step_left - delta, 0.0)
	var near := can_talk()
	if _hint != null:
		_hint.visible = near
		if near:
			_hint.text = Strings.hint(BasementTalk.TALK_HINT, _gamepad)
	if near and Input.is_action_just_pressed(&"interact"):
		talk_asked.emit()


func _input(event: InputEvent) -> void:
	var device := GameHud.device_of(event)
	if device != GameHud.DEVICE_NONE:
		_gamepad = device == GameHud.DEVICE_GAMEPAD


## §8ш.6: a swing of the hero's at him - no harm; he flinches and steps back.
func _on_player_swung() -> void:
	if not is_instance_valid(hero):
		return
	var offset := _flat(global_position - hero.global_position)
	if offset.length() > FLINCH_REACH:
		return
	var facing := _flat(-hero.global_basis.z)
	if facing.length_squared() > 0.0001 and offset.length() > 0.05 and facing.normalized().dot(offset.normalized()) < 0.2:
		return
	flinch(offset.normalized() if offset.length() > 0.05 else Vector3.BACK)


## He flinches away along `away` and steps back FLINCH_STEP.
func flinch(away: Vector3) -> void:
	flinches += 1
	if _look != null:
		_look.flinch(away)
	_step = away * FLINCH_STEP
	_step_left = FLINCH_SEC


## His model grey, its eyes out: every mesh of it one plain grey material.
func _grey() -> void:
	if _look == null:
		return
	var grey := StandardMaterial3D.new()
	grey.albedo_color = COLOR_GREY
	grey.roughness = 0.85
	for node in _look.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_override = grey


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
