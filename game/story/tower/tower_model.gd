## The house of the show between the tiers in its viewport: flat unlit pictures on one plane before a real camera,
## their order by render_priority (no depth between them), the sky behind them over the whole screen.
extends SubViewport

const HOUSE := preload("res://story/tower/tower_house.gd")
const PLACE := preload("res://story/tower/tower_place.gd")
const EYE := preload("res://story/tower/tower_eye.gd")
const WAY := preload("res://story/tower/tower_way.gd")
const PICTURE := preload("res://story/tower/tower_picture.gdshader")
const LIGHT := preload("res://story/tower/tower_light.gdshader")
const TIER := preload("res://story/tower/tower_tier.gdshader")
const WALL := preload("res://story/tower/tower_wall.gdshader")
const SKY := preload("res://story/tower/tower_sky.gdshader")
const TRAIL := preload("res://story/tower/tower_trail.gdshader")
const SPOT := preload("res://story/tower/tower_spot.gdshader")

const FIRST_ORDER := -20
## The earth goes on down in one dark tone past its picture, this wide (metres).
const EARTH := Color(0.0235, 0.0275, 0.0392)
const EARTH_SIZE := Vector2(400.0, 60.0)
## The seconds of the show: the walls thin out before him, the haze goes, the light he leaves goes out, the static
## eats the next wall, that tier's lights are due, his light climbs and then goes in.
const OPEN := Vector2(1.75, 2.75)
const OUTSIDE := Vector2(1.3, 2.7)
const LEAVE := Vector2(2.6, 3.25)
const EAT := Vector2(3.3, 4.15)
const LIGHTS_AT := 3.75
const CLIMB := Vector2(2.6, 3.7)
const COME_IN := Vector2(3.7, 4.35)
const CALM := Vector2(4.4, 5.4)
## The open air instead of a wall: the sky's static on and off, the city's light.
const SKY_STATIC := Vector4(3.35, 3.55, 3.85, 4.25)
const SKY_LIGHT := Vector2(3.75, 4.7)
const SKY_STATIC_ALPHA := 0.24
## A block of the wall, metres, and how the blocks give way: by their distance from the stair, by clumps, alone.
const BLOCK := 0.3
## A wall this near a whole number of blocks is that number of them.
const EVEN := 0.01
const TURNS := Vector3(0.62, 0.25, 0.13)
const CLUMP := Vector2(5.0, 3.0)
const EAT_PAST := 1.16
const STATIC_HZ := 20.0
const GRAIN_ALPHA := 0.74
const LINE_ALPHA := 0.85
## The windows from the street: their light, how much they breathe, the light of those always lit, of his stair and
## of the stair under him; how much of it is left as the walls open.
const WINDOWS := 0.93
const BREATH := 0.07
const BREATH_HZ := 9.0
const ALWAYS_LIT := 0.8
const STAIRS_UNDER := 0.5
const WINDOWS_FALL := 0.6
const STAIRS_FALL := 0.4
## His light: over the stairs' floor, over the line's; where it waits, how far in it comes (metres).
const LINE_UP := 0.16
const SPOT_UP := 0.18
const WAITS_AT := -5.5
const COMES_TO := -2.6
const LINE_PX := 1.3
const LINE_LEAST := 0.05
const TAIL := 3.2
const SPOT_REACH := Vector3(3.6, 1.3, 0.34)
## Its reach grows by this share as it comes in; half its quad holds the widest.
const SPOT_GROWS := 0.25
const SPOT_SIZE := SPOT_REACH.x * (1.0 + SPOT_GROWS)
## The searchlights' feet (metres), their lean, the seconds of a sway, their light.
const BEAMS: Array[Vector2] = [Vector2(-24.0, -2.0), Vector2(26.0, -2.0), Vector2(3.2, 33.0), Vector2(-3.2, 33.0)]
const BEAM_WAYS: Array[Vector3] = [
	Vector3(0.35, 23.0, 0.13), Vector3(-0.28, 31.0, 0.13), Vector3(0.22, 17.0, 0.24), Vector3(-0.26, 21.0, 0.24),
]
const BEAM_SWAY := 0.12
const CITY_BEHIND := 260.0

