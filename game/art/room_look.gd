## The look of a room of the run in the style of the art bible (D-037; the
## measure is the gutted communal flat of the art scene, art_test/art_flat.gd):
## a floor of worn tiles, walls in two tones (dark oil paint below, whitewash
## above), the dark cut of their tops, cold neon tubes on the far wall.
##
## It dresses an Arena that is already built and changes only what is drawn:
## the bodies, their shapes and layers, the doors, the shaft and the routes of
## the room stay exactly as Arena made them. dress() is the last line of
## Arena.build(). Without the art (a clone without Git LFS: the texture of the
## wall is only a pointer and does not load) the room keeps its grey look.
class_name RoomLook
extends RefCounted

## The picture the walls are painted with (a copy of
## assets/props/tier1_workers/_decals/wall_corridor_1.png, lightened by a gamma
## of 0.7: in the cold tint its tone is 0.43, lighter than every character, Q-5).
const WALL_TEXTURE_PATH := "res://art/textures/wall_corridor.png"
## Everything dress() adds hangs under a node of this name in the room's geometry.
const LOOK_NAME := "Look"
## The wall texture covers this many metres: its two tones split at 1.7 m.
const WALL_TILE := 3.0
## Tiles of the floor and how many of them one texture holds.
const TILE := 0.6
const TILES_PER_TEXTURE := 8
const TILE_TEXTURE_PIXELS := 1024
## In the cold tint the tiles are about 0.45 in tone: lighter than every
## character (art bible, section 2.3; rules §10.8; Q-5).
const COLOR_TILE := Color(0.53, 0.56, 0.62)
const COLOR_GROUT := Color(0.36, 0.38, 0.42)
const COLOR_BROKEN_TILE := Color(0.42, 0.43, 0.46)
## The near (south) wall is a low curb. Lighter than every character, as the
## floor and the walls are (art bible, section 2.3; rules §10.8).
const COLOR_CURB := Color(0.42, 0.45, 0.52)
## The tint the pictures of the floor and the walls are laid in: cold grey-blue,
## the tone of the world (rules §10.8).
const COLOR_COLD_TINT := Color(0.86, 0.9, 1.0)
## The cut of the tops of the walls: dark, as in the concept; whitewash there
## would draw a light frame round the room.
const COLOR_CUT := Color(0.06, 0.065, 0.08)
const CUT_HEIGHT := 0.03
## Cold white of the lamps: a light, not a signal (art bible, section 2).
const COLOR_COLD := Color(0.82, 0.9, 1.0)
## A neon tube on the far wall every this many metres, at this height, of this length.
const TUBE_EVERY := 8.0
const TUBE_HEIGHT := 2.55
const TUBE_LENGTH := 1.4
const TUBE_RADIUS := 0.025
## Its light: strength, reach, how far in front of the wall. Only the first
## SHADOWED_TUBES cast shadows: the shadows of the lamps are what costs most
## (the measure of the art scene).
const TUBE_ENERGY := 2.2
const TUBE_REACH := 10.0
const TUBE_LIGHT_OUT := 0.7
const SHADOWED_TUBES := 2
## A wall inside the room this long at least gets tubes of its own; none this
## near the hero's way in.
const WALL_TUBE_MIN := 3.5
const TUBE_CLEAR_OF_SPAWN := 4.0
## The seed of the floor's tiles: the same floor in every room and every run.
const FLOOR_SEED := 1952
## The light of the gutted flat (add_lighting()).
const COLOR_BACKGROUND := Color(0.015, 0.018, 0.025)
const COLOR_AMBIENT := Color(0.17, 0.2, 0.26)
const AMBIENT_ENERGY := 0.4
const COLOR_FOG := Color(0.12, 0.14, 0.19)
const FOG_DENSITY := 0.02
const COLOR_MOON := Color(0.6, 0.7, 0.95)
const MOON_ENERGY := 0.25

## False: dress() leaves every room grey (tests of the grey look).
static var enabled: bool = true
static var _wall_texture: Texture2D = null
static var _checked: bool = false
static var _floor_material: StandardMaterial3D = null
static var _calm_floor_material: StandardMaterial3D
static var _wall_material: StandardMaterial3D = null


