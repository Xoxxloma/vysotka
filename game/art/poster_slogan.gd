## Rules §8е.6в, §8яу.39: the slogan over a poster's picture - a strip of paper over its lower part, the words cut to
## be read from the game's camera. One strip for the poster's own words (paste) and for the swapped ones (cover: the
## own hidden under them, uncover: the own again), lit from behind with the picture (relight).
## No class_name: preload("res://art/poster_slogan.gd").
extends RefCounted

## The strip: its share of the picture's width and height, how low its middle is (a share of the height), how far
## it stands out of the picture and its words out of it, its tilt either way.
const WIDTH := 0.96
const HEIGHT := 0.31
const LOW := 0.335
const OUT := 0.006
const WORDS_OUT := 0.003
const TILTS_DEG: Array[float] = [-1.5, 1.2]
const PAPER := Color(0.86, 0.84, 0.77)
const INK := Color(0.07, 0.07, 0.08)
## The paper's light: this share of its picture's backlight; under the picture's static this much of it is left, as of
## the picture's own.
const GLOW := 0.24
const TORN_GLOW := 0.25
const PAPER_CODE := """
shader_type spatial;
render_mode cull_back, specular_schlick_ggx;
uniform vec4 paper : source_color;
instance uniform float light = 0.0;
void fragment() {
	ALBEDO = paper.rgb;
	ROUGHNESS = 0.95;
	EMISSION = paper.rgb * light;
}
"""
const LIGHT := &"light"
## The words' room on it, and their letters: drawn this many times taller than wide (the camera looks down on a
## wall and flattens them; the words fill the strip), a line's height in ems (capitals alone).
const ROOM := Vector2(0.92, 0.92)
const TALL := Vector2(1.2, 1.7)
const LINE := 1.0
const FONT_SIZE := 64
const BOLD := 0.7
## A sign that never begins a line.
const DASH := "—"
const KEY := "POSTER_PSY_%s_%d"
const COUNT_MAX := 9
const OWN_NAME := ^"Slogan"
const SWAP_NAME := ^"SwapSlogan"
const WORDS_NAME := ^"Words"

static var _paper: ShaderMaterial
static var _font: FontFile


## How a slogan lies on its strip: its lines, its letters' em (metres) and how much taller than wide they are.
class Fit:
	var lines: PackedStringArray
	var em: float = 0.0
	var tall: float = 1.0


## The slogans of a poster's picture `file` (its whole print's for a torn one), their line breaks real.
static func slogans_of(file: String) -> Array[String]:
	var stem := file.get_basename().trim_prefix("poster_").replace("_torn", "")
	var number := stem.get_slice("_", stem.get_slice_count("_") - 1)
	if number.is_valid_int():
		stem = stem.trim_suffix("_" + number)
	var out: Array[String] = []
	for n: int in range(1, COUNT_MAX + 1):
		var key := KEY % [stem.to_upper(), n]
		var text := Strings.world(key)
		if text == key:
			break
		out.append(text.replace("\\n", "\n"))
	return out


## The strips' paper, one for all: each strip's light is its own (LIGHT).
static func paper() -> ShaderMaterial:
	if _paper == null:
		_paper = ShaderMaterial.new()
		_paper.shader = Shader.new()
		_paper.shader.code = PAPER_CODE
		_paper.set_shader_parameter(&"paper", PAPER)
	return _paper


## The words' font: the game's own, bolder and with mipmaps - its letters come out some 8 px high.
static func font() -> FontFile:
	if _font == null:
		_font = ThemeDB.fallback_font.duplicate() as FontFile
		_font.generate_mipmaps = true
		_font.set_embolden(0, BOLD)
	return _font


## Rules §8н.6: the letters of every slogan of `files` drawn into the font as a run starts, not as a room is built.
static func warm(files: Array[String]) -> void:
	paper()
	var used := font()
	for file: String in files:
		for text: String in slogans_of(file):
			for letter: String in text.replace("\n", ""):
				used.render_glyph(0, Vector2i(FONT_SIZE, 0), used.get_glyph_index(FONT_SIZE, letter.unicode_at(0), 0))


## The own slogan of `face` (a quad with the picture `file`, facing its +Z): one of the picture's set by `index`.
static func paste(face: MeshInstance3D, file: String, index: int) -> void:
	_put(face, OWN_NAME, file, index)