var eye := EYE.new()

var _house: HOUSE
var _from: PLACE
var _to: PLACE
var _textures: Dictionary[StringName, Texture2D] = {}
var _camera := Camera3D.new()
var _order: int = FIRST_ORDER
var _sky: ShaderMaterial
var _earth: Array[ShaderMaterial] = []
var _roof: ShaderMaterial
## The windows' and the stair's pictures from the street and each one's light.
var _windows: Dictionary[ShaderMaterial, float] = {}
var _stairs: Dictionary[ShaderMaterial, float] = {}
## The storeys up to the one he leaves, bottom up; the next one, its wall.
var _cut: Array[ShaderMaterial] = []
var _place_of: Dictionary[ShaderMaterial, PLACE] = {}
var _next: ShaderMaterial
var _wall: ShaderMaterial
## The line of the storeys under him, his own, its bright end; his light.
var _under: ShaderMaterial
var _line: ShaderMaterial
var _tail: ShaderMaterial
var _spot: ShaderMaterial
var _spot_quad: MeshInstance3D
var _way: PackedVector2Array
var _under_line: PackedVector2Array


func _init() -> void:
	name = "Model"
	own_world_3d = true
	# The numbers as they are: no turn to sRGB on the way out (the shaders mix sRGB numbers).
	use_hdr_2d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_camera.environment = air
	_camera.current = true
	add_child(_camera)


## The pictures (names of the house's layers) the way `from` -> `to` shows.
static func pictures(places: Array[PLACE], from: PLACE, to: PLACE) -> Array[StringName]:
	var out: Array[StringName] = [&"city", &"ground", &"facade", &"stairs", from.windows]
	for place: PLACE in places.slice(0, from.index + 1):
		out.append(place.dark)
		if place == from or place.keep > 0.0:
			out.append(place.lit)
		if place != from and place.keep > 0.0:
			out.append(place.windows)
	if not to.open_air:
		out.append(to.dark)
	out.append(to.lit)
	return out


## Lays the pictures of the way `from` -> `to`, back to front.
func build(house: HOUSE, places: Array[PLACE], from: PLACE, to: PLACE, textures: Dictionary[StringName, Texture2D]) -> void:
	_house = house
	_from = from
	_to = to
	_textures = textures
	eye.up = house.up
	_sky = _lay(SKY, Rect2(-1.0, -1.0, 2.0, 2.0))
	_sky.set_shader_parameter(&"city", textures.get(&"city"))
	var ground := house.layers[&"ground"].area
	_earth = [
		_picture(&"ground", PICTURE), _lay(PICTURE, Rect2(-EARTH_SIZE.x * 0.5, ground.position.y - EARTH_SIZE.y, EARTH_SIZE.x, EARTH_SIZE.y)),
	]
	_earth[1].set_shader_parameter(&"tint", Vector3(EARTH.r, EARTH.g, EARTH.b))
	_picture(&"facade", PICTURE)
	if to.open_air:
		_roof = _picture(to.lit, PICTURE)
	var under: Array[PLACE] = places.slice(0, from.index + 1)
	_windows[_picture(from.windows, LIGHT)] = 1.0
	for place: PLACE in under:
		if place != from and place.keep > 0.0:
			_windows[_picture(place.windows, LIGHT)] = ALWAYS_LIT
	for place: PLACE in under:
		_stairs[_slice(&"stairs", LIGHT, place.stairs)] = 1.0 if place == from else STAIRS_UNDER
	for place: PLACE in under:
		_cut.append(_storey(place))
	if not to.open_air:
		_next = _storey(to)
		_wall = _closed_wall(to)
	_lay_way(under)


