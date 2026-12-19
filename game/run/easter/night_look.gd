## Task 83.4 (rules §8яяа.7): the Night shift's look - while the room lasts and in it
## alone (freed with it, everything given back):
##   - the camera straight down (CameraRig.top);
##   - big pixels: the world's picture drawn again in squares of `night/pixel` screen
##     pixels (about a quarter of the resolution) by a screen shader under the HUD
##     (PIXEL_LAYER: the HUD, the counter and the cursor stay sharp);
##   - the dark: every lamp of the room off, the moon and the ambient down to
##     `night/dark` of theirs, the figures' own light kept (FIGURES: the hero and the
##     enemies read); the room's neon strips (night_room.gd NEON) on the floor, each
##     with its light;
##   - the tries' counter at the top of the screen (set_try()).
## The colours: the strips amber and blue - no red, no teal, no white noise.
## No class_name: preload("res://run/easter/night_look.gd").
extends Node3D

const ROOM := preload("res://rooms/night_room.gd")
## The group of the pixels' screen (the tests: in the room alone).
const PIXEL_GROUP := &"night_pixels"
## Under the run's HUD (50) and the hints (55), over the world.
const PIXEL_LAYER := 40
const COUNTER_LAYER := 51
const COUNTER_KEY := &"NIGHT_TRY"
const COUNTER_TOP := 64.0
## The figures' moon kept at this share (the room's dark is the rest's).
const FIGURES := 0.8
const STRIP_WIDTH := 0.12
const STRIP_HEIGHT := 0.04
const STRIP_GLOW := 3.0
const STRIP_LIGHT_ENERGY := 2.2
const STRIP_LIGHT_HEIGHT := 0.9
const STRIP_LIGHT_RANGE := 4.5
const TUNING: Dictionary[StringName, float] = {
	## The pixel's side in screen pixels (4: a quarter of the resolution).
	&"night/pixel": 4.0,
	## The moon's and the ambient's share in the room.
	&"night/dark": 0.15,
}
const PIXEL_SHADER := """
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float pixel = 4.0;
void fragment() {
	vec2 cell = (floor(FRAGCOORD.xy / pixel) + 0.5) * pixel;
	COLOR = vec4(texture(screen, cell * SCREEN_PIXEL_SIZE).rgb, 1.0);
}
"""

## Made once, kept (docs/engineering.md §7: no shader compiled anew in a fight).
static var _shader: Shader = null
static var _strip_materials: Dictionary[Color, StandardMaterial3D] = {}

var pixels: ColorRect
var counter: Label
var tries: int = 3
var _layers: Array[CanvasLayer] = []
var _rig: CameraRig
## What the dark changed, to give back: [object, property, value].
var _kept: Array[Array] = []


static func tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


static func register() -> void:
	for key: StringName in TUNING:
		tuned(key)


static func pixel_shader() -> Shader:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = PIXEL_SHADER
	return _shader


## The look of the room `arena` holds now, `count` tries.
func setup(arena: Arena, count: int) -> void:
	name = "NightLook"
	tries = count
	_pixels()
	_counter()
	set_try(1)
	_dark(arena)
	_strips()
	_camera()


## The counter: try `index` of the tries.
func set_try(index: int) -> void:
	if counter != null:
		counter.text = Strings.of(COUNTER_KEY) % [index, tries]


func _exit_tree() -> void:
	for kept in _kept:
		# The room's lamps may be gone with its geometry already.
		if is_instance_valid(kept[0]):
			(kept[0] as Object).set(kept[1], kept[2])
	_kept.clear()
	if is_instance_valid(_rig):
		_rig.top = false
	for layer in _layers:
		if is_instance_valid(layer):
			layer.queue_free()
	_layers.clear()


