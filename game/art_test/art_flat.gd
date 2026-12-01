## The gutted communal flat of the workers' tier (art bible, "Где что стоит";
## the concept assets/props/tier1_workers/_rooms/room_gutted_flat_1.png): a
## flat whose partitions were knocked down into one hall the size of a fight
## room. The kitchen is its far left corner; the stubs of the walls stand about
## with their rebar sticking out; a dark window to the city on the right.
##
## Walls are a modular kit of boxes in two tones (the texture probe
## _decals/wall_corridor_1.png: dark oil paint below, whitewash above), the floor
## is tiles. Light: a cold white neon tube over the kitchen and one over the
## middle, cold light through the window, dull amber of the screens and the
## indicators, one small red lamp (the eye of the house's terminal).
## The tube over the kitchen is the ceiling lamp of the table; the second, on
## the far wall, is plain geometry, for the middle of the hall to be lit.
##
## Where every prop stands is the table PROPS: move a row to move a prop.
##
## The variant with a hole (art bible, "Комната — арена для толпы": the middle
## of a room need not be the middle of the fight): the floor has fallen in in
## the middle of the hall, a pit of about 6 x 4 m onto the dark floor below,
## its edge broken concrete and rebar, rubble beside it. Nobody walks into it;
## the fight goes round it.
extends RefCounted

const ArtGlb := preload("res://art_test/art_glb.gd")
const ArtProps := preload("res://art_test/art_props.gd")
const ArtMonitor := preload("res://art_test/art_monitor.gd")
const POSTER_SHADER := preload("res://art_test/poster.gdshader")

## The size of a fight room of the prototype.
const SIZE := Vector2(24.0, 16.0)
const WALL_HEIGHT := 3.0
const WALL_THICKNESS := 0.4
## The near (south) wall stays low, as in the prototype: the camera sees over it.
const NEAR_WALL_HEIGHT := 0.3
const WALL_TEXTURE := "assets/props/tier1_workers/_decals/wall_corridor_1.png"
## The wall texture covers this many metres, so its two tones split at 1.7 m.
const WALL_TILE := 3.0
const ART_FOLDER := "assets/props/tier1_workers"
## The window in the right (east) wall: from z, to z, its sill and its top.
const WINDOW := {"from": -5.6, "to": -0.6, "sill": 0.9, "top": 2.55}
const TILE := 0.6
const TILES_PER_TEXTURE := 8
## The hole of the variant: its rectangle on the floor (x, z); its edge is
## broken up by slabs that hang over it and by the rubble round it.
const HOLE := Rect2(-3.2, -2.4, 6.0, 4.0)
const HOLE_DEPTH := 2.8
const SLAB_THICKNESS := 0.3
const COLOR_DEBRIS := Color(0.5, 0.5, 0.52)
const COLOR_PIT := Color(0.06, 0.07, 0.09)
const COLOR_CONCRETE := Color(0.26, 0.27, 0.29)
## Floor props stop bodies unless they are this thin (doors flat on a wall).
const THIN := 0.3

const COLOR_COLD := Color(0.82, 0.9, 1.0)
const COLOR_AMBER := Color(1.0, 0.62, 0.2)
const COLOR_RED := Color(1.0, 0.12, 0.08)
const COLOR_GROUT := Color(0.2, 0.21, 0.24)
const COLOR_TILE := Color(0.3, 0.315, 0.35)
const COLOR_STUB := Color(0.42, 0.43, 0.45)
const COLOR_REBAR := Color(0.24, 0.23, 0.22)
const COLOR_FRAME := Color(0.1, 0.11, 0.13)