## The show at its second `t`: `screen` - the canvas it is seen on (px), `strength` - the static's (0 none),
## `steady` - no light flickers.
func show_at(t: float, screen: Vector2, strength: float, steady: bool) -> void:
	eye.screen = screen
	eye.look(_from, _to, t)
	_camera.position = Vector3(eye.x, eye.height * _house.up, eye.away)
	_camera.rotation.x = eye.tilt
	_camera.fov = eye.field_of_view()
	var open := smoothstep(OPEN.x, OPEN.y, t)
	_show_sky(t, strength)
	_show_street_side(t, open, steady)
	_show_cut(t, open)
	if _next != null:
		_show_next(t, strength, steady)
	_show_way(t, open)


static func share(span: Vector2, t: float) -> float:
	return clampf(inverse_lerp(span.x, span.y, t), 0.0, 1.0)


## How much he is still on the street at `t`, 1..0.
static func outside(t: float) -> float:
	return 1.0 - smoothstep(OUTSIDE.x, OUTSIDE.y, t)


## How far the open air of `to` has lit up at `t`, 0..1; none behind walls.
static func sky_light(to: PLACE, t: float) -> float:
	return smoothstep(SKY_LIGHT.x, SKY_LIGHT.y, t) if to.open_air else 0.0


## How much of the static is on before `to` at `t`, 0..1: in its wall, or in the sky where there is none.
static func static_level(to: PLACE, t: float) -> float:
	if to.open_air:
		return minf(smoothstep(SKY_STATIC.x, SKY_STATIC.y, t), 1.0 - smoothstep(SKY_STATIC.z, SKY_STATIC.w, t))
	return sin(PI * share(EAT, t))


## The share of the stair his light has climbed at `t`.
static func way_done(t: float) -> float:
	var climbed := share(CLIMB, t)
	return lerpf(climbed, smoothstep(0.0, 1.0, climbed), 0.45)


func _show_sky(t: float, strength: float) -> void:
	var out := outside(t)
	var light := sky_light(_to, t)
	if _roof != null:
		_roof.set_shader_parameter(&"amount", light)
	var area := _house.layers[&"city"].area
	var seen := eye.screen
	var scale := EYE.FOCUS / (eye.away + CITY_BEHIND)
	# The horizon goes down as he looks up and, a little, as he rises.
	var horizon := seen.y * 0.5 + EYE.FOCUS * tan(eye.tilt) + maxf(eye.height, 0.0) * _house.up * scale * 0.55
	_sky.set_shader_parameter(&"canvas_size", seen)
	_sky.set_shader_parameter(&"city_at", Vector4(
		seen.x * 0.5 + (area.position.x - eye.x) * scale, horizon - area.end.y * scale, area.size.x * scale, area.size.y * scale
	))
	_sky.set_shader_parameter(&"haze", 0.16 + 0.26 * out - 0.08 * light)
	_sky.set_shader_parameter(&"night", 0.26 - 0.2 * light - 0.16 * out)
	var middle := eye.at(Vector2(0.0, 30.0))
	_sky.set_shader_parameter(&"glow_at", Vector3(middle.x, middle.y, maxf(420.0, 30.0 * middle.z)))
	_sky.set_shader_parameter(&"glow", Vector2(0.15 + 0.27 * out + 0.05 * light, 0.07 + 0.15 * out))
	var broken := static_level(_to, t) if _to.open_air else 0.0
	_sky.set_shader_parameter(&"static_alpha", broken * SKY_STATIC_ALPHA * strength)
	_sky.set_shader_parameter(&"tick", floorf(t * STATIC_HZ))
	var beams := PackedVector4Array()
	var sizes := PackedVector2Array()
	for at in BEAMS.size():
		var foot := eye.at(BEAMS[at])
		var way := BEAM_WAYS[at]
		beams.append(Vector4(
			foot.x, foot.y, -PI * 0.5 + way.x + sin(t / way.y * 13.8 + at * 2.0) * BEAM_SWAY, way.z * (0.5 + 0.6 * light)
		))
		sizes.append(Vector2(46.0 * minf(foot.z, 22.0) + 300.0, maxf(2.0, 0.15 * foot.z)))
	_sky.set_shader_parameter(&"beams", beams)
	_sky.set_shader_parameter(&"beam_sizes", sizes)


