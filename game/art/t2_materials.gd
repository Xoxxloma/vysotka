## Task 27, §4 (docs/levels/tier2.md «Итог»; the art bible §1а «Ярус 2 — Цеха»:
## everyday : future 60 : 40, the future «казённое» - the factory's grey,
## stencilled numbers, yellow-black stripes on what moves, the screens' dim
## amber; red only the enemies and the danger): tier 2's materials made by code,
## no new art. The factory's concrete floor - worn pale along the ways, oil
## stains darker and glossier than the rest, the lathes' shavings bright in it;
## the factory's grey-green oil paint chipped to its primer and rust; the
## yellow-black stripe, muted (the workshops' markings, never the elite's
## glowing gold); the stencilled numbers in paint, flat; a screen's amber in a
## map of its own (the paint dark, the light apart). Mapped by the world as the
## tiles (RoomLook), so every block meets the next; made once.
class_name T2Materials
extends RefCounted

const SEED := 2091
## The floor: one texture over FLOOR_TILE, the pours' joints POUR apart.
const FLOOR_TILE := 12.0
const FLOOR_PIXELS := 256
const POUR := 4.0
## (The lead after slice 3: the references' wet concrete - its gloss says the
## wet, not its tone: R-76 with a margin - lighter than the hero's torso by a
## tenth at least (QA's floor13: 0.320 against 0.317 at 0.40). The critic: no
## camouflage - the oil is no stain of the texture, only a machine's (Workshops.oil).)
## (QA's floor13 after e843ebd's lamps ×1.15: the lathe hall's middle 0.338
## against the torso 0.314, the foundry's 0.454 / 0.431 - +7 %; lifted again.)
const COLOR_CONCRETE := Color(0.5, 0.5, 0.5)
const COLOR_WORN := Color(0.56, 0.56, 0.56)
const COLOR_JOINT := Color(0.36, 0.36, 0.36)
const FLOOR_ROUGH := 0.45
## The wet sheen's play: the roughness this much either side.
const ROUGH_PLAY := 0.08
const FLOOR_SPECULAR := 0.65
## The shavings: bright steel specks, SHAVINGS of them in a texture.
const COLOR_SHAVING := Color(0.66, 0.67, 0.69)
const SHAVINGS := 60
## The paint: grey-green oil paint, chipped to the primer and the rust.
const PAINT_TILE := 2.0
const PAINT_PIXELS := 128
const COLOR_PAINT := Color(0.37, 0.41, 0.39)
const COLOR_PRIMER := Color(0.55, 0.55, 0.53)
const COLOR_RUST := Color(0.33, 0.25, 0.2)
## The stripe: STRIPE wide bands at 45°, the markings' muted yellow and black
## (ShaftLook.MARK_*: QA's white-list, the group ShaftLook.MARKINGS_GROUP).
const STRIPE := 0.25
const STRIPE_PIXELS := 64
## The stencils: the paint's dull white, a few its yellow.
const COLOR_STENCIL := Color(0.7, 0.7, 0.66)
const STENCIL_FONT := 64
const STENCIL_DEPTH := 0.002
## A screen's amber (Palette's: never red), its scan lines in its own map.
const COLOR_SCREEN := Color(1.0, 0.62, 0.22)
const SCREEN_ENERGY := 1.2

static var _floor: StandardMaterial3D
static var _paint: StandardMaterial3D
static var _stripe: StandardMaterial3D
static var _stencil: StandardMaterial3D
static var _letters: Dictionary[String, TextMesh] = {}
static var _screen: StandardMaterial3D
static var _paints: Dictionary[Color, StandardMaterial3D] = {}


