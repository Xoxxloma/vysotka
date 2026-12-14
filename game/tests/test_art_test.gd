extends TestCase
## The art test scene (docs/tasks/01_test_room.md) loads headless: the room,
## the two characters with their animations, the props (or their boxes), the
## triangle counter. A clone without Git LFS has no models: the characters are
## grey capsules, and the checks of the models are skipped, not failed.

const ART_SCENE := preload("res://art_test/art_test.tscn")
const ArtGlb := preload("res://art_test/art_glb.gd")
const ArtProps := preload("res://art_test/art_props.gd")
const ArtFlat := preload("res://art_test/art_flat.gd")
const HERO_FILE := "assets/characters/hero/fixed.glb"
const BRUTE_FILE := "assets/characters/brute/fixed.glb"
const CREEP_FILE := "assets/characters/creep_blades/fixed.glb"
## The props of the workers' tier (the list of art_props.gd).
const PROP_COUNT := 26


## The art scene; `room` empty: the gutted flat, the default.
func _scene(room: StringName = &"") -> Node3D:
	var scene: Node3D = ART_SCENE.instantiate()
	if not room.is_empty():
		scene.set(&"room_kind", room)
	add_node(scene)
	return scene


func _check_actor(actor: Node, file: String, height: float, walk: String, label: String) -> void:
	check(actor != null, "%s is in the scene" % label)
	if actor == null:
		return
	if not ArtGlb.is_glb(ArtGlb.asset_path(file)):
		# No model in this clone: a grey capsule stands in, and that is all.
		check(not actor.call(&"has_model"), "%s: no file, a capsule" % label)
		return
	check(actor.call(&"has_model"), "%s: the model of the art folder is loaded" % label)
	var names: PackedStringArray = actor.call(&"animations")
	check(names.size() >= 2, "%s has its animations: %s" % [label, names])
	check(names.has(walk), "%s can walk" % label)
	var shown: float = actor.get(&"file_height") * actor.get(&"model_scale")
	check_near(shown, height, "%s stands %.1f m tall" % [label, height], 0.02)
	check(actor.get(&"triangles") > 5000, "%s is counted: %d triangles" % [label, actor.get(&"triangles")])


func test_the_art_scene_loads_with_both_characters() -> bool:
	var scene := _scene()
	await physics_frames(2)
	_check_actor(scene.get(&"hero"), HERO_FILE, 1.8, "Walking", "the hero")
	_check_actor(scene.get(&"brute"), BRUTE_FILE, 2.3, "Walking", "the brute")
	var props: Array = scene.get(&"props")
	check_eq(props.size(), ArtFlat.PROPS.size(), "the flat stands every row of its table, as a model or a box")
	var counter: String = scene.call(&"counter_text")
	check(counter.contains("сцена:") and counter.contains("герой:"), "the triangle counter is on the screen")
	check(scene.get(&"scene_triangles") > 0, "and counts something")
	return true


func test_outline_and_captions_switch() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node = scene.get(&"hero")
	var meshes := hero.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(), "the hero has a mesh, model or capsule")
	if meshes.is_empty():
		return true
	var mesh := meshes[0] as MeshInstance3D
	scene.call(&"set_highlight", &"outline")
	check(mesh.material_overlay != null, "the outline mode puts it on")
	var color: Color = (hero.call(&"outline_material") as ShaderMaterial).get_shader_parameter(&"outline_color")
	check(color.g > color.r and color.b > color.r, "the hero's outline is turquoise: %s" % color)
	var brute: Node = scene.get(&"brute")
	var enemy: Color = (brute.call(&"outline_material") as ShaderMaterial).get_shader_parameter(&"outline_color")
	check(enemy.r > 0.8 and enemy.g < 0.3, "the brute's is red: %s" % enemy)
	scene.call(&"set_outline", false)
	check(mesh.material_overlay == null, "O takes it off")
	scene.call(&"set_outline", true)
	check(mesh.material_overlay != null, "and puts it back")
	scene.call(&"set_captions", false)
	for row: Dictionary in scene.get(&"props"):
		check(not (row["caption"] as Label3D).visible, "the caption of %s is off" % row["name"])
	scene.call(&"set_captions", true)
	return true


func test_the_brute_walks_up_to_the_hero_and_stops() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node3D = scene.get(&"hero")
	var brute: Node3D = scene.get(&"brute")
	var start := hero.global_position.distance_to(brute.global_position)
	await physics_frames(30)
	var later := hero.global_position.distance_to(brute.global_position)
	check(later < start - 0.5, "the brute comes closer: %.2f -> %.2f m" % [start, later])
	brute.global_position = hero.global_position + Vector3(2.6, 0.0, 0.0)
	await physics_frames(60)
	var close := hero.global_position.distance_to(brute.global_position)
	check(close > 1.5 and close < 2.0, "and stops beside him: %.2f m" % close)
	return true


## Every file under `folder`, with its path.
func _files_under(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(folder):
		return out
	for file in DirAccess.get_files_at(folder):
		out.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_files_under(folder.path_join(sub)))
	return out


func test_models_are_read_with_their_textures_in_memory() -> bool:
	# A window run would otherwise extract the images into assets/ (a headless
	# one does not, so the check of the files below cannot see it here).
	check_eq(ArtGlb.new_state().handle_binary_image, GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED,
		"the textures of a GLB stay in memory")
	return true


