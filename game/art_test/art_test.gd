## The art test (docs/tasks/01_test_room.md): a room of the workers' tier with
## the hero and the brute of the art folder, seen through the camera of the
## prototype. The room is the gutted communal flat (art_flat.gd, the author's
## measure of how much junk, wear and light a room has) or, with room=arena,
## the first plain arena (art_room.gd). Not a part of the game: nothing leads here from the main
## scene and the export leaves art_test/* out. Start it with tools\art_test.ps1.
##
## The hero walks with WASD (Shift: slowly), the brute walks up to him and
## stops. Keys: O the next way to pick the characters out (HIGHLIGHTS; spot
## first, the author's choice for now), G a glitch on every monitor, L the
## captions, Z the close-up (the same camera with a narrow lens: a crop of the
## game's frame), 1 / 2 the hero's animations, 3 / 4 the brute's, 0 both back
## to walking, H the help.
## Command line (after `--`): room=arena|gutted_flat, pair (the two side by side, the brute in focus;
## pair_at=x,z puts the hero there, on a puddle say),
## zoom, highlight=outline|spot|focus|none (outline=off is none), labels=off,
## help=off, hud=off (only the name of the highlight stays on the screen),
## ssr=off and ssao=off (to see what the effects do).
extends Node3D

const ArtGlb := preload("res://art_test/art_glb.gd")
const ArtActor := preload("res://art_test/art_actor.gd")
const ArtRoom := preload("res://art_test/art_room.gd")
const ArtProps := preload("res://art_test/art_props.gd")
const ArtFocus := preload("res://art_test/art_focus.gd")
const ArtFlat := preload("res://art_test/art_flat.gd")
const ArtMonitor := preload("res://art_test/art_monitor.gd")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")

## The size of a fight room of the prototype.
const ROOM_SIZE := Vector2(24.0, 16.0)
const ROOM_FLAT := &"gutted_flat"
const ROOM_ARENA := &"arena"
const ROOMS: Array[StringName] = [ROOM_FLAT, ROOM_ARENA]
const HERO_PATH := "assets/characters/hero/fixed.glb"
const BRUTE_PATH := "assets/characters/brute/fixed.glb"
const HERO_HEIGHT := 1.8
const BRUTE_HEIGHT := 2.3
## Outlines (art bible, section 2): muted turquoise for the hero, red for enemies.
const HERO_OUTLINE := Color(0.3, 0.85, 0.8)
const ENEMY_OUTLINE := Color(1.0, 0.13, 0.08)
## Spots under the feet: muted turquoise for the hero, dark red for an enemy
## (dull, unlike the bright red of an attack telegraph).
const HERO_SPOT := Color(0.24, 0.62, 0.6)
const ENEMY_SPOT := Color(0.42, 0.05, 0.04)
## The hero's spot is bigger and denser than an enemy's (the author, after the
## comparison of the highlights).
const HERO_SPOT_RADIUS := 0.7
const HERO_SPOT_STRENGTH := 0.6
## The ways to pick the characters out, in the order O goes through them:
## the glowing outline; a spot under every character; a spot under the hero
## and only under the enemy in focus (ArtFocus.enemy_in_focus()); nothing.
const HIGHLIGHT_OUTLINE := &"outline"
const HIGHLIGHT_SPOT := &"spot"
const HIGHLIGHT_FOCUS := &"focus"
const HIGHLIGHT_NONE := &"none"
const HIGHLIGHTS: Array[StringName] = [HIGHLIGHT_OUTLINE, HIGHLIGHT_SPOT, HIGHLIGHT_FOCUS, HIGHLIGHT_NONE]
const HIGHLIGHT_CAPTIONS: Dictionary[StringName, String] = {
	HIGHLIGHT_OUTLINE: "обводка",
	HIGHLIGHT_SPOT: "пятно под ногами",
	HIGHLIGHT_FOCUS: "пятно у героя и у врага в фокусе",
	HIGHLIGHT_NONE: "без выделения",
}
const HIGHLIGHT_LINE := "выделение: %s  (%s) · O — дальше"
## Speeds of the prototype: the hero's run (player/speed) and the brute (brute/speed).
const HERO_RUN_SPEED := 7.0
const HERO_WALK_SPEED := 2.2
const BRUTE_SPEED := 2.8
const BRUTE_STOP := 1.8
## The close-up: the game's camera with a narrow lens, the same angle and place.
const ZOOM_FOV := 13.0
const FOV_KEY := &"camera/fov"
## The brute's notes: Elbow_Strike lifts the rebar into the ceiling.
const BRUTE_UNUSABLE: PackedStringArray = ["Elbow_Strike"]
const HELP := (
	"АРТ-ТЕСТ · рабочий ярус\n"
	+ "WASD — герой (Shift — шагом)\n"
	+ "O — выделение   G — сбой на мониторах   L — подписи   Z — крупно\n"
	+ "1 / 2 — анимации героя   3 / 4 — громилы   0 — снова ходьба\n"
	+ "H — скрыть подсказку"
)