## The factory's concrete floor.
static func factory_floor() -> StandardMaterial3D:
	if _floor != null:
		return _floor
	var size := FLOOR_PIXELS
	var wear := _noise(SEED, 0.01, 3).get_seamless_image(size, size)
	var wet := _noise(SEED + 1, 0.02, 2).get_seamless_image(size, size)
	var grain := _noise(SEED + 2, 0.12, 2).get_seamless_image(size, size)
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var rough := Image.create_empty(size, size, false, Image.FORMAT_L8)
	for x in size:
		for y in size:
			var tone := COLOR_CONCRETE.lerp(COLOR_WORN, smoothstep(0.55, 0.8, wear.get_pixel(x, y).r))
			tone = tone * (0.95 + grain.get_pixel(x, y).r * 0.08)
			image.set_pixel(x, y, tone)
			# Its wet sheen: the gloss a little more or less, no stain of it.
			rough.set_pixel(x, y, Color.from_hsv(0.0, 0.0, FLOOR_ROUGH + (wet.get_pixel(x, y).r - 0.5) * 2.0 * ROUGH_PLAY))
	# The pours' joints.
	var joint := int(size * POUR / FLOOR_TILE)
	for at in range(0, size, joint):
		image.fill_rect(Rect2i(at, 0, 1, size), COLOR_JOINT)
		image.fill_rect(Rect2i(0, at, size, 1), COLOR_JOINT)
	# The shavings: one to three bright pixels each, where the oil is not.
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for i in SHAVINGS:
		var at := Vector2i(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1))
		for step in rng.randi_range(1, 2):
			var p := Vector2i(posmod(at.x + step, size), posmod(at.y + (step % 2), size))
			image.set_pixel(p.x, p.y, COLOR_SHAVING)
	_floor = _material(image, FLOOR_TILE, 1.0, 0.0)
	_floor.metallic_specular = FLOOR_SPECULAR
	rough.generate_mipmaps()
	_floor.roughness_texture = ImageTexture.create_from_image(rough)
	_floor.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	return _floor


## The factory's oil paint, chipped.
static func factory_paint() -> StandardMaterial3D:
	if _paint != null:
		return _paint
	var size := PAINT_PIXELS
	var chips := _noise(SEED + 3, 0.09, 2).get_seamless_image(size, size)
	var scuff := _noise(SEED + 4, 0.03, 3).get_seamless_image(size, size)
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	for x in size:
		for y in size:
			var tone := COLOR_PAINT * (0.92 + scuff.get_pixel(x, y).r * 0.14)
			var chip := chips.get_pixel(x, y).r
			if chip > 0.78:
				tone = COLOR_PRIMER if chip < 0.86 else COLOR_RUST
			image.set_pixel(x, y, tone)
	_paint = _material(image, PAINT_TILE, 0.7, 0.0)
	return _paint


## The factory's paint in the tone `tone` (its COLOR_PAINT times the ratio):
## the walls' lower band's darker green-grey, the machines' grey. Made once a tone.
static func paint_of(tone: Color) -> StandardMaterial3D:
	if not _paints.has(tone):
		var copy := factory_paint().duplicate() as StandardMaterial3D
		copy.albedo_color = Color(tone.r / COLOR_PAINT.r, tone.g / COLOR_PAINT.g, tone.b / COLOR_PAINT.b) * RoomLook.COLOR_COLD_TINT
		_paints[tone] = copy
	return _paints[tone]


## The yellow-black stripe of what moves (muted; ShaftLook.MARKINGS_GROUP).
static func stripe() -> StandardMaterial3D:
	if _stripe != null:
		return _stripe
	var size := STRIPE_PIXELS
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	var worn := _noise(SEED + 5, 0.15, 2).get_seamless_image(size, size)
	for x in size:
		for y in size:
			var band := int(floor(float(x + y) / (size * 0.5))) % 2
			var tone := ShaftLook.MARK_YELLOW if band == 0 else ShaftLook.MARK_BLACK
			tone = tone.lerp(COLOR_CONCRETE * 0.8, smoothstep(0.72, 0.9, worn.get_pixel(x, y).r) * 0.6)
			image.set_pixel(x, y, tone)
	# Two bands a texture: the texture over STRIPE * 2 * sqrt 2 along its diagonal.
	_stripe = _material(image, STRIPE * 2.0 * sqrt(2.0), 0.85, 0.0)
	_stripe.albedo_color = Color.WHITE
	return _stripe