## Where the props stand. name; at: on the floor, or for a `wall` prop the
## point on the face of the wall at the height of its bottom; turn: degrees
## about Y (0 looks at the camera, 90 to the right, -90 to the left); height
## in metres; wall: pushed off the wall by half its depth.
const PROPS: Array[Dictionary] = [
	# The kitchen: the far left corner.
	{"name": "stove_gas", "at": Vector3(-10.9, 0.0, -8.0), "turn": 0.0, "height": 0.85, "wall": true},
	{"name": "fridge_old", "at": Vector3(-9.8, 0.0, -8.0), "turn": 0.0, "height": 1.6, "wall": true},
	{"name": "pipe_cluster", "at": Vector3(-7.6, 0.0, -8.0), "turn": 0.0, "height": 3.0, "wall": true},
	{"name": "table_communal", "at": Vector3(-8.2, 0.0, -5.4), "turn": 12.0, "height": 0.75, "wall": false},
	{"name": "crate_scrap", "at": Vector3(-6.6, 0.0, -4.3), "turn": -25.0, "height": 0.6, "wall": false},
	{"name": "ceiling_lamp", "at": Vector3(-8.8, 2.6, -7.2), "turn": 0.0, "height": 0.3, "wall": false},
	{"name": "electrical_panel", "at": Vector3(-5.6, 1.1, -8.0), "turn": 0.0, "height": 0.8, "wall": true},
	# The far wall, the one the camera looks at: a door of each kind side by side.
	{"name": "door_communal_worn", "at": Vector3(-2.4, 0.0, -8.0), "turn": 0.0, "height": 2.1, "wall": true},
	{"name": "wall_monitor", "at": Vector3(1.4, 1.6, -8.0), "turn": 0.0, "height": 0.55, "wall": true},
	{"name": "car_seat_bench", "at": Vector3(5.2, 0.0, -8.0), "turn": 0.0, "height": 1.0, "wall": true},
	{"name": "door_iron_wrecked", "at": Vector3(7.6, 0.0, -8.0), "turn": 0.0, "height": 2.1, "wall": true},
	{"name": "door_bricked_broken", "at": Vector3(10.2, 0.0, -8.0), "turn": 0.0, "height": 2.1, "wall": true},
	# The right wall: the window with the radiator under it, two doors.
	{"name": "radiator", "at": Vector3(12.0, 0.15, -3.1), "turn": -90.0, "height": 0.6, "wall": true},
	{"name": "door_communal", "at": Vector3(12.0, 0.0, 1.7), "turn": -90.0, "height": 2.1, "wall": true},
	{"name": "cardboard_stack", "at": Vector3(10.4, 0.0, 3.2), "turn": -15.0, "height": 1.0, "wall": false},
	{"name": "door_iron_worn", "at": Vector3(12.0, 0.0, 4.6), "turn": -90.0, "height": 2.1, "wall": true},
	# The left wall: two doors, the terminal of the house between them.
	{"name": "door_communal", "at": Vector3(-12.0, 0.0, -2.4), "turn": 90.0, "height": 2.1, "wall": true},
	{"name": "house_ai_terminal", "at": Vector3(-12.0, 1.2, 0.7), "turn": 90.0, "height": 0.7, "wall": true},
	{"name": "door_communal_wrecked", "at": Vector3(-12.0, 0.0, 4.4), "turn": 90.0, "height": 2.1, "wall": true},
	{"name": "trash_bags", "at": Vector3(-10.3, 0.0, 2.3), "turn": 30.0, "height": 0.7, "wall": false},
	{"name": "barrel", "at": Vector3(-10.7, 0.0, 6.8), "turn": 0.0, "height": 0.9, "wall": false},
	# What is left of the partitions, and islands of junk to take cover behind.
	{"name": "rubble_pile", "at": Vector3(-4.2, 0.0, 2.7), "turn": 10.0, "height": 0.6, "wall": false},
	{"name": "rubble_pile", "at": Vector3(3.9, 0.0, -0.1), "turn": -40.0, "height": 0.5, "wall": false},
	{"name": "rubble_pile", "at": Vector3(8.0, 0.0, 6.2), "turn": 70.0, "height": 0.55, "wall": false},
	{"name": "bench", "at": Vector3(-5.8, 0.0, 2.3), "turn": 0.0, "height": 0.45, "wall": false},
	{"name": "mattress", "at": Vector3(-7.6, 0.0, 5.4), "turn": 80.0, "height": 0.4, "wall": false},
	{"name": "tire_stack", "at": Vector3(7.2, 0.0, 3.9), "turn": 20.0, "height": 0.9, "wall": false},
]

## Stubs of the knocked-down partitions: a line on the floor (from, to) and how
## high the broken wall still stands; a stub with no length is a pier.
const STUBS: Array[Dictionary] = [
	{"from": Vector2(-6.4, 1.5), "to": Vector2(-2.2, 1.5), "height": 1.9},
	{"from": Vector2(3.0, -1.2), "to": Vector2(3.0, -1.2), "height": 2.2},
	{"from": Vector2(6.8, 4.9), "to": Vector2(9.6, 4.9), "height": 1.1},
	{"from": Vector2(9.6, 4.9), "to": Vector2(9.6, 7.3), "height": 0.9},
	{"from": Vector2(-8.8, 4.0), "to": Vector2(-8.8, 6.8), "height": 1.0},
]

## The stubs of the variant with a hole: the pier in the middle is gone with
## the floor, the long partition is shorter.
const STUBS_HOLE: Array[Dictionary] = [
	{"from": Vector2(-7.2, 1.5), "to": Vector2(-4.0, 1.5), "height": 1.9},
	{"from": Vector2(6.8, 4.9), "to": Vector2(9.6, 4.9), "height": 1.1},
	{"from": Vector2(9.6, 4.9), "to": Vector2(9.6, 7.3), "height": 0.9},
	{"from": Vector2(-8.8, 4.0), "to": Vector2(-8.8, 6.8), "height": 1.0},
]

## Rubble the fallen floor added, round its edge (the variant with a hole).
const PROPS_HOLE: Array[Dictionary] = [
	{"name": "rubble_pile", "at": Vector3(-4.3, 0.0, -1.4), "turn": 25.0, "height": 0.6, "wall": false},
	{"name": "rubble_pile", "at": Vector3(1.4, 0.0, 2.5), "turn": -60.0, "height": 0.5, "wall": false},
]

