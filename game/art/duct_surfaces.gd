## The surfaces of the ventilation's rooms (the author's playtest of task 8,
## the polish backlog: «the vents read as kitchens without furniture»), made by
## code, no new art: a duct's floor of long steel sheets with their seams and
## rivets; its walls of riveted sheet; the bare concrete of a chamber with
## stains of the damp. Mapped by the
## world like the tiles (RoomLook), so every block meets the next. Made once.
## Tones as the tiles': lighter than the characters (the art bible §2), the
## cold tint over them.
class_name DuctSurfaces
extends RefCounted

## The floor of a duct (rules §8г.20, the lead after 4d45789: squares of 2 m
## read as tiles from above): long sheets along the duct, SHEET_WIDTH across,
## their seams lengthwise with a row of rivets on each side and a brushed
## grain along them, a metal's sheen; the duct's joints (PlaceLook's ribs every
## 4 m) are their ends. Laid along X (duct_floor) or along Z (duct_floor_z) by
## the duct it covers. No grate: a duct's grates are its ways in.
const FLOOR_TILE := 4.0
const SHEETS := 4
const SHEET_WIDTH := FLOOR_TILE / SHEETS
const RIVET_EVERY := 12
const FLOOR_PIXELS := 512
const COLOR_PLATE := Color(0.5, 0.52, 0.55)
const COLOR_SEAM := Color(0.3, 0.31, 0.33)
## The floor's plates meet softly: the joints of a duct (its ribs, PlaceLook)
## are what reads across the way, not a check of tiles (the lead).
const COLOR_FLOOR_SEAM := Color(0.36, 0.38, 0.41)
const COLOR_RIVET := Color(0.64, 0.66, 0.69)
## The walls of a duct: panels of WALL_TILE / 2 with seams and rows of rivets.
const WALL_TILE := 1.6
const WALL_PIXELS := 256
const COLOR_SHEET := Color(0.42, 0.44, 0.47)
## Bare concrete: one pour of CONCRETE_TILE, damp stains.
## Rules §8г.20 (the author: tiles where none can be): the pour's slab as big
## as the tile, its joint thin and soft; no grate in it.
const CONCRETE_TILE := 8.0
const COLOR_POUR_JOINT := Color(0.43, 0.43, 0.44)
const CONCRETE_PIXELS := 256
const COLOR_CONCRETE := Color(0.5, 0.5, 0.5)
const COLOR_DAMP := Color(0.3, 0.31, 0.32)
const SEED := 1952

static var _duct_floor: StandardMaterial3D
static var _duct_floor_z: StandardMaterial3D
static var _duct_wall: StandardMaterial3D
static var _concrete: StandardMaterial3D
static var _clean_concrete: StandardMaterial3D


## The floor of a duct along X (the room's floor: the chambers and the ducts along X).
static func duct_floor() -> StandardMaterial3D:
	if _duct_floor == null:
		_duct_floor = _material(_sheets(), FLOOR_TILE, 0.38, 0.55)
	return _duct_floor


## The floor of a duct along Z: the same sheets turned (laid over such a duct).
static func duct_floor_z() -> StandardMaterial3D:
	if _duct_floor_z == null:
		var along_x := _sheets()
		var image := Image.create_empty(FLOOR_PIXELS, FLOOR_PIXELS, false, Image.FORMAT_RGB8)
		for x in FLOOR_PIXELS:
			for y in FLOOR_PIXELS:
				image.set_pixel(y, x, along_x.get_pixel(x, y))
		_duct_floor_z = _material(image, FLOOR_TILE, 0.38, 0.55)
	return _duct_floor_z


## SHEETS long sheets across the picture, each along its x: a shade of its own,
## a brushed grain (each row of pixels a little lighter or darker, so it runs
## along the sheet and meets the next tile), the seam at its edge and rivets
## along both its edges.
static func _sheets() -> Image:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var image := Image.create_empty(FLOOR_PIXELS, FLOOR_PIXELS, false, Image.FORMAT_RGB8)
	var strip := FLOOR_PIXELS / SHEETS
	for j in SHEETS:
		var shade := rng.randf_range(-0.035, 0.035)
		var grain := 0.0
		for y in range(j * strip, (j + 1) * strip):
			grain = clampf(grain + rng.randf_range(-0.006, 0.006), -0.02, 0.02)
			var tone := shade + grain
			image.fill_rect(Rect2i(0, y, FLOOR_PIXELS, 1), Color(COLOR_PLATE.r + tone, COLOR_PLATE.g + tone, COLOR_PLATE.b + tone))
		image.fill_rect(Rect2i(0, j * strip, FLOOR_PIXELS, 2), COLOR_FLOOR_SEAM)
		var x := RIVET_EVERY / 2
		while x < FLOOR_PIXELS:
			_rivet(image, Vector2i(x, j * strip + 6))
			_rivet(image, Vector2i(x, (j + 1) * strip - 9))
			x += RIVET_EVERY
	return image


