## Rules §8ф.1-2: the roof's look - night, wind, the city to the horizon, searchlights, the parapet
## in place of the walls, the facade going down, the spire north of the core. Primitives and the
## house's window pictures only; no signal colours. RoomLook.dress gives the roof to it (RoofRoom.ID).
class_name RoofLook
extends RefCounted

const ROOT_NAME := "Roof"
## The parapet's height by the wall: the near (south) one lower, the camera's side.
const PARAPET := 1.0
const PARAPET_NEAR := 0.5
const COLOR_PARAPET := Color(0.3, 0.3, 0.32)
const COLOR_CAP := Color(0.42, 0.42, 0.44)
const COLOR_SPIRE := Color(0.17, 0.17, 0.19)
const COLOR_VOID := Color(0.02, 0.02, 0.03)
const COLOR_SLIT := Color(1.0, 0.74, 0.5)
const FACADE_DEPTH := 70.0
## Its tiers [width, depth, from y, to y], stepping back round one middle.
const SPIRE: Array = [
	[13.0, 8.0, 0.0, 8.0],
	[9.0, 6.0, 8.0, 15.0],
	[5.5, 4.0, 15.0, 21.0],
]
const SPIRE_NEEDLE := Vector2(21.0, 38.0)
## The city: towers round the roof, their tops below it.
const TOWERS := 56
const TOWER_NEAR := 24.0
const TOWER_FAR := 125.0
## The bands by distance the lights go out by (from the spire out).
const BANDS := 6
const BAND_STEP := 20.0
## The windows' picture: 8 cells of 8 px a side, one cell a window 2 m wide.
const WINDOW_PX := 64
const WINDOW_CELL := 8
const WINDOW_SCALE := 1.0 / 16.0
const WINDOW_WARM := Color(1.0, 0.86, 0.7)
const WINDOW_COLD := Color(0.74, 0.8, 0.9)
const WINDOW_DIM := Color(0.32, 0.3, 0.28)
const WALL_DARK := Color(0.07, 0.07, 0.085)
const SEARCHLIGHT := Color(0.8, 0.86, 0.95)
## The meta of the look's root with the window materials by band (Array of Arrays).
const BANDS_META := &"roof_bands"
## Wind: scraps across the roof, west to east.
const WIND_AMOUNT := 36
## Rules §8ф.3, §8ф.5: the spire's board over the core's terminals, on its
## back's top (the set ROOF, the entrance's line, «ПОРЯДОК…» at the fall) - low
## enough for the camera (on the spire it stood out of the frame).
const BOARD_NAME := "RoofBoard"
## The core's kit (its lamps and screens go out first at the fall).
const CORE_KIT := "Kit_roof_core"
const BOARD_HEIGHT := 3.2
const BOARD_OUT := 0.55
const BOARD_LENGTH := 4.0
## Rules §8ф.4: the fall's dark - a band of the city every DARK_STEP share of the
## seconds, each going out in DARK_FADE of them; the board's last line, its
## signs a second, cut DARK_CUT signs past its first word.
const DARK_FADE := 0.35
const ORDER_KEY := &"LED_ROOF_3"
const ORDER_SIGNS := 12.0
const ORDER_CUT := 3
## §8ф.9: the caption of the broken line stays this long past the fall's seconds.
const CAPTION_TAIL := 0.5

static var _windows: Dictionary = {}


static func dress(arena: ArenaFrame, geometry: Node3D, look: Node3D) -> void:
	var layout := arena.layout
	var root := Node3D.new()
	root.name = ROOT_NAME
	look.add_child(root)
	_parapet(root, geometry, layout)
	_facade(root, layout)
	_spire(root, layout)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([layout.dress_seed, &"roof"])
	_city(root, layout, rng)
	_searchlights(root, rng)
	_wind(root, layout)
	_board(root, layout)


