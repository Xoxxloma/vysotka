## Rules §8х.2 (task 21, idea 7): breakthrough 2's scene «Дело» - a rich flat
## of a real tower at night, of ready props: a wardrobe, portraits, a chandelier,
## a carpet (a primitive's), the safe (teacher_cabinet, a stand-in). The hero
## knelt at the safe, the doctor at the door, the engineer at the panel
## (electrical_panel). His drum sparks white static (the glitch's look, task 57; was violet), he falls;
## «Обнаружен посторонний» (SCENE_JOB_LINE: the flat's alarm, no voice). In the
## dark the doctor and the engineer lean to him. No car (no headlights here),
## no signal of the house, no red; warm is the reality (the chandelier).
class_name JobScene
extends BeforeTheJob

const LINE := &"SCENE_JOB_LINE"
const ROOM := Vector3(9.0, 2.8, 7.0)
const WALL := 0.15
const PARQUET := Color(0.27, 0.17, 0.1)
const WALLPAPER := Color(0.17, 0.22, 0.18)
const PANELLING := Color(0.2, 0.12, 0.07)
const PANELLING_HEIGHT := 0.9
const CARPET := Color(0.22, 0.25, 0.38)
const CARPET_EDGE := Color(0.44, 0.32, 0.14)
const CURTAIN := Color(0.26, 0.22, 0.12)
const BRASS := Color(0.62, 0.48, 0.22)
## The window: the night's sky behind it, dim, its frame's cross over it.
const NIGHT_WINDOW := Color(0.2, 0.25, 0.38)
const WINDOW_SIZE := Vector2(0.9, 1.1)
const WINDOW_AT := Vector3(0.75, 1.75, 0.0)
const WINDOW_GLOW := 0.3
const CHANDELIER_LIGHT := 1.6
const CHANDELIER_AT := Vector3(0.0, 2.0, -0.6)
const SAFE_AT := Vector3(2.5, 0.0, -3.05)
const SAFE_SIZE := Vector3(0.9, 1.3, 0.6)
const KNEEL_AT := Vector3(2.5, 0.0, -2.15)
const PANEL_AT := Vector3(4.34, 1.1, -0.6)
const ENGINEER_AT := Vector3(3.7, 0.0, -0.6)
const DOOR_AT := Vector3(-4.42, 0.0, 0.9)
const DOCTOR_AT := Vector3(-3.75, 0.0, 0.9)
## The steps' seconds.
const MOVE := 5.5
const BEFORE_SPARK := 0.6
const SPARK_SEC := 0.5
const LINE_SEC := 2.6
const DARK_SEC := 0.5
const LEAN_SEC := 0.6
const LEAN_HOLD := 1.0
const LEAN_DARK := 0.3
## The spark: its flicker's beats and its light.
const SPARK_BEATS := 6
const SPARK_ENERGY := 6.0
const SPARKS := 8
const KNEEL := "kneeling_inspect"
const FALL := "death_knee"

var spark_light: OmniLight3D


func scene_name() -> String:
	return "JobScene"


func _build() -> void:
	focus = Vector3(1.6, 0.6, -1.7)
	_build_flat()
	_build_crew()


func _environment() -> Environment:
	var inside := Environment.new()
	inside.background_mode = Environment.BG_COLOR
	inside.background_color = Color(0.01, 0.01, 0.015)
	inside.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	inside.ambient_light_color = Color(0.42, 0.36, 0.3)
	inside.ambient_light_energy = 0.3
	inside.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	inside.glow_enabled = true
	inside.glow_intensity = 0.6
	return inside