## Paper posters (art bible: few, faded, torn); turn as in PROPS.
const POSTERS: Array[Dictionary] = [
	{"file": "_posters/poster_worker_aug_slogan.png", "at": Vector3(5.2, 1.55, -8.0), "turn": 0.0, "size": Vector2(0.78, 1.04)},
	{"file": "_posters/poster_tower_torn_1.png", "at": Vector3(-12.0, 1.0, -5.0), "turn": 90.0, "size": Vector2(0.75, 1.0)},
	{"file": "_posters/poster_family_torn_1.png", "at": Vector3(-4.0, 1.0, -8.0), "turn": 0.0, "size": Vector2(0.75, 1.0)},
]

## Small amber indicators of the technology on the walls; turn as in PROPS.
const INDICATORS: Array[Dictionary] = [
	{"at": Vector3(-6.7, 1.35, -8.0), "turn": 0.0},
	{"at": Vector3(-1.5, 1.2, -8.0), "turn": 0.0},
	{"at": Vector3(-12.0, 1.2, -1.4), "turn": 90.0},
	{"at": Vector3(12.0, 1.25, 3.6), "turn": -90.0},
	{"at": Vector3(-5.0, 1.95, -8.0), "turn": 0.0},
]


## Builds the flat into `parent`, with the hole in the middle when `hole`.
## Returns {props: the rows of ArtProps.make() with their `caption` and `at`
## (where the table put them), monitors: the screens, circles: (x, z, radius)
## and rects: Rect2 (x, z) of what stands on the floor, for a crowd to walk
## round}.
static func build(parent: Node3D, hole: bool = false) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1952
	_environment(parent)
	var wall_material := _wall_material()
	var floor_material := _floor(parent, rng, hole)
	_walls(parent, wall_material)
	_window(parent)
	var stubs := STUBS_HOLE if hole else STUBS
	for stub in stubs:
		_stub(parent, stub, wall_material, rng)
	for poster in POSTERS:
		_poster(parent, poster)
	for indicator in INDICATORS:
		_indicator(parent, indicator)
	var table: Array[Dictionary] = []
	table.append_array(PROPS)
	if hole:
		table.append_array(PROPS_HOLE)
		_hole(parent, rng, floor_material)
	var placed := _props(parent, table)
	_lights(parent, placed["props"])
	var circles: Array[Vector3] = []
	for row: Dictionary in placed["props"]:
		var at: Vector3 = row["at"]
		var size: Vector3 = row["size"]
		if at.y < 0.05 and size.z >= THIN:
			circles.append(Vector3(at.x, at.z, 0.5 * maxf(size.x, size.z)))
	for stub in stubs:
		var from: Vector2 = stub["from"]
		var to: Vector2 = stub["to"]
		var length := from.distance_to(to)
		if length < 0.01:
			circles.append(Vector3(from.x, from.y, 0.45))
			continue
		for step in int(length / 0.5) + 1:
			var point := from.lerp(to, step * 0.5 / length)
			circles.append(Vector3(point.x, point.y, 0.25))
	placed["circles"] = circles
	var rects: Array[Rect2] = []
	if hole:
		rects.append(HOLE)
	placed["rects"] = rects
	return placed


## The direction a thing turned by `turn` degrees looks in (things look along +Z).
static func facing(turn: float) -> Vector3:
	var angle := deg_to_rad(turn)
	return Vector3(sin(angle), 0.0, cos(angle))


static func _props(parent: Node3D, table: Array[Dictionary]) -> Dictionary:
	var holder := Node3D.new()
	holder.name = "Props"
	parent.add_child(holder)
	var rows: Array[Dictionary] = []
	var monitors: Array[Node3D] = []
	for spec in table:
		var row := ArtProps.make(spec["name"], spec["height"])
		var node: Node3D = row["node"]
		var size: Vector3 = row["size"]
		var at: Vector3 = spec["at"]
		if spec["wall"]:
			at += facing(spec["turn"]) * (size.z * 0.5 + 0.02)
		node.position = at
		node.rotation.y = deg_to_rad(spec["turn"])
		holder.add_child(node)
		if at.y < 0.05 and size.z >= THIN:
			# Nobody walks through it: a box of its footprint.
			var body := StaticBody3D.new()
			body.name = "Solid"
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(size.x * 0.85, size.y, size.z * 0.85)
			shape.shape = box
			shape.position.y = size.y * 0.5
			body.add_child(shape)
			node.add_child(body)
		if spec["name"] == "wall_monitor":
			var screen: Node3D = ArtMonitor.new()
			screen.name = "MonitorScreen"
			screen.setup(Vector2(size.x * 0.82, size.y * 0.72))
			screen.position = Vector3(0.0, size.y * 0.5, size.z * 0.5 + 0.012)
			node.add_child(screen)
			monitors.append(screen)
		var label := ArtProps.caption(row)
		label.position = at + Vector3(0.0, size.y + 0.35, 0.0)
		holder.add_child(label)
		row["caption"] = label
		row["at"] = at
		rows.append(row)
	return {"props": rows, "monitors": monitors}