## True when the art of the rooms is there to be shown: the texture of the
## wall loads (in a clone without Git LFS it is a pointer, and does not).
static func available() -> bool:
	if not enabled:
		return false
	if not _checked:
		_checked = true
		if ResourceLoader.exists(WALL_TEXTURE_PATH):
			_wall_texture = load(WALL_TEXTURE_PATH) as Texture2D
	return _wall_texture != null


## The environment and the moonlight of the gutted flat as children of
## `parent`; false, and nothing added, without the art (Stage then lights the
## grey room). Dark and cold, fog, glow for the neon, ambient occlusion in the
## corners and reflections on the wet tiles.
static func add_lighting(parent: Node) -> bool:
	if not available():
		return false
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = COLOR_BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = COLOR_AMBIENT
	environment.ambient_light_energy = AMBIENT_ENERGY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.8
	environment.glow_hdr_threshold = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = COLOR_FOG
	environment.fog_density = FOG_DENSITY
	# The void round the room stays black: no fog on the background.
	environment.fog_sky_affect = 0.0
	environment.ssao_enabled = true
	environment.ssao_intensity = 2.5
	environment.ssr_enabled = true
	environment.ssr_max_steps = 48
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	parent.add_child(world)
	var moon := DirectionalLight3D.new()
	moon.name = "KeyLight"
	moon.rotation_degrees = Vector3(-58.0, 60.0, 0.0)
	moon.light_color = COLOR_MOON
	moon.light_energy = MOON_ENERGY
	moon.shadow_enabled = true
	moon.shadow_bias = 0.08
	moon.shadow_normal_bias = 3.0
	parent.add_child(moon)
	return true


## Dresses `arena` (built a moment ago). Nothing happens without the art.
static func dress(arena: Arena) -> void:
	if not available():
		return
	var geometry := arena.get_node_or_null(^"Geometry") as Node3D
	if geometry == null:
		return
	var look := Node3D.new()
	look.name = LOOK_NAME
	geometry.add_child(look)
	var layout := arena.layout
	_paint(geometry, &"Floor", _floor(layout.calm_floor))
	for wall: StringName in [&"WallNorth", &"WallWest", &"WallEast"]:
		_paint(geometry, wall, _wall())
		_cut(look, geometry.get_node_or_null(NodePath(String(wall))) as Node3D)
	var curb := StandardMaterial3D.new()
	curb.albedo_color = COLOR_CURB
	curb.roughness = 0.6
	_paint(geometry, &"WallSouth", curb)
	# The two plain lamps of the grey room give way to the neon tubes.
	for accent: StringName in [&"AccentWest", &"AccentEast"]:
		var lamp := geometry.get_node_or_null(NodePath(String(accent)))
		if lamp != null:
			lamp.queue_free()
	if layout.neon:
		_tubes(look, layout)
	_wall_tubes(look, layout)
	ObstacleLook.dress(layout, geometry, look)
	PlaceLook.dress(layout, look)
	ShaftLook.dress(layout, geometry, look)
	var doors := arena.get_doors()
	for index in doors.size():
		DoorLook.dress(doors[index], index)


## The material of the mesh of the block `block_name` of the room's geometry.
static func _paint(geometry: Node3D, block_name: StringName, material: Material) -> void:
	var block := geometry.get_node_or_null(NodePath(String(block_name)))
	if block == null:
		return
	for node in block.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).material_override = material


