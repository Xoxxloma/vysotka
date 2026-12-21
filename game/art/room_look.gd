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
## Task 31.9b: tier 2's floor in order (no class_name of its own).
const WORKSHOP_FLOOR := preload("res://rooms/workshop_floor.gd")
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
## §8яр.1 (40.13): an event room's curb this high (_curb) - the way in's door whole over it.
const LOW_CURB := 0.03
## §8яр.1 (40.7): the floor's look cut round a room's well (no class: FloorWell).
const FLOOR_WELL := preload("res://art/floor_well.gd")
## The tint the pictures of the floor and the walls are laid in: cold grey-blue,
## the tone of the world (rules §10.8).
const COLOR_COLD_TINT := Color(0.86, 0.9, 1.0)
## The cut of the tops of the walls: dark, as in the concept; whitewash there
## would draw a light frame round the room.
const COLOR_CUT := Color(0.06, 0.065, 0.08)
## Task 5 §4: the house round the room reaches this far; the pocket of the room
## next door behind a side wall's way in, its colours and its lamp.
const OUTSIDE_REACH := 18.0
const POCKET_KINDS: Array[StringName] = [&"door", &"breach", &"front"]
const POCKET_DEPTH := 3.0
const POCKET_WIDTH := 3.4
const COLOR_POCKET_FLOOR := Color(0.16, 0.16, 0.17)
const COLOR_POCKET_WALL := Color(0.12, 0.12, 0.13)
const COLOR_POCKET_SHAPE := Color(0.05, 0.05, 0.055)
const COLOR_POCKET_LAMP := Color(1.0, 0.74, 0.45)
const POCKET_LAMP_ENERGY := 0.6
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
## Rules §8с.12 (task 21): a hazy hall of the workshops (RoomLayout.haze 1) -
## the fog this much denser, a little warmer.
const HAZE_DENSITY := 0.035
const COLOR_HAZE := Color(0.17, 0.16, 0.15)
const COLOR_MOON := Color(0.6, 0.7, 0.95)
const MOON_ENERGY := 0.25
## Rules §8е.5 (task 13б): the room's blue light (its ambient, the moon, the
## cold tubes) at this share - the neon's pools on the floor read; the arena's
## middle by plain lamps (CENTRE_LAMPS), the fight read, the floor lighter than
## the figures (§8г.19).
const BLUE_DIM := 0.65
const CENTRE_LAMP_COLOR := Color(1.0, 0.94, 0.86)
## Q-34 after the author's build (the lead: the rooms burnt white): a knob in F1.
const CENTRE_LAMP_KEY := &"light/centre_lamp"
const CENTRE_LAMP_ENERGY := 3.0
## Rules §8з.2 (task 15): the basement's theme (Basement) and its cold dusk - the
## moon on the figures and the fill on the floor at these shares.
const BASEMENT_THEME := &"basement"
const BASEMENT_MOON := 0.6
const BASEMENT_FILL := 0.35
## In the ventilation (no fill there) the lamps hold the floor: this share of it.
const VENT_CENTRE_LAMP := 2.2
const CENTRE_LAMP_HEIGHT := 2.9
const CENTRE_LAMP_ANGLE := 78.0
const CENTRE_LAMP_REACH := 6.0
## A lamp this far clear of blocks and holes (in a corridor: over its middle).
## Straight down: it lights no figure (PLAIN_LAMP_CULL), its pool under it.
const CENTRE_LAMP_CLEAR := 1.2
## Q-34: three lamps in a row across the arena's middle (its middle and either
## side: the open floor split across x in thirds), each third's middle pulled
## this share of the way to the whole floor's, on free floor.
const CENTRE_LAMPS := 3
## A corridor's lamps, over its arms.
const CORRIDOR_LAMPS := 4
## The moon (add_lighting(), one for the game, KeyLight): it lights the room,
## not the figures (Q-34); the figures have a moon of their own, FigureMoon, the
## same light at light/figure_moon of it - none in the ventilation (the net of
## ducts, the chamber: cold and dim, R-58). The tubes the same: each a twin on
## the figures alone at light/figure_tubes. The figures dark on the floor by
## less light on them, not by a white floor (the lead after the author's build).
const MOON_GROUP := &"room_moon"
const FIGURE_MOON_GROUP := &"room_figure_moon"
const FIGURE_MOON_KEY := &"light/figure_moon"
const FIGURE_MOON := 0.4
const FIGURE_TUBES_KEY := &"light/figure_tubes"
const FIGURE_TUBES := 0.35
## In the ventilation the tubes on the figures at this share of that.
const VENT_FIGURE_TUBES := 0.5
## Q-34: a plain light from above on the floor and the things alone (no figure:
## PLAIN_LAMP_CULL), light/floor_fill in F1; none in the ventilation (the moon
## off the figures holds the floor there).
const FLOOR_FILL_GROUP := &"room_floor_fill"
const FLOOR_FILL_KEY := &"light/floor_fill"
const FLOOR_FILL_ENERGY := 0.2
## In the ventilation none (the lead).
const VENT_FLOOR_FILL := 0.0
const FLOOR_FILL_COLOR := Color(0.92, 0.94, 1.0)
const CENTRE_LAMP_PULL := 0.25
## Q-34 (R-76): the plain lamps - these and the places' own (PlaceLook "lamp") -
## light the floor and the things, not the figures (their meshes on
## CharacterVisual.CHARACTER_LAYER alone): a figure stays a dark silhouette on a
## light floor. Every render layer but theirs. The tubes and the moon still light
## them (their volume).
## Rules §8яе.3: the Host's copies on a layer of their own (CopyLook.LAYER) are figures too.
const PLAIN_LAMP_CULL := 0xFFFFF & ~(1 << (CharacterVisual.CHARACTER_LAYER - 1)) & ~(1 << (CopyLook.LAYER - 1))
## The figures' layers alone: the figures' moon and tubes.
const FIGURES_ONLY := (1 << (CharacterVisual.CHARACTER_LAYER - 1)) | (1 << (CopyLook.LAYER - 1))