static func _environment(parent: Node3D) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.015, 0.018, 0.025)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.17, 0.2, 0.26)
	environment.ambient_light_energy = 0.4
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.8
	environment.glow_hdr_threshold = 1.0
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.12, 0.14, 0.19)
	environment.fog_density = 0.02
	environment.ssao_enabled = true
	environment.ssao_intensity = 2.5
	environment.ssr_enabled = true
	environment.ssr_max_steps = 48
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	world.environment = environment
	parent.add_child(world)


static func _lights(parent: Node3D, props: Array[Dictionary]) -> void:
	var moon := DirectionalLight3D.new()
	moon.name = "Moonlight"
	moon.rotation_degrees = Vector3(-58.0, 60.0, 0.0)
	moon.light_color = Color(0.6, 0.7, 0.95)
	moon.light_energy = 0.25
	moon.shadow_enabled = true
	moon.shadow_bias = 0.08
	moon.shadow_normal_bias = 3.0
	parent.add_child(moon)
	# The neon tube over the kitchen (the ceiling lamp of the table) and one over the middle.
	var lamp := Vector3(-8.8, 2.6, -7.2)
	for row in props:
		if row["name"] == "ceiling_lamp":
			lamp = row["at"]
			if not row["model"]:
				_neon_tube(parent, lamp + Vector3(0.0, 0.05, 0.0), 1.3)
	_cold_light(parent, "KitchenNeon", lamp + Vector3(0.0, -0.15, 0.6), 2.4, 8.5)
	# The second tube is on the far wall, as in the concept: one under the
	# ceiling in the middle would stand on the screen right over the fighters.
	var far_wall := Vector3(3.2, 2.55, -SIZE.y * 0.5 + 0.08)
	_neon_tube(parent, far_wall, 1.4)
	_cold_light(parent, "FarWallNeon", far_wall + Vector3(0.0, -0.1, 0.7), 2.2, 10.0)
	# Cold light through the window.
	var window := SpotLight3D.new()
	window.name = "WindowLight"
	var outside := Vector3(SIZE.x * 0.5 + 2.5, 3.6, (WINDOW["from"] + WINDOW["to"]) * 0.5)
	# Not in the tree yet: the basis is built by hand (a light looks along -Z).
	window.transform = Transform3D(Basis.looking_at(Vector3(4.0, 0.0, -2.0) - outside, Vector3.UP), outside)
	window.light_color = Color(0.62, 0.72, 0.95)
	window.light_energy = 5.0
	window.spot_range = 18.0
	window.spot_angle = 32.0
	window.shadow_enabled = true
	parent.add_child(window)
	# One small red lamp: the eye of the house's terminal.
	for row in props:
		if row["name"] == "house_ai_terminal":
			var size: Vector3 = row["size"]
			var eye := (row["at"] as Vector3) + Vector3(0.0, size.y * 0.8, 0.0) + facing(90.0) * (size.z * 0.5 + 0.03)
			_small_lamp(parent, "HouseEye", eye, COLOR_RED, 0.45, 1.0)


