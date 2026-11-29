## The characters of the art test in the dark graphic noir of the art bible:
## the materials of a loaded model are replaced by toon.gdshader, which keeps
## the texture of Meshy as the source of colour. Three modes to compare:
## OFF the model as Meshy painted it, BANDS light in hard steps and the small
## noise of the texture flattened, INK the same with a thin dark ink line round
## the body (toon_ink.gdshader, the next pass) and ink on its inner edges.
##
## apply(root, mode) puts one mode on one model. attach(root) puts the mode of
## the scene on it and keeps it in GROUP, so T switches every character of the
## scene at once: the first attach() hangs a small switcher in the scene that
## listens for T and names the mode in the bottom right corner. toon=off|bands|ink
## on the command line (after `--`) is the mode at the start; INK by default.
##
## Nothing is written anywhere: the toon materials live in memory, one per
## material of Meshy and mode (kept in its metadata), so the copies of a crowd
## share them. The model's own materials are never changed; OFF puts back
## exactly what was there.
extends RefCounted

enum Mode { OFF, BANDS, INK }

const TOON_SHADER := preload("res://art_test/toon.gdshader")
const INK_SHADER := preload("res://art_test/toon_ink.gdshader")
## Every model attach() was called on: T switches them all.
const GROUP := &"art_toon"
## Names on the command line and captions on the screen, in the order of Mode.
const MODE_NAMES: PackedStringArray = ["off", "bands", "ink"]
const MODE_CAPTIONS: PackedStringArray = ["как у Meshy", "свет ступенями", "ступени + чернила"]
const ARGUMENT := "toon="
const SWITCHER_NAME := "ArtToonSwitcher"
## Every switcher: set_mode() renews their captions.
const SWITCHER_GROUP := &"art_toon_switchers"
## On the scene that holds a switcher (set at once: the switcher itself enters
## the tree a frame later, and a second attach() in that frame must not make another).
const META_SWITCHER := &"art_toon_switcher"
## This file: the switcher calls its static functions through it.
const SCRIPT_PATH := "res://art_test/art_toon.gd"
const CAPTION_LINE := "персонажи: %s  (T — дальше)"
## What a mesh had before: its material_override and the override of each surface.
const META_OVERRIDE := &"art_toon_override"
const META_SURFACES := &"art_toon_surfaces"
## On a model: the mode it is in. On a material of Meshy: its toon material per mode.
const META_MODE := &"art_toon_mode"
const META_TOON := &"art_toon_material_%d"
## On a texture of Meshy: its copy with mipmaps.
const META_MIPMAPPED := &"art_toon_mipmapped"
## The inner ink of the INK mode (toon.gdshader): the edges of the forms and
## the strokes of the paint.
const INK_RIM := 0.85
const INK_LINES := 0.9
## The ink line round the body (toon_ink.gdshader): dark, of no colour, thin.
const INK_COLOR := Color(0.02, 0.02, 0.03)
const INK_WIDTH_PX := 2.0

## The mode of the scene: what attach() puts on and T moves on from.
static var mode: Mode = Mode.INK
static var _arguments_read: bool = false


## Puts `to_mode` on every mesh under `root` (the node itself included).
## Returns how many surfaces now carry a toon material (0 for OFF).
static func apply(root: Node3D, to_mode: Mode) -> int:
	var toon_surfaces := 0
	for mesh in _meshes(root):
		if mesh.mesh == null:
			continue
		_remember(mesh)
		var override: Material = mesh.get_meta(META_OVERRIDE)
		var surfaces: Array = mesh.get_meta(META_SURFACES)
		if override != null:
			# One material for the whole mesh (the grey capsule): it wins over the surfaces.
			mesh.material_override = override if to_mode == Mode.OFF else toon_material(override, to_mode)
			if to_mode != Mode.OFF:
				toon_surfaces += mesh.mesh.get_surface_count()
			continue
		for surface in mesh.mesh.get_surface_count():
			var before: Material = surfaces[surface] if surface < surfaces.size() else null
			if to_mode == Mode.OFF:
				mesh.set_surface_override_material(surface, before)
				continue
			var source := before if before != null else mesh.mesh.surface_get_material(surface)
			mesh.set_surface_override_material(surface, toon_material(source, to_mode))
			toon_surfaces += 1
	root.set_meta(META_MODE, to_mode)
	return toon_surfaces


## Puts the mode of the scene on `root` and keeps it in GROUP, so T switches
## it with the others. Can be called before `root` is in the tree.
static func attach(root: Node3D) -> void:
	_read_arguments()
	apply(root, mode)
	root.add_to_group(GROUP)
	if root.is_inside_tree():
		_install_switcher(root)
	else:
		root.tree_entered.connect(_install_switcher.bind(root), CONNECT_ONE_SHOT)


## The mode `root` is in; OFF for one nobody styled.
static func mode_of(root: Node3D) -> Mode:
	return root.get_meta(META_MODE, Mode.OFF)


## Puts `to_mode` on every model attach() was called on in `tree` and makes it
## the mode of the scene.
static func set_mode(tree: SceneTree, to_mode: Mode) -> void:
	mode = to_mode
	for node in tree.get_nodes_in_group(GROUP):
		var root := node as Node3D
		if root != null:
			apply(root, to_mode)
	tree.call_group(SWITCHER_GROUP, &"refresh")


## The next mode (key T).
static func cycle(tree: SceneTree) -> void:
	set_mode(tree, ((mode + 1) % Mode.size()) as Mode)