## False: dress() leaves every room grey (tests of the grey look).
static var enabled: bool = true
static var _wall_texture: Texture2D = null
static var _checked: bool = false
static var _floor_material: StandardMaterial3D = null
## Rules §8с.4: the floors in another shade (_tinted), by material and tint.
static var _tints: Dictionary = {}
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
	environment.ambient_light_energy = AMBIENT_ENERGY * BLUE_DIM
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
	moon.light_energy = MOON_ENERGY * BLUE_DIM
	moon.shadow_enabled = true
	moon.shadow_bias = 0.08
	moon.shadow_normal_bias = 3.0
	moon.light_cull_mask = PLAIN_LAMP_CULL
	moon.add_to_group(MOON_GROUP)
	parent.add_child(moon)
	var figure_moon := DirectionalLight3D.new()
	figure_moon.name = "FigureMoon"
	figure_moon.rotation_degrees = moon.rotation_degrees
	figure_moon.light_color = COLOR_MOON
	figure_moon.light_cull_mask = FIGURES_ONLY
	figure_moon.shadow_enabled = false
	figure_moon.add_to_group(FIGURE_MOON_GROUP)
	TunedLight.tune(figure_moon, FIGURE_MOON_KEY, FIGURE_MOON, MOON_ENERGY * BLUE_DIM)
	parent.add_child(figure_moon)
	var fill := DirectionalLight3D.new()
	fill.name = "FloorFill"
	fill.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	fill.light_color = FLOOR_FILL_COLOR
	fill.light_cull_mask = PLAIN_LAMP_CULL
	fill.shadow_enabled = false
	fill.add_to_group(FLOOR_FILL_GROUP)
	TunedLight.tune(fill, FLOOR_FILL_KEY, FLOOR_FILL_ENERGY, 1.0)
	parent.add_child(fill)
	return true


## Rules §8яе.1: the grey blocks of `layout`'s obstacles hidden (their bodies stay).
static func _hide_blocks(geometry: Node3D, layout: RoomLayout) -> void:
	for index in layout.obstacles.size():
		var body := geometry.get_node_or_null(NodePath("Obstacle%d" % index))
		if body == null:
			continue
		for node in body.find_children("*", "MeshInstance3D", false, false):
			(node as MeshInstance3D).visible = false