func test_loading_writes_nothing_into_the_art_folder() -> bool:
	# assets/ is the source of truth under Git LFS: only the asset skill writes
	# there. GLTFDocument would extract the embedded images beside the GLB, as
	# <name of the GLB>_<image>.png. The characters' folders and the folder of
	# every prop model the scene loads; only such files are looked for, since
	# the asset skill may be writing its own (logs, thumbnails) there meanwhile.
	var watched := PackedStringArray([ArtGlb.asset_path("assets/characters")])
	for name in ArtProps.found_models():
		watched.append(ArtGlb.asset_path(ArtProps.FOLDER).path_join(name))
	var before := {}
	for folder in watched:
		for path in _files_under(folder):
			before[path] = true
	_scene()
	await physics_frames(2)
	var appeared := PackedStringArray()
	for folder in watched:
		for path in _files_under(folder):
			var file := path.get_file()
			var extracted := (file.begins_with("fixed_") or file.begins_with("model_")) and not file.begins_with("model_thumb")
			if extracted and not before.has(path):
				appeared.append(path)
	# Not removed here: a file somebody else wrote meanwhile must not be lost.
	check(appeared.is_empty(), "loading the models wrote nothing beside them: %s" % ", ".join(appeared))
	return true


func test_the_export_leaves_the_art_test_out() -> bool:
	var presets := ConfigFile.new()
	check_eq(presets.load("res://export_presets.cfg"), OK, "the export presets are read")
	var filter: String = presets.get_value("preset.0", "exclude_filter", "")
	check(filter.contains("art_test/*"), "the build has no art test: %s" % filter)
	check(filter.contains("tests/*"), "nor tests")
	return true


# --- ways to pick the characters out (key O) -----------------------------------

const ArtFocus := preload("res://art_test/art_focus.gd")


func _stand(scene: Node3D, hero_at: Vector3, hero_looks: Vector3, brute_at: Vector3) -> void:
	var hero: Node3D = scene.get(&"hero")
	var brute: Node3D = scene.get(&"brute")
	hero.global_position = hero_at
	hero.call(&"face", hero_looks)
	brute.global_position = brute_at


func test_o_goes_through_the_four_highlights() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node = scene.get(&"hero")
	var brute: Node = scene.get(&"brute")
	check_eq(scene.call(&"highlight_mode"), &"spot", "the spot at the start: the author's choice for now")
	check(hero.call(&"is_spot_visible") and brute.call(&"is_spot_visible"), "a spot under both")
	scene.call(&"set_highlight", &"outline")
	check_eq(scene.call(&"highlight_mode"), &"outline", "the outline")
	check(hero.call(&"is_outline_on") and not hero.call(&"is_spot_visible"), "outline: an outline, no spot")
	check(String(scene.call(&"highlight_text")).contains("обводка"), "the mode is written on the screen")
	scene.call(&"cycle_highlight")
	check_eq(scene.call(&"highlight_mode"), &"spot", "O: the spot")
	check(not hero.call(&"is_outline_on") and not brute.call(&"is_outline_on"), "spot: no outline")
	check(hero.call(&"is_spot_visible") and brute.call(&"is_spot_visible"), "a spot under both")
	check(String(scene.call(&"highlight_text")).contains("пятно"), "and says so")
	# The brute in front of the hero, close: in focus.
	_stand(scene, Vector3(0.0, 0.0, 2.0), Vector3(1.0, 0.0, 0.0), Vector3(2.0, 0.0, 2.0))
	scene.call(&"cycle_highlight")
	check_eq(scene.call(&"highlight_mode"), &"focus", "O: the focus")
	await physics_frames(1)
	check(hero.call(&"is_spot_visible"), "focus: the hero always has his spot")
	check(brute.call(&"is_spot_visible"), "the brute in focus has his")
	check(not brute.call(&"is_outline_on"), "and no outline")
	# The hero turns away: the brute is behind him, out of focus.
	hero.call(&"face", Vector3(-1.0, 0.0, 0.0))
	await physics_frames(1)
	check(not brute.call(&"is_spot_visible"), "an enemy out of focus has no spot")
	check(hero.call(&"is_spot_visible"), "the hero still has his")
	scene.call(&"cycle_highlight")
	check_eq(scene.call(&"highlight_mode"), &"none", "O: nothing")
	await physics_frames(1)
	for actor: Node in [hero, brute]:
		check(not actor.call(&"is_outline_on") and not actor.call(&"is_spot_visible"), "none: nothing on %s" % actor.name)
	scene.call(&"cycle_highlight")
	check_eq(scene.call(&"highlight_mode"), &"outline", "and round again")
	check(not scene.call(&"set_highlight", &"sparkles"), "an unknown mode is refused")
	check_eq(scene.call(&"highlight_mode"), &"outline", "and changes nothing")
	return true


func test_the_spot_is_no_telegraph() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node = scene.get(&"hero")
	var brute: Node = scene.get(&"brute")
	var hero_spot: Decal = hero.get(&"spot")
	var brute_spot: Decal = brute.get(&"spot")
	check(hero_spot != null and brute_spot != null, "both have a spot")
	if hero_spot == null or brute_spot == null:
		return true
	check_near(hero_spot.size.x * 0.5, 0.7, "the hero's spot: 0.7 m of radius", 0.01)
	check_near(hero_spot.albedo_mix, 0.6, "and denser than an enemy's", 0.001)
	check(brute_spot.albedo_mix < hero_spot.albedo_mix, "the enemy's stays as it was")
	check(brute_spot.size.x > hero_spot.size.x, "the brute's is wider, by his body: %.2f m" % (brute_spot.size.x * 0.5))
	# The telegraph of an attack is an unshaded fill at 0.5-0.85 with a bright
	# ring that grows; the spot tints the lit floor, weaker, and never changes.
	check(brute_spot.albedo_mix < 0.5, "the spot tints the floor less than a telegraph covers it")
	check_eq(brute_spot.cull_mask, 1, "it lands on the floor (layer 1) only")
	var meshes := brute.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty() and (meshes[0] as MeshInstance3D).layers == 2, "the characters are on layer 2, under no spot")
	# A radial fill: 0 is the middle of the disc, 1 its edge (a headless run has
	# no image of the texture, its gradient is what it is drawn from).
	var gradient := (brute_spot.texture_albedo as GradientTexture2D).gradient
	var middle := gradient.sample(0.0)
	var edge := gradient.sample(1.0)
	check(middle.a > 0.8 and edge.a < 0.05, "it fades from the middle to nothing: %.2f -> %.2f" % [middle.a, edge.a])
	var steps := PackedFloat32Array()
	for i in 11:
		steps.append(gradient.sample(i / 10.0).a)
	var never_up := true
	for i in range(1, steps.size()):
		never_up = never_up and steps[i] <= steps[i - 1] + 0.001
	check(never_up, "with no rim on the way out: %s" % steps)
	check(middle.r < 0.5 and middle.r > middle.g * 4.0, "the enemy's is dark red: %s" % middle)
	var hero_middle := (hero_spot.texture_albedo as GradientTexture2D).gradient.sample(0.0)
	check(hero_middle.g > hero_middle.r and hero_middle.b > hero_middle.r, "the hero's is turquoise: %s" % hero_middle)
	return true