static func _cold_light(parent: Node3D, label: String, at: Vector3, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.name = label
	light.position = at
	light.light_color = COLOR_COLD
	light.light_energy = energy
	light.omni_range = reach
	# Less: a full highlight on the wet floor is a white blot that outshines the hero.
	light.light_specular = 0.2
	light.shadow_enabled = true
	light.shadow_bias = 0.15
	parent.add_child(light)


static func _neon_tube(parent: Node3D, at: Vector3, length: float) -> void:
	var tube := MeshInstance3D.new()
	tube.name = "NeonTube"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.025
	mesh.height = length
	tube.mesh = mesh
	tube.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	tube.position = at
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(COLOR_COLD.r * 2.2, COLOR_COLD.g * 2.2, COLOR_COLD.b * 2.2)
	tube.material_override = glow
	tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(tube)


static func _small_lamp(parent: Node3D, label: String, at: Vector3, color: Color, energy: float, reach: float) -> void:
	var bulb := MeshInstance3D.new()
	bulb.name = label
	var sphere := SphereMesh.new()
	sphere.radius = 0.035
	sphere.height = 0.07
	bulb.mesh = sphere
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(color.r * 2.5, color.g * 2.5, color.b * 2.5)
	bulb.material_override = glow
	bulb.position = at
	parent.add_child(bulb)
	var light := OmniLight3D.new()
	light.name = label + "Light"
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	parent.add_child(light)


static func _indicator(parent: Node3D, spec: Dictionary) -> void:
	var at: Vector3 = spec["at"] + facing(spec["turn"]) * 0.015
	var lamp := MeshInstance3D.new()
	lamp.name = "Indicator"
	var box := BoxMesh.new()
	box.size = Vector3(0.06, 0.08, 0.02)
	lamp.mesh = box
	var dull := StandardMaterial3D.new()
	dull.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Dull: below the threshold of the glow.
	dull.albedo_color = COLOR_AMBER * 0.9
	lamp.material_override = dull
	lamp.position = at
	lamp.rotation.y = deg_to_rad(spec["turn"])
	parent.add_child(lamp)
	var light := OmniLight3D.new()
	light.name = "IndicatorLight"
	light.position = at + facing(spec["turn"]) * 0.1
	light.light_color = COLOR_AMBER
	light.light_energy = 0.3
	light.omni_range = 1.1
	parent.add_child(light)


## Tiles of 0.6 m in a texture of 8 x 8, each a little lighter or darker, a few
## broken out to the concrete; grey grout between them. Mapped by the world, so
## the pieces of a floor with a hole in it meet tile to tile. Returns its material.
static func _floor(parent: Node3D, rng: RandomNumberGenerator, hole: bool) -> StandardMaterial3D:
	var pixels := 1024
	var cell := int(pixels / float(TILES_PER_TEXTURE))
	var grout := 3
	var image := Image.create_empty(pixels, pixels, false, Image.FORMAT_RGB8)
	image.fill(COLOR_GROUT)
	for i in TILES_PER_TEXTURE:
		for j in TILES_PER_TEXTURE:
			# Close in tone: from above a busy floor is noise around the fighters.
			var shade := rng.randf_range(-0.015, 0.015)
			var color := Color(COLOR_TILE.r + shade, COLOR_TILE.g + shade, COLOR_TILE.b + shade)
			if rng.randf() < 0.025:
				# Broken out: the concrete under it.
				color = Color(0.25, 0.255, 0.27)
			image.fill_rect(Rect2i(i * cell + grout, j * cell + grout, cell - grout * 2, cell - grout * 2), color)
	image.generate_mipmaps()
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.roughness = 0.4
	material.metallic_specular = 0.5
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE / (TILE * TILES_PER_TEXTURE)
	var half := SIZE * 0.5
	var pieces: Array[Rect2] = [Rect2(-half, SIZE)]
	if hole:
		pieces = [
			Rect2(-half.x, -half.y, SIZE.x, HOLE.position.y + half.y),
			Rect2(-half.x, HOLE.end.y, SIZE.x, half.y - HOLE.end.y),
			Rect2(-half.x, HOLE.position.y, HOLE.position.x + half.x, HOLE.size.y),
			Rect2(HOLE.end.x, HOLE.position.y, half.x - HOLE.end.x, HOLE.size.y),
		]
	for piece in pieces:
		var plane := MeshInstance3D.new()
		plane.name = "Floor"
		var mesh := PlaneMesh.new()
		mesh.size = piece.size
		plane.mesh = mesh
		plane.material_override = material
		plane.position = Vector3(piece.get_center().x, 0.0, piece.get_center().y)
		parent.add_child(plane)
	var body := StaticBody3D.new()
	body.name = "FloorBody"
	body.position = Vector3(0.0, -0.5, 0.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SIZE.x, 1.0, SIZE.y)
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
	return material


## The fallen floor: a pit onto the dark floor below, the cut of the slab, slabs
## hanging over it and light broken concrete round it (from above the edge
## reads by the light rubble), rebar sticking out over the drop. Invisible
## walls round it: nobody walks in.
static func _hole(parent: Node3D, rng: RandomNumberGenerator, floor_material: StandardMaterial3D) -> void:
	var hole := Node3D.new()
	hole.name = "Hole"
	parent.add_child(hole)
	var centre := Vector3(HOLE.get_center().x, 0.0, HOLE.get_center().y)
	var pit := StandardMaterial3D.new()
	pit.albedo_color = COLOR_PIT
	pit.roughness = 0.9
	var concrete := StandardMaterial3D.new()
	concrete.albedo_color = COLOR_CONCRETE
	concrete.roughness = 0.95
	var debris := StandardMaterial3D.new()
	debris.albedo_color = COLOR_DEBRIS
	debris.roughness = 0.95
	# The floor below and the sides of the drop.
	_box(hole, "FloorBelow", centre + Vector3(0.0, -HOLE_DEPTH - 0.05, 0.0), Vector3(HOLE.size.x + 2.0, 0.1, HOLE.size.y + 2.0), pit, false)
	var depth := HOLE_DEPTH - SLAB_THICKNESS
	var side_y := -SLAB_THICKNESS - depth * 0.5
	_box(hole, "SideNorth", Vector3(centre.x, side_y, HOLE.position.y - 0.1), Vector3(HOLE.size.x, depth, 0.2), pit, false)
	_box(hole, "SideSouth", Vector3(centre.x, side_y, HOLE.end.y + 0.1), Vector3(HOLE.size.x, depth, 0.2), pit, false)
	_box(hole, "SideWest", Vector3(HOLE.position.x - 0.1, side_y, centre.z), Vector3(0.2, depth, HOLE.size.y), pit, false)
	_box(hole, "SideEast", Vector3(HOLE.end.x + 0.1, side_y, centre.z), Vector3(0.2, depth, HOLE.size.y), pit, false)
	# The cut of the slab.
	var cut_y := -SLAB_THICKNESS * 0.5 - 0.005
	_box(hole, "CutNorth", Vector3(centre.x, cut_y, HOLE.position.y + 0.05), Vector3(HOLE.size.x, SLAB_THICKNESS, 0.1), concrete, false)
	_box(hole, "CutSouth", Vector3(centre.x, cut_y, HOLE.end.y - 0.05), Vector3(HOLE.size.x, SLAB_THICKNESS, 0.1), concrete, false)
	_box(hole, "CutWest", Vector3(HOLE.position.x + 0.05, cut_y, centre.z), Vector3(0.1, SLAB_THICKNESS, HOLE.size.y), concrete, false)
	_box(hole, "CutEast", Vector3(HOLE.end.x - 0.05, cut_y, centre.z), Vector3(0.1, SLAB_THICKNESS, HOLE.size.y), concrete, false)
	var below := OmniLight3D.new()
	below.name = "FloorBelowLight"
	below.position = centre + Vector3(0.0, -HOLE_DEPTH + 0.8, 0.0)
	below.light_color = Color(0.55, 0.65, 0.85)
	below.light_energy = 0.35
	below.omni_range = 4.5
	hole.add_child(below)
	var perimeter := (HOLE.size.x + HOLE.size.y) * 2.0
	# Slabs that broke off but still hang over the drop: the outline is no rectangle.
	# One over each corner, the rest anywhere along the edge.
	var corners := [Vector3(HOLE.position.x, 0.0, HOLE.position.y), Vector3(HOLE.end.x, 0.0, HOLE.position.y),
		Vector3(HOLE.end.x, 0.0, HOLE.end.y), Vector3(HOLE.position.x, 0.0, HOLE.end.y)]
	for index in 14:
		var at: Vector3
		if index < corners.size():
			at = (corners[index] as Vector3).lerp(centre, rng.randf_range(0.08, 0.14))
		else:
			var edge := _edge_point(rng.randf() * perimeter)
			at = (edge["point"] as Vector3) + (edge["inward"] as Vector3) * rng.randf_range(0.2, 0.6)
		var size := Vector3(rng.randf_range(0.8, 1.8), SLAB_THICKNESS, rng.randf_range(0.5, 1.1))
		var slab := _box(hole, "HangingSlab", at + Vector3(0.0, -SLAB_THICKNESS * 0.5 - rng.randf_range(0.0, 0.12), 0.0), size, floor_material, false)
		slab.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.6, 0.6), rng.randf_range(-0.15, 0.15))
	# Light broken concrete along the edge, mostly on the floor round it.
	for index in 34:
		var edge := _edge_point(perimeter * (index + rng.randf()) / 34.0)
		var size := Vector3(rng.randf_range(0.15, 0.5), rng.randf_range(0.1, 0.3), rng.randf_range(0.15, 0.45))
		var out := rng.randf_range(-0.25, 0.7)
		var chunk := _box(hole, "Debris", edge["point"] - (edge["inward"] as Vector3) * out + Vector3(0.0, size.y * 0.4, 0.0), size, debris, false)
		chunk.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
	# Rebar out of the cut, over the drop.
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_REBAR
	for index in 16:
		var edge := _edge_point(rng.randf() * perimeter)
		var inward: Vector3 = edge["inward"]
		var length := rng.randf_range(0.4, 1.0)
		var bar := MeshInstance3D.new()
		bar.name = "Rebar"
		var rod := CylinderMesh.new()
		rod.top_radius = 0.02
		rod.bottom_radius = 0.02
		rod.height = length
		bar.mesh = rod
		bar.material_override = steel
		var tip := (edge["point"] as Vector3) + inward * length * 0.5 + Vector3(0.0, -SLAB_THICKNESS * 0.5, 0.0)
		# A rod lies along `inward`, bent a little down or up.
		bar.transform = Transform3D(Basis(Vector3.UP.cross(inward).normalized(), deg_to_rad(90.0 + rng.randf_range(-25.0, 15.0))), tip)
		hole.add_child(bar)
	# Nobody walks in.
	var walls := StaticBody3D.new()
	walls.name = "HoleEdge"
	hole.add_child(walls)
	for side: Array in [
		[Vector3(centre.x, 0.6, HOLE.position.y), Vector3(HOLE.size.x, 1.2, 0.2)],
		[Vector3(centre.x, 0.6, HOLE.end.y), Vector3(HOLE.size.x, 1.2, 0.2)],
		[Vector3(HOLE.position.x, 0.6, centre.z), Vector3(0.2, 1.2, HOLE.size.y)],
		[Vector3(HOLE.end.x, 0.6, centre.z), Vector3(0.2, 1.2, HOLE.size.y)],
	]:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = side[1]
		shape.shape = box
		shape.position = side[0]
		walls.add_child(shape)