## Dresses `arena` (built a moment ago). Nothing happens without the art.
## Task 31.9b (rules §8ял.9): tier 2's floor in order while its kits are made -
## their spills swapped (WorkshopFloor's SPILLS, Kit.spill_swaps), cleared after.
static func dress(arena: Arena) -> void:
	Kit.spill_swaps = WORKSHOP_FLOOR.SPILLS if arena != null and WORKSHOP_FLOOR.on(arena.layout) else {}
	_dress(arena)
	Kit.spill_swaps = {}


static func _dress(arena: Arena) -> void:
	if not available():
		return
	var geometry := arena.get_node_or_null(^"Geometry") as Node3D
	if geometry == null:
		return
	var look := Node3D.new()
	look.name = LOOK_NAME
	geometry.add_child(look)
	var layout := arena.layout
	_paint(geometry, &"Floor", floor_material(layout))
	_haze(arena, layout)
	# Rules §8ф.2 (task 21): the roof - no walls, tubes, lamps or the house's mass
	# round it: its parapet, the city and the night (RoofLook); its things.
	if layout.id == RoofRoom.ID:
		for accent: StringName in [&"AccentWest", &"AccentEast"]:
			var plain := geometry.get_node_or_null(NodePath(String(accent)))
			if plain != null:
				plain.queue_free()
		if arena.is_inside_tree():
			for light in arena.get_tree().get_nodes_in_group(FIGURE_MOON_GROUP):
				if light is TunedLight:
					(light as TunedLight).set_share(1.0)
			for light in arena.get_tree().get_nodes_in_group(FLOOR_FILL_GROUP):
				if light is TunedLight:
					(light as TunedLight).set_share(1.0)
		RoofLook.dress(arena, geometry, look)
		ObstacleLook.dress(layout, geometry, look)
		PlaceLook.dress(layout, look)
		return
	for wall: StringName in [&"WallNorth", &"WallWest", &"WallEast"]:
		_paint(geometry, wall, wall_material_of(layout))
		_cut(look, geometry.get_node_or_null(NodePath(String(wall))) as Node3D)
	# Task 30.13 (b): the classic hall's far wall double height.
	if ClassicHall.on(layout):
		ClassicHall.raise_north(look, geometry, layout)
	_curb(geometry, layout)
	# §8яр.1 (40.7): a neighbour's room's well - the floor's look cut round it.
	FLOOR_WELL.dress(layout, geometry, look)
	# The two plain lamps of the grey room give way to the neon tubes.
	for accent: StringName in [&"AccentWest", &"AccentEast"]:
		var lamp := geometry.get_node_or_null(NodePath(String(accent)))
		if lamp != null:
			lamp.queue_free()
	# Rules §8з.2 (task 15): the basement is out of the house's order - none of its
	# tubes and lamps; a cold dusk, its own lamps warm and green (Basement).
	var basement := layout.themes.has(BASEMENT_THEME)
	if not basement:
		_tubes(look, layout)
		_centre_lamps(look, layout)
	# Q-34: in the ventilation no moon on the figures, no fill on the floor.
	if arena.is_inside_tree():
		var vent := layout.themes.has(&"vent")
		for light in arena.get_tree().get_nodes_in_group(FIGURE_MOON_GROUP):
			if light is TunedLight:
				(light as TunedLight).set_share(0.0 if vent else BASEMENT_MOON if basement else 1.0)
		for light in arena.get_tree().get_nodes_in_group(FLOOR_FILL_GROUP):
			if light is TunedLight:
				(light as TunedLight).set_share(VENT_FLOOR_FILL if vent else BASEMENT_FILL if basement else 1.0)
	# Rules §8яе.1: the studio's obstacles wear its own look (StudioRoom.build) - no junk.
	if layout.id == StudioRoom.ID:
		_hide_blocks(geometry, layout)
	else:
		ObstacleLook.dress(layout, geometry, look)
	# Tier 2's ports (H1) on the machines the meat proxies stand against, their
	# cables' ends moved onto them - before PlaceLook lays the cables.
	Overlays.ports(layout, look)
	PlaceLook.dress(layout, look)
	# R-69: the north tube the neon's generator (in PlaceLook.dress) took the
	# place of comes down, its light with it.
	_take_down(look, layout.taken_tube)
	ShaftLook.dress(layout, geometry, look)
	# Tier 2's overlays (H1-H12) on its kits' props, the room's seed's.
	Overlays.dress_room(layout, look)
	_outside(look, layout)
	if Palace.on(layout):  # tier4.md §1.0 «Свет комнаты»: the chandeliers' light.
		ClassicHall.PALACE.relight(look, geometry, layout)
	_dress_doors(arena, layout)