func test_the_enemy_in_focus() -> bool:
	var near := Node3D.new()
	var far := Node3D.new()
	var behind := Node3D.new()
	var aside := Node3D.new()
	for node: Node3D in [near, far, behind, aside]:
		add_node(node)
	var hero_at := Vector3(0.0, 0.0, 0.0)
	var looks := Vector3(0.0, 0.0, -1.0)
	near.global_position = Vector3(0.0, 0.0, -2.0)
	far.global_position = Vector3(0.5, 0.0, -2.8)
	behind.global_position = Vector3(0.0, 0.0, 1.0)
	aside.global_position = Vector3(2.0, 0.0, 0.0)
	check(ArtFocus.enemy_in_focus(hero_at, looks, [near, far, behind]) == near, "the nearest in front, wherever it is on the list")
	check(ArtFocus.enemy_in_focus(hero_at, looks, [far, near]) == near, "first or last")
	check(ArtFocus.enemy_in_focus(hero_at, looks, [behind]) == null, "not one behind, however close")
	check(ArtFocus.enemy_in_focus(hero_at, looks, [far]) == far, "2.85 m in front is within reach")
	far.global_position = Vector3(0.0, 0.0, -3.2)
	check(ArtFocus.enemy_in_focus(hero_at, looks, [far]) == null, "3.2 m is too far")
	# 90 degrees aside: outside the 160-degree arc (80 each way).
	check(ArtFocus.enemy_in_focus(hero_at, looks, [aside]) == null, "not one straight to the side")
	aside.global_position = Vector3(1.5, 0.0, -0.4)
	check(ArtFocus.enemy_in_focus(hero_at, looks, [aside]) == aside, "75 degrees aside still is")
	check(ArtFocus.enemy_in_focus(hero_at, Vector3.ZERO, [near]) == null, "no direction, no focus")
	return true


# --- the gutted communal flat ---------------------------------------------------

const ArtMonitor := preload("res://art_test/art_monitor.gd")


func test_the_flat_stands_its_props_by_the_table() -> bool:
	var scene := _scene()
	await physics_frames(1)
	check_eq(scene.get(&"room_kind"), &"gutted_flat", "the gutted flat is the room by default")
	var rows: Array = scene.get(&"props")
	check_eq(rows.size(), ArtFlat.PROPS.size(), "a prop for every row of the table")
	for index in mini(rows.size(), ArtFlat.PROPS.size()):
		var spec: Dictionary = ArtFlat.PROPS[index]
		var row: Dictionary = rows[index]
		var node: Node3D = row["node"]
		check_eq(row["name"], spec["name"], "row %d is %s" % [index, spec["name"]])
		check_near(rad_to_deg(node.rotation.y), spec["turn"], "%s turned as the table says" % spec["name"], 0.01)
		var size: Vector3 = row["size"]
		var at: Vector3 = spec["at"]
		if spec["wall"]:
			# Against the wall: its back on the point of the table.
			var back := node.position - ArtFlat.facing(spec["turn"]) * (size.z * 0.5 + 0.02)
			check(back.distance_to(at) < 0.01, "%s has its back on the wall at %s: %s" % [spec["name"], at, back])
		else:
			check(node.position.distance_to(at) < 0.01, "%s stands at %s: %s" % [spec["name"], at, node.position])
		check_near(size.y, spec["height"], "%s is %.2f m tall" % [spec["name"], spec["height"]], 0.02 + spec["height"] * 0.35)
	var names: Array[String] = []
	for spec: Dictionary in ArtFlat.PROPS:
		names.append(spec["name"])
	for name: String in ArtProps.LIST:
		if not ArtProps.DOOR_KINDS.has(name):
			check(names.has(name), "%s of the list stands in the flat" % name)
	return true


func test_the_doors_of_the_flat_mix_as_the_art_bible_says() -> bool:
	# Art bible, "Двери": padded 60 %, iron 30 %, bricked up 10 %.
	var count := {"padded": 0, "iron": 0, "bricked": 0}
	var far_wall := {}
	for spec: Dictionary in ArtFlat.PROPS:
		var kind: String = ArtProps.DOOR_KINDS.get(spec["name"], "")
		if kind.is_empty():
			continue
		count[kind] += 1
		if is_equal_approx(spec["turn"], 0.0) and is_equal_approx((spec["at"] as Vector3).z, -ArtFlat.SIZE.y * 0.5):
			far_wall[kind] = true
	var doors: int = count["padded"] + count["iron"] + count["bricked"]
	check(doors >= 6, "a flat of many rooms has many doors: %d" % doors)
	check_near(count["padded"] / float(doors), 0.6, "padded about 60 %%: %s" % count, 0.1)
	check_near(count["iron"] / float(doors), 0.3, "iron about 30 %%: %s" % count, 0.1)
	check(count["bricked"] >= 1 and count["bricked"] < count["iron"], "bricked up the fewest: %s" % count)
	check_eq(far_wall.size(), 3, "each kind on the far wall, the one the camera looks at: %s" % [far_wall.keys()])
	return true