## A slogan of another picture `file` over `face`, its own out of sight.
static func cover(face: MeshInstance3D, file: String, index: int) -> void:
	_take_off(face)
	_put(face, SWAP_NAME, file, index)
	_show_own(face, false)


## `face` with its own slogan again, if it has one.
static func uncover(face: MeshInstance3D) -> void:
	_take_off(face)
	_show_own(face, true)
	relight(face)


## The light behind `face`'s strips is its picture's as it is now: call it as the picture's backlight or static changes.
static func relight(face: MeshInstance3D) -> void:
	for child: Node in face.get_children():
		if child.name == OWN_NAME.get_name(0) or child.name == SWAP_NAME.get_name(0):
			(child as MeshInstance3D).set_instance_shader_parameter(LIGHT, _light_of(face))


## None behind a paper print.
static func _light_of(face: MeshInstance3D) -> float:
	var picture := face.material_override as ShaderMaterial
	if picture == null or picture.get_shader_parameter(&"backlight") == null:
		return 0.0
	var backlight: float = picture.get_shader_parameter(&"backlight")
	var torn: float = picture.get_shader_parameter(&"glitch")
	return backlight * GLOW * lerpf(1.0, TORN_GLOW, torn)


static func _take_off(face: MeshInstance3D) -> void:
	var strip := face.get_node_or_null(SWAP_NAME)
	if strip != null:
		face.remove_child(strip)
		strip.queue_free()


static func _show_own(face: MeshInstance3D, shown: bool) -> void:
	var own := face.get_node_or_null(OWN_NAME) as Node3D
	if own != null:
		own.visible = shown


static func _put(face: MeshInstance3D, strip_name: NodePath, file: String, index: int) -> void:
	var slogans := slogans_of(file)
	var picture := face.mesh as QuadMesh
	if slogans.is_empty() or picture == null:
		return
	var sheet := QuadMesh.new()
	sheet.size = picture.size * Vector2(WIDTH, HEIGHT)
	var strip := MeshInstance3D.new()
	strip.name = String(strip_name)
	strip.mesh = sheet
	strip.material_override = paper()
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.position = Vector3(0.0, -picture.size.y * LOW, OUT)
	strip.rotation.z = deg_to_rad(TILTS_DEG[index % TILTS_DEG.size()])
	strip.set_instance_shader_parameter(LIGHT, _light_of(face))
	strip.add_child(_words(slogans[index % slogans.size()], sheet.size * ROOM))
	face.add_child(strip)


static func _words(text: String, room: Vector2) -> Label3D:
	var fit := _fit_of(text, room)
	var words := Label3D.new()
	words.name = String(WORDS_NAME)
	words.text = "\n".join(fit.lines)
	words.font = font()
	words.font_size = FONT_SIZE
	words.line_spacing = FONT_SIZE * LINE - font().get_height(FONT_SIZE)
	words.pixel_size = fit.em / FONT_SIZE
	words.scale.y = fit.tall
	words.modulate = INK
	words.outline_size = 0
	words.shaded = false
	words.double_sided = false
	words.position.z = WORDS_OUT
	return words


## `text` laid in `room` (metres) with the widest letters: its own line breaks kept, more put between its words where
## that makes them wider, the letters then as tall as the room lets them.
static func _fit_of(text: String, room: Vector2) -> Fit:
	var best := Fit.new()
	var words := text.replace("\n", " \n").split(" ", false)
	for breaks: int in 1 << (words.size() - 1):
		var lines := _broken(words, breaks)
		if lines.is_empty():
			continue
		var widest := 0.0
		for line: String in lines:
			widest = maxf(widest, font().get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x / FONT_SIZE)
		var rows := lines.size() * LINE
		var em := minf(room.x / widest, room.y / (rows * TALL.x))
		if em > best.em:
			best.lines = lines
			best.em = em
			best.tall = minf(TALL.y, room.y / (rows * em))
	return best


## `words` in lines, broken before word i + 1 where bit i of `breaks` is set and before each word that brings its own
## break ("\n" first); none when a line would begin with a dash or a bit doubles an own break.
static func _broken(words: PackedStringArray, breaks: int) -> PackedStringArray:
	var lines := PackedStringArray([words[0]])
	for i: int in range(1, words.size()):
		var own := words[i].begins_with("\n")
		var more := breaks & (1 << (i - 1)) != 0
		if more and (own or words[i] == DASH):
			return PackedStringArray()
		if own or more:
			lines.append(words[i].trim_prefix("\n"))
		else:
			lines[-1] += " " + words[i]
	return lines