## The doors of `arena`'s room in its look (DoorLook); the palace's dark wood with no
## gilt (tier4.md §1.0, DoorLook.dress_palace).
static func _dress_doors(arena: Arena, layout: RoomLayout) -> void:
	var doors := arena.get_doors()
	for index in doors.size():
		if Palace.on(layout) and layout.exit_look == RoomLayout.EXIT_DOOR and DoorLook.dress_palace(doors[index]):
			continue
		DoorLook.dress(doors[index], index, layout.exit_look, ClassicHall.door_text(layout, index))


## Rules §8е.5: two plain lamps over the arena's middle - hung from the unseen
## ceiling, a bulb and its light down (no dark shade: from above it reads as a
## hole); each over free floor near its place (not over a block).
static func _centre_lamps(look: Node3D, layout: RoomLayout) -> void:
	var index := 0
	for at in lamp_spots(layout):
		var lamp := SpotLight3D.new()
		lamp.name = "CentreLamp%d" % index
		lamp.light_color = CENTRE_LAMP_COLOR
		# §8яр.1 (40.1): in a neighbour's small room all three over it - a share of them.
		TunedLight.tune(lamp, CENTRE_LAMP_KEY, CENTRE_LAMP_ENERGY, 1.0).set_share(VENT_CENTRE_LAMP if layout.themes.has(&"vent") else EventRoom.light_share(layout))
		# No highlight: on the ducts' glossy floor it burnt a white blot (the lead).
		lamp.light_specular = 0.1
		lamp.spot_range = CENTRE_LAMP_REACH
		lamp.spot_angle = CENTRE_LAMP_ANGLE
		lamp.spot_attenuation = 0.5
		# A soft edge, no hot middle: no burnt pool (the lead).
		lamp.spot_angle_attenuation = 0.6
		# No figure in its light, so no figure's shadow: the props' not worth it.
		lamp.shadow_enabled = false
		lamp.light_cull_mask = PLAIN_LAMP_CULL
		lamp.position = Vector3(at.x, CENTRE_LAMP_HEIGHT, at.y)
		lamp.rotation.x = -PI * 0.5
		look.add_child(lamp)
		var bulb := MeshInstance3D.new()
		bulb.name = "CentreBulb%d" % index
		var ball := SphereMesh.new()
		ball.radius = 0.07
		ball.height = 0.14
		bulb.mesh = ball
		var hot := StandardMaterial3D.new()
		hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hot.albedo_color = Color(2.4, 2.2, 1.9)
		bulb.material_override = hot
		bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bulb.position = lamp.position + Vector3(0.0, 0.05, 0.0)
		look.add_child(bulb)
		index += 1


## The centre lamps' spots (CENTRE_LAMPS, a corridor's CORRIDOR_LAMPS): the open floor (no block, no hole, a
## 0.5 m grid) split across x into as many parts, each part's middle pulled
## CENTRE_LAMP_PULL to the whole floor's, then the nearest free point to it - in
## a row over an open room's middle, over a corridor's arms.
static func lamp_spots(layout: RoomLayout) -> Array[Vector2]:
	var holes := PlaceLook.floor_holes(layout)
	var free: Array[Vector2] = []
	var half := layout.size * 0.5 - Vector2.ONE
	var x := -half.x
	while x <= half.x:
		var z := -half.y
		while z <= half.y:
			var at := Vector2(x, z)
			if _open_floor(layout, at, CENTRE_LAMP_CLEAR, holes):
				free.append(at)
			z += 0.5
		x += 0.5
	if free.is_empty():
		return [Vector2(-layout.size.x * 0.25, 0.0), Vector2.ZERO, Vector2(layout.size.x * 0.25, 0.0)]
	free.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var whole := _middle(free)
	var spots: Array[Vector2] = []
	var count := CORRIDOR_LAMPS if String(layout.id).begins_with("corridor") else CENTRE_LAMPS
	for index in count:
		var from := free.size() * index / count
		var to := maxi(free.size() * (index + 1) / count, from + 1)
		var part: Array[Vector2] = free.slice(from, to)
		var want := _middle(part).lerp(whole, CENTRE_LAMP_PULL)
		var best := part[0]
		for at in free:
			if at.distance_to(want) < best.distance_to(want):
				best = at
		spots.append(best)
	return spots