## The room's walls turned into the parapet: their own meshes hidden, low
## blocks along them but where a gap of the layout (a drop at the wall) cuts
## it; the gap's void goes on over the wall's band.
static func _parapet(root: Node3D, geometry: Node3D, layout: RoomLayout) -> void:
	var half := layout.size * 0.5
	var t := ArenaFrame.WALL_THICKNESS
	for wall: StringName in [&"WallNorth", &"WallSouth", &"WallWest", &"WallEast"]:
		var body := geometry.get_node_or_null(NodePath(String(wall)))
		if body == null:
			continue
		for node in body.find_children("*", "MeshInstance3D", false, false):
			(node as MeshInstance3D).visible = false
	var concrete := _material(COLOR_PARAPET, 0.9)
	var cap_material := _material(COLOR_CAP, 0.8)
	var hole_material := _material(COLOR_VOID, 1.0, true)
	# [from, to (along the wall), the wall's middle line, along x, height, its side]
	var walls: Array = [
		[-half.x - t, half.x + t, -half.y - t * 0.5, true, PARAPET, -1.0],
		[-half.x - t, half.x + t, half.y + t * 0.5, true, PARAPET_NEAR, 1.0],
		[-half.y, half.y, -half.x - t * 0.5, false, PARAPET, -1.0],
		[-half.y, half.y, half.x + t * 0.5, false, PARAPET, 1.0],
	]
	var index := 0
	for wall: Array in walls:
		var along_x: bool = wall[3]
		var fixed: float = wall[2]
		var side: float = wall[5]
		var cuts := _wall_cuts(layout, along_x, side)
		for cut in cuts:
			var hole := _box(_across(cut.y - cut.x, 0.02, along_x), hole_material)
			hole.name = "GapVoid%d" % index
			hole.position = _on_wall((cut.x + cut.y) * 0.5, 0.006, fixed, along_x)
			hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(hole)
			index += 1
		var height: float = wall[4]
		var from: float = wall[0]
		var to: float = wall[1]
		for piece in _wall_pieces(from, to, cuts):
			var block := _box(_across(piece.y - piece.x, height, along_x), concrete)
			block.name = "Parapet%d" % index
			block.position = _on_wall((piece.x + piece.y) * 0.5, height * 0.5, fixed, along_x)
			root.add_child(block)
			var top := _box(_across(piece.y - piece.x, 0.08, along_x, 0.06), cap_material)
			top.name = "ParapetCap%d" % index
			top.position = block.position + Vector3(0.0, height * 0.5 + 0.04, 0.0)
			root.add_child(top)
			index += 1


## The gaps of the layout (its drops) that cut the wall along x (`along_x`) or z on `side` (-1 the
## north or west one): their spans along it, in order.
static func _wall_cuts(layout: RoomLayout, along_x: bool, side: float) -> Array[Vector2]:
	var half := layout.size * 0.5
	var cuts: Array[Vector2] = []
	for drop in layout.drops:
		if along_x:
			var touches := drop.position.y <= -half.y + 0.01 if side < 0.0 else drop.end.y >= half.y - 0.01
			if touches:
				cuts.append(Vector2(drop.position.x, drop.end.x))
		else:
			var touches := drop.position.x <= -half.x + 0.01 if side < 0.0 else drop.end.x >= half.x - 0.01
			if touches:
				cuts.append(Vector2(drop.position.y, drop.end.y))
	cuts.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	return cuts


## The wall from `from` to `to` without the spans of `cuts` (in order): its pieces left standing.
static func _wall_pieces(from: float, to: float, cuts: Array[Vector2]) -> Array[Vector2]:
	var pieces: Array[Vector2] = []
	for cut in cuts:
		if cut.x > from:
			pieces.append(Vector2(from, cut.x))
		from = maxf(from, cut.y)
	if to > from:
		pieces.append(Vector2(from, to))
	return pieces


## A wall's box `length` along it (x when `along_x`, else z), `height` high, the wall's thickness across;
## both grown by `grow`.
static func _across(length: float, height: float, along_x: bool, grow: float = 0.0) -> Vector3:
	var t := ArenaFrame.WALL_THICKNESS
	return Vector3((length if along_x else t) + grow, height, (t if along_x else length) + grow)


## The point `middle` along a wall (x when `along_x`, else z) at `height`, on its middle line `fixed`.
static func _on_wall(middle: float, height: float, fixed: float, along_x: bool) -> Vector3:
	return Vector3(middle, height, fixed) if along_x else Vector3(fixed, height, middle)


## The house under the roof: its facade straight down, its windows dim.
static func _facade(root: Node3D, layout: RoomLayout) -> void:
	var t := ArenaFrame.WALL_THICKNESS
	var size := Vector3(layout.size.x + t * 2.0, FACADE_DEPTH, layout.size.y + t * 2.0)
	var facade := _box(size, _windows_of(0, 2))
	facade.name = "Facade"
	facade.position = Vector3(0.0, -ArenaFrame.FLOOR_THICKNESS - FACADE_DEPTH * 0.5, 0.0)
	facade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(facade)


