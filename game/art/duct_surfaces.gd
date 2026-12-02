## The surfaces of the ventilation's rooms (the author's playtest of task 8,
## the polish backlog: «the vents read as kitchens without furniture»), made by
## code, no new art: a duct's floor of sheet steel - plates with their seams
## and rivets, a grate here and there; its walls of riveted sheet; the bare
## concrete of a chamber with stains of the damp and grates. Mapped by the
## world like the tiles (RoomLook), so every block meets the next. Made once.
## Tones as the tiles': lighter than the characters (the art bible §2), the
## cold tint over them.
class_name DuctSurfaces
extends RefCounted

## The floor of a duct: PLATES x PLATES plates over FLOOR_TILE metres.
const FLOOR_TILE := 3.2
const PLATES := 4
const FLOOR_PIXELS := 512
const COLOR_PLATE := Color(0.5, 0.52, 0.55)
const COLOR_SEAM := Color(0.3, 0.31, 0.33)
## The floor's plates meet softly: the joints of a duct (its ribs, PlaceLook)
## are what reads across the way, not a check of tiles (the lead).
const COLOR_FLOOR_SEAM := Color(0.43, 0.45, 0.48)
const COLOR_RIVET := Color(0.64, 0.66, 0.69)
const COLOR_GRATE := Color(0.24, 0.25, 0.27)
const COLOR_BAR := Color(0.52, 0.54, 0.57)
## Plates of a texture that are grates.
const GRATES := 1
## The walls of a duct: panels of WALL_TILE / 2 with seams and rows of rivets.
const WALL_TILE := 1.6
const WALL_PIXELS := 256
const COLOR_SHEET := Color(0.42, 0.44, 0.47)
## Bare concrete: slabs of CONCRETE_TILE / 2, damp stains, a grate.
## Rules §8г.20 (the author: tiles where none can be): the pour's slab as big
## as the tile, its joint thin and soft; no grate in it.
const CONCRETE_TILE := 8.0
const COLOR_POUR_JOINT := Color(0.43, 0.43, 0.44)
const CONCRETE_PIXELS := 256
const COLOR_CONCRETE := Color(0.5, 0.5, 0.5)
const COLOR_DAMP := Color(0.3, 0.31, 0.32)
const SEED := 1952

static var _duct_floor: StandardMaterial3D
static var _duct_wall: StandardMaterial3D
static var _concrete: StandardMaterial3D


## The floor of a duct.
static func duct_floor() -> StandardMaterial3D:
	if _duct_floor != null:
		return _duct_floor
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var image := Image.create_empty(FLOOR_PIXELS, FLOOR_PIXELS, false, Image.FORMAT_RGB8)
	var plate := FLOOR_PIXELS / PLATES
	var grates: Array[Vector2i] = []
	while grates.size() < GRATES:
		var cell := Vector2i(rng.randi_range(0, PLATES - 1), rng.randi_range(0, PLATES - 1))
		if not grates.has(cell):
			grates.append(cell)
	for i in PLATES:
		for j in PLATES:
			var area := Rect2i(i * plate, j * plate, plate, plate)
			if grates.has(Vector2i(i, j)):
				_grate(image, area)
				continue
			var shade := rng.randf_range(-0.03, 0.03)
			image.fill_rect(area, Color(COLOR_PLATE.r + shade, COLOR_PLATE.g + shade, COLOR_PLATE.b + shade))
			_seams(image, area, 2, COLOR_FLOOR_SEAM)
			_rivets(image, area, 16)
	_duct_floor = _material(image, FLOOR_TILE, 0.55, 0.35)
	return _duct_floor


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


## Bare concrete with the damp's stains and a grate.
static func concrete() -> StandardMaterial3D:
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


## A grate: the dark below and the bars across it.
static func _grate(image: Image, area: Rect2i) -> void:
	image.fill_rect(area, COLOR_GRATE)
	var bar := 3
	var x := area.position.x + 4
	while x < area.end.x - 4:
		image.fill_rect(Rect2i(x, area.position.y + 4, bar, area.size.y - 8), COLOR_BAR)
		x += 10
	image.fill_rect(Rect2i(area.position.x, area.position.y, area.size.x, 4), COLOR_SEAM)
	image.fill_rect(Rect2i(area.position.x, area.end.y - 4, area.size.x, 4), COLOR_SEAM)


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
