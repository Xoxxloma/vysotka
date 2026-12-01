extends TestCase
## The toon look of the characters (game/art/toon.gd, ArtToon): the three modes
## put the toon materials on and take them off, the texture of Meshy stays the
## source of colour, copies share one material, the game's attach() puts ink
## on and nothing else, in the art test T switches every character
## (art_test/art_toon.gd), and nothing is written into the art folder. A clone
## without Git LFS has no models: the checks of the real models are skipped.

## The art test's wrapper: the key T, the caption and toon= on the command line.
const ArtTest := preload("res://art_test/art_toon.gd")
const ArtGlb := preload("res://art_test/art_glb.gd")
const TOON_SHADER := preload("res://art/toon.gdshader")
const INK_SHADER := preload("res://art/toon_ink.gdshader")
const CHARACTERS: PackedStringArray = [
	"assets/characters/creep_blades/fixed.glb",
	"assets/characters/brute/fixed.glb",
	"assets/characters/hero/fixed.glb",
]

var _mode_before: int = 0


func _begin() -> void:
	_mode_before = ArtToon.mode


func _end() -> void:
	ArtToon.mode = _mode_before as ArtToon.Mode


## A model as Meshy gives it: one mesh, its material on the surface, with a
## small texture that has no mipmaps (as a GLB read at run time); and a mesh
## with one material for the whole of it (as the grey capsule of the art test).
func _model() -> Node3D:
	var root := Node3D.new()
	root.name = "Model"
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.5, 0.5, 0.55))
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	var mesh := BoxMesh.new()
	mesh.material = material
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = mesh
	root.add_child(body)
	var capsule := MeshInstance3D.new()
	capsule.name = "Capsule"
	capsule.mesh = CapsuleMesh.new()
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.45, 0.47, 0.5)
	capsule.material_override = grey
	root.add_child(capsule)
	return root


func _body(model: Node3D) -> MeshInstance3D:
	return model.get_node(^"Body") as MeshInstance3D


func _capsule(model: Node3D) -> MeshInstance3D:
	return model.get_node(^"Capsule") as MeshInstance3D


func _is_toon(material: Material) -> bool:
	return material is ShaderMaterial and (material as ShaderMaterial).shader == TOON_SHADER


func _is_ink(material: Material) -> bool:
	return material is ShaderMaterial and (material as ShaderMaterial).shader == INK_SHADER


func test_the_modes_put_the_toon_on_and_take_it_off() -> bool:
	var model := _model()
	var body := _body(model)
	var capsule := _capsule(model)
	var own: StandardMaterial3D = body.mesh.surface_get_material(0)
	var own_texture := own.albedo_texture
	var grey := capsule.material_override
	var surfaces := body.mesh.get_surface_count() + capsule.mesh.get_surface_count()

	check_eq(ArtToon.apply(model, ArtToon.Mode.BANDS), surfaces, "BANDS puts a toon material on every surface")
	check_eq(ArtToon.mode_of(model), ArtToon.Mode.BANDS, "the model knows its mode")
	var bands := body.get_surface_override_material(0) as ShaderMaterial
	check(_is_toon(bands), "the surface wears toon.gdshader")
	check(bands != null and bands.next_pass == null, "BANDS has no ink line")
	check_near(bands.get_shader_parameter(&"ink_rim"), 0.0, "and no inner ink")
	check_near(bands.get_shader_parameter(&"ink_lines"), 0.0, "and no ink strokes")
	check(bands.get_shader_parameter(&"use_texture"), "the texture of the model is the source of colour")
	var texture := bands.get_shader_parameter(&"albedo_texture") as Texture2D
	check(texture != null and texture.get_size() == own_texture.get_size(), "the same picture")
	check(texture != null and texture.get_image().has_mipmaps(), "with mipmaps, so it can be read blurred")
	check(_is_toon(capsule.material_override), "a mesh with one material for all of it wears the toon too")
	check_eq(capsule.material_override.get(&"shader_parameter/use_texture"), false, "with no texture: its colour")

	check_eq(ArtToon.apply(model, ArtToon.Mode.INK), surfaces, "INK puts the toon on every surface")
	var ink := body.get_surface_override_material(0) as ShaderMaterial
	check(_is_toon(ink), "the surface wears toon.gdshader")
	check(ink != null and _is_ink(ink.next_pass), "with the ink line as its next pass")
	check(ink.get_shader_parameter(&"ink_rim") > 0.0, "and the inner ink")
	check(ink.get_shader_parameter(&"ink_lines") > 0.0, "and the ink strokes of the paint")
	var line := ink.next_pass as ShaderMaterial
	var dark: Color = line.get_shader_parameter(&"ink_color")
	check(dark.r < 0.1 and dark.g < 0.1 and dark.b < 0.1, "the line is dark, got %s" % dark)
	check(line.get_shader_parameter(&"width_px") <= 3.0, "and thin")

	check_eq(ArtToon.apply(model, ArtToon.Mode.OFF), 0, "OFF puts no toon on")
	check(body.get_surface_override_material(0) == null, "the surface wears its own material again")
	check(capsule.material_override == grey, "the capsule wears its own material again")
	check_eq(ArtToon.mode_of(model), ArtToon.Mode.OFF, "the model is back to OFF")
	check(body.mesh.surface_get_material(0) == own, "the material of the model was never replaced in the mesh")
	check(own.albedo_texture == own_texture, "nor its texture changed")
	check(own.next_pass == null, "nor a pass added to it")

	ArtToon.apply(model, ArtToon.Mode.INK)
	check(_is_toon(body.get_surface_override_material(0)), "and on again")
	model.free()
	return true