## What is seen of the inside from the street: the windows of the place he is at, his own light up the stair.
func _show_street_side(t: float, open: float, steady: bool) -> void:
	for material in _earth:
		material.set_shader_parameter(&"amount", smoothstep(0.0, 0.6, open))
	var closed := 1.0 if open < 1.0 else 0.0
	var breath := WINDOWS + (0.0 if steady else BREATH * sin(t * BREATH_HZ))
	for material: ShaderMaterial in _windows:
		var light := _windows[material]
		material.set_shader_parameter(&"amount", closed * (breath if light >= 1.0 else light) * (1.0 - open * WINDOWS_FALL))
	for material: ShaderMaterial in _stairs:
		material.set_shader_parameter(&"amount", closed * _stairs[material] * (1.0 - open * STAIRS_FALL))


## The storeys up to the one he leaves: the wall thins out from the stairwell, then their light goes.
func _show_cut(t: float, open: float) -> void:
	var left := share(LEAVE, t)
	var middle := (_from.storey.floor_at + _from.storey.ceiling) * 0.5 - 3.0
	for material in _cut:
		var place := _place_of[material]
		var light := 1.0 - (1.0 - place.keep) * (left * left if place == _from else 1.0)
		material.set_shader_parameter(&"whole", light)
		material.set_shader_parameter(&"amount", 1.0 if open > 0.0 else 0.0)
		material.set_shader_parameter(&"melt_at", Vector2(-7.9, middle * _house.up))
		material.set_shader_parameter(&"melt_reach", 4.0 + 46.0 * open * open + 8.0 * open)
		material.set_shader_parameter(&"melt_edge", 0.35 + 0.5 * open)
		material.set_shader_parameter(&"melt", Vector3(minf(1.0, open * 3.0), minf(1.0, open * 2.4), smoothstep(0.7, 1.0, open)))


## The storey he comes to: its wall eaten, its lights on.
func _show_next(t: float, strength: float, steady: bool) -> void:
	var eaten := share(EAT, t)
	var since := maxf(t - LIGHTS_AT, 0.0)
	_next.set_shader_parameter(&"amount", 1.0 if eaten > 0.0 else 0.0)
	_next.set_shader_parameter(&"levels", _to.light_levels(since, steady))
	_next.set_shader_parameter(&"whole", _to.whole_level(since))
	var px := eye.metres_of_px()
	_wall.set_shader_parameter(&"amount", 1.0 if eaten > 0.0 and eaten < 1.0 else 0.0)
	_wall.set_shader_parameter(&"front", eaten * EAT_PAST)
	_wall.set_shader_parameter(&"fade", smoothstep(0.0, 1.0, eaten))
	_wall.set_shader_parameter(&"strength", strength)
	_wall.set_shader_parameter(&"block_px", Vector2(BLOCK, BLOCK * _house.up) / px)
	_wall.set_shader_parameter(&"rows", eye.screen.y)
	_wall.set_shader_parameter(&"tick", floorf(t * STATIC_HZ))