## A thin dark slab on the top of `wall`, the cut of the masonry.
static func _cut(look: Node3D, wall: Node3D) -> void:
	if wall == null:
		return
	var collision := wall.find_children("*", "CollisionShape3D", false, false)
	if collision.is_empty():
		return
	var size: Vector3 = ((collision[0] as CollisionShape3D).shape as BoxShape3D).size
	var cap := MeshInstance3D.new()
	cap.name = "%sCut" % wall.name
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size.x, CUT_HEIGHT, size.z)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = COLOR_CUT
	dark.roughness = 0.9
	mesh.material = dark
	cap.mesh = mesh
	cap.position = wall.position + Vector3(0.0, size.y * 0.5 + CUT_HEIGHT * 0.5, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	look.add_child(cap)


## Neon tubes along the far (north) wall, each with a cold light in front of it.
static func _tubes(look: Node3D, layout: RoomLayout) -> void:
	var half := layout.size * 0.5
	var count := maxi(roundi(layout.size.x / TUBE_EVERY), 2)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(COLOR_COLD.r * 2.2, COLOR_COLD.g * 2.2, COLOR_COLD.b * 2.2)
	var mesh := CylinderMesh.new()
	mesh.top_radius = TUBE_RADIUS
	mesh.bottom_radius = TUBE_RADIUS
	mesh.height = TUBE_LENGTH
	mesh.material = glow
	for index in count:
		var x := -half.x + layout.size.x * (float(index) + 0.5) / count
		var at := Vector3(x, TUBE_HEIGHT, -half.y + 0.08)
		if _near_a_door(layout, x):
			# Not over a door: its sign hangs there.
			at.x += TUBE_LENGTH * 1.5
		var tube := MeshInstance3D.new()
		tube.name = "NeonTube%d" % index
		tube.mesh = mesh
		tube.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		tube.position = at
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		look.add_child(tube)
		var light := OmniLight3D.new()
		light.name = "NeonLight%d" % index
		light.position = at + Vector3(0.0, -0.1, TUBE_LIGHT_OUT)
		light.light_color = COLOR_COLD
		light.light_energy = TUBE_ENERGY
		light.omni_range = TUBE_REACH
		# Less: a full highlight on the wet floor is a white blot that outshines the hero.
		light.light_specular = 0.2
		light.shadow_enabled = index < SHADOWED_TUBES
		light.shadow_bias = 0.15
		look.add_child(light)


## Neon tubes on the walls inside the room (the corridor's, kind
## CorridorTemplate.WALL): about every TUBE_EVERY along the face of each that
## looks into the room, none by a way in, each with its light. Without them the
## corridor of 30 m had no lamp (the lead, after 89cdedc).
static func _wall_tubes(look: Node3D, layout: RoomLayout) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(COLOR_COLD.r * 2.2, COLOR_COLD.g * 2.2, COLOR_COLD.b * 2.2)
	var mesh := CylinderMesh.new()
	mesh.top_radius = TUBE_RADIUS
	mesh.bottom_radius = TUBE_RADIUS
	mesh.height = TUBE_LENGTH
	mesh.material = glow
	var index := 0
	for obstacle in layout.obstacles.size():
		if layout.obstacle_kind(obstacle) != CorridorTemplate.WALL:
			continue
		var rect := layout.obstacles[obstacle]
		var along_z := rect.size.y >= rect.size.x
		var length := rect.size.y if along_z else rect.size.x
		if length < WALL_TUBE_MIN:
			continue
		for side: float in [-1.0, 1.0]:
			# The face on this side and the way out of it.
			var normal := Vector2(side, 0.0) if along_z else Vector2(0.0, side)
			var face := rect.get_center() + normal * (rect.size.x if along_z else rect.size.y) * 0.5
			if not layout.is_free(face + normal * 1.0, 0.3):
				continue
			var count := maxi(1, roundi(length / TUBE_EVERY))
			for i in count:
				var offset := -length * 0.5 + length * (float(i) + 0.5) / count
				offset = _clear_of_ways(layout, face, normal, offset, length)
				# Not right over the hero's way in: a glare under him (the lead, after 7da7ea0).
				var tangent_at := Vector2(0.0, 1.0) if along_z else Vector2(1.0, 0.0)
				if not is_nan(offset) and (face + tangent_at * offset).distance_to(layout.player_spawn) < TUBE_CLEAR_OF_SPAWN:
					continue
				if is_nan(offset):
					continue
				var tangent := Vector2(0.0, 1.0) if along_z else Vector2(1.0, 0.0)
				var at2 := face + tangent * offset + normal * 0.08
				var at := Vector3(at2.x, TUBE_HEIGHT, at2.y)
				var tube := MeshInstance3D.new()
				tube.name = "WallTube%d" % index
				tube.mesh = mesh
				# Lying along the wall.
				tube.rotation_degrees = Vector3(90.0, 0.0, 0.0) if along_z else Vector3(0.0, 0.0, 90.0)
				tube.position = at
				tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				look.add_child(tube)
				var light := OmniLight3D.new()
				light.name = "WallTubeLight%d" % index
				light.position = at + Vector3(normal.x, -0.1, normal.y) * TUBE_LIGHT_OUT
				light.light_color = COLOR_COLD
				light.light_energy = TUBE_ENERGY
				light.omni_range = TUBE_REACH
				light.light_specular = 0.2
				light.shadow_enabled = false
				look.add_child(light)
				index += 1


## `offset` along the face (from its middle) moved off the ways in on it (a
## tube over a door hid its frame); NAN when no place of the face is clear.
static func _clear_of_ways(layout: RoomLayout, face: Vector2, normal: Vector2, offset: float, length: float) -> float:
	var tangent := Vector2(normal.y, -normal.x).abs()
	for shift: float in [0.0, 2.0, -2.0, 3.0, -3.0]:
		var at := offset + shift
		if absf(at) > length * 0.5 - TUBE_LENGTH * 0.5:
			continue
		var point := face + tangent * at
		var clear := true
		for way in layout.entry_points:
			if way.distance_to(point) < Door.WIDTH * 0.75:
				clear = false
		if clear:
			return at
	return NAN


## True when a door stands within a door's width of `x` on the far wall.
static func _near_a_door(layout: RoomLayout, x: float) -> bool:
	for point in layout.doors:
		if layout.inward_normal(point).y > 0.5 and absf(point.x - x) < Door.WIDTH:
			return true
	return false


## Tiles of 0.6 m in a texture of 8 x 8, each a little lighter or darker, a few
## broken out to the concrete; grey grout between them. Mapped by the world, so
## every room and every block meets tile to tile. Made once.
static func _floor(calm: bool = false) -> StandardMaterial3D:
	if calm and _calm_floor_material != null:
		return _calm_floor_material
	if not calm and _floor_material != null:
		return _floor_material
	var rng := RandomNumberGenerator.new()
	rng.seed = FLOOR_SEED
	var cell := int(TILE_TEXTURE_PIXELS / float(TILES_PER_TEXTURE))
	var grout := 3
	var image := Image.create_empty(TILE_TEXTURE_PIXELS, TILE_TEXTURE_PIXELS, false, Image.FORMAT_RGB8)
	image.fill(COLOR_GROUT)
	for i in TILES_PER_TEXTURE:
		for j in TILES_PER_TEXTURE:
			# Close in tone: from above a busy floor is noise around the fighters.
			var shade := rng.randf_range(-0.015, 0.015)
			var color := Color(COLOR_TILE.r + shade, COLOR_TILE.g + shade, COLOR_TILE.b + shade)
			if rng.randf() < 0.025:
				color = COLOR_TILE.lerp(COLOR_BROKEN_TILE, 0.5) if calm else COLOR_BROKEN_TILE
			elif calm:
				color = COLOR_TILE.lerp(color, 0.5)
			image.fill_rect(Rect2i(i * cell + grout, j * cell + grout, cell - grout * 2, cell - grout * 2), color)
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.albedo_color = COLOR_COLD_TINT
	material.roughness = 0.4
	material.metallic_specular = 0.5
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / (TILE * TILES_PER_TEXTURE)
	if calm:
		_calm_floor_material = material
	else:
		_floor_material = material
	return material


## The walls' material (the columns of a hall wear it too): null without the art.
static func wall_material() -> StandardMaterial3D:
	return _wall() if available() else null


## The two tones of the wall from its picture, mapped by the world. Made once.
static func _wall() -> StandardMaterial3D:
	if _wall_material != null:
		return _wall_material
	var material := StandardMaterial3D.new()
	material.albedo_texture = _wall_texture
	material.albedo_color = COLOR_COLD_TINT
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / WALL_TILE
	material.roughness = 0.85
	_wall_material = material
	return material