## The walls of a duct.
static func duct_wall() -> StandardMaterial3D:
	if _duct_wall != null:
		return _duct_wall
	var image := Image.create_empty(WALL_PIXELS, WALL_PIXELS, false, Image.FORMAT_RGB8)
	image.fill(COLOR_SHEET)
	var half := WALL_PIXELS / 2
	for i in 2:
		for j in 2:
			var area := Rect2i(i * half, j * half, half, half)
			_seams(image, area, 2)
			_rivets(image, area, 12)
	_duct_wall = _material(image, WALL_TILE, 0.6, 0.4)
	return _duct_wall


## Bare concrete with the damp's stains.
## `clean` (task 31.9b, tier 2's floor in order): no damp's dark blots, the
## grain and the pours' joints only.
static func concrete(clean: bool = false) -> StandardMaterial3D:
	if clean:
		return _concrete_clean()
	if _concrete != null:
		return _concrete
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(CONCRETE_PIXELS, CONCRETE_PIXELS)
	var image := Image.create_empty(CONCRETE_PIXELS, CONCRETE_PIXELS, false, Image.FORMAT_RGB8)
	for x in CONCRETE_PIXELS:
		for y in CONCRETE_PIXELS:
			var value := grain.get_pixel(x, y).r
			# Light grain all over; where the noise runs low, the dark of the damp.
			var tone := COLOR_CONCRETE.lerp(COLOR_CONCRETE * 1.08, value)
			if value < 0.32:
				tone = tone.lerp(COLOR_DAMP, clampf((0.32 - value) * 4.0, 0.0, 0.8))
			image.set_pixel(x, y, tone)
	_seams(image, Rect2i(0, 0, CONCRETE_PIXELS, CONCRETE_PIXELS), 1, COLOR_POUR_JOINT)
	_concrete = _material(image, CONCRETE_TILE, 0.8, 0.0)
	return _concrete


static func _concrete_clean() -> StandardMaterial3D:
	if _clean_concrete != null:
		return _clean_concrete
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(CONCRETE_PIXELS, CONCRETE_PIXELS)
	var image := Image.create_empty(CONCRETE_PIXELS, CONCRETE_PIXELS, false, Image.FORMAT_RGB8)
	for x in CONCRETE_PIXELS:
		for y in CONCRETE_PIXELS:
			image.set_pixel(x, y, COLOR_CONCRETE.lerp(COLOR_CONCRETE * 1.08, grain.get_pixel(x, y).r))
	_seams(image, Rect2i(0, 0, CONCRETE_PIXELS, CONCRETE_PIXELS), 1, COLOR_POUR_JOINT)
	_clean_concrete = _material(image, CONCRETE_TILE, 0.8, 0.0)
	return _clean_concrete


## The darker edge of `area`, `width` px, of `color`.
static func _seams(image: Image, area: Rect2i, width: int, color: Color = COLOR_SEAM) -> void:
	image.fill_rect(Rect2i(area.position.x, area.position.y, area.size.x, width), color)
	image.fill_rect(Rect2i(area.position.x, area.position.y, width, area.size.y), color)


## Rivets along the top and left edges of `area`, every `every` px: a light
## head with its shadow.
static func _rivets(image: Image, area: Rect2i, every: int) -> void:
	var inset := 6
	var step := maxi(every, 4)
	var along := inset
	while along < area.size.x - inset:
		_rivet(image, area.position + Vector2i(along, inset))
		_rivet(image, area.position + Vector2i(inset, along))
		along += step


static func _rivet(image: Image, at: Vector2i) -> void:
	image.fill_rect(Rect2i(at + Vector2i(1, 1), Vector2i(2, 2)), COLOR_SEAM)
	image.fill_rect(Rect2i(at, Vector2i(2, 2)), COLOR_RIVET)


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