func test_the_monitor_turns_its_pictures_and_a_glitch_ripples_it() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var monitors: Array = scene.get(&"monitors")
	check_eq(monitors.size(), 1, "the flat has its wall monitor")
	if monitors.is_empty():
		return true
	var screen: Node = monitors[0]
	check(screen.is_in_group(ArtMonitor.GROUP), "every screen answers the glitch of the room")
	var pictures: Array = screen.get(&"pictures")
	if ArtGlb.is_glb(ArtGlb.asset_path(ArtProps.FOLDER).path_join("wall_monitor").path_join("model.glb")):
		check(pictures.size() >= 2, "the pictures of _screens are read: %s" % screen.get(&"picture_names"))
	if pictures.size() >= 2:
		var first: int = screen.call(&"current_index")
		screen.call(&"advance", ArtMonitor.PICTURE_SEC * 0.5)
		check_eq(screen.call(&"current_index"), first, "a picture stays a few seconds")
		screen.call(&"advance", ArtMonitor.PICTURE_SEC * 0.5 + 0.01)
		check(screen.call(&"current_index") != first, "then the next one: %s" % screen.call(&"current_picture"))
		check(screen.call(&"noise_amount") > 0.5, "with a short static between them")
		screen.call(&"advance", ArtMonitor.NOISE_SEC)
		check_near(screen.call(&"noise_amount"), 0.0, "which passes")
	check_near(screen.call(&"glitch_amount"), 0.0, "no ripple without a glitch")
	scene.call(&"glitch_monitors")
	check_near(screen.call(&"glitch_amount"), 1.0, "G: every monitor ripples with static")
	screen.call(&"advance", ArtMonitor.GLITCH_SEC * 0.5)
	check(screen.call(&"glitch_amount") > 0.3, "for a moment")
	screen.call(&"advance", ArtMonitor.GLITCH_SEC)
	check_near(screen.call(&"glitch_amount"), 0.0, "and back")
	return true


func test_the_old_arena_is_still_there() -> bool:
	var scene := _scene(&"arena")
	await physics_frames(1)
	check_eq(scene.get(&"room_kind"), &"arena", "room=arena")
	# The list, and every model of the tier's folder that is not on it (task 4 brought eleven).
	var extra := 0
	for name in ArtProps.found_models():
		if not ArtProps.LIST.has(name):
			extra += 1
	check_eq(ArtProps.LIST.size(), PROP_COUNT, "the list of art_props.gd")
	check_eq((scene.get(&"props") as Array).size(), PROP_COUNT + extra, "every prop of the list along its walls, and every other model found")
	check_eq((scene.get(&"monitors") as Array).size(), 0, "and no screens")
	return true


# --- a crowd, the turned camera, the flat with a hole -----------------------------

const ArtCrowd := preload("res://art_test/art_crowd.gd")
## Few in a headless run: the steering is the same for 6 as for 15.
const CROWD_HEADLESS := 6


func test_the_crowd_comes_up_and_rings_the_hero() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node3D = scene.get(&"hero")
	var brute: Node3D = scene.get(&"brute")
	hero.global_position = Vector3(0.0, 0.0, 3.0)
	scene.call(&"set_crowd", true, CROWD_HEADLESS)
	var enemies: Array = scene.call(&"enemies")
	check_eq(enemies.size(), CROWD_HEADLESS, "C: the crowd of N")
	check(not brute.visible, "the one brute steps aside")
	check(not enemies.has(brute), "and is none of them")
	var heights := {}
	var phases := {}
	for enemy: Node3D in enemies:
		if enemy.call(&"has_model"):
			heights[roundi(enemy.get(&"file_height") * enemy.get(&"model_scale") * 100.0)] = true
		phases[snappedf(enemy.get(&"anim_phase"), 0.001)] = true
		check(enemy.global_position.distance_to(hero.global_position) >= ArtCrowd.SPAWN_MIN_DISTANCE - 0.01,
			"%s appears away from the hero" % enemy.name)
	if ArtGlb.is_glb(ArtGlb.asset_path(BRUTE_FILE)) and ArtGlb.is_glb(ArtGlb.asset_path(CREEP_FILE)):
		check(heights.has(175) and heights.has(230), "creeps of 1.75 m and brutes of 2.3 m: %s" % [heights.keys()])
	check_eq(phases.size(), CROWD_HEADLESS, "each with a phase of its own")
	await physics_frames(420)
	var near := 0
	var spots := []
	var where := PackedStringArray()
	var quarters := {}
	for enemy: Node3D in enemies:
		var distance := enemy.global_position.distance_to(hero.global_position)
		check(distance > 1.0, "%s does not walk into the hero: %.2f m" % [enemy.name, distance])
		if distance < ArtCrowd.RING_MAX + 0.7:
			near += 1
		where.append("%s %.1f m at (%.1f, %.1f)" % [enemy.name, distance, enemy.global_position.x, enemy.global_position.z])
		var off := enemy.global_position - hero.global_position
		quarters[posmod(floori(atan2(off.z, off.x) / (PI * 0.5)), 4)] = true
		for other: Vector3 in spots:
			check(other.distance_to(enemy.global_position) > 0.5, "%s stands apart from the others" % enemy.name)
		spots.append(enemy.global_position)
	check(near >= CROWD_HEADLESS - 1, "they come up to the hero: %d of %d within %.1f m: %s" % [near, CROWD_HEADLESS, ArtCrowd.RING_MAX + 0.7, ", ".join(where)])
	check(quarters.size() >= 4, "and stand all round him, not on the side they came from: %s" % [quarters.keys()])
	scene.call(&"set_highlight", &"focus")
	await physics_frames(1)
	var lit := 0
	for enemy: Node in enemies:
		if enemy.call(&"is_spot_visible"):
			lit += 1
	check(lit <= 1, "focus: one spot at most in the crowd: %d" % lit)
	scene.call(&"set_crowd", false)
	await physics_frames(1)
	check_eq((scene.call(&"enemies") as Array).size(), 1, "C again: the crowd goes")
	check(brute.visible, "and the brute is back")
	return true