func _pixels() -> void:
	var layer := CanvasLayer.new()
	layer.name = "NightPixels"
	layer.layer = PIXEL_LAYER
	add_child(layer)
	_layers.append(layer)
	pixels = ColorRect.new()
	pixels.name = "Pixels"
	pixels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixels.set_anchors_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = pixel_shader()
	material.set_shader_parameter(&"pixel", maxf(tuned(&"night/pixel"), 1.0))
	pixels.material = material
	pixels.add_to_group(PIXEL_GROUP)
	layer.add_child(pixels)


func _counter() -> void:
	var layer := CanvasLayer.new()
	layer.name = "NightCounter"
	layer.layer = COUNTER_LAYER
	add_child(layer)
	_layers.append(layer)
	counter = UiStyle.chip("", Palette.UI_HEAD, UiStyle.FONT_HEADING)
	counter.name = "Tries"
	counter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	counter.grow_horizontal = Control.GROW_DIRECTION_BOTH
	counter.offset_top = COUNTER_TOP
	counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(counter)


## Every lamp of the room off; the moon, its floor fill and the ambient down; the
## figures' moon kept.
func _dark(arena: Arena) -> void:
	var geometry := arena.get_node_or_null(^"Geometry")
	if geometry != null:
		for light in geometry.find_children("*", "Light3D", true, false):
			_keep(light, &"visible", false)
	if not is_inside_tree():
		return
	var dark := clampf(tuned(&"night/dark"), 0.0, 1.0)
	var tree := get_tree()
	for light in tree.get_nodes_in_group(RoomLook.MOON_GROUP):
		if light is Light3D:
			_keep(light, &"light_energy", (light as Light3D).light_energy * dark)
	for light in tree.get_nodes_in_group(RoomLook.FLOOR_FILL_GROUP):
		if light is Light3D:
			_keep(light, &"light_energy", (light as Light3D).light_energy * dark)
	for light in tree.get_nodes_in_group(RoomLook.FIGURE_MOON_GROUP):
		if light is Light3D:
			_keep(light, &"light_energy", (light as Light3D).light_energy * FIGURES)
	var world := tree.root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world != null and world.environment != null:
		_keep(world.environment, &"ambient_light_energy", world.environment.ambient_light_energy * dark)


func _keep(object: Object, property: StringName, value: Variant) -> void:
	_kept.append([object, property, object.get(property)])
	object.set(property, value)


## The neon strips of the room on its floor, a light over each (in the room's own
## places: the look under the arena, as its room script).
func _strips() -> void:
	for strip: Array in ROOM.NEON:
		var from: Vector2 = strip[0]
		var to: Vector2 = strip[1]
		var colour: Color = strip[2]
		var middle := (from + to) * 0.5
		var mesh := BoxMesh.new()
		var along := to - from
		mesh.size = Vector3(maxf(absf(along.x), STRIP_WIDTH), STRIP_HEIGHT, maxf(absf(along.y), STRIP_WIDTH))
		mesh.material = _strip_material(colour)
		var bar := MeshInstance3D.new()
		bar.name = "NeonStrip"
		bar.mesh = mesh
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bar.position = Vector3(middle.x, STRIP_HEIGHT * 0.5 + 0.01, middle.y)
		add_child(bar)
		var light := OmniLight3D.new()
		light.name = "NeonLight"
		light.light_color = colour
		light.light_energy = STRIP_LIGHT_ENERGY
		light.omni_range = STRIP_LIGHT_RANGE + along.length() * 0.3
		light.shadow_enabled = false
		light.position = Vector3(middle.x, STRIP_LIGHT_HEIGHT, middle.y)
		add_child(light)


static func _strip_material(colour: Color) -> StandardMaterial3D:
	if not _strip_materials.has(colour):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = colour
		material.emission_enabled = true
		material.emission = colour
		material.emission_energy_multiplier = STRIP_GLOW
		_strip_materials[colour] = material
	return _strip_materials[colour]


func _camera() -> void:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	_rig = camera.get_parent() as CameraRig if camera != null else null
	if _rig != null:
		_rig.top = true