## True where `at` is floor `clear` clear of every block and hole of `layout`.
static func _open_floor(layout: RoomLayout, at: Vector2, clear: float, holes: Array[Rect2]) -> bool:
	var half := layout.size * 0.5
	if absf(at.x) > half.x - 0.5 or absf(at.y) > half.y - 0.5:
		return false
	for rect in layout.obstacles:
		if rect.grow(clear).has_point(at):
			return false
	for rect in holes:
		if rect.grow(clear).has_point(at):
			return false
	return true


static func _middle(points: Array[Vector2]) -> Vector2:
	var sum := Vector2.ZERO
	for at in points:
		sum += at
	return sum / maxf(float(points.size()), 1.0)


## Task 5 §4: no black round the room - the house goes on. Beyond the north,
## west and east walls lies the dark cut of the flats next door at the height of
## the walls' tops (as a roof cut away, no detail), beyond the near curb at the
## curb's height (not to hide the room); none beyond a near edge with a drop (the
## gallery's city is there). Behind each way in of a side wall (a door, the
## breach) a pocket of the room next door in the half-dark: its floor, its walls,
## dark shapes of its furniture, a dim warm lamp.
static func _outside(look: Node3D, layout: RoomLayout) -> void:
	var half := layout.size * 0.5
	var t := Arena.WALL_THICKNESS
	var far := OUTSIDE_REACH
	var pockets: Array[Rect2] = []
	for index in layout.entry_points.size():
		var at := layout.entry_points[index]
		if absf(absf(at.x) - half.x) > 0.01 or not POCKET_KINDS.has(layout.entry_kinds[index]):
			continue
		var x := -half.x - t - POCKET_DEPTH if at.x < 0.0 else half.x + t
		var pocket := Rect2(x, at.y - POCKET_WIDTH * 0.5, POCKET_DEPTH, POCKET_WIDTH)
		pockets.append(pocket)
		_pocket(look, pocket, signf(at.x), index)
	var cut := StandardMaterial3D.new()
	cut.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cut.albedo_color = COLOR_CUT
	var slabs: Array[Rect2] = [
		Rect2(-half.x - t - far, -half.y - t - far, layout.size.x + (t + far) * 2.0, far),
		Rect2(-half.x - t - far, -half.y - t, far, layout.size.y + t * 2.0),
		Rect2(half.x + t, -half.y - t, far, layout.size.y + t * 2.0),
	]
	for hole in pockets:
		var left: Array[Rect2] = []
		for slab in slabs:
			left.append_array(_minus(slab, hole))
		slabs = left
	for index in slabs.size():
		look.add_child(_slab(slabs[index], Arena.WALL_HEIGHT + CUT_HEIGHT, cut, "Outside%d" % index))
	var drop_near := false
	for drop in layout.drops:
		if drop.end.y >= half.y - 0.01:
			drop_near = true
	if not drop_near:
		var south := Rect2(-half.x - t - far, half.y + t, layout.size.x + (t + far) * 2.0, far)
		look.add_child(_slab(south, Arena.NEAR_WALL_VISUAL_HEIGHT, cut, "OutsideSouth"))


## `rect` without `hole`: up to four rectangles.
static func _minus(rect: Rect2, hole: Rect2) -> Array[Rect2]:
	if not rect.intersects(hole):
		return [rect] as Array[Rect2]
	var out: Array[Rect2] = []
	var cut := rect.intersection(hole)
	if cut.position.x > rect.position.x:
		out.append(Rect2(rect.position.x, rect.position.y, cut.position.x - rect.position.x, rect.size.y))
	if cut.end.x < rect.end.x:
		out.append(Rect2(cut.end.x, rect.position.y, rect.end.x - cut.end.x, rect.size.y))
	if cut.position.y > rect.position.y:
		out.append(Rect2(cut.position.x, rect.position.y, cut.size.x, cut.position.y - rect.position.y))
	if cut.end.y < rect.end.y:
		out.append(Rect2(cut.position.x, cut.end.y, cut.size.x, rect.end.y - cut.end.y))
	return out