func test_yaw_turns_the_camera_and_nothing_else() -> bool:
	var scene := _scene()
	await physics_frames(2)
	var rig: Node3D = scene.get(&"camera_rig")
	var camera: Camera3D = rig.get(&"camera")
	var before_focus: Vector3 = rig.call(&"get_focus")
	var before_offset := camera.global_position - rig.global_position
	var before_look := -camera.global_transform.basis.z
	var before_fov := camera.fov
	scene.call(&"set_camera_yaw", 45.0)
	rig.call(&"snap_to_target")
	await physics_frames(1)
	var offset := camera.global_position - rig.global_position
	var look := -camera.global_transform.basis.z
	check_near(rad_to_deg(rig.rotation.y), 45.0, "Y: the camera turned by 45 degrees about the vertical")
	check_near(offset.length(), before_offset.length(), "at the same distance", 0.001)
	check_near(offset.y, before_offset.y, "and height", 0.001)
	check_near(look.y, before_look.y, "the same tilt", 0.001)
	check_near(camera.fov, before_fov, "the same lens", 0.001)
	check((rig.call(&"get_focus") as Vector3).distance_to(before_focus) < 0.01, "on the same point")
	var turned := Vector2(before_look.x, before_look.z).angle_to(Vector2(look.x, look.z))
	check_near(absf(rad_to_deg(turned)), 45.0, "only its heading changed: %.1f degrees" % rad_to_deg(turned), 0.1)
	# Up on the screen stays up: W walks the hero the way the camera looks.
	var hero: Node3D = scene.get(&"hero")
	scene.call(&"set_crowd", true, 0)
	var start := hero.global_position
	Input.action_press(&"move_up")
	await physics_frames(20)
	Input.action_release(&"move_up")
	var went := hero.global_position - start
	var heading := Vector2(look.x, look.z).normalized()
	check(Vector2(went.x, went.z).normalized().dot(heading) > 0.98, "W walks up the turned screen: %s" % went)
	scene.call(&"set_camera_yaw", 0.0)
	check_near(rig.rotation.y, 0.0, "and back")
	return true


func test_the_flat_with_a_hole_loads_and_nobody_walks_in() -> bool:
	var scene := _scene(&"gutted_flat_hole")
	await physics_frames(1)
	check_eq(scene.get(&"room_kind"), &"gutted_flat_hole", "room=gutted_flat_hole")
	check_eq((scene.get(&"props") as Array).size(), ArtFlat.PROPS.size() + ArtFlat.PROPS_HOLE.size(), "the props of the flat and the rubble of the fall")
	check(scene.find_child("Hole", false, false) != null, "the floor has fallen in")
	check(ArtFlat.HOLE.size.x >= 5.0 and ArtFlat.HOLE.size.y >= 3.5, "about 6 x 4 m: %s" % ArtFlat.HOLE.size)
	var middle := Vector3(ArtFlat.HOLE.get_center().x, 0.0, ArtFlat.HOLE.get_center().y)
	for floor: Node in scene.find_children("Floor", "MeshInstance3D", false, false):
		var piece := floor as MeshInstance3D
		var half := (piece.mesh as PlaneMesh).size * 0.5
		var inside := absf(middle.x - piece.position.x) < half.x and absf(middle.z - piece.position.z) < half.y
		check(not inside, "no floor over the middle of the hole")
	# The hero runs at it from the south: the edge stops him.
	var hero: Node3D = scene.get(&"hero")
	scene.call(&"set_crowd", true, 0)
	hero.global_position = Vector3(middle.x, 0.0, ArtFlat.HOLE.end.y + 1.5)
	await physics_frames(1)
	Input.action_press(&"move_up")
	await physics_frames(60)
	Input.action_release(&"move_up")
	check(hero.global_position.z > ArtFlat.HOLE.end.y, "the hero stops at the edge: z %.2f" % hero.global_position.z)
	# A crowd walks round it and stands on the hero's side.
	scene.call(&"set_crowd", true, CROWD_HEADLESS)
	var enemies: Array = scene.call(&"enemies")
	for enemy: Node3D in enemies:
		check(not ArtFlat.HOLE.has_point(Vector2(enemy.global_position.x, enemy.global_position.z)), "%s appears out of the hole" % enemy.name)
	await physics_frames(420)
	for enemy: Node3D in enemies:
		var at := Vector2(enemy.global_position.x, enemy.global_position.z)
		check(not ArtFlat.HOLE.grow(-0.05).has_point(at), "%s is not in the hole: %s" % [enemy.name, at])
		check(at.y > ArtFlat.HOLE.get_center().y, "%s stands on the hero's side of it: %s" % [enemy.name, at])
		check(enemy.global_position.distance_to(hero.global_position) < ArtCrowd.RING_MAX + 1.5, "%s has come up to him: %s" % [enemy.name, at])
	return true