## A point `along` the edge of the hole (from its north-west corner, clockwise)
## and the direction into the hole there: {point, inward}.
static func _edge_point(along: float) -> Dictionary:
	var width := HOLE.size.x
	var height := HOLE.size.y
	var d := fposmod(along, (width + height) * 2.0)
	if d < width:
		return {"point": Vector3(HOLE.position.x + d, 0.0, HOLE.position.y), "inward": Vector3.BACK}
	d -= width
	if d < height:
		return {"point": Vector3(HOLE.end.x, 0.0, HOLE.position.y + d), "inward": Vector3.LEFT}
	d -= height
	if d < width:
		return {"point": Vector3(HOLE.end.x - d, 0.0, HOLE.end.y), "inward": Vector3.FORWARD}
	d -= width
	return {"point": Vector3(HOLE.position.x, 0.0, HOLE.end.y - d), "inward": Vector3.RIGHT}


## The two-tone wall of the texture probe, mapped by the world: the dark paint
## always at the bottom, whitewash above, whichever way the wall runs.
static func _wall_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	var texture := ArtGlb.load_texture(ArtGlb.asset_path(WALL_TEXTURE))
	if texture != null:
		material.albedo_texture = texture
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE / WALL_TILE
	else:
		material.albedo_color = Color(0.4, 0.42, 0.44)
	material.roughness = 0.85
	return material


