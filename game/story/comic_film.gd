## Task 49.P2 (the author: «пролог выглядит сейчас как презентация PowerPoint, а не тяжёлый
## пролог»; the lead's ideas, «идеи по поводу пролога окей»): a comic played as a film - its
## "film" block (ComicBook.film), ComicPlayer in that mode drives it by the comic's clock.
## - Each picture full screen (cover), no pages, no frames; a slow heavy move in it (its centre
##   `from` -> `to` in the picture, its zoom `zoom` [start, end], eased heavy); cut hard to the
##   next at its `cuts` (the music's hits).
## - Depth without new pictures: the picture shifted by a depth of its own kind (rows: the bottom
##   near; radial: far at its `point`), and a layer of fog, dust or rain over it moving faster.
## - Film: grain, a vignette, a flicker of the light; stronger from `dark_from` on (the dark half).
## - The catastrophe's panel (`glitch`): the frame torn in bands from its cut (the music's build
##   broken off), its colours split, its torn bands running with the glitch's black-and-white
##   static (task 57; was violet: the bible - static is the glitch's alone); on its `hit` (seconds in: the music's first big hit) a white flash, a shake, its sound.
## - Its captions as subtitles at the bottom, word by word (REVEAL_CPS), no plate: cream
##   (PauseOverlay.PAPER) with a dark shadow, wrapped to CAPTION_WIDTH of the screen.
## - A hit in the sound on a cut (its panel's `sound`, `db`).
extends Control

const NAME := "Film"
const REVEAL_CPS := 24.0
const CAPTION_WIDTH := 0.86
## A subtitle's words (px of the 1600 x 900 base: ComicPlayer.CAPTION_FONT's 34 of 1920).
const FONT := 28
const SHADOW := Color(0.0, 0.0, 0.0, 0.92)
## How heavy a move: a share of it eased (smoothstep), the rest even.
const HEAVY := 0.6
const DEPTH := 0.035
## The film's grain and flicker: the bright half's, the dark half's; the vignette.
const GRAIN := Vector2(0.045, 0.085)
const FLICKER := Vector2(0.03, 0.07)
const VIGNETTE := 0.5
## The catastrophe's: the tear's length (s), the flash's, the shake's and its reach (of the view).
const GLITCH_SEC := 0.9
const FLASH_SEC := 0.25
const SHAKE_SEC := 1.3
const SHAKE := 0.02
const LAYERS: Dictionary[String, int] = {"": 0, "fog": 1, "dust": 2, "rain": 3}
const DEPTHS: Dictionary[String, int] = {"flat": 0, "rows": 1, "radial": 2}

