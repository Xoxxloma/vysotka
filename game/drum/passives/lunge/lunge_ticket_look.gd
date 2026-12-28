## The hero's own shape in a teal line where he took off (rules §8яяг, «Обратный билет»): stands while he flies, goes out
## over the time he may come back. Made once, unseen between. No class_name:
## preload("res://drum/passives/lunge/lunge_ticket_look.gd").
extends Node3D

const SELF := preload("res://drum/passives/lunge/lunge_ticket_look.gd")
const CONTOUR := preload("res://drum/passives/lunge/contour_look.gd")
const WIDTH_PX := 4.0
## The frame of his run it stands in, a share of the clip.
const POSE_AT := 0.3
## What is left of the line at the very end of its time: seen till it goes.
const LEAST := 0.35
const BOUNDS := AABB(Vector3(-3.0, -3.0, -3.0), Vector3(6.0, 6.0, 6.0))

var _shape: ShaderMaterial
var _left: float = 0.0
var _whole: float = 0.0


## Unseen, under `parent`; a hero with no model has none.
static func make(hero: Hero, parent: Node) -> SELF:
	var look := SkinShell.look_of(hero)
	if look == null or not look.has_model():
		return null
	var copy := ArtModel.load_scene(ArtModel.character_path(look.model_name))
	if copy == null:
		return null
	var out := SELF.new()
	parent.add_child(out)
	out.put_on(copy, look)
	return out


## `copy` of the model of `look` in its pose, in the line alone.
func put_on(copy: Node3D, look: CharacterVisual) -> void:
	name = "FxTicket"
	top_level = true
	visible = false
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_shape = CONTOUR.alone(Palette.HERO, WIDTH_PX)
	copy.scale = look.model.scale
	# The models look along +Z.
	copy.rotation.y = PI
	add_child(copy)
	for node in copy.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		mesh.layers = 1 << (CharacterVisual.CHARACTER_LAYER - 1)
		mesh.material_override = _shape
		mesh.material_overlay = null
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.custom_aabb = BOUNDS
	var player := ArtModel.animation_player_of(copy)
	if player != null and player.has_animation(look.run_animation):
		player.play(look.run_animation)
		player.seek(player.current_animation_length * POSE_AT, true)
		player.pause()


## Whole at `at` from now, its back to `back`.
func stand_at(at: Vector3, back: Vector3) -> void:
	global_position = at
	if not back.is_zero_approx():
		look_at(at - back, Vector3.UP)
	_left = 0.0
	_bright(1.0)
	visible = true


## Out over `seconds`.
func fade(seconds: float) -> void:
	_whole = maxf(seconds, 0.01)
	_left = _whole


func _physics_process(delta: float) -> void:
	if not visible or _left <= 0.0:
		return
	_left -= delta
	_bright(lerpf(LEAST, 1.0, clampf(_left / _whole, 0.0, 1.0)))
	if _left <= 0.0:
		visible = false


func _bright(alpha: float) -> void:
	CONTOUR.line_of(_shape).set_shader_parameter(&"line_color", Color(Palette.HERO, alpha))
