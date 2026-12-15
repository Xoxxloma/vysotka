## The screen of a wall monitor (art bible, "Техника 2146 года"): the pictures
## `assets/props/tier1_workers/_screens/screen_*_1.png` one after another, a
## short static between them, a dull amber glow; glitch() runs a ripple of static
## over it for a moment, as every monitor of the room does when the hero's drum
## glitches. A child of the monitor prop, in front of its face.
extends Node3D

const ArtGlb := preload("res://art_test/art_glb.gd")
const SCREEN_SHADER := preload("res://art_test/screen.gdshader")
const SCREENS_FOLDER := "assets/props/tier1_workers/_screens"
const GROUP := &"art_monitors"
## Seconds a picture stays; seconds of static between two; of the ripple.
const PICTURE_SEC := 4.0
const NOISE_SEC := 0.3
const GLITCH_SEC := 0.45
const AMBER := Color(1.0, 0.62, 0.2)

var pictures: Array[Texture2D] = []
var picture_names: PackedStringArray = PackedStringArray()

var _material: ShaderMaterial
var _screen: MeshInstance3D
var _index: int = 0
var _shown_for: float = 0.0
var _noise_left: float = 0.0
var _glitch_left: float = 0.0


## A screen of `size` (width, height) metres. Its pictures are read now.
func setup(size: Vector2) -> void:
	add_to_group(GROUP)
	_load_pictures()
	_material = ShaderMaterial.new()
	_material.shader = SCREEN_SHADER
	_screen = MeshInstance3D.new()
	_screen.name = "Screen"
	var quad := QuadMesh.new()
	quad.size = size
	_screen.mesh = quad
	_screen.material_override = _material
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_screen)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = AMBER
	glow.light_energy = 0.45
	glow.omni_range = 2.6
	glow.position = Vector3(0.0, 0.0, 0.35)
	add_child(glow)
	_show(0)


func _process(delta: float) -> void:
	advance(delta)


## Moves the screen's time: the next picture, the static, the ripple.
func advance(delta: float) -> void:
	# What was running wears off first: a static that starts now is whole.
	_noise_left = maxf(_noise_left - delta, 0.0)
	_glitch_left = maxf(_glitch_left - delta, 0.0)
	_shown_for += delta
	if _shown_for >= PICTURE_SEC and pictures.size() > 1:
		_show((_index + 1) % pictures.size())
		_noise_left = NOISE_SEC
	_material.set_shader_parameter(&"noise", noise_amount())
	_material.set_shader_parameter(&"glitch", glitch_amount())


## The ripple of static of a glitch, for a moment.
func glitch() -> void:
	_glitch_left = GLITCH_SEC
	_material.set_shader_parameter(&"glitch", glitch_amount())


func current_index() -> int:
	return _index


## The name of the picture on the screen; empty when there are none.
func current_picture() -> String:
	return picture_names[_index] if _index < picture_names.size() else ""


## 0..1: the static now.
func noise_amount() -> float:
	return _noise_left / NOISE_SEC


## 0..1: the ripple now.
func glitch_amount() -> float:
	return _glitch_left / GLITCH_SEC


func _show(index: int) -> void:
	_index = index
	_shown_for = 0.0
	if index < pictures.size():
		_material.set_shader_parameter(&"picture", pictures[index])


func _load_pictures() -> void:
	var folder := ArtGlb.asset_path(SCREENS_FOLDER)
	if not DirAccess.dir_exists_absolute(folder):
		push_warning("art test: no pictures for the monitors at %s" % folder)
		return
	var files := Array(DirAccess.get_files_at(folder))
	files.sort()
	for file: String in files:
		if not file.begins_with("screen_") or not file.ends_with("_1.png"):
			continue
		var texture := ArtGlb.load_texture(folder.path_join(file))
		if texture != null:
			pictures.append(texture)
			picture_names.append(file)
