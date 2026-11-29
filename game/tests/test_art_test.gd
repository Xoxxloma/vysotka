extends TestCase
## The art test scene (docs/tasks/01_test_room.md) loads headless: the room,
## the two characters with their animations, the props (or their boxes), the
## triangle counter. A clone without Git LFS has no models: the characters are
## grey capsules, and the checks of the models are skipped, not failed.

const ART_SCENE := preload("res://art_test/art_test.tscn")
const ArtGlb := preload("res://art_test/art_glb.gd")
const ArtProps := preload("res://art_test/art_props.gd")
const HERO_FILE := "assets/characters/hero/fixed.glb"
const BRUTE_FILE := "assets/characters/brute/fixed.glb"
## Task 1: thirteen props of the workers' tier.
const PROP_COUNT := 13


func _scene() -> Node3D:
	var scene: Node3D = ART_SCENE.instantiate()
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
	check(props.size() >= PROP_COUNT, "every prop of task 1 is there, as a model or a box: %d" % props.size())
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
	check(mesh.material_overlay != null, "the outline is on at the start")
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
	# there. GLTFDocument would extract the embedded images beside the GLB. The
	# characters' folders, and the folder of every prop model the scene loads;
	# the rest of assets/props is where the props are being made right now.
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
			if not before.has(path):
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