static func _walls(parent: Node3D, material: StandardMaterial3D) -> void:
	var half := SIZE * 0.5
	var t := WALL_THICKNESS
	var walls := Node3D.new()
	walls.name = "Walls"
	parent.add_child(walls)
	_box(walls, "North", Vector3(0.0, WALL_HEIGHT * 0.5, -half.y - t * 0.5), Vector3(SIZE.x + 2.0 * t, WALL_HEIGHT, t), material, true)
	_box(walls, "West", Vector3(-half.x - t * 0.5, WALL_HEIGHT * 0.5, 0.0), Vector3(t, WALL_HEIGHT, SIZE.y), material, true)
	# The east wall is cut for the window.
	var x := half.x + t * 0.5
	var from: float = WINDOW["from"]
	var to: float = WINDOW["to"]
	var sill: float = WINDOW["sill"]
	var top: float = WINDOW["top"]
	_box(walls, "EastFar", Vector3(x, WALL_HEIGHT * 0.5, (-half.y + from) * 0.5), Vector3(t, WALL_HEIGHT, from + half.y), material, true)
	_box(walls, "EastNear", Vector3(x, WALL_HEIGHT * 0.5, (to + half.y) * 0.5), Vector3(t, WALL_HEIGHT, half.y - to), material, true)
	_box(walls, "UnderWindow", Vector3(x, sill * 0.5, (from + to) * 0.5), Vector3(t, sill, to - from), material, true)
	_box(walls, "OverWindow", Vector3(x, (top + WALL_HEIGHT) * 0.5, (from + to) * 0.5), Vector3(t, WALL_HEIGHT - top, to - from), material, true)
	# The cut of the walls is dark, as in the concept: the whitewash on their
	# tops would draw a light frame around the room.
	var cut := StandardMaterial3D.new()
	cut.albedo_color = Color(0.06, 0.065, 0.08)
	cut.roughness = 0.9
	var cap := 0.03
	_box(walls, "NorthCap", Vector3(0.0, WALL_HEIGHT + cap * 0.5, -half.y - t * 0.5), Vector3(SIZE.x + 2.0 * t, cap, t), cut, false)
	_box(walls, "WestCap", Vector3(-half.x - t * 0.5, WALL_HEIGHT + cap * 0.5, 0.0), Vector3(t, cap, SIZE.y), cut, false)
	_box(walls, "EastCap", Vector3(half.x + t * 0.5, WALL_HEIGHT + cap * 0.5, 0.0), Vector3(t, cap, SIZE.y), cut, false)
	var low := StandardMaterial3D.new()
	low.albedo_color = Color(0.16, 0.17, 0.2)
	low.roughness = 0.6
	_box(walls, "South", Vector3(0.0, NEAR_WALL_HEIGHT * 0.5, half.y + t * 0.5), Vector3(SIZE.x + 2.0 * t, NEAR_WALL_HEIGHT, t), low, true)