func _show_way(t: float, open: float) -> void:
	var width := maxf(LINE_LEAST, LINE_PX * eye.metres_of_px())
	_stroke(_under, _under_line, width, 0.4 * open)
	var climbed := share(CLIMB, t)
	if climbed <= 0.0:
		_stroke(_line, PackedVector2Array(), width, 0.0)
		_stroke(_tail, PackedVector2Array(), width, 0.0)
		_place_spot(Vector2(WAITS_AT, _from.storey.floor_at), open, 0.8)
		return
	var line := WAY.up_to(_way, way_done(t))
	var came := 1.0 - pow(1.0 - share(COME_IN, t), 2.0)
	if climbed >= 1.0:
		var door := Vector2(_way[-1].x, _to.storey.floor_at)
		line.append(door)
		line.append(Vector2(lerpf(door.x, COMES_TO, came), door.y))
	var calm := 1.0 - 0.35 * smoothstep(CALM.x, CALM.y, t)
	_stroke(_line, line, width, 0.8)
	_stroke(_tail, WAY.tail(line, TAIL), width * 1.5, 0.55 * calm)
	_place_spot(line[-1], calm, 1.0 if climbed < 1.0 else 1.0 + SPOT_GROWS * came)


func _stroke(material: ShaderMaterial, line: PackedVector2Array, width: float, amount: float) -> void:
	var points := PackedVector2Array()
	for point in line:
		points.append(Vector2(point.x, (point.y + LINE_UP) * _house.up))
	if not points.is_empty():
		material.set_shader_parameter(&"points", points)
	material.set_shader_parameter(&"count", points.size())
	material.set_shader_parameter(&"width", width)
	material.set_shader_parameter(&"amount", amount)


func _place_spot(at: Vector2, amount: float, grown: float) -> void:
	_spot_quad.position = Vector3(at.x, (at.y + SPOT_UP) * _house.up, 0.0)
	_spot.set_shader_parameter(&"reach", Vector3(SPOT_REACH.x * grown, SPOT_REACH.y * grown, SPOT_REACH.z))
	_spot.set_shader_parameter(&"amount", amount)


func _lay_way(under: Array[PLACE]) -> void:
	for place: PLACE in under:
		if place != _from:
			_under_line.append_array(WAY.flights(_house, place.storey).slice(1))
	_way = WAY.flights(_house, _from.storey)
	var low := under[0].storey.floor_at - 1.0
	var shaft := Rect2(_house.shaft.x - 1.0, low, COMES_TO - _house.shaft.x + 2.0, _to.storey.floor_at + 2.0 - low)
	_under = _lay(TRAIL, shaft)
	_line = _lay(TRAIL, shaft)
	_tail = _lay(TRAIL, shaft)
	for material: ShaderMaterial in [_under, _line, _tail]:
		material.set_shader_parameter(&"tint", _numbers(Palette.HERO))
	# Its own size, whatever the house's height of a metre: a round spot on the plane.
	_spot = _lay(SPOT, Rect2(-SPOT_SIZE, -SPOT_SIZE / _house.up, SPOT_SIZE * 2.0, SPOT_SIZE * 2.0 / _house.up))
	_spot_quad = get_child(-1) as MeshInstance3D
	_spot.set_shader_parameter(&"half_size", SPOT_SIZE)
	_spot.set_shader_parameter(&"tint", _numbers(Palette.HERO))


## The next quad over all laid before it, `area` metres of the house, in a material of its own.
func _lay(shader: Shader, area: Rect2) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = _order
	_order += 1
	var mesh := QuadMesh.new()
	mesh.size = Vector2(area.size.x, area.size.y * _house.up)
	var quad := MeshInstance3D.new()
	quad.name = "Layer-%d" % get_child_count()
	quad.mesh = mesh
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Never culled: the sky's quad is drawn over the screen wherever it stands.
	quad.ignore_occlusion_culling = true
	quad.extra_cull_margin = EARTH_SIZE.x
	var middle := area.get_center()
	quad.position = Vector3(middle.x, middle.y * _house.up, 0.0)
	add_child(quad)
	return material


func _picture(layer: StringName, shader: Shader) -> ShaderMaterial:
	var material := _lay(shader, _house.layers[layer].area)
	material.set_shader_parameter(&"picture", _textures.get(layer))
	return material