func test_the_flat_without_a_hole_has_none() -> bool:
	var scene := _scene()
	await physics_frames(1)
	check(scene.find_child("Hole", false, false) == null, "the plain flat has its floor")
	var hero: Node3D = scene.get(&"hero")
	scene.call(&"set_crowd", true, 0)
	hero.global_position = Vector3(ArtFlat.HOLE.get_center().x, 0.0, ArtFlat.HOLE.end.y + 1.5)
	await physics_frames(1)
	Input.action_press(&"move_up")
	await physics_frames(30)
	Input.action_release(&"move_up")
	check(hero.global_position.z < ArtFlat.HOLE.get_center().y, "the hero runs over where the hole would be: z %.2f" % hero.global_position.z)
	return true


# --- the creep with blades in the crowd -------------------------------------------

const ArtActor := preload("res://art_test/art_actor.gd")


func _has_creep() -> bool:
	return ArtGlb.is_glb(ArtGlb.asset_path(CREEP_FILE))


## A creep standing alone, set up as the crowd sets one up.
func _lone_creep(at: Vector3 = Vector3.ZERO) -> ArtActor:
	var actor := ArtActor.new()
	actor.walk_animation = ArtCrowd.CREEP_WALK
	actor.run_animation = ArtCrowd.CREEP_RUN
	actor.hit_animation = ArtCrowd.CREEP_HIT
	actor.one_shots = PackedStringArray(ArtCrowd.CREEP_ATTACKS)
	actor.one_shots.append(ArtCrowd.CREEP_HIT)
	actor.setup("Крип", ArtGlb.asset_path(CREEP_FILE), ArtCrowd.CREEP_HEIGHT, Color.RED, Color.DARK_RED)
	actor.position = at
	add_node(actor)
	return actor


## Where a bone of `actor` is drawn now, in the world.
func _bone_at(actor: ArtActor, bone_name: String) -> Vector3:
	var skeleton := actor.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)).origin


## The hips of `actor` at `share` (0..1) of `animation_name`, in the world.
func _hips_at(actor: ArtActor, animation_name: String, share: float) -> Vector3:
	var player := actor.animation_player
	player.speed_scale = 1.0
	player.play(animation_name)
	player.seek(player.current_animation_length * share, true)
	return _bone_at(actor, "mixamorig_Hips")


func test_the_default_crowd_is_six_creeps_and_two_brutes() -> bool:
	var scene := _scene()
	await physics_frames(1)
	scene.call(&"set_crowd", true)
	var crowd: Node = scene.get(&"crowd")
	check_eq((scene.call(&"enemies") as Array).size(), 8, "C: a crowd of 8 by default (6-10 in a fight, the author)")
	check_eq((crowd.get(&"creeps") as Array).size(), 6, "6 creeps")
	check_eq((crowd.get(&"brutes") as Array).size(), 2, "2 brutes")
	if _has_creep():
		for creep: Node in crowd.get(&"creeps"):
			var names: PackedStringArray = creep.call(&"animations")
			check(creep.call(&"has_model"), "%s has the creep's model" % creep.name)
			for wanted in [ArtCrowd.CREEP_WALK, ArtCrowd.CREEP_RUN, ArtCrowd.CREEP_HIT] + Array(ArtCrowd.CREEP_ATTACKS):
				check(names.has(wanted), "%s can %s: %s" % [creep.name, wanted, names])
			check(not names.has("Walking"), "%s is no copy of the brute" % creep.name)
	if ArtGlb.is_glb(ArtGlb.asset_path(BRUTE_FILE)):
		for brute: Node in crowd.get(&"brutes"):
			var names: PackedStringArray = brute.call(&"animations")
			check(names.has("Walking") and not names.has(ArtCrowd.CREEP_WALK), "%s keeps the brute's model" % brute.name)
	check(String(scene.call(&"counter_text")).contains("крипов 6, громил 2"), "the counter says who is in the crowd")
	return true


## With two brutes in eight one of them used to end against the hero's body:
## its place was across him and the bodies held it there.
func test_nobody_of_the_crowd_stands_against_the_hero() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node3D = scene.get(&"hero")
	hero.global_position = Vector3(0.0, 0.0, 3.0)
	scene.call(&"set_crowd", true)
	await physics_frames(420)
	var crowd: Node = scene.get(&"crowd")
	for enemy: Node3D in scene.call(&"enemies"):
		var brute := (crowd.get(&"brutes") as Array).has(enemy)
		var body: float = ArtCrowd.BODY_RADIUS * (ArtCrowd.BRUTE_HEIGHT if brute else ArtCrowd.CREEP_HEIGHT) / 1.8
		var apart := enemy.global_position.distance_to(hero.global_position)
		check(apart > body + ArtCrowd.BODY_RADIUS + 0.1, "%s keeps off the hero's body: %.2f m" % [enemy.name, apart])
	return true


## The creep's GLB has its armature turned upright (Z-up): the box of its mesh
## lies on its side, the model stands as its bones draw it.
func test_the_creep_stands_upright_at_its_height() -> bool:
	if not _has_creep():
		return true
	var creep := _lone_creep()
	await physics_frames(2)
	check_near(creep.file_height, 1.75, "measured as it is drawn: 1.75 m, the height of its file", 0.02)
	check_near(creep.model_scale, 1.0, "so it is not blown up", 0.02)
	var head := _bone_at(creep, "mixamorig_Head")
	var foot := _bone_at(creep, "mixamorig_LeftFoot")
	check(head.y > 1.1 and head.y < 1.8, "its head is up: %s" % head)
	check(foot.y < 0.3, "its feet are down: %s" % foot)
	var radius := creep.footprint_radius()
	check(radius > 0.6 and radius < ArtActor.SPOT_MAX_RADIUS, "the spot is as wide as its arms, not as tall as it: %.2f m" % radius)
	return true