## The flat: the parquet, three walls (the camera's side open) papered over
## the panelling, the carpet, the things.
func _build_flat() -> void:
	var half := ROOM * 0.5
	_box(Vector3(ROOM.x, 0.2, ROOM.z), Vector3(0.0, -0.1, 0.0), PARQUET).name = "Parquet"
	for wall: Array in [
		[Vector3(ROOM.x, ROOM.y, WALL), Vector3(0.0, half.y, -half.z - WALL * 0.5), Vector3(0.0, 0.0, 1.0)],
		[Vector3(WALL, ROOM.y, ROOM.z), Vector3(-half.x - WALL * 0.5, half.y, 0.0), Vector3(1.0, 0.0, 0.0)],
		[Vector3(WALL, ROOM.y, ROOM.z), Vector3(half.x + WALL * 0.5, half.y, 0.0), Vector3(-1.0, 0.0, 0.0)],
	]:
		var size: Vector3 = wall[0]
		var centre: Vector3 = wall[1]
		var inward: Vector3 = wall[2]
		_box(size, centre, WALLPAPER).name = "Wall"
		# The panelling: dark wood to PANELLING_HEIGHT on its inner face.
		var panel_size := Vector3(size.x if inward.z != 0.0 else 0.04, PANELLING_HEIGHT, size.z if inward.x != 0.0 else 0.04)
		_box(panel_size, Vector3(centre.x, PANELLING_HEIGHT * 0.5, centre.z) + inward * (WALL * 0.5 + 0.02), PANELLING).name = "Panelling"
	# The carpet: deep blue in an ochre border.
	_box(Vector3(4.4, 0.02, 3.2), Vector3(0.2, 0.01, 0.1), CARPET_EDGE).name = "CarpetEdge"
	_box(Vector3(4.0, 0.025, 2.8), Vector3(0.2, 0.014, 0.1), CARPET).name = "Carpet"
	var north := -half.z
	_prop("wardrobe", Vector3(-2.9, 0.0, north + 0.36), 0.0, Vector3(1.02, 2.0, 0.7))
	_prop("wall_portrait", Vector3(-1.5, 1.35, north + 0.01), 0.0, Vector3(0.5, 0.65, 0.03), true)
	_prop("wall_portrait", Vector3(-0.75, 1.35, north + 0.01), 0.0, Vector3(0.5, 0.65, 0.03), true)
	_prop("teacher_cabinet", SAFE_AT, 0.0, SAFE_SIZE)
	# The window: the night behind it, its frame's cross, curtains either side.
	var window := Vector3(WINDOW_AT.x, WINDOW_AT.y, north + 0.01)
	_box(Vector3(WINDOW_SIZE.x, WINDOW_SIZE.y, 0.03), window, NIGHT_WINDOW, WINDOW_GLOW).name = "Window"
	_box(Vector3(0.05, WINDOW_SIZE.y, 0.05), window + Vector3(0.0, 0.0, 0.02), PANELLING).name = "WindowFrame"
	_box(Vector3(WINDOW_SIZE.x, 0.05, 0.05), window + Vector3(0.0, 0.1, 0.02), PANELLING).name = "WindowFrame"
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.3, 1.7, 0.06), Vector3(window.x + side * (WINDOW_SIZE.x * 0.5 + 0.12), window.y - 0.15, north + 0.05), CURTAIN).name = "Curtain"
	# The panel on the east wall, the door in the west one.
	_prop("electrical_panel", PANEL_AT, -90.0, Vector3(0.6, 0.8, 0.2))
	_box(Vector3(0.06, 2.1, 1.0), DOOR_AT + Vector3(0.0, 1.05, 0.0), PANELLING.lightened(0.12)).name = "Door"
	_box(Vector3(0.05, 0.05, 0.05), DOOR_AT + Vector3(0.06, 1.0, -0.38), BRASS, 0.4).name = "DoorKnob"
	# The chandelier and its warm light: the reality.
	_build_chandelier()


## A chandelier of brass: a ring, its arms' candles warm, on a rod from above.
func _build_chandelier() -> void:
	var holder := Node3D.new()
	holder.name = "Chandelier"
	holder.position = CHANDELIER_AT
	add_child(holder)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = BRASS
	brass.metallic = 0.6
	brass.roughness = 0.45
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.36
	torus.outer_radius = 0.4
	ring.mesh = torus
	ring.material_override = brass
	holder.add_child(ring)
	var rod := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.015
	stick.bottom_radius = 0.015
	stick.height = 0.8
	rod.mesh = stick
	rod.material_override = brass
	rod.position = Vector3(0.0, 0.4, 0.0)
	holder.add_child(rod)
	var flame := StandardMaterial3D.new()
	flame.albedo_color = WARM
	flame.emission_enabled = true
	flame.emission = WARM
	flame.emission_energy_multiplier = 3.0
	for i in 6:
		var angle := TAU * i / 6.0
		var candle := MeshInstance3D.new()
		var bulb := SphereMesh.new()
		bulb.radius = 0.045
		bulb.height = 0.11
		candle.mesh = bulb
		candle.material_override = flame
		candle.position = Vector3(cos(angle) * 0.38, 0.07, sin(angle) * 0.38)
		holder.add_child(candle)
	var light := OmniLight3D.new()
	light.name = "ChandelierLight"
	light.light_color = WARM
	light.light_energy = CHANDELIER_LIGHT
	light.omni_range = 7.0
	light.shadow_enabled = true
	light.position = Vector3(0.0, -0.1, 0.0)
	holder.add_child(light)