const SHADER := """
shader_type canvas_item;
uniform sampler2D picture : source_color, filter_linear, repeat_disable;
uniform vec2 screen_px = vec2(1600.0, 900.0);
uniform vec2 picture_px = vec2(1536.0, 864.0);
uniform vec2 centre = vec2(0.5);
uniform float zoom = 1.1;
// Depth: kind (0 flat, 1 rows: the bottom near, 2 radial: far at `point`), its shift now.
uniform int depth_kind = 0;
uniform vec2 point = vec2(0.5);
uniform vec2 shift = vec2(0.0);
uniform float dolly = 0.0;
// The layer over it: 0 none, 1 fog, 2 dust, 3 rain; its amount.
uniform int layer = 0;
uniform float layer_amount = 0.0;
uniform vec4 fog_color : source_color = vec4(0.6, 0.62, 0.66, 1.0);
uniform float grain = 0.05;
uniform float flicker = 0.03;
uniform float vignette = 0.5;
uniform float glitch = 0.0;
uniform float flash = 0.0;
uniform vec4 glitch_color : source_color = vec4(0.9, 0.93, 0.98, 1.0);
uniform float lift = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	float screen_aspect = screen_px.x / screen_px.y;
	float picture_aspect = picture_px.x / picture_px.y;
	vec2 span = picture_aspect > screen_aspect ? vec2(screen_aspect / picture_aspect, 1.0) : vec2(1.0, picture_aspect / screen_aspect);
	vec2 uv = centre + (UV - 0.5) * span / zoom;
	// Its depth: the near moves more than the far.
	float near = 0.5;
	if (depth_kind == 1) {
		near = clamp(uv.y, 0.0, 1.0);
	} else if (depth_kind == 2) {
		near = clamp(distance(uv, point) * 1.6, 0.0, 1.0);
	}
	uv += shift * (near - 0.5);
	uv = point + (uv - point) * (1.0 - dolly * near);
	// The tear: bands of the frame thrown sideways, a new throw 24 times a second.
	float tick = floor(TIME * 24.0);
	float band = floor(UV.y * 22.0);
	float torn = step(0.55, hash(vec2(band, tick + 7.0))) * glitch;
	uv.x += (hash(vec2(band, tick)) - 0.5) * 0.14 * torn;
	float split = 0.007 * glitch + 0.004 * torn;
	vec3 col = vec3(texture(picture, uv + vec2(split, 0.0)).r, texture(picture, uv).g, texture(picture, uv - vec2(split, 0.0)).b);
	// Task 57: a torn band runs with black-and-white static (was tinted violet).
	float speck = hash(floor(FRAGCOORD.xy / 2.0) + vec2(tick * 1.7, tick));
	col = mix(col, glitch_color.rgb * speck, torn * 0.6);
	// The layer over it, moving on its own.
	vec2 s = UV * vec2(screen_aspect, 1.0);
	if (layer == 1) {
		float n = noise(s * 2.2 + vec2(TIME * 0.05, TIME * 0.012)) * 0.6 + noise(s * 5.0 - vec2(TIME * 0.09, 0.0)) * 0.4;
		col = mix(col, fog_color.rgb, layer_amount * smoothstep(0.35, 0.9, n));
	} else if (layer == 2) {
		vec2 cell = s * 34.0 + vec2(TIME * 0.35, -TIME * 0.18);
		vec2 id = floor(cell);
		vec2 dot_at = vec2(hash(id), hash(id + 3.7));
		float speck = step(0.93, hash(id + 1.3)) * (1.0 - smoothstep(0.02, 0.07, distance(fract(cell), dot_at)));
		col += vec3(1.0, 0.86, 0.62) * speck * layer_amount * (0.6 + 0.4 * sin(TIME * 3.0 + hash(id) * 6.28));
	} else if (layer == 3) {
		vec2 cell = vec2(s.x * 90.0, s.y * 3.0 + TIME * 9.0 + floor(s.x * 90.0) * 0.37);
		float streak = step(0.92, hash(floor(cell))) * (1.0 - smoothstep(0.0, 0.25, abs(fract(cell.x) - 0.5)));
		col = mix(col, vec3(0.72, 0.76, 0.8), streak * layer_amount * smoothstep(0.0, 0.6, fract(cell.y)));
	}
	// The film: the light's flicker, the vignette, the grain; the flash over all.
	col *= lift * (1.0 + flicker * (noise(vec2(TIME * 9.0, 0.0)) - 0.5) * 2.0);
	col *= mix(1.0, smoothstep(0.95, 0.3, length((UV - 0.5) * vec2(screen_aspect * 0.75, 1.0))), vignette);
	col += (hash(UV * screen_px + fract(TIME * 13.0) * 97.0) - 0.5) * grain;
	col = mix(col, vec3(1.0), flash);
	COLOR = vec4(col, 1.0);
}
"""

var book: ComicBook
## The panel showing now (-1 none) and its film part.
var index: int = -1
var _part: Dictionary = {}
var _picture: ColorRect
var _words: Label
var _hit: AudioStreamPlayer
var _textures: Array[Texture2D] = []
## The picture's size (px) now: kept here, never read back from the shader (a picture not loaded
## leaves it unset there).
var _picture_px: Vector2 = Vector2(1536.0, 864.0)
var _shake_seed: float = 0.0
## Its hit (the sound, the flash, the shake) come: not yet till its `hit`.
var _hit_done: bool = true