## ArtGlb.bounds measures a model as it is drawn: the creep's file stands up,
## the brute's is as it was, a plain mesh goes by its nodes.
func test_bounds_measure_a_model_as_it_is_drawn() -> bool:
	for row: Array in [[CREEP_FILE, 1.75], [BRUTE_FILE, 1.7], [HERO_FILE, 1.7]]:
		var path := ArtGlb.asset_path(row[0])
		if not ArtGlb.is_glb(path):
			continue
		var scene := ArtGlb.load_glb(path)
		var box := ArtGlb.bounds(scene)
		check_near(box.size.y, row[1], "%s is %.2f m tall as it is drawn: %s" % [row[0], row[1], box], 0.02)
		check(box.size.y > box.size.z, "%s stands up, it does not lie: %s" % [row[0], box])
		scene.free()
	# No skin: the nodes alone place the mesh, a turned parent included.
	var holder := Node3D.new()
	var turned := Node3D.new()
	turned.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	holder.add_child(turned)
	var plain := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(1.0, 2.0, 0.5)
	plain.mesh = box_mesh
	turned.add_child(plain)
	var measured := ArtGlb.bounds(holder)
	check_near(measured.size.z, 2.0, "a plain mesh under a turned node lies as its nodes put it: %s" % measured, 0.001)
	holder.free()
	return true


func test_the_creep_walks_and_runs_in_place() -> bool:
	if not _has_creep():
		return true
	var creep := _lone_creep(Vector3(2.0, 0.0, -1.0))
	await physics_frames(1)
	for name in [ArtCrowd.CREEP_WALK, ArtCrowd.CREEP_RUN]:
		check(creep.root_motion.has(name), "%s carries the hips forward: taken out" % name)
		var furthest := 0.0
		for step in 13:
			var hips := _hips_at(creep, name, step / 12.0)
			furthest = maxf(furthest, Vector2(hips.x - 2.0, hips.z + 1.0).length())
		check(furthest < 0.35, "%s keeps the hips over the creep all through its cycle: %.2f m" % [name, furthest])
	# The drift gives the speeds the cycles are made for (the file: 1.19 m in
	# 2.83 s, 2.87 m in 0.57 s).
	check_near(creep.natural_walk_speed, 0.42, "the sneak is made for 0.42 m/s", 0.05)
	check_near(creep.natural_run_speed, 5.0, "the sprint for 5 m/s", 0.3)
	# A thrust that goes out and comes back is no drift: the lunge stays.
	var reach := 0.0
	for step in 13:
		var hips := _hips_at(creep, "Thrust_Slash", step / 12.0)
		reach = maxf(reach, Vector2(hips.x - 2.0, hips.z + 1.0).length())
	var end := _hips_at(creep, "Thrust_Slash", 1.0)
	check(reach > 0.6, "the thrust still lunges: %.2f m out" % reach)
	check(Vector2(end.x - 2.0, end.z + 1.0).length() < 0.35, "and ends over the creep")
	var start := _hips_at(creep, "Double_Combo_Attack", 0.0)
	check(Vector2(start.x - 2.0, start.z + 1.0).length() < 0.35, "the combo starts over the creep, not 1.5 m behind it: %s" % start)
	check(not creep.root_motion.has(ArtCrowd.CREEP_HIT), "the fall from a blow has no drift of its own")
	return true


func test_the_brutes_walk_as_before() -> bool:
	if not ArtGlb.is_glb(ArtGlb.asset_path(BRUTE_FILE)):
		return true
	var scene := _scene()
	await physics_frames(1)
	var brute: Node = scene.get(&"brute")
	check(not (brute.get(&"root_motion") as PackedStringArray).has("Walking"), "the brute's walk has no drift to take out")
	check_near(brute.get(&"natural_walk_speed"), 1.4 * brute.get(&"model_scale"), "it is made for the library's 1.4 m/s", 0.01)
	return true


func test_creeps_sprint_from_afar_and_sneak_near() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node3D = scene.get(&"hero")
	hero.global_position = Vector3(0.0, 0.0, 3.0)
	scene.call(&"set_crowd", true, 3)
	var crowd: Node = scene.get(&"crowd")
	var creeps: Array = crowd.get(&"creeps")
	check_eq(creeps.size(), 3, "three creeps")
	await physics_frames(20)
	var sprinting := 0
	for index in creeps.size():
		if crowd.call(&"is_sprinting", index):
			sprinting += 1
			if _has_creep():
				check_eq((creeps[index] as ArtActor).current_animation(), ArtCrowd.CREEP_RUN, "a sprinting creep runs with its sprint")
	check(sprinting >= 2, "from 5 m and more they sprint in: %d of 3" % sprinting)
	await physics_frames(360)
	for index in creeps.size():
		var creep := creeps[index] as ArtActor
		check(not crowd.call(&"is_sprinting", index), "%s near the hero does not sprint" % creep.name)
		if _has_creep() and not creep.is_busy():
			# A standing one is paused on a frame of it: assigned, not playing.
			check_eq(String(creep.animation_player.assigned_animation), ArtCrowd.CREEP_WALK, "%s sneaks or stands in its sneak" % creep.name)
	return true