## Which room: ROOM_FLAT or ROOM_ARENA; set it before the scene enters the
## tree, or give room= on the command line. Empty: the flat.
var room_kind: StringName = &""
var hero: ArtActor
var brute: ArtActor
## The screens of the monitors (art_monitor.gd).
var monitors: Array[Node3D] = []
var camera_rig: CameraRig
## A row per prop: see ArtProps.place().
var props: Array[Dictionary] = []
var scene_triangles: int = 0

var _hud: CanvasLayer
var _help: Label
var _counter: Label
var _models: Label
var _highlight_label: Label
var _captions_on: bool = true
var _outline_on: bool = true
var _highlight: StringName = HIGHLIGHT_OUTLINE
var _zoomed: bool = false
var _fov_before: float = 38.0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("room="):
			room_kind = StringName(argument.trim_prefix("room="))
	if not ROOMS.has(room_kind):
		room_kind = ROOM_FLAT
	if room_kind == ROOM_ARENA:
		ArtRoom.build(self, ROOM_SIZE)
	hero = ArtActor.new()
	hero.name = "Hero"
	hero.setup("Герой", ArtGlb.asset_path(HERO_PATH), HERO_HEIGHT, HERO_OUTLINE, HERO_SPOT)
	hero.set_spot_shape(HERO_SPOT_RADIUS, HERO_SPOT_STRENGTH)
	hero.position = Vector3(0.0, 0.0, 3.0)
	add_child(hero)
	brute = ArtActor.new()
	brute.name = "Brute"
	brute.unusable = BRUTE_UNUSABLE
	brute.setup("Громила", ArtGlb.asset_path(BRUTE_PATH), BRUTE_HEIGHT, ENEMY_OUTLINE, ENEMY_SPOT)
	brute.position = Vector3(6.0, 0.0, -4.0)
	add_child(brute)
	if room_kind == ROOM_ARENA:
		props = ArtProps.place(self, ArtRoom.prop_slots(ROOM_SIZE))
	else:
		var flat := ArtFlat.build(self)
		props = flat["props"]
		monitors = flat["monitors"]
	camera_rig = CAMERA_SCENE.instantiate()
	camera_rig.target = hero
	add_child(camera_rig)
	camera_rig.set_bounds(_room_bounds())
	scene_triangles = ArtGlb.triangle_count(self)
	_build_hud()
	set_highlight(HIGHLIGHT_SPOT)
	_apply_arguments()
	camera_rig.snap_to_target()


func _exit_tree() -> void:
	# The lens is a Tuning knob: leave it as it was.
	if _zoomed:
		Tuning.set_value(FOV_KEY, _fov_before)