## The picture's band from `span.x` to `span.y` metres up.
func _slice(layer: StringName, shader: Shader, span: Vector2) -> ShaderMaterial:
	var area := _house.layers[layer].area
	var band := Rect2(area.position.x, span.x, area.size.x, span.y - span.x)
	var material := _lay(shader, band)
	material.set_shader_parameter(&"picture", _textures.get(layer))
	material.set_shader_parameter(&"part", _part(area, band))
	return material


func _storey(place: PLACE) -> ShaderMaterial:
	var material := _lay(TIER, _house.layers[place.dark].area)
	material.set_shader_parameter(&"dark", _textures.get(place.dark))
	material.set_shader_parameter(&"lit", _textures.get(place.lit))
	var pieces := PackedVector4Array()
	for light in place.lights:
		pieces.append(light.part)
	if not pieces.is_empty():
		material.set_shader_parameter(&"pieces", pieces)
	material.set_shader_parameter(&"count", pieces.size() if place == _to else 0)
	material.set_shader_parameter(&"soft", place.soft)
	_place_of[material] = place
	return material


## The closed wall of `place` as the house's front shows it, in blocks that give way in their turn.
func _closed_wall(place: PLACE) -> ShaderMaterial:
	var storey := place.storey
	var high := storey.ceiling - storey.floor_at + _house.slab
	var wall := Vector2(storey.half * 2.0, high) / BLOCK
	# Whole blocks of the static: the last row always hangs below the wall, which itself ends where it ends.
	var blocks := Vector2(ceilf(wall.x - EVEN), floorf(wall.y + EVEN) + 1.0)
	var area := Rect2(-storey.half, storey.ceiling - blocks.y * BLOCK, blocks.x * BLOCK, blocks.y * BLOCK)
	var material := _lay(WALL, area)
	material.set_shader_parameter(&"wall", _textures.get(&"facade"))
	material.set_shader_parameter(&"part", _part(_house.layers[&"facade"].area, area))
	material.set_shader_parameter(&"turns", _turns(Vector2i(blocks), storey.half, place.index))
	material.set_shader_parameter(&"blocks", blocks)
	material.set_shader_parameter(&"wall_blocks", wall)
	material.set_shader_parameter(&"grain_alpha", GRAIN_ALPHA)
	material.set_shader_parameter(&"line_alpha", LINE_ALPHA)
	material.set_shader_parameter(&"white", _numbers(Palette.GLITCH))
	return material


## When each block of the wall gives way (0..1): the nearer to the stair the sooner, in clumps, no two alike.
func _turns(blocks: Vector2i, half: float, seed_at: int) -> ImageTexture:
	var stair := (_house.shaft.x + _house.shaft.y) * 0.5
	var image := Image.create_empty(blocks.x, blocks.y, false, Image.FORMAT_RF)
	for x in blocks.x:
		var far := absf((x + 0.5) * BLOCK - half - stair) / (half - stair)
		for y in blocks.y:
			var clump := PLACE.chance(floorf(x / CLUMP.x), floorf(y / CLUMP.y) + seed_at * 17)
			var turn := far * TURNS.x + clump * TURNS.y + PLACE.chance(x, y + seed_at * 31) * TURNS.z
			image.set_pixel(x, y, Color(clampf(turn, 0.0, 1.0), 0.0, 0.0))
	return ImageTexture.create_from_image(image)


## `area` as a part of the picture lying on `whole`: left, top, right, bottom.
static func _part(whole: Rect2, area: Rect2) -> Vector4:
	return Vector4(
		(area.position.x - whole.position.x) / whole.size.x, (whole.end.y - area.end.y) / whole.size.y,
		(area.end.x - whole.position.x) / whole.size.x, (whole.end.y - area.position.y) / whole.size.y
	)


## A colour's own numbers: a Color given to a shader is no picture's.
static func _numbers(colour: Color) -> Vector3:
	return Vector3(colour.r, colour.g, colour.b)