static func _slab(rect: Rect2, height: float, material: Material, slab_name: String) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = rect.size
	plane.material = material
	var slab := MeshInstance3D.new()
	slab.name = slab_name
	slab.mesh = plane
	slab.position = Vector3(rect.get_center().x, height, rect.get_center().y)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return slab


## The pocket of the room next door behind a side wall's way in (`side`: -1
## west, 1 east): a floor, two walls and the far one, two dark shapes of things,
## a dim amber lamp (art bible 2.7).
static func _pocket(look: Node3D, rect: Rect2, side: float, index: int) -> void:
	var pocket := Node3D.new()
	pocket.name = "Pocket%d" % index
	look.add_child(pocket)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = COLOR_POCKET_FLOOR
	floor_material.roughness = 0.9
	pocket.add_child(_slab(rect, 0.0, floor_material, "Floor"))
	var wall_material := StandardMaterial3D.new()
	wall_material.albedo_color = COLOR_POCKET_WALL
	wall_material.roughness = 0.95
	var outer_x := rect.position.x if side < 0.0 else rect.end.x
	var walls: Array[Array] = [
		[Vector3(outer_x, Arena.WALL_HEIGHT * 0.5, rect.get_center().y), Vector3(0.3, Arena.WALL_HEIGHT, rect.size.y)],
		[Vector3(rect.get_center().x, Arena.WALL_HEIGHT * 0.5, rect.position.y), Vector3(rect.size.x, Arena.WALL_HEIGHT, 0.3)],
		[Vector3(rect.get_center().x, Arena.WALL_HEIGHT * 0.5, rect.end.y), Vector3(rect.size.x, Arena.WALL_HEIGHT, 0.3)],
	]
	for wall: Array in walls:
		var box := BoxMesh.new()
		box.size = wall[1]
		box.material = wall_material
		var mesh := MeshInstance3D.new()
		mesh.mesh = box
		mesh.position = wall[0]
		pocket.add_child(mesh)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(rect)
	var shape_material := StandardMaterial3D.new()
	shape_material.albedo_color = COLOR_POCKET_SHAPE
	shape_material.roughness = 1.0
	for size: Vector3 in [Vector3(0.7, 1.7, 0.6), Vector3(1.1, 0.75, 0.7)]:
		var box := BoxMesh.new()
		box.size = size
		box.material = shape_material
		var thing := MeshInstance3D.new()
		thing.mesh = box
		var along := rng.randf_range(rect.position.y + 0.6, rect.end.y - 0.6)
		thing.position = Vector3(outer_x - side * (size.z * 0.5 + 0.2), size.y * 0.5, along)
		thing.rotation.y = rng.randf_range(-0.3, 0.3)
		pocket.add_child(thing)
	var lamp := OmniLight3D.new()
	lamp.name = "PocketLamp"
	lamp.light_color = COLOR_POCKET_LAMP
	lamp.light_energy = POCKET_LAMP_ENERGY
	lamp.omni_range = POCKET_DEPTH + 0.5
	lamp.light_specular = 0.1
	lamp.position = Vector3(rect.get_center().x, 2.2, rect.get_center().y)
	pocket.add_child(lamp)


## The material of the mesh of the block `block_name` of the room's geometry.
static func _paint(geometry: Node3D, block_name: StringName, material: Material) -> void:
	var block := geometry.get_node_or_null(NodePath(String(block_name)))
	if block == null:
		return
	for node in block.find_children("*", "MeshInstance3D", false, false):
		(node as MeshInstance3D).material_override = material


## The near wall's curb (Arena.NEAR_WALL_VISUAL_HEIGHT, its wall's 1 m deep).
## §8яр.1 (task 40.13, the author on the snitch's room: «внизу серая полоса,
## которая прячет половину двери»): in an event room, the camera near
## (EventRoom.camera_share), its light top was a band across the frame's foot, the
## way in's door cut by it - there the curb LOW_CURB high and the house's cut
## beyond it (COLOR_CUT): the room's floor ends in the dark, the door whole on it.
static func _curb(geometry: Node3D, layout: RoomLayout) -> void:
	var curb := StandardMaterial3D.new()
	curb.albedo_color = COLOR_CURB
	curb.roughness = 0.6
	var wall := geometry.get_node_or_null(^"WallSouth")
	if wall != null and EventRoom.is_small(layout.id):
		curb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		curb.albedo_color = COLOR_CUT
		for node in wall.find_children("*", "MeshInstance3D", false, false):
			var box := (node as MeshInstance3D).mesh as BoxMesh
			if box != null:
				box.size.y = LOW_CURB
				(node as MeshInstance3D).position.y = -Arena.WALL_HEIGHT * 0.5 + LOW_CURB * 0.5
	_paint(geometry, &"WallSouth", curb)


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