## The spire north of the core: its tiers of stone stepping back round one
## middle, amber slits on their fronts, a needle.
static func _spire(root: Node3D, layout: RoomLayout) -> void:
	var stone := _material(COLOR_SPIRE, 0.9)
	var amber := _material(COLOR_SLIT, 0.5, true)
	var base: Array = SPIRE[0]
	var middle := -layout.size.y * 0.5 - ArenaFrame.WALL_THICKNESS - float(base[1]) * 0.5
	var index := 0
	for tier: Array in SPIRE:
		var height := float(tier[3]) - float(tier[2])
		var block := _box(Vector3(float(tier[0]), height, float(tier[1])), stone)
		block.name = "Spire%d" % index
		block.position = Vector3(0.0, float(tier[2]) + height * 0.5, middle)
		root.add_child(block)
		var slit := _box(Vector3(float(tier[0]) * 0.7, 0.12, 0.05), amber)
		slit.name = "SpireSlit%d" % index
		slit.position = Vector3(0.0, float(tier[3]) - 1.2, middle + float(tier[1]) * 0.5 + 0.03)
		root.add_child(slit)
		index += 1
	var needle := MeshInstance3D.new()
	needle.name = "SpireNeedle"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.05
	cone.bottom_radius = 1.3
	cone.height = SPIRE_NEEDLE.y - SPIRE_NEEDLE.x
	cone.material = stone
	needle.mesh = cone
	needle.position = Vector3(0.0, SPIRE_NEEDLE.x + cone.height * 0.5, middle)
	root.add_child(needle)


## The city to the horizon: towers of window pictures round the roof, their
## tops below it, in bands by their distance (the lights go out by them).
static func _city(root: Node3D, layout: RoomLayout, rng: RandomNumberGenerator) -> void:
	var city := Node3D.new()
	city.name = "City"
	root.add_child(city)
	var bands: Array = []
	for band in BANDS:
		bands.append([])
	# The house's own facade, nearest the spire: the first to go out.
	(bands[0] as Array).append(_windows_of(0, 2))
	var clear := maxf(layout.size.x, layout.size.y) * 0.5 + 6.0
	for index in TOWERS:
		var angle := rng.randf() * TAU
		var distance := lerpf(maxf(TOWER_NEAR, clear), TOWER_FAR, pow(rng.randf(), 0.8))
		var at := Vector2(cos(angle), sin(angle)) * distance
		# None right behind the spire: its silhouette stands alone there.
		if at.y < 0.0 and absf(at.x) < 12.0 and distance < 50.0:
			at.x += 16.0 * (signf(at.x) if at.x != 0.0 else 1.0)
		var width := rng.randf_range(7.0, 16.0)
		var depth := rng.randf_range(7.0, 16.0)
		var top := rng.randf_range(-48.0, -6.0) if distance < 70.0 else rng.randf_range(-30.0, 4.0)
		var bottom := -140.0
		var band := clampi(int(distance / BAND_STEP), 0, BANDS - 1)
		var material := _windows_of(band, rng.randi_range(0, 2))
		var tower := _box(Vector3(width, top - bottom, depth), material)
		tower.name = "Tower%d" % index
		tower.position = Vector3(at.x, (top + bottom) * 0.5, at.y)
		tower.rotation.y = rng.randf_range(-0.3, 0.3)
		tower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		city.add_child(tower)
		var in_band: Array = bands[band]
		if not in_band.has(material):
			in_band.append(material)
	root.set_meta(BANDS_META, bands)


