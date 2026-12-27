## The night city behind every window of the house (docs/art-bible.md: no red, no teal): one picture made once
## (city), a window's pane of it (pane, glass). No class_name: preload("res://art/night_city.gd").
extends RefCounted

const SEED := 3013
const CITY_SIZE := Vector2i(2048, 1024)
## The picture's heights are drawn for one this high: as tall a share of CITY_SIZE.
const DRAWN_HIGH := 512.0
const HORIZON := 0.85
const COLOR_SKY_TOP := Color(0.09, 0.11, 0.19)
const COLOR_SKY_LOW := Color(0.42, 0.34, 0.27)
const COLOR_HOUSE_FAR := Color(0.16, 0.16, 0.19)
const COLOR_HOUSE_NEAR := Color(0.07, 0.07, 0.085)
const COLOR_TOWER := Color(0.2, 0.2, 0.23)
const COLOR_LIT := Color(1.0, 0.7, 0.38)
## The high-rise's steps from its foot up (width, height), its spire over them; the near blocks this far off its middle.
const TOWER: Array[Vector2i] = [Vector2i(300, 170), Vector2i(210, 250), Vector2i(130, 330), Vector2i(84, 380), Vector2i(48, 404)]
const SPIRE_FROM := 404
const SPIRE_HIGH := 70
const TOWER_CLEAR := 120
## The share of the picture a metre of the wall moves it on: a bay of 3 m by the golden section, so the windows of a
## row each show another piece of the city, the one after the next too.
const SLIDE := 0.127

static var _city: ImageTexture


## The pane of a window of `size` with the city in it, its middle at its own origin, facing +Z; `along`: glass().
static func pane(size: Vector2, along: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = glass(along, size)
	var out := MeshInstance3D.new()
	out.mesh = quad
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## The glass of a window of `size` whose middle is `along` its wall (metres off the wall's middle, to the window's
## own right): the picture's whole height at its own aspect, moved on by `along` (SLIDE), the high-rise before the
## wall's middle. Past its ends the picture begins again (texture_repeat).
static func glass(along: float, size: Vector2) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.albedo_texture = city()
	# A side wall's window is seen at a slant: a plain mipmap smears the city in it.
	out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var span := size.x / size.y * float(CITY_SIZE.y) / float(CITY_SIZE.x)
	out.uv1_scale = Vector3(span, 1.0, 1.0)
	out.uv1_offset = Vector3(fposmod(0.5 + along * SLIDE - span * 0.5, 1.0), 0.0, 0.0)
	return out


## The picture: the sky dark blue-grey to a warm haze low, far blocks of houses, the high-rise with its spire in the
## middle, near blocks; their windows lit amber here and there.
static func city() -> ImageTexture:
	if _city != null:
		return _city
	var size := CITY_SIZE
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	var horizon := size.y * HORIZON
	for y in size.y:
		var t := clampf(float(y) / horizon, 0.0, 1.0)
		image.fill_rect(Rect2i(0, y, size.x, 1), COLOR_SKY_TOP.lerp(COLOR_SKY_LOW, pow(t, 2.6)))
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var tall := size.y / DRAWN_HIGH
	# The far blocks.
	var x := 0
	while x < size.x:
		var wide := rng.randi_range(40, 110)
		var high := int(rng.randi_range(70, 190) * tall)
		_house(image, rng, Rect2i(x, size.y - high, wide, high), COLOR_HOUSE_FAR, 0.25)
		x += wide + rng.randi_range(0, 12)
	_high_rise(image, rng, tall)
	# The near blocks, lower and darker, round the tower's foot.
	x = 0
	while x < size.x:
		var wide := rng.randi_range(70, 160)
		var high := int(rng.randi_range(40, 100) * tall)
		if absi(x + (wide >> 1) - (size.x >> 1)) > TOWER_CLEAR:
			_house(image, rng, Rect2i(x, size.y - high, wide, high), COLOR_HOUSE_NEAR, 0.2)
		x += wide + rng.randi_range(4, 30)
	image.generate_mipmaps()
	_city = ImageTexture.create_from_image(image)
	return _city


## The high-rise in the picture's middle: its stepped mass, its tower, its spire.
static func _high_rise(image: Image, rng: RandomNumberGenerator, tall: float) -> void:
	var foot := image.get_height()
	var mid := image.get_width() >> 1
	for step in TOWER:
		var high := int(step.y * tall)
		_house(image, rng, Rect2i(mid - (step.x >> 1), foot - high, step.x, high), COLOR_TOWER, 0.35)
	var from := int(SPIRE_FROM * tall)
	var spire := int(SPIRE_HIGH * tall)
	for y in spire:
		var wide := maxi(int(lerpf(9.0, 1.0, float(y) / spire)), 1)
		image.fill_rect(Rect2i(mid - wide, foot - from - y, wide * 2 + 1, 1), COLOR_TOWER.lightened(0.1))
	image.fill_rect(Rect2i(mid - 2, foot - from - spire - 5, 5, 5), COLOR_LIT)


static func _house(image: Image, rng: RandomNumberGenerator, rect: Rect2i, colour: Color, lit: float) -> void:
	rect = rect.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.fill_rect(rect, colour)
	var y := rect.position.y + 6
	while y < rect.end.y - 4:
		var x := rect.position.x + 4
		while x < rect.end.x - 4:
			if rng.randf() < lit:
				image.fill_rect(Rect2i(x, y, 3, 4), COLOR_LIT * rng.randf_range(0.45, 1.0))
			x += 8
		y += 10