func test_creeps_strike_one_after_another() -> bool:
	if not _has_creep():
		return true
	var scene := _scene()
	await physics_frames(1)
	var hero: Node3D = scene.get(&"hero")
	hero.global_position = Vector3(0.0, 0.0, 3.0)
	scene.call(&"set_crowd", true, 6)
	var crowd: Node = scene.get(&"crowd")
	var creeps: Array = crowd.get(&"creeps")
	await physics_frames(300)
	var started: Dictionary = {}
	var kinds: Dictionary = {}
	var most_at_once := 0
	var was_busy: Dictionary = {}
	for frame in 420:
		await physics_frames(1)
		var at_once := 0
		for creep: ArtActor in creeps:
			var action := creep.current_action()
			if not action.is_empty():
				at_once += 1
				kinds[action] = true
				if not was_busy.get(creep, false):
					started[frame] = started.get(frame, 0) + 1
			was_busy[creep] = not action.is_empty()
		most_at_once = maxi(most_at_once, at_once)
	var blows := 0
	for frame: int in started:
		blows += started[frame]
	check(blows >= creeps.size(), "standing by the hero the creeps strike: %d blows in 7 s" % blows)
	for kind: String in kinds:
		check(ArtCrowd.CREEP_ATTACKS.has(kind), "with their attacks: %s" % kind)
	check_eq(kinds.size(), ArtCrowd.CREEP_ATTACKS.size(), "both of them")
	var together := 0
	for frame: int in started:
		together = maxi(together, started[frame])
	check(together <= 2, "not all at once: at most %d blows start in one frame" % together)
	check(most_at_once <= ArtCrowd.ATTACKERS_AT_ONCE, "and no more than %d at a time: %d of %d" % [ArtCrowd.ATTACKERS_AT_ONCE, most_at_once, creeps.size()])
	check(ArtCrowd.ATTACKERS_AT_ONCE < creeps.size(), "fewer than there are creeps: the case under test")
	return true


func test_p_throws_the_creep_in_focus_back() -> bool:
	var scene := _scene()
	await physics_frames(1)
	var hero: Node3D = scene.get(&"hero")
	hero.global_position = Vector3(0.0, 0.0, 1.0)
	hero.call(&"face", Vector3(1.0, 0.0, 0.0))
	check(scene.call(&"knock_back_enemy") == null, "the brute alone has no fall: P does nothing")
	scene.call(&"set_crowd", true, 3)
	if not _has_creep():
		check(scene.call(&"knock_back_enemy") == null, "capsules have no fall either")
		return true
	var creeps: Array = (scene.get(&"crowd") as Node).get(&"creeps")
	var in_front := creeps[0] as ArtActor
	var behind := creeps[1] as ArtActor
	var far := creeps[2] as ArtActor
	in_front.global_position = Vector3(2.0, 0.0, 1.0)
	behind.global_position = Vector3(-1.4, 0.0, 1.0)
	far.global_position = Vector3(0.0, 0.0, -5.0)
	check(scene.call(&"focused_enemy") == in_front, "the creep in front of the hero is in focus: the case under test")
	var event := InputEventKey.new()
	event.physical_keycode = KEY_P
	event.pressed = true
	scene.call(&"_unhandled_key_input", event)
	check(in_front.is_knocked(), "P: the creep in focus is hit, not the nearer one behind")
	check(not behind.is_knocked(), "the one behind is not")
	check_eq(in_front.current_action(), ArtCrowd.CREEP_HIT, "it falls with its fall")
	var flight := int(ArtActor.KNOCK_SEC * 60.0) + 4
	await physics_frames(flight)
	var thrown := in_front.global_position - Vector3(2.0, 0.0, 1.0)
	check(thrown.x > 2.5, "it is thrown straight away from the hero: %s" % thrown)
	check(absf(thrown.z) < 0.6, "along the line of the blow")
	check_near(Vector3(in_front.facing().x, 0.0, in_front.facing().z).dot(Vector3(-1.0, 0.0, 0.0)), 1.0, "facing the hero, it flies backwards", 0.05)
	var landed := in_front.global_position
	await physics_frames(20)
	check(in_front.global_position.distance_to(landed) < 0.05, "it lies where it fell")
	check(in_front.is_knocked(), "for a while")
	# Nobody in focus now: P takes the nearest that is not down already.
	hero.call(&"face", Vector3(0.0, 0.0, -1.0))
	behind.global_position = Vector3(-1.4, 0.0, 1.0)
	far.global_position = Vector3(0.0, 0.0, -5.0)
	check(scene.call(&"focused_enemy") == null, "nobody in focus: the case under test")
	check(scene.call(&"knock_back_enemy") == behind, "P: the nearest creep")
	var down_for := in_front.animation_player.get_animation(ArtCrowd.CREEP_HIT).length + ArtActor.KNOCK_LIE_SEC
	await physics_frames(int(down_for * 60.0) + 10)
	check(not in_front.is_knocked() and not in_front.is_busy(), "the first one is up again")
	await physics_frames(240)
	check(in_front.global_position.distance_to(hero.global_position) < ArtCrowd.RING_MAX + 1.0, "and has come back to the hero: %.2f m" % in_front.global_position.distance_to(hero.global_position))
	return true


func test_a_thrown_creep_stays_in_the_room() -> bool:
	if not _has_creep():
		return true
	var scene := _scene(&"arena")
	await physics_frames(1)
	var hero: Node3D = scene.get(&"hero")
	scene.call(&"set_crowd", true, 1)
	var creep := (scene.call(&"enemies") as Array)[0] as ArtActor
	var half_x: float = scene.get(&"ROOM_SIZE").x * 0.5
	hero.global_position = Vector3(half_x - 3.0, 0.0, 0.0)
	creep.global_position = Vector3(half_x - 1.5, 0.0, 0.0)
	hero.call(&"face", Vector3(1.0, 0.0, 0.0))
	check(scene.call(&"knock_back_enemy") == creep, "P: the creep by the wall")
	await physics_frames(int(ArtActor.KNOCK_SEC * 60.0) + 4)
	check(creep.global_position.x < half_x, "the wall stops it: x %.2f" % creep.global_position.x)
	return true
