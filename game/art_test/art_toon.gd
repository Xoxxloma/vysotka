## The toon look of the characters in the art test: ArtToon (game/art/toon.gd,
## what the game uses) plus what only the art test has: the key T that goes
## through the three modes, the caption of the mode in the bottom right
## corner, and toon=off|bands|ink on the command line (after `--`) for the mode
## at the start; INK by default, as in the game.
##
## attach(root) is ArtToon.attach() and, on the first call, hangs a small
## switcher in the scene that listens for T.
extends RefCounted

## Names on the command line and captions on the screen, in the order of ArtToon.Mode.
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

static var _arguments_read: bool = false


## ArtToon.attach() in the mode of the scene, and the key T for the scene.
## Can be called before `root` is in the tree.
static func attach(root: Node3D) -> void:
	_read_arguments()
	ArtToon.attach(root)
	if root.is_inside_tree():
		_install_switcher(root)
	else:
		root.tree_entered.connect(_install_switcher.bind(root), CONNECT_ONE_SHOT)


## Every attached character in `to_mode`, and the captions renewed.
static func set_mode(tree: SceneTree, to_mode: ArtToon.Mode) -> void:
	ArtToon.set_mode(tree, to_mode)
	tree.call_group(SWITCHER_GROUP, &"refresh")


## The next mode (key T).
static func cycle(tree: SceneTree) -> void:
	set_mode(tree, ((ArtToon.mode + 1) % ArtToon.Mode.size()) as ArtToon.Mode)


## The mode named by toon=... in `arguments`; `fallback` when there is none
## or it names no mode.
static func mode_from_arguments(arguments: PackedStringArray, fallback: ArtToon.Mode) -> ArtToon.Mode:
	for argument in arguments:
		if argument.begins_with(ARGUMENT):
			var index := MODE_NAMES.find(argument.trim_prefix(ARGUMENT))
			if index >= 0:
				return index as ArtToon.Mode
			push_warning("art toon: no mode `%s`; there are %s" % [argument.trim_prefix(ARGUMENT), MODE_NAMES])
	return fallback


static func caption(of_mode: ArtToon.Mode) -> String:
	return CAPTION_LINE % MODE_CAPTIONS[of_mode]


## The caption of the mode of the scene.
static func current_caption() -> String:
	return caption(ArtToon.mode)


static func _read_arguments() -> void:
	if _arguments_read:
		return
	_arguments_read = true
	ArtToon.mode = mode_from_arguments(OS.get_cmdline_user_args(), ArtToon.mode)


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