## A stencilled `text`, `height` m tall, flat on the node's XY plane (its +Z the
## face): the paint's dull white, the cold tint on it.
##
## game-developer2's room bench (the lead, before the author's playtest): a
## TextMesh lays out its letters anew each time it is made - the lathe hall's
## dozen inventory numbers took ~240 ms of its ~280 ms build, on every entry,
## and they differ room by room (a cache of whole texts would miss). A stencil is
## now one TextMesh a letter, each letter's made once a run of the game (by
## letter and height) and shared, set side by side by the font's advances (as
## the hologram's slogans, §8н.6). Its root a MeshInstance3D named «Stencil»
## that draws nothing (what looks for the stencils finds it), its text a meta.
static func stencil(text: String, height: float = 0.22) -> MeshInstance3D:
	if _stencil == null:
		_stencil = StandardMaterial3D.new()
		_stencil.albedo_color = COLOR_STENCIL * RoomLook.COLOR_COLD_TINT
		_stencil.roughness = 0.9
	var root := MeshInstance3D.new()
	root.name = "Stencil"
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.set_meta(&"text", text)
	var font := ThemeDB.fallback_font
	var pixel := height / float(STENCIL_FONT)
	var widths: Array[float] = []
	var total := 0.0
	for i in text.length():
		var width := font.get_char_size(text.unicode_at(i), STENCIL_FONT).x * pixel
		widths.append(width)
		total += width
	var x := -total * 0.5
	for i in text.length():
		var letter := text.substr(i, 1)
		if letter.strip_edges() != "":
			var glyph := MeshInstance3D.new()
			glyph.name = "Letter%d" % i
			glyph.mesh = _letter(letter, height)
			glyph.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			glyph.position = Vector3(x, 0.0, 0.0)
			root.add_child(glyph)
		x += widths[i]
	return root


## The stencil's letter `letter` `height` high - made once, then shared.
static func _letter(letter: String, height: float) -> TextMesh:
	var key := "%s|%.3f" % [letter, height]
	if _letters.has(key):
		return _letters[key]
	var mesh := TextMesh.new()
	mesh.font = ThemeDB.fallback_font
	mesh.font_size = STENCIL_FONT
	mesh.text = letter
	mesh.depth = STENCIL_DEPTH
	mesh.pixel_size = height / float(STENCIL_FONT)
	mesh.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	mesh.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mesh.material = _stencil
	_letters[key] = mesh
	return mesh


## The inventory number of the machine `index` of a room seeded `seed`: «Т-047».
static func inventory_number(seed: int, index: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, index, &"inventory"])
	return "%s-%03d" % [["Т", "С", "Ш", "П"][rng.randi_range(0, 3)], rng.randi_range(1, 299)]


## A screen: its paint near black, its light in a map of its own - scan lines
## of the amber (the art bible: the screens' dim amber; never red).
static func screen() -> StandardMaterial3D:
	if _screen != null:
		return _screen
	var image := Image.create_empty(4, 32, false, Image.FORMAT_RGB8)
	for y in 32:
		var lit := 0.55 + 0.45 * float((y / 2) % 2)
		image.fill_rect(Rect2i(0, y, 4, 1), Color(lit, lit, lit))
	image.generate_mipmaps()
	_screen = StandardMaterial3D.new()
	_screen.albedo_color = Color(0.06, 0.05, 0.04)
	_screen.roughness = 0.35
	_screen.emission_enabled = true
	_screen.emission = COLOR_SCREEN
	_screen.emission_texture = ImageTexture.create_from_image(image)
	_screen.emission_energy_multiplier = SCREEN_ENERGY
	return _screen


static func _noise(seed: int, frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	return noise


static func _material(image: Image, tile: float, roughness: float, metallic: float) -> StandardMaterial3D:
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = RoomLook.COLOR_COLD_TINT
	material.roughness = roughness
	material.metallic = metallic
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / tile
	return material