func _build_crew() -> void:
	var hero := _figure(&"hero", KNEEL_AT, 180.0, PackedStringArray([clip_file("engineer", KNEEL)]), PackedStringArray([clip_file("hero", FALL)]), false, MixamoClip.HIPS_ALL)
	_add_bracelet(hero)
	_figure(&"doctor", DOCTOR_AT, -90.0, PackedStringArray([clip_file("engineer", "wiping_sweat")]), PackedStringArray([clip_file("engineer", KNEEL)]))
	_figure(&"engineer", ENGINEER_AT, 90.0, PackedStringArray([clip_file("engineer", "working_device")]), PackedStringArray([clip_file("engineer", KNEEL)]))


func steps() -> Array[Dictionary]:
	var near := _camera_at(CAMERA_TO)
	return [
		{"kind": &"glitch", "sec": GLITCH_SEC},
		{"kind": &"fade", "to": 0.0, "sec": FADE_IN_SEC},
		{"kind": &"camera", "at": near.origin, "look": AT + focus, "sec": MOVE},
		{"kind": &"wait", "sec": BEFORE_SPARK},
		{"kind": &"call", "call": spark, "sec": SPARK_SEC},
		{"kind": &"call", "call": act.bind(&"hero", FALL), "sec": 0.0},
		{"kind": &"subtitle", "key": LINE, "sec": LINE_SEC},
		{"kind": &"fade", "to": 1.0, "sec": DARK_SEC},
		{"kind": &"call", "call": lean, "sec": 0.0},
		{"kind": &"fade", "to": LEAN_DARK, "sec": LEAN_SEC},
		{"kind": &"wait", "sec": LEAN_HOLD},
		{"kind": &"fade", "to": 1.0, "sec": FADE_OUT_SEC},
	] as Array[Dictionary]


## His drum sparks: a white discharge at the bracelet (the glitch's: task 57,
## was violet) - its light flickering, sparks flying, the band white a moment.
func spark() -> void:
	var hero := actors.get(&"hero") as Node3D
	if hero == null:
		return
	var band := find_child("Band", true, false) as MeshInstance3D
	var at := band.global_position if band != null else hero.global_position + Vector3(0.0, 1.0, 0.0)
	spark_light = OmniLight3D.new()
	spark_light.name = "Spark"
	spark_light.light_color = Palette.GLITCH
	spark_light.omni_range = 3.5
	spark_light.light_energy = 0.0
	add_child(spark_light)
	spark_light.global_position = at
	var sparks := Node3D.new()
	sparks.name = "Sparks"
	add_child(sparks)
	sparks.global_position = at
	var hot := StandardMaterial3D.new()
	hot.albedo_color = Palette.GLITCH_HOT
	hot.emission_enabled = true
	hot.emission = Palette.GLITCH_HOT
	hot.emission_energy_multiplier = 6.0
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for i in SPARKS:
		var piece := MeshInstance3D.new()
		var stick := BoxMesh.new()
		stick.size = Vector3(0.012, 0.012, rng.randf_range(0.12, 0.32))
		piece.mesh = stick
		piece.material_override = hot
		piece.rotation = Vector3(rng.randf() * TAU, rng.randf() * TAU, 0.0)
		piece.position = Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(-0.1, 0.2), rng.randf_range(-0.15, 0.15))
		sparks.add_child(piece)
	var was: Material = band.material_override if band != null else null
	if band != null:
		band.material_override = hot
	var flicker := create_tween()
	for beat in SPARK_BEATS:
		flicker.tween_property(spark_light, ^"light_energy", SPARK_ENERGY if beat % 2 == 0 else SPARK_ENERGY * 0.2, SPARK_SEC / float(SPARK_BEATS))
		flicker.tween_callback(func() -> void: sparks.rotate_y(rng.randf() * TAU))
	flicker.tween_property(spark_light, ^"light_energy", 0.0, 0.3)
	flicker.tween_callback(func() -> void:
		sparks.queue_free()
		if band != null and is_instance_valid(band):
			band.material_override = was)


## In the dark: the doctor and the engineer knelt by him, leaning to him.
func lean() -> void:
	var hero := actors.get(&"hero") as Node3D
	if hero == null:
		return
	var down := hero.position
	for row: Array in [[&"doctor", Vector3(-0.8, 0.0, 0.4), 0.45], [&"engineer", Vector3(0.75, 0.0, 0.5), 0.35]]:
		var who: StringName = row[0]
		var figure := actors.get(who) as Node3D
		if figure == null:
			continue
		figure.position = down + (row[1] as Vector3)
		var to_him := down - figure.position
		figure.rotation.y = atan2(to_him.x, to_him.z)
		pose(who, KNEEL, float(row[2]))