## The mode named by toon=... in `arguments`; `fallback` when there is none
## or it names no mode.
static func mode_from_arguments(arguments: PackedStringArray, fallback: Mode) -> Mode:
	for argument in arguments:
		if argument.begins_with(ARGUMENT):
			var index := MODE_NAMES.find(argument.trim_prefix(ARGUMENT))
			if index >= 0:
				return index as Mode
			push_warning("art toon: no mode `%s`; there are %s" % [argument.trim_prefix(ARGUMENT), MODE_NAMES])
	return fallback


static func caption(of_mode: Mode) -> String:
	return CAPTION_LINE % MODE_CAPTIONS[of_mode]


## The caption of the mode of the scene.
static func current_caption() -> String:
	return caption(mode)


## The toon material standing for `source` in `to_mode` (BANDS or INK), made
## once and kept in the metadata of `source`: every copy of a model gets the
## same one. `source` null: a plain grey one.
static func toon_material(source: Material, to_mode: Mode) -> ShaderMaterial:
	var key := StringName(String(META_TOON) % to_mode)
	if source != null and source.has_meta(key):
		return source.get_meta(key)
	var toon := ShaderMaterial.new()
	toon.shader = TOON_SHADER
	var texture: Texture2D = null
	var colour := Color(0.6, 0.62, 0.66)
	var base := source as BaseMaterial3D
	if base != null:
		texture = base.albedo_texture
		colour = base.albedo_color
	toon.set_shader_parameter(&"albedo_color", colour)
	toon.set_shader_parameter(&"use_texture", texture != null)
	if texture != null:
		toon.set_shader_parameter(&"albedo_texture", with_mipmaps(texture))
	var inked := to_mode == Mode.INK
	toon.set_shader_parameter(&"ink_rim", INK_RIM if inked else 0.0)
	toon.set_shader_parameter(&"ink_lines", INK_LINES if inked else 0.0)
	if inked:
		var ink := ShaderMaterial.new()
		ink.shader = INK_SHADER
		ink.set_shader_parameter(&"ink_color", INK_COLOR)
		ink.set_shader_parameter(&"width_px", INK_WIDTH_PX)
		toon.next_pass = ink
	if source != null:
		source.set_meta(key, toon)
	return toon


## `texture` with mipmaps: toon.gdshader blurs the paint by reading blurrier
## levels, and the textures of a GLB read at run time have none. A copy in
## memory, made once per texture and kept in its metadata.
static func with_mipmaps(texture: Texture2D) -> Texture2D:
	if texture.has_meta(META_MIPMAPPED):
		return texture.get_meta(META_MIPMAPPED)
	var image := texture.get_image()
	var mipmapped := texture
	if image != null and not image.is_empty() and not image.has_mipmaps():
		if image.is_compressed():
			image.decompress()
		image.generate_mipmaps()
		mipmapped = ImageTexture.create_from_image(image)
	texture.set_meta(META_MIPMAPPED, mipmapped)
	return mipmapped


static func _meshes(root: Node3D) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		found.append(root as MeshInstance3D)
	for node in root.find_children("*", "MeshInstance3D", true, false):
		found.append(node as MeshInstance3D)
	return found


## What the mesh wore before the first apply(): kept once, so OFF goes back to it.
static func _remember(mesh: MeshInstance3D) -> void:
	if mesh.has_meta(META_SURFACES):
		return
	var surfaces: Array[Material] = []
	for surface in mesh.mesh.get_surface_count():
		surfaces.append(mesh.get_surface_override_material(surface))
	mesh.set_meta(META_SURFACES, surfaces)
	mesh.set_meta(META_OVERRIDE, mesh.material_override)


static func _read_arguments() -> void:
	if _arguments_read:
		return
	_arguments_read = true
	mode = mode_from_arguments(OS.get_cmdline_user_args(), mode)


## The scene `root` is in: the child of the tree's root that holds it.
static func scene_of(root: Node) -> Node:
	var tree := root.get_tree()
	var scene: Node = root
	while scene.get_parent() != null and scene.get_parent() != tree.root:
		scene = scene.get_parent()
	return scene


## One switcher in the scene `root` is in, so it goes when that scene goes.
static func _install_switcher(root: Node3D) -> void:
	if not root.is_inside_tree():
		return
	var scene := scene_of(root)
	if scene.has_meta(META_SWITCHER):
		return
	scene.set_meta(META_SWITCHER, true)
	var switcher := Switcher.new()
	switcher.name = SWITCHER_NAME
	switcher.toon = load(SCRIPT_PATH)
	# The scene may be busy adding its children right now.
	scene.add_child.call_deferred(switcher)


## T and the caption of the mode in the bottom right corner.
class Switcher:
	extends CanvasLayer

	var label: Label
	## art_toon.gd: an inner class does not see the static functions of its file.
	var toon: GDScript

	func _init() -> void:
		label = Label.new()
		label.name = "Caption"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.add_theme_font_size_override(&"font_size", 18)
		label.add_theme_color_override(&"font_color", Color(0.85, 0.9, 1.0))
		label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0))
		label.add_theme_constant_override(&"outline_size", 4)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		label.offset_left = -12.0
		label.offset_right = -12.0
		label.offset_top = -8.0
		label.offset_bottom = -8.0
		add_child(label)

	func _ready() -> void:
		add_to_group(SWITCHER_GROUP)
		refresh()

	func refresh() -> void:
		label.text = toon.call(&"current_caption")

	func _unhandled_key_input(event: InputEvent) -> void:
		var key := event as InputEventKey
		if key == null or not key.pressed or key.echo or key.physical_keycode != KEY_T:
			return
		toon.call(&"cycle", get_tree())
		get_viewport().set_input_as_handled()