## Searchlights from the city: pale beams swaying in the sky, one pool of
## light passing over the roof.
static func _searchlights(root: Node3D, rng: RandomNumberGenerator) -> void:
	var beam_material := StandardMaterial3D.new()
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_material.albedo_color = Color(SEARCHLIGHT.r, SEARCHLIGHT.g, SEARCHLIGHT.b, 0.05)
	for index in 3:
		var angle := -PI * 0.5 + (float(index) - 1.0) * 0.9 + rng.randf_range(-0.2, 0.2)
		var at := Vector2(cos(angle), sin(angle)) * rng.randf_range(45.0, 80.0)
		var sweep := Sweep.new()
		sweep.name = "Searchlight%d" % index
		sweep.position = Vector3(at.x, -20.0, at.y)
		sweep.amplitude = 0.35
		sweep.speed = rng.randf_range(0.12, 0.2)
		sweep.phase = rng.randf() * TAU
		sweep.tilt = 0.45
		root.add_child(sweep)
		var beam := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 5.0
		cone.bottom_radius = 0.5
		cone.height = 110.0
		cone.material = beam_material
		beam.mesh = cone
		beam.position = Vector3(0.0, cone.height * 0.5, 0.0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sweep.add_child(beam)
	# The pool over the roof: a spot high in the south-west, swaying across it.
	var pool := Sweep.new()
	pool.name = "SearchlightPool"
	pool.position = Vector3(-26.0, 34.0, 22.0)
	pool.amplitude = 0.22
	pool.speed = 0.16
	root.add_child(pool)
	var spot := SpotLight3D.new()
	spot.name = "Spot"
	spot.light_color = SEARCHLIGHT
	spot.light_energy = 3.0
	spot.spot_range = 90.0
	spot.spot_angle = 5.5
	spot.spot_angle_attenuation = 0.5
	spot.shadow_enabled = false
	spot.light_specular = 0.1
	spot.transform = Transform3D(Basis.looking_at(Vector3(26.0, -34.0, -22.0).normalized(), Vector3.UP), Vector3.ZERO)
	pool.add_child(spot)


## Scraps carried across the roof by the wind, west to east.
static func _wind(root: Node3D, layout: RoomLayout) -> void:
	var wind := CPUParticles3D.new()
	wind.name = "Wind"
	wind.amount = WIND_AMOUNT
	wind.lifetime = 5.0
	wind.preprocess = 5.0
	wind.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind.emission_box_extents = Vector3(2.0, 0.6, layout.size.y * 0.5)
	wind.position = Vector3(-layout.size.x * 0.5 - 2.0, 0.9, 0.0)
	wind.direction = Vector3(1.0, 0.05, 0.1)
	wind.spread = 12.0
	wind.gravity = Vector3(0.0, -0.15, 0.0)
	wind.initial_velocity_min = 3.5
	wind.initial_velocity_max = 6.5
	wind.angular_velocity_min = -180.0
	wind.angular_velocity_max = 180.0
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.09)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.5, 0.5, 0.5)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = paper
	wind.mesh = quad
	root.add_child(wind)


## The spire's board, on its base's front over the core (LedBoard: the
## director gives it the set ROOF).
static func _board(root: Node3D, layout: RoomLayout) -> void:
	var board := LedBoard.new()
	board.name = BOARD_NAME
	board.length = BOARD_LENGTH
	board.seed = layout.dress_seed
	board.position = Vector3(RoofRoom.CORE.x, BOARD_HEIGHT, RoofRoom.CORE.y - BOARD_OUT)
	root.add_child(board)


## The spire's board of `arena`'s roof; null with none.
static func board_of(arena: Node) -> LedBoard:
	return arena.find_child(BOARD_NAME, true, false) as LedBoard if arena != null else null


## Rules §8ф.4: the core fell - the city's lights go out in a wave from the spire
## over `seconds` (its bands near to far), the spire's slits at once; its board
## types «ПОРЯДОК В ДО» (LED_ROOF_3 cut short) and goes dark.
static func go_dark(arena: Node, seconds: float) -> Node:
	var root := arena.find_child(ROOT_NAME, true, false) if arena != null else null
	if root == null:
		return null
	var dark := Darken.new()
	dark.name = "Darken"
	dark.bands = root.get_meta(BANDS_META, [])
	dark.seconds = maxf(seconds, 0.1)
	dark.board = board_of(arena)
	var text := Strings.world(ORDER_KEY)
	var first := text.find(" ")
	dark.line = text.substr(0, (first if first > 0 else text.length()) + ORDER_CUT)
	for slit in root.find_children("SpireSlit*", "MeshInstance3D", false, false):
		(slit as MeshInstance3D).visible = false
	# The source dies first: the core's own amber lamps and screens out.
	var core := arena.find_child(CORE_KIT, true, false)
	if core != null:
		for light in core.find_children("*", "Light3D", true, false):
			(light as Light3D).visible = false
		for node in core.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			for surface in mesh.get_surface_override_material_count():
				var material := mesh.get_active_material(surface) as BaseMaterial3D
				if material != null and material.emission_enabled:
					var off := material.duplicate() as BaseMaterial3D
					off.emission_enabled = false
					mesh.set_surface_override_material(surface, off)
	root.add_child(dark)
	return dark


