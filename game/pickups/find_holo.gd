## Task 35.8, slice 1 (tasks/35-neighbours.md «Находки на полу»): a find's hologram
## card (FindLook) - over the find, facing the camera and turning slowly SWAY each way
## (a whole turn showed its edge from above), going through `shows` (pictures by
## path, each its tint) one every EVERY seconds. Each picture loaded off the main
## thread and kept (engineering §7: no load in a fight's frame); none shown till one
## is in - its frame alone; headless on the main thread as it is shown (`threaded`).
## The cassette's core (`core`) takes the colour of the card shown (the author:
## teal an active one, dim white a passive one). A show beginning
## with TEXT is a name, written (the trophies have no icon). The card's picture in
## one colour (find_holo.gdshader: its brightness in its tint - a poster's own red
## never in the world, red is the enemies'), turning about its own upright (about
## the world's it spun flat under the camera).
## No class_name (load it by its path).
extends Node3D

const EVERY := 2.6
const SWAY := 0.6
const SWAY_SEC := 7.0
## The card's height (m); its width the picture's.
const HEIGHT := 0.44
const FRAME_MARGIN := 0.05
const FLICKER_HZ := 9.0
## A show that is a name, not a picture.
const TEXT := "@"
const TEXT_PIXEL := 0.0024
const TEXT_SIZE := 64

## Pictures (paths) and their tints, by turns.
var shows: Array[String] = []
var tints: Array[Color] = []
## The cassette's core: its colour the shown card's tint.
var core: StandardMaterial3D

var _card: MeshInstance3D
var _frame: MeshInstance3D
var _material: ShaderMaterial
var _tint := FindLook.AMBER
var _frame_material: StandardMaterial3D
var _caption: Label3D
var _index := -1
var _left := 0.0
var _time := 0.0
var _textures: Dictionary[String, Texture2D] = {}
## Pictures asked of the loader's threads and not taken yet: taken as it goes (a
## task never taken held its picture past the game's end - build task-35b's bots,
## 6 objects leaked at exit).
var _asked: Array[String] = []

## The pictures asked of the loader's threads. Never headless (the tests, the
## gate): there the dummy renderer's textures are not safe across threads - a
## texture made on the main thread while a thread loaded a poster failed
## («Parameter "t" is null», the critic's gate on e4319abc: a ration's model made
## as the ration before it asked its posters); there each picture is loaded on
## the main thread as it is shown, as PropPreload asks nothing headless.
static var threaded := DisplayServer.get_name() != "headless"


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_material = FindLook.card_material()
	_card = _quad("Card", _material, 0.0)
	_frame_material = FindLook.holo_material(tints[0] if not tints.is_empty() else FindLook.AMBER)
	_frame_material.albedo_texture = FindLook.frame_texture()
	_frame = _quad("Frame", _frame_material, -0.01)
	_caption = Label3D.new()
	_caption.name = "Caption"
	_caption.font_size = TEXT_SIZE
	_caption.pixel_size = TEXT_PIXEL
	_caption.outline_size = 0
	_caption.double_sided = true
	_caption.shaded = false
	_caption.visible = false
	_caption.position = Vector3(0.0, 0.0, 0.01)
	add_child(_caption)
	_fit(Vector2(2.0, 3.0))
	if not threaded:
		return
	for path in shows:
		if not path.begins_with(TEXT):
			_texture(path)


func _exit_tree() -> void:
	for path in _asked:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var _taken := ResourceLoader.load_threaded_get(path)
	_asked.clear()


## The pictures asked of the loader and not taken yet (tests).
func asked() -> Array[String]:
	return _asked.duplicate()


func _process(delta: float) -> void:
	_time += delta
	_left -= delta
	if _left <= 0.0:
		_next()
	var flicker := 0.9 + 0.1 * sin(_time * TAU * FLICKER_HZ) * sin(_time * 2.3)
	_material.set_shader_parameter(&"tint", Color(_tint, (1.0 if _index >= 0 and _card.visible else 0.0) * flicker))
	_caption.modulate.a = flicker
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null:
		return
	var to := camera.global_position - global_position
	if to.length() < 0.01:
		return
	var facing := Basis.looking_at(-to.normalized(), Vector3.UP)
	global_basis = facing * Basis(Vector3.UP, sin(_time * TAU / SWAY_SEC) * SWAY)


## The index of the card shown (-1 none yet).
func shown() -> int:
	return _index


## The picture of the card shown (null none yet, or a name).
func shown_texture() -> Texture2D:
	return _material.get_shader_parameter(&"picture") as Texture2D if _card.visible and _index >= 0 else null


## The name written on the card shown ("" none).
func shown_text() -> String:
	return _caption.text if _caption.visible else ""


func _next() -> void:
	_left = 0.25
	if shows.is_empty():
		return
	for step in shows.size():
		var index := (_index + 1 + step) % shows.size()
		var text := shows[index].begins_with(TEXT)
		var texture := null if text else _texture(shows[index])
		if not text and texture == null:
			continue
		_index = index
		_left = EVERY
		var tint := tints[index] if index < tints.size() else FindLook.AMBER
		_tint = tint
		_frame_material.albedo_color = Color(tint, 0.8)
		_card.visible = not text
		_caption.visible = text
		if text:
			_caption.text = shows[index].substr(TEXT.length())
			_caption.modulate = tint
			var box := _caption.get_aabb().size
			_fit_frame(Vector2(box.x, box.y) + Vector2(0.08, 0.1))
		else:
			_material.set_shader_parameter(&"picture", texture)
			_fit(Vector2(texture.get_width(), texture.get_height()))
		if core != null:
			core.albedo_color = tint
		return


## The picture at `path` once it is in (asked off the main thread the first time).
func _texture(path: String) -> Texture2D:
	if _textures.has(path):
		return _textures[path]
	if ResourceLoader.has_cached(path) or not threaded:
		_textures[path] = load(path) as Texture2D
		return _textures[path]
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_LOADED:
			_textures[path] = ResourceLoader.load_threaded_get(path) as Texture2D
			_asked.erase(path)
			return _textures[path]
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_asked.erase(path)
			if ResourceLoader.exists(path):
				ResourceLoader.load_threaded_request(path, "Texture2D")
				_asked.append(path)
	return null


func _quad(node_name: String, material: Material, back: float) -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.name = node_name
	quad.mesh = QuadMesh.new()
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = Vector3(0.0, 0.0, back)
	quad.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(quad)
	return quad


## The card as tall as HEIGHT, as wide as `size`'s shape; its frame round it.
func _fit(size: Vector2) -> void:
	var width := HEIGHT * size.x / maxf(size.y, 1.0)
	(_card.mesh as QuadMesh).size = Vector2(width, HEIGHT)
	_fit_frame(Vector2(width, HEIGHT))


func _fit_frame(size: Vector2) -> void:
	(_frame.mesh as QuadMesh).size = size + Vector2.ONE * FRAME_MARGIN * 2.0