## A dark opening to the city: the night beyond, a frame, cold light coming in.
static func _window(parent: Node3D) -> void:
	var from: float = WINDOW["from"]
	var to: float = WINDOW["to"]
	var sill: float = WINDOW["sill"]
	var top: float = WINDOW["top"]
	var x := SIZE.x * 0.5 + WALL_THICKNESS * 0.75
	var night := MeshInstance3D.new()
	night.name = "Night"
	var quad := QuadMesh.new()
	quad.size = Vector2(to - from, top - sill)
	night.mesh = quad
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.07, 0.09, 0.13)
	night.material_override = dark
	night.position = Vector3(x, (sill + top) * 0.5, (from + to) * 0.5)
	night.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	parent.add_child(night)
	var frame := StandardMaterial3D.new()
	frame.albedo_color = COLOR_FRAME
	var inner := SIZE.x * 0.5 + 0.05
	for z in [from + (to - from) / 3.0, from + (to - from) * 2.0 / 3.0]:
		_box(parent, "Mullion", Vector3(inner, (sill + top) * 0.5, z), Vector3(0.08, top - sill, 0.08), frame, false)
	_box(parent, "Transom", Vector3(inner, sill + (top - sill) * 0.62, (from + to) * 0.5), Vector3(0.08, 0.07, to - from), frame, false)
	_box(parent, "Sill", Vector3(inner - 0.05, sill, (from + to) * 0.5), Vector3(0.25, 0.06, to - from + 0.1), frame, false)


## A stub of a knocked-down partition: broken pieces of uneven height along its
## line, rebar sticking out of the top. With no length: a pier.
static func _stub(parent: Node3D, spec: Dictionary, material: StandardMaterial3D, rng: RandomNumberGenerator) -> void:
	var from: Vector2 = spec["from"]
	var to: Vector2 = spec["to"]
	var height: float = spec["height"]
	var stub := Node3D.new()
	stub.name = "Stub"
	parent.add_child(stub)
	var along := to - from
	var length := along.length()
	var tops: Array[Vector3] = []
	if length < 0.01:
		_box(stub, "Pier", Vector3(from.x, height * 0.5, from.y), Vector3(0.6, height, 0.6), material, true)
		for corner in [Vector2(-0.22, -0.22), Vector2(0.22, -0.22), Vector2(-0.22, 0.22), Vector2(0.22, 0.22)]:
			tops.append(Vector3(from.x + corner.x, height, from.y + corner.y))
	else:
		var direction := along / length
		var pieces := maxi(int(length / 0.45), 1)
		var piece := length / pieces
		var turn := atan2(direction.x, direction.y)
		for i in pieces:
			# Lower at the ends, where the partition was broken off.
			var edge := minf(i, pieces - 1 - i)
			var share := rng.randf_range(0.55, 1.0) * (0.75 if edge == 0 else 1.0)
			var piece_height := height * share
			var centre := from + direction * piece * (i + 0.5)
			var block := _box(stub, "Piece", Vector3(centre.x, piece_height * 0.5, centre.y), Vector3(0.25, piece_height, piece + 0.01), material, true)
			block.rotation.y = turn
			if rng.randf() < 0.5:
				tops.append(Vector3(centre.x, piece_height, centre.y))
	var steel := StandardMaterial3D.new()
	steel.albedo_color = COLOR_REBAR
	steel.roughness = 0.7
	for top in tops:
		var bar := MeshInstance3D.new()
		bar.name = "Rebar"
		var rod := CylinderMesh.new()
		rod.top_radius = 0.02
		rod.bottom_radius = 0.02
		var rise := rng.randf_range(0.3, 0.75)
		rod.height = rise
		bar.mesh = rod
		bar.material_override = steel
		bar.position = top + Vector3(rng.randf_range(-0.08, 0.08), rise * 0.45, rng.randf_range(-0.08, 0.08))
		bar.rotation_degrees = Vector3(rng.randf_range(-20.0, 20.0), 0.0, rng.randf_range(-20.0, 20.0))
		stub.add_child(bar)


## A paper poster on a wall: a quad just off the wall, its red muted.
static func _poster(parent: Node3D, spec: Dictionary) -> void:
	var texture := ArtGlb.load_texture(ArtGlb.asset_path(ART_FOLDER).path_join(spec["file"]))
	if texture == null:
		return
	var size: Vector2 = spec["size"]
	var poster := MeshInstance3D.new()
	poster.name = "Poster"
	var quad := QuadMesh.new()
	quad.size = size
	poster.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = POSTER_SHADER
	material.set_shader_parameter(&"poster", texture)
	poster.material_override = material
	poster.position = (spec["at"] as Vector3) + facing(spec["turn"]) * 0.015 + Vector3(0.0, size.y * 0.5, 0.0)
	poster.rotation.y = deg_to_rad(spec["turn"])
	poster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(poster)


## A box; `solid`: something walks into it (a static body with its shape).
static func _box(parent: Node3D, label: String, centre: Vector3, extent: Vector3, material: Material, solid: bool) -> Node3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var box := BoxMesh.new()
	box.size = extent
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	if not solid:
		mesh_instance.position = centre
		parent.add_child(mesh_instance)
		return mesh_instance
	var body := StaticBody3D.new()
	body.name = label + "Body"
	body.position = centre
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = extent
	shape.shape = box_shape
	body.add_child(shape)
	body.add_child(mesh_instance)
	parent.add_child(body)
	return body