func test_a_model_that_had_an_override_gets_it_back() -> bool:
	var model := _model()
	var body := _body(model)
	var before := StandardMaterial3D.new()
	before.albedo_color = Color.ORANGE
	body.set_surface_override_material(0, before)
	ArtToon.apply(model, ArtToon.Mode.INK)
	var toon := body.get_surface_override_material(0) as ShaderMaterial
	check(_is_toon(toon), "the override is replaced by the toon")
	check_eq(toon.get_shader_parameter(&"albedo_color"), Color.ORANGE, "made from the override, not the mesh's own material")
	ArtToon.apply(model, ArtToon.Mode.BANDS)
	ArtToon.apply(model, ArtToon.Mode.OFF)
	check(body.get_surface_override_material(0) == before, "OFF gives the override back, after any number of modes")
	model.free()
	return true


func test_copies_share_one_toon_material_per_mode() -> bool:
	var model := _model()
	var copy := model.duplicate() as Node3D
	ArtToon.apply(model, ArtToon.Mode.INK)
	ArtToon.apply(copy, ArtToon.Mode.INK)
	var first := _body(model).get_surface_override_material(0)
	check(first != null and first == _body(copy).get_surface_override_material(0), "two copies of a model wear one toon material")
	var mipmapped: Texture2D = first.get(&"shader_parameter/albedo_texture")
	ArtToon.apply(copy, ArtToon.Mode.BANDS)
	var bands := _body(copy).get_surface_override_material(0)
	check(bands != first, "another mode is another material")
	check(bands.get(&"shader_parameter/albedo_texture") == mipmapped, "with the same picture: mipmaps are made once")
	model.free()
	copy.free()
	return true


func test_the_characters_of_the_art_folder_take_the_toon() -> bool:
	for file in CHARACTERS:
		var path := ArtGlb.asset_path(file)
		if not ArtGlb.is_glb(path):
			# No model in this clone (Git LFS): nothing to style.
			check(not ArtGlb.is_glb(path), "%s: no model in this clone, skipped" % file)
			continue
		var model := ArtGlb.load_glb(path)
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		var own: Array[Material] = []
		for node in meshes:
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				own.append(mesh.get_active_material(surface))
		var count := ArtToon.apply(model, ArtToon.Mode.INK)
		check_eq(count, own.size(), "%s: every surface takes the toon" % file)
		var index := 0
		for node in meshes:
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				var toon := mesh.get_active_material(surface) as ShaderMaterial
				check(_is_toon(toon) and _is_ink(toon.next_pass), "%s: surface %d wears the toon with its line" % [file, surface])
				var source := own[index] as BaseMaterial3D
				if source != null and source.albedo_texture != null:
					var texture: Texture2D = toon.get_shader_parameter(&"albedo_texture")
					check(texture != null and texture.get_size() == source.albedo_texture.get_size(), "%s: the colour is Meshy's texture" % file)
				index += 1
		ArtToon.apply(model, ArtToon.Mode.OFF)
		index = 0
		for node in meshes:
			var mesh := node as MeshInstance3D
			for surface in mesh.mesh.get_surface_count():
				check(mesh.get_active_material(surface) == own[index], "%s: OFF puts Meshy's material back" % file)
				index += 1
		model.free()
	return true