## Where the room's cold neon tubes hang (task 13: RoomMounts keeps the neon
## of game-developer off them - a sign laid over a tube was burnt white): each
## {"at": its middle, "along_z": lying along z, "normal": the way out of its
## wall, "far": on the far wall, "shadowed": it casts shadows}. Along the far
## (north) wall when the room has neon; along the faces of the corridor's inner
## walls (the lead, after 89cdedc: the corridor of 30 m had no lamp).
static func tube_places(layout: RoomLayout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	# A mirrored room's tubes the plain one's mirrored: its shifts along x the
	# other way (task 13, the mounts of the walls mirror too).
	var flip := -1.0 if String(layout.id).ends_with("_mirrored") else 1.0
	if layout.neon:
		var half := layout.size * 0.5
		var count := maxi(roundi(layout.size.x / TUBE_EVERY), 2)
		for index in count:
			var x := -half.x + layout.size.x * (float(index) + 0.5) / count
			var at := Vector3(x, TUBE_HEIGHT, -half.y + 0.08)
			if _near_a_door(layout, x):
				# Not over a door: its sign hangs there.
				at.x += TUBE_LENGTH * 1.5 * flip
			out.append({"at": at, "along_z": false, "normal": Vector2(0.0, 1.0), "far": true, "shadowed": index < SHADOWED_TUBES})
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
				offset = _clear_of_ways(layout, face, normal, offset, length, 1.0 if along_z else flip)
				if is_nan(offset):
					continue
				var tangent := Vector2(0.0, 1.0) if along_z else Vector2(1.0, 0.0)
				# Not right over the hero's way in: a glare under him (the lead, after 7da7ea0).
				if (face + tangent * offset).distance_to(layout.player_spawn) < TUBE_CLEAR_OF_SPAWN:
					continue
				var at2 := face + tangent * offset + normal * 0.08
				out.append({"at": Vector3(at2.x, TUBE_HEIGHT, at2.y), "along_z": along_z, "normal": normal, "far": false, "shadowed": false})
	return out


## Takes the north wall's tube `index` (of tube_places(): the far ones come
## first, named by it) and its light out of `look`; -1 none.
static func _take_down(look: Node3D, index: int) -> void:
	if index < 0:
		return
	for name in ["NeonTube%d" % index, "NeonLight%d" % index, "NeonLight%dFigure" % index]:
		var node := look.get_node_or_null(NodePath(name))
		if node != null:
			look.remove_child(node)
			node.queue_free()


## The cold neon tubes of the room (tube_places), each with its cold light in
## front of it.
static func _tubes(look: Node3D, layout: RoomLayout) -> void:
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(COLOR_COLD.r * 2.2, COLOR_COLD.g * 2.2, COLOR_COLD.b * 2.2)
	var mesh := CylinderMesh.new()
	mesh.top_radius = TUBE_RADIUS
	mesh.bottom_radius = TUBE_RADIUS
	mesh.height = TUBE_LENGTH
	mesh.material = glow
	var far := 0
	var inner := 0
	for place in tube_places(layout):
		var at: Vector3 = place["at"]
		var normal: Vector2 = place["normal"]
		var tube := MeshInstance3D.new()
		tube.mesh = mesh
		# Lying along the wall.
		tube.rotation_degrees = Vector3(90.0, 0.0, 0.0) if place["along_z"] else Vector3(0.0, 0.0, 90.0)
		tube.position = at
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var light := OmniLight3D.new()
		light.light_color = COLOR_COLD
		light.light_energy = TUBE_ENERGY * BLUE_DIM
		light.omni_range = TUBE_REACH
		# Less: a full highlight on the wet floor is a white blot that outshines the hero.
		light.light_specular = 0.2
		light.shadow_enabled = place["shadowed"]
		# Q-34: the room's by it; the figures by its twin, at light/figure_tubes.
		light.light_cull_mask = PLAIN_LAMP_CULL
		if place["far"]:
			tube.name = "NeonTube%d" % far
			light.name = "NeonLight%d" % far
			light.position = at + Vector3(0.0, -0.1, TUBE_LIGHT_OUT)
			light.shadow_bias = 0.15
			far += 1
		else:
			tube.name = "WallTube%d" % inner
			light.name = "WallTubeLight%d" % inner
			light.position = at + Vector3(normal.x, -0.1, normal.y) * TUBE_LIGHT_OUT
			inner += 1
		look.add_child(tube)
		look.add_child(light)
		var twin := OmniLight3D.new()
		twin.name = "%sFigure" % light.name
		twin.light_color = COLOR_COLD
		twin.omni_range = TUBE_REACH
		twin.light_specular = 0.2
		twin.light_cull_mask = FIGURES_ONLY
		twin.position = light.position
		TunedLight.tune(twin, FIGURE_TUBES_KEY, FIGURE_TUBES, TUBE_ENERGY * BLUE_DIM).set_share(VENT_FIGURE_TUBES if layout.themes.has(&"vent") else 1.0)
		look.add_child(twin)


## `offset` along the face (from its middle) moved off the ways in on it (a
## tube over a door hid its frame); NAN when no place of the face is clear.
static func _clear_of_ways(layout: RoomLayout, face: Vector2, normal: Vector2, offset: float, length: float, flip: float = 1.0) -> float:
	var tangent := Vector2(normal.y, -normal.x).abs()
	for shift: float in [0.0, 2.0, -2.0, 3.0, -3.0]:
		var at := offset + shift * flip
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


## The walls' material of `layout` (RoomLayout.surface): a duct's riveted
## sheet in the vents' net, the walls' picture elsewhere; null without the art.
static func wall_material_of(layout: RoomLayout) -> StandardMaterial3D:
	if not available():
		return null
	# Task 30.13: the classic hall's clean plaster - no cracks, no holes.
	if ClassicHall.on(layout):
		return ClassicHall.plaster_of(layout)
	return DuctSurfaces.duct_wall() if layout != null and layout.surface == RoomLayout.SURFACE_DUCT else _wall()


## The floor's material of `layout` (RoomLayout.surface): the tiles, bare
## concrete or a duct's steel; rules §8с.4: in the shade of its floor_tint.
static func floor_material(layout: RoomLayout) -> StandardMaterial3D:
	var material: StandardMaterial3D
	match layout.surface:
		RoomLayout.SURFACE_DUCT:
			material = DuctSurfaces.duct_floor()
		RoomLayout.SURFACE_CONCRETE:
			# Task 31.9b: tier 2's concrete with no damp's dark blots.
			material = DuctSurfaces.concrete(WORKSHOP_FLOOR.on(layout))
		RoomLayout.SURFACE_FACTORY:
			material = T2Materials.factory_floor()
		_:
			material = _floor(layout.calm_floor)
	return _tinted(material, layout.floor_tint)


## `material` in the shade `tint` (its albedo colour times it): made once a
## material and a tint; `material` itself for white.
static func _tinted(material: StandardMaterial3D, tint: Color) -> StandardMaterial3D:
	if material == null or tint.is_equal_approx(Color.WHITE):
		return material
	var key := [material.get_instance_id(), tint]
	if not _tints.has(key):
		var copy := material.duplicate() as StandardMaterial3D
		copy.albedo_color = material.albedo_color * tint
		_tints[key] = copy
	return _tints[key]


## Rules §8с.12: the fog of the game's environment as the room has it - the
## workshops' hazy halls denser and warmer, every other room as ever.
static func _haze(arena: Arena, layout: RoomLayout) -> void:
	if not arena.is_inside_tree():
		return
	var world := arena.get_tree().root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if world == null or world.environment == null:
		return
	var haze := clampf(layout.haze, 0.0, 1.0)
	world.environment.fog_density = lerpf(FOG_DENSITY, HAZE_DENSITY, haze)
	world.environment.fog_light_color = COLOR_FOG.lerp(COLOR_HAZE, haze)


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