func _init() -> void:
	name = NAME
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture = ColorRect.new()
	_picture.name = "Picture"
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = SHADER
	var made := ShaderMaterial.new()
	made.shader = shader
	made.set_shader_parameter(&"glitch_color", Palette.GLITCH)
	_picture.material = made
	add_child(_picture)
	_words = Label.new()
	_words.name = "Words"
	_words.anchor_left = (1.0 - CAPTION_WIDTH) * 0.5
	_words.anchor_right = 1.0 - (1.0 - CAPTION_WIDTH) * 0.5
	_words.anchor_top = 0.74
	_words.anchor_bottom = 0.93
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_words.add_theme_font_size_override(&"font_size", FONT)
	_words.add_theme_color_override(&"font_color", PauseOverlay.PAPER)
	_words.add_theme_color_override(&"font_shadow_color", SHADOW)
	_words.add_theme_constant_override(&"shadow_offset_x", 0)
	_words.add_theme_constant_override(&"shadow_offset_y", 2)
	_words.add_theme_constant_override(&"shadow_outline_size", 10)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	_hit = AudioStreamPlayer.new()
	_hit.name = "Hit"
	_hit.bus = AudioBuses.SFX if AudioServer.get_bus_index(AudioBuses.SFX) >= 0 else &"Master"
	add_child(_hit)


## `comic`'s film: its pictures loaded (a missing one dark).
func setup(comic: ComicBook) -> void:
	book = comic
	_textures.clear()
	for part: Dictionary in parts():
		var path := str(part.get("image", ""))
		_textures.append(load(path) as Texture2D if ResourceLoader.exists(path) else null)


## The film's panels' parts (its "panels").
func parts() -> Array:
	return book.film.get("panels", []) if book != null else []


## A hard cut to panel `number` (from 0): its picture, its hit in the sound.
func cut(number: int) -> void:
	index = number
	_part = parts()[number] if number < parts().size() else {}
	var material := _picture.material as ShaderMaterial
	var texture: Texture2D = _textures[number] if number < _textures.size() else null
	material.set_shader_parameter(&"picture", texture)
	if texture != null:
		_picture_px = Vector2(texture.get_width(), texture.get_height())
	material.set_shader_parameter(&"picture_px", _picture_px)
	material.set_shader_parameter(&"depth_kind", DEPTHS.get(str(_part.get("depth", "flat")), 0))
	material.set_shader_parameter(&"point", _vec(_part.get("point", null), Vector2(0.5, 0.5)))
	material.set_shader_parameter(&"layer", LAYERS.get(str(_part.get("layer", "")), 0))
	material.set_shader_parameter(&"layer_amount", float(_part.get("layer_amount", 0.5)))
	material.set_shader_parameter(&"fog_color", Color(str(_part.get("fog_color", "#9aa0a8"))))
	var dark := number + 1 >= int(book.film.get("dark_from", 999))
	material.set_shader_parameter(&"grain", GRAIN.y if dark else GRAIN.x)
	material.set_shader_parameter(&"flicker", FLICKER.y if dark else FLICKER.x)
	material.set_shader_parameter(&"vignette", VIGNETTE)
	material.set_shader_parameter(&"lift", float(_part.get("lift", 1.0)))
	_shake_seed = float(number) * 13.7
	_words.text = ""
	_hit_done = false
	if float(_part.get("hit", 0.0)) <= 0.0:
		_sound_hit()


## Its panel's sound, once.
func _sound_hit() -> void:
	_hit_done = true
	var sound := str(_part.get("sound", ""))
	if not sound.is_empty() and ResourceLoader.exists(sound):
		_hit.stream = load(sound) as AudioStream
		_hit.volume_db = float(_part.get("db", -6.0))
		_hit.play()