func test_t_switches_every_attached_character() -> bool:
	_begin()
	ArtToon.mode = ArtToon.Mode.INK
	var scene := Node3D.new()
	scene.name = "Scene"
	# As the art test does: attach() before the model is in the tree...
	var first := _model()
	ArtTest.attach(first)
	scene.add_child(first)
	var second := _model()
	ArtTest.attach(second)
	scene.add_child(second)
	add_node(scene)
	# ...and after (a crowd put in later).
	var third := _model()
	scene.add_child(third)
	ArtTest.attach(third)
	await frames(2)
	var models: Array[Node3D] = [first, second, third]
	for model in models:
		check_eq(ArtToon.mode_of(model), ArtToon.Mode.INK, "%s starts in the mode of the scene" % model.name)
		check(_is_toon(_body(model).get_surface_override_material(0)), "%s wears the toon" % model.name)
	var switchers := scene.find_children(ArtTest.SWITCHER_NAME, "", false, false)
	check_eq(switchers.size(), 1, "one switcher for the scene, however many characters")
	if switchers.is_empty():
		_end()
		return true
	var caption := switchers[0].get_node(^"Caption") as Label
	check_eq(caption.text, ArtTest.caption(ArtToon.Mode.INK), "the corner names the mode")

	var key := InputEventKey.new()
	key.physical_keycode = KEY_T
	key.keycode = KEY_T
	key.pressed = true
	tree.root.push_input(key)
	await frames(1)
	check_eq(ArtToon.mode, ArtToon.Mode.OFF, "T goes on from INK to OFF")
	for model in models:
		check_eq(ArtToon.mode_of(model), ArtToon.Mode.OFF, "%s is switched" % model.name)
		check(_body(model).get_surface_override_material(0) == null, "%s wears Meshy's material" % model.name)
	check_eq(caption.text, ArtTest.caption(ArtToon.Mode.OFF), "the corner names the new mode")

	var release := InputEventKey.new()
	release.physical_keycode = KEY_T
	release.keycode = KEY_T
	release.pressed = false
	tree.root.push_input(release)
	tree.root.push_input(key)
	await frames(1)
	check_eq(ArtToon.mode, ArtToon.Mode.BANDS, "then to BANDS")
	for model in models:
		check_eq(ArtToon.mode_of(model), ArtToon.Mode.BANDS, "%s follows" % model.name)

	# A character that left the scene is no longer switched.
	scene.remove_child(third)
	third.free()
	ArtTest.cycle(tree)
	check_eq(ArtToon.mode_of(first), ArtToon.Mode.INK, "cycle() goes on to INK")
	_end()
	return true


func test_the_mode_at_the_start_comes_from_the_command_line() -> bool:
	check_eq(ArtTest.mode_from_arguments(["toon=off"], ArtToon.Mode.INK), ArtToon.Mode.OFF, "toon=off")
	check_eq(ArtTest.mode_from_arguments(["room=arena", "toon=bands"], ArtToon.Mode.INK), ArtToon.Mode.BANDS, "toon=bands among others")
	check_eq(ArtTest.mode_from_arguments(["toon=ink"], ArtToon.Mode.OFF), ArtToon.Mode.INK, "toon=ink")
	check_eq(ArtTest.mode_from_arguments(["crowd=15"], ArtToon.Mode.BANDS), ArtToon.Mode.BANDS, "nothing said: the default")
	check_eq(ArtTest.MODE_NAMES.size(), ArtToon.Mode.size(), "every mode has a name")
	check_eq(ArtTest.MODE_CAPTIONS.size(), ArtToon.Mode.size(), "and a caption")
	return true


func test_nothing_is_written_into_the_art_folder() -> bool:
	# assets/ is the source of truth under Git LFS: only the asset skill writes there.
	var folder := ArtGlb.asset_path("assets/characters")
	var before := {}
	for path in _files_under(folder):
		before[path] = FileAccess.get_modified_time(path)
	for file in CHARACTERS:
		var path := ArtGlb.asset_path(file)
		if not ArtGlb.is_glb(path):
			continue
		var model := ArtGlb.load_glb(path)
		for mode in [ArtToon.Mode.BANDS, ArtToon.Mode.INK, ArtToon.Mode.OFF]:
			ArtToon.apply(model, mode)
		model.free()
	var appeared := PackedStringArray()
	for path in _files_under(folder):
		# Only the files a toon could leave: pictures and resources. The asset
		# skill may be writing its own (logs, thumbnails) there meanwhile.
		var extension := path.get_extension()
		if extension not in ["png", "tres", "res", "material", "image"]:
			continue
		if not before.has(path) or before[path] != FileAccess.get_modified_time(path):
			appeared.append(path)
	check(appeared.is_empty(), "the toon wrote nothing beside the models: %s" % ", ".join(appeared))
	return true


func _files_under(folder: String) -> PackedStringArray:
	var found := PackedStringArray()
	var directory := DirAccess.open(folder)
	if directory == null:
		return found
	for file in directory.get_files():
		found.append(folder.path_join(file))
	for child in directory.get_directories():
		found.append_array(_files_under(folder.path_join(child)))
	return found


func test_the_game_attaches_ink_and_nothing_else() -> bool:
	_begin()
	ArtToon.mode = ArtToon.Mode.INK
	var scene := Node3D.new()
	scene.name = "Scene"
	var model := _model()
	ArtToon.attach(model)
	scene.add_child(model)
	add_node(scene)
	await frames(2)
	check_eq(ArtToon.mode_of(model), ArtToon.Mode.INK, "a character of the game wears ink")
	var toon := _body(model).get_surface_override_material(0) as ShaderMaterial
	check(_is_toon(toon) and _is_ink(toon.next_pass), "the toon with its line")
	check(model.is_in_group(ArtToon.GROUP), "it is switched with the others")
	check_eq(scene.find_children(ArtTest.SWITCHER_NAME, "", true, false).size(), 0, "the game gets no key T and no caption")
	ArtToon.set_mode(tree, ArtToon.Mode.OFF)
	check(_body(model).get_surface_override_material(0) == null, "set_mode() switches it")
	_end()
	return true