func _physics_process(delta: float) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var running := not Input.is_physical_key_pressed(KEY_SHIFT)
	hero.walk(Vector3(input.x, 0.0, input.y), HERO_RUN_SPEED if running else HERO_WALK_SPEED, running, delta)
	var to_hero := hero.global_position - brute.global_position
	to_hero.y = 0.0
	if to_hero.length() > BRUTE_STOP:
		brute.walk(to_hero, BRUTE_SPEED, false, delta)
	else:
		brute.walk(Vector3.ZERO, 0.0, false, delta)
		brute.face(to_hero)
	if _highlight == HIGHLIGHT_FOCUS:
		brute.set_spot_visible(focused_enemy() == brute)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_O:
			cycle_highlight()
		KEY_G:
			glitch_monitors()
		KEY_L:
			set_captions(not _captions_on)
		KEY_Z:
			set_zoom(not _zoomed)
		KEY_H:
			_help.visible = not _help.visible
		KEY_1:
			hero.pick_animation(-1)
		KEY_2:
			hero.pick_animation(1)
		KEY_3:
			brute.pick_animation(-1)
		KEY_4:
			brute.pick_animation(1)
		KEY_0:
			hero.set_automatic()
			brute.set_automatic()
		_:
			return
	get_viewport().set_input_as_handled()
	_refresh_models()


func set_outline(on: bool) -> void:
	_outline_on = on
	hero.set_outline(on)
	brute.set_outline(on)


func is_outline_on() -> bool:
	return _outline_on


## Picks the characters out the way of `mode` (one of HIGHLIGHTS). False for
## an unknown mode.
func set_highlight(mode: StringName) -> bool:
	if not HIGHLIGHTS.has(mode):
		push_warning("art test: no highlight `%s`; there are %s" % [mode, HIGHLIGHTS])
		return false
	_highlight = mode
	set_outline(mode == HIGHLIGHT_OUTLINE)
	hero.set_spot_visible(mode == HIGHLIGHT_SPOT or mode == HIGHLIGHT_FOCUS)
	brute.set_spot_visible(mode == HIGHLIGHT_SPOT or (mode == HIGHLIGHT_FOCUS and focused_enemy() == brute))
	_highlight_label.text = HIGHLIGHT_LINE % [String(mode), HIGHLIGHT_CAPTIONS[mode]]
	return true


## The hero's drum glitched: every monitor of the room runs a violet ripple.
func glitch_monitors() -> void:
	get_tree().call_group(ArtMonitor.GROUP, &"glitch")


func highlight_mode() -> StringName:
	return _highlight


## The next mode of HIGHLIGHTS (key O).
func cycle_highlight() -> void:
	set_highlight(HIGHLIGHTS[(HIGHLIGHTS.find(_highlight) + 1) % HIGHLIGHTS.size()])


func highlight_text() -> String:
	return _highlight_label.text


## The enemy the hero's fist or grab would take now (ArtFocus.enemy_in_focus()).
func focused_enemy() -> Node3D:
	return ArtFocus.enemy_in_focus(hero.global_position, hero.facing(), [brute])


## The captions of the props and of the two characters.
func set_captions(on: bool) -> void:
	_captions_on = on
	hero.set_caption_visible(on)
	brute.set_caption_visible(on)
	for row in props:
		(row["caption"] as Label3D).visible = on


func are_captions_on() -> bool:
	return _captions_on


## The close-up: the game's camera, the same place and angle, a narrow lens.
func set_zoom(on: bool) -> void:
	if on == _zoomed:
		return
	if on:
		_fov_before = Tuning.base(FOV_KEY, CameraRig.TUNING_DEFAULTS[FOV_KEY])
		Tuning.set_value(FOV_KEY, ZOOM_FOV)
		# A close look anywhere, also by the walls the game keeps the camera off.
		camera_rig.clear_bounds()
	else:
		Tuning.set_value(FOV_KEY, _fov_before)
		camera_rig.set_bounds(_room_bounds())
	_zoomed = on


## Where the game's camera may look: the room less the margins of the prototype.
func _room_bounds() -> Rect2:
	return Stage.camera_bounds(Rect2(-ROOM_SIZE * 0.5, ROOM_SIZE))


## The line of the triangle counter.
func counter_text() -> String:
	return _counter.text