## Panel `index` `t` seconds into its `sec`: its move, its depth, the catastrophe's tear, its words.
func show_at(t: float, sec: float) -> void:
	if index < 0:
		return
	var material := _picture.material as ShaderMaterial
	material.set_shader_parameter(&"screen_px", size)
	var share := clampf(t / maxf(sec, 0.001), 0.0, 1.0)
	var eased := lerpf(share, smoothstep(0.0, 1.0, share), HEAVY)
	var zooms := _vec(_part.get("zoom", null), Vector2(1.08, 1.08))
	var zoom := lerpf(zooms.x, zooms.y, eased)
	var centre := _vec(_part.get("from", null), Vector2(0.5, 0.5)).lerp(_vec(_part.get("to", null), Vector2(0.5, 0.5)), eased)
	var glitch := float(_part.get("glitch", 0.0))
	var hit := float(_part.get("hit", 0.0))
	if not _hit_done and t >= hit:
		_sound_hit()
	var since := t - hit
	if glitch > 0.0 and since >= 0.0 and since < SHAKE_SEC:
		var left := 1.0 - since / SHAKE_SEC
		centre += Vector2(sin(since * 71.0 + _shake_seed), cos(since * 53.0 + _shake_seed * 0.7)) * SHAKE * left * left
	material.set_shader_parameter(&"zoom", zoom)
	material.set_shader_parameter(&"centre", _clamped(centre, zoom))
	var depth := float(_part.get("depth_amount", DEPTH))
	material.set_shader_parameter(&"shift", (_vec(_part.get("to", null), Vector2(0.5, 0.5)) - _vec(_part.get("from", null), Vector2(0.5, 0.5))) * depth * 4.0 * (eased - 0.5))
	material.set_shader_parameter(&"dolly", depth * 2.0 * eased if str(_part.get("depth", "")) == "radial" else 0.0)
	var torn := 0.0
	if glitch > 0.0 and since < 0.0:
		# Before its hit, in the silence: torn, flickering.
		torn = glitch * (0.6 if fmod(t * 12.0, 2.0) < 1.3 else 0.15)
	elif glitch > 0.0 and since < GLITCH_SEC:
		# Its hit: torn whole, stuttering out in its last half.
		torn = glitch * (1.0 - since / GLITCH_SEC) * (1.0 if since < GLITCH_SEC * 0.5 or fmod(since * 20.0, 2.0) < 1.0 else 0.2)
	material.set_shader_parameter(&"glitch", torn)
	material.set_shader_parameter(&"flash", (1.0 - since / FLASH_SEC) if glitch > 0.0 and since >= 0.0 and since < FLASH_SEC else 0.0)
	_show_words(t)


## The subtitle now: the last caption begun, word by word at REVEAL_CPS.
func _show_words(t: float) -> void:
	var panels := book.panels()
	if index >= panels.size():
		return
	var text := ""
	var since := 0.0
	for line: Dictionary in panels[index]["lines"]:
		if t >= float(line["at"]):
			text = ComicBook.text_of(str(line["key"]))
			since = t - float(line["at"])
	if _words.text != text:
		_words.text = text
	_words.visible_characters = _shown_chars(text, since * REVEAL_CPS)


## How many of `text`'s characters are seen when `chars` have come: whole words only.
static func _shown_chars(text: String, chars: float) -> int:
	if chars >= text.length():
		return -1
	var shown := 0
	var at := 0
	while at < text.length():
		var end := text.find(" ", at)
		end = text.length() if end < 0 else end
		if end > chars:
			break
		shown = end
		at = end + 1
	return shown


## Silence its hit.
func stop() -> void:
	_hit.stop()


## The view's centre kept inside the picture at `zoom`.
func _clamped(centre: Vector2, zoom: float) -> Vector2:
	var screen := size if size.x > 0.0 and size.y > 0.0 else Vector2(1600.0, 900.0)
	var screen_aspect := screen.x / screen.y
	var picture_aspect := _picture_px.x / maxf(_picture_px.y, 1.0)
	var span := Vector2(screen_aspect / picture_aspect, 1.0) if picture_aspect > screen_aspect else Vector2(1.0, picture_aspect / screen_aspect)
	var half := span / zoom * 0.5
	return centre.clamp(half, Vector2.ONE - half)


static func _vec(raw: Variant, fallback: Vector2) -> Vector2:
	if raw is Array and (raw as Array).size() >= 2:
		return Vector2(float(raw[0]), float(raw[1]))
	return fallback