## The window material of `band` in `style` (0 warm, 1 cold, 2 dim): made once.
static func _windows_of(band: int, style: int) -> StandardMaterial3D:
	var key := Vector2i(band, style)
	if _windows.has(key) and is_instance_valid(_windows[key]):
		# Lit again: a roof before went dark (go_dark).
		(_windows[key] as StandardMaterial3D).emission_energy_multiplier = 1.0
		return _windows[key]
	var lit: Color = [WINDOW_WARM, WINDOW_COLD, WINDOW_DIM][style]
	var share: float = [0.4, 0.35, 0.2][style]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([band, style, &"windows"])
	var albedo := Image.create(WINDOW_PX, WINDOW_PX, false, Image.FORMAT_RGB8)
	var glow := Image.create(WINDOW_PX, WINDOW_PX, false, Image.FORMAT_RGB8)
	albedo.fill(WALL_DARK)
	glow.fill(Color.BLACK)
	@warning_ignore("integer_division")
	var cells := WINDOW_PX / WINDOW_CELL
	for cx in cells:
		for cy in cells:
			var on := rng.randf() < share
			var colour := lit if on else WALL_DARK.lightened(0.08)
			for px in range(2, WINDOW_CELL - 1):
				for py in range(2, WINDOW_CELL - 2):
					albedo.set_pixel(cx * WINDOW_CELL + px, cy * WINDOW_CELL + py, colour)
					if on:
						glow.set_pixel(cx * WINDOW_CELL + px, cy * WINDOW_CELL + py, lit)
	# Their mips made: the towers are far, and with none they drew white.
	albedo.generate_mipmaps()
	glow.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(albedo)
	material.emission_enabled = true
	material.emission = Color.WHITE
	material.emission_texture = ImageTexture.create_from_image(glow)
	# Its windows alone glow: the colour times the picture (ADD lit it all white).
	material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission_energy_multiplier = 1.0
	material.roughness = 0.9
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * WINDOW_SCALE
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_windows[key] = material
	return material


static func _material(colour: Color, roughness: float, unshaded: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.roughness = roughness
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func _box(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node


## §8ф.4: the fall's dark - the bands' windows out one after another, the
## board's last line typed and cut, then dark.
class Darken extends Node:
	var bands: Array = []
	var seconds: float = 3.0
	var board: LedBoard
	var line: String = ""
	var _age: float = 0.0
	var _typed: int = -1

	## True once every band is out and the board dark.
	func is_done() -> bool:
		return _age >= seconds + DARK_FADE

	func _process(delta: float) -> void:
		_age += delta
		var step := seconds / float(maxi(bands.size(), 1))
		for index in bands.size():
			var share := clampf((_age - step * float(index)) / DARK_FADE, 0.0, 1.0)
			for material: StandardMaterial3D in bands[index]:
				material.emission_energy_multiplier = 1.0 - share
		if board == null or not is_instance_valid(board):
			return
		var signs := mini(int(_age * ORDER_SIGNS), line.length())
		if signs != _typed and _age < seconds:
			_typed = signs
			board.show_still(line.substr(0, signs) if signs > 0 else " ")
			# §8ф.9: its letters are small on the board - the same broken line a caption over the
			# room for the fall's seconds.
			if signs > 0:
				Events.caption_requested_for.emit(line.substr(0, signs), Events.CAPTION_INFO, maxf(seconds - _age, 0.0) + CAPTION_TAIL)
		elif _age >= seconds and board.visible:
			board.visible = false


## A node swaying about its yaw and tilting: a searchlight.
class Sweep extends Node3D:
	var amplitude: float = 0.3
	var speed: float = 0.15
	var phase: float = 0.0
	var tilt: float = 0.0
	var _age: float = 0.0

	func _process(delta: float) -> void:
		_age += delta
		rotation.y = sin(_age * speed * TAU + phase) * amplitude
		rotation.z = tilt * cos(_age * speed * TAU * 0.7 + phase)