func _apply_arguments() -> void:
	var arguments := OS.get_cmdline_user_args()
	if arguments.has("pair"):
		# Side by side as the brute would stop, a little apart for the camera.
		var at := Vector3(0.0, 0.0, 1.5)
		for argument in arguments:
			if argument.begins_with("pair_at="):
				var numbers := argument.trim_prefix("pair_at=").split(",")
				if numbers.size() == 2:
					at = Vector3(float(numbers[0]), 0.0, float(numbers[1]))
		hero.position = at
		brute.position = at + Vector3(1.7, 0.0, -0.9)
		hero.face(Vector3(1.0, 0.0, -0.4))
		brute.face(Vector3(-1.0, 0.0, 0.5))
	if arguments.has("zoom"):
		set_zoom(true)
	if arguments.has("outline=off"):
		set_highlight(HIGHLIGHT_NONE)
	for argument in arguments:
		if argument.begins_with("highlight="):
			set_highlight(StringName(argument.trim_prefix("highlight=")))
	if arguments.has("labels=off"):
		set_captions(false)
	if arguments.has("help=off"):
		_help.visible = false
	if arguments.has("hud=off"):
		# For pictures to compare: only the name of the highlight stays.
		_help.visible = false
		_counter.visible = false
		_models.visible = false
	var world := find_child("WorldEnvironment", false, false) as WorldEnvironment
	if arguments.has("ssr=off"):
		world.environment.ssr_enabled = false
	if arguments.has("ssao=off"):
		world.environment.ssao_enabled = false


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "Hud"
	add_child(_hud)
	_help = _hud_label("Help", HELP, Control.PRESET_TOP_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	_counter = _hud_label("Triangles", "", Control.PRESET_TOP_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	_models = _hud_label("Models", "", Control.PRESET_BOTTOM_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	_highlight_label = _hud_label("Highlight", "", Control.PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER)
	_highlight_label.add_theme_font_size_override(&"font_size", 22)
	var lines := PackedStringArray()
	lines.append("сцена: %d тр." % scene_triangles)
	lines.append("герой: %d   громила: %d" % [hero.triangles, brute.triangles])
	for row in props:
		if not row["model"]:
			lines.append("%s: коробка (бюджет %d)" % [row["name"], row["budget"]])
		elif row["budget"] <= 0:
			lines.append("%s: %d (не из списка)" % [row["name"], row["triangles"]])
		else:
			var over: bool = row["triangles"] > row["budget"]
			lines.append("%s: %d / %d%s" % [row["name"], row["triangles"], row["budget"], "  выше бюджета" if over else ""])
	_counter.text = "\n".join(lines)
	_refresh_models()


func _refresh_models() -> void:
	var lines := PackedStringArray()
	for actor: ArtActor in [hero, brute]:
		if not actor.has_model():
			lines.append("%s: нет модели — серая капсула" % actor.display_name)
			continue
		lines.append("%s: в файле %.2f м → ×%.3f = %.2f м · %s" % [
			actor.display_name, actor.file_height, actor.model_scale, actor.file_height * actor.model_scale,
			actor.current_animation() if not actor.current_animation().is_empty() else "стоит",
		])
		if not actor.root_motion.is_empty():
			lines.append("    корень снят: %s" % ", ".join(actor.root_motion))
	_models.text = "\n".join(lines)


func _hud_label(label_name: String, text: String, preset: Control.LayoutPreset, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text = text
	label.horizontal_alignment = align
	label.add_theme_font_size_override(&"font_size", 16)
	label.add_theme_color_override(&"font_color", Color(0.85, 0.9, 1.0))
	label.add_theme_color_override(&"font_outline_color", Color(0.0, 0.0, 0.0))
	label.add_theme_constant_override(&"outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(preset)
	# Anchored to a corner, the label grows away from it; only the margins are set.
	match preset:
		Control.PRESET_TOP_RIGHT:
			label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
			label.offset_left = -12.0
			label.offset_right = -12.0
			label.offset_top = 8.0
		Control.PRESET_BOTTOM_LEFT:
			label.grow_vertical = Control.GROW_DIRECTION_BEGIN
			label.offset_left = 12.0
			label.offset_top = -8.0
			label.offset_bottom = -8.0
		Control.PRESET_CENTER_TOP:
			label.grow_horizontal = Control.GROW_DIRECTION_BOTH
			label.offset_top = 8.0
		_:
			label.offset_left = 12.0
			label.offset_top = 8.0
	_hud.add_child(label)
	return label
