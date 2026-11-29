## The art test (docs/tasks/01_test_room.md): a room of the workers' tier with
## the hero and the brute of the art folder, seen through the camera of the
## prototype. The room is the gutted communal flat (art_flat.gd, the author's
## measure of how much junk, wear and light a room has), the same flat with its
## floor fallen in in the middle (room=gutted_flat_hole) or the first plain
## arena (room=arena). A crowd of enemies (art_crowd.gd: creeps with blades and
## brutes) shows the room as a fight fills it. Not a part of the game: nothing
## leads here from the main scene and the export leaves art_test/* out. Start
## it with tools\art_test.ps1.
##
## The hero walks with WASD (Shift: slowly), the brute walks up to him and
## stops. Keys: O the next way to pick the characters out (HIGHLIGHTS; spot
## first, the author's choice for now), C a crowd of enemies on and off, P a
## blow of the hero's that throws a creep back (the one in focus, or else the
## nearest), Y the camera turned by 45 degrees about the vertical (the angle of
## the concepts) and back, G a glitch on every monitor, L the captions, Z the
## close-up (the same camera with a narrow lens: a crop of the game's frame),
## 1 / 2 the hero's animations, 3 / 4 the brute's, 0 both back to walking, H the help.
## Command line (after `--`): room=gutted_flat|gutted_flat_hole|arena,
## crowd=N (the crowd on, N enemies), yaw=45, bench (frame times measured for
## a few seconds, printed, then the game quits; shadows=off and anim=off to
## find the cost of shadows and of animation), pair (the two side by side, the brute in focus;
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
const ArtCrowd := preload("res://art_test/art_crowd.gd")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")

## The size of a fight room of the prototype.
const ROOM_SIZE := Vector2(24.0, 16.0)
const ROOM_FLAT := &"gutted_flat"
const ROOM_FLAT_HOLE := &"gutted_flat_hole"
const ROOM_ARENA := &"arena"
const ROOMS: Array[StringName] = [ROOM_FLAT, ROOM_FLAT_HOLE, ROOM_ARENA]
## A fight holds 6-10 enemies of different types (the author): 6 creeps and 2 brutes.
const CROWD_DEFAULT := 8
## The turn of the camera about the vertical that Y puts on and off.
const YAW_DEG := 45.0
## The measure of frame times: seconds to settle (the crowd walks up), seconds measured.
const BENCH_WARMUP_SEC := 5.0
const BENCH_MEASURE_SEC := 6.0
const HERO_PATH := "assets/characters/hero/fixed.glb"
const BRUTE_PATH := "assets/characters/brute/fixed.glb"
const CREEP_PATH := "assets/characters/creep_blades/fixed.glb"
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
	+ "O — выделение   C — толпа   P — удар: крип отлетает   Y — камера на 45°\n"
	+ "G — сбой на мониторах\n"
	+ "L — подписи   Z — крупно\n"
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
## The crowd (art_crowd.gd); null while it is off. How many C puts in.
var crowd: ArtCrowd = null
var crowd_size: int = CROWD_DEFAULT
## Degrees the camera is turned by about the vertical.
var camera_yaw_deg: float = 0.0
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
## The GLBs of the brute and of the creep, read once; the crowd is made of copies.
var _crowd_template: Node3D = null
var _creep_template: Node3D = null
var _obstacle_circles: Array[Vector3] = []
var _obstacle_rects: Array[Rect2] = []
var _brute_layer: int = 1
var _brute_mask: int = 1
var _bench: bool = false
var _bench_started_usec: int = 0
var _bench_last_usec: int = 0
var _bench_frames: PackedFloat64Array = PackedFloat64Array()
## Sums over the measured frames: the GPU's time of a frame, the CPU's time to
## record it, the scripts and the animation (process), the physics; in ms.
var _bench_sums: Dictionary[String, float] = {"gpu": 0.0, "render_cpu": 0.0, "process": 0.0, "physics": 0.0}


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
	_brute_layer = brute.collision_layer
	_brute_mask = brute.collision_mask
	if room_kind == ROOM_ARENA:
		props = ArtProps.place(self, ArtRoom.prop_slots(ROOM_SIZE))
	else:
		var flat := ArtFlat.build(self, room_kind == ROOM_FLAT_HOLE)
		props = flat["props"]
		monitors = flat["monitors"]
		_obstacle_circles = flat["circles"]
		_obstacle_rects = flat["rects"]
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
	if _crowd_template != null:
		_crowd_template.free()
		_crowd_template = null
	if _creep_template != null:
		_creep_template.free()
		_creep_template = null


func _physics_process(delta: float) -> void:
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var running := not Input.is_physical_key_pressed(KEY_SHIFT)
	# Up on the screen stays up when the camera is turned.
	var direction := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, deg_to_rad(camera_yaw_deg))
	hero.walk(direction, HERO_RUN_SPEED if running else HERO_WALK_SPEED, running, delta)
	if crowd == null:
		var to_hero := hero.global_position - brute.global_position
		to_hero.y = 0.0
		if to_hero.length() > BRUTE_STOP:
			brute.walk(to_hero, BRUTE_SPEED, false, delta)
		else:
			brute.walk(Vector3.ZERO, 0.0, false, delta)
			brute.face(to_hero)
	if _highlight == HIGHLIGHT_FOCUS:
		var focused := focused_enemy()
		for enemy in _enemy_actors():
			enemy.set_spot_visible(enemy == focused)


func _process(_delta: float) -> void:
	if _bench:
		_bench_step()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_O:
			cycle_highlight()
		KEY_G:
			glitch_monitors()
		KEY_C:
			set_crowd(crowd == null)
		KEY_P:
			knock_back_enemy()
		KEY_Y:
			set_camera_yaw(0.0 if camera_yaw_deg != 0.0 else YAW_DEG)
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
	for enemy in _enemy_actors():
		enemy.set_outline(on)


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
	var focused := focused_enemy()
	for enemy in _enemy_actors():
		enemy.set_spot_visible(mode == HIGHLIGHT_SPOT or (mode == HIGHLIGHT_FOCUS and enemy == focused))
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
	return ArtFocus.enemy_in_focus(hero.global_position, hero.facing(), enemies())


## The enemies in the room: the crowd, or the one brute while there is none.
func enemies() -> Array[Node3D]:
	if crowd != null:
		return crowd.enemies
	var one: Array[Node3D] = [brute]
	return one


## A blow of the hero's (key P): the enemy in focus, or else the nearest one,
## is thrown back with its fall. Only one that has a fall (the creeps) and is
## not down already. Returns who, or null.
func knock_back_enemy() -> Node3D:
	var candidates: Array[ArtActor] = []
	for actor in _enemy_actors():
		if actor.can_fall() and not actor.is_knocked():
			candidates.append(actor)
	if candidates.is_empty():
		return null
	var target := focused_enemy() as ArtActor
	if not candidates.has(target):
		target = null
		var best := INF
		for actor in candidates:
			var distance := actor.global_position.distance_to(hero.global_position)
			if distance < best:
				best = distance
				target = actor
	target.knock_back(hero.global_position)
	return target


func _enemy_actors() -> Array[ArtActor]:
	var actors: Array[ArtActor] = []
	for enemy in enemies():
		var actor := enemy as ArtActor
		if actor != null:
			actors.append(actor)
	return actors


## The crowd of `count` enemies (the last count, CROWD_DEFAULT at first, when
## it is negative) on, or off. The one brute steps aside while the crowd is in;
## a crowd of 0 is the hero alone.
func set_crowd(on: bool, count: int = -1) -> void:
	if count >= 0:
		crowd_size = count
	if crowd != null:
		remove_child(crowd)
		crowd.free()
		crowd = null
	# Hidden and out of the way of bodies; it stands still while the crowd is in.
	brute.visible = not on
	brute.collision_layer = 0 if on else _brute_layer
	brute.collision_mask = 0 if on else _brute_mask
	if on:
		if _crowd_template == null:
			_crowd_template = ArtGlb.load_glb(ArtGlb.asset_path(BRUTE_PATH))
		if _creep_template == null:
			_creep_template = ArtGlb.load_glb(ArtGlb.asset_path(CREEP_PATH))
		crowd = ArtCrowd.new()
		crowd.name = "Crowd"
		crowd.obstacle_circles = _obstacle_circles
		crowd.obstacle_rects = _obstacle_rects
		crowd.setup(_creep_template, _crowd_template, crowd_size, hero, Rect2(-ROOM_SIZE * 0.5, ROOM_SIZE), ENEMY_OUTLINE, ENEMY_SPOT)
		add_child(crowd)
	set_highlight(_highlight)
	if _counter != null:
		_refresh_counter()


## The camera of the game turned by `degrees` about the vertical round the
## point it looks at; its tilt, distance and lens stay.
func set_camera_yaw(degrees: float) -> void:
	camera_yaw_deg = degrees
	camera_rig.rotation.y = deg_to_rad(degrees)


## The captions of the props and of the two characters.
func set_captions(on: bool) -> void:
	_captions_on = on
	hero.set_caption_visible(on)
	# A crowd keeps no captions: fifteen of them would cover the room.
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
		# Side by side as the brute would stop, a little apart for the camera;
		# south of the hole when there is one.
		var at := Vector3(0.0, 0.0, 3.6 if room_kind == ROOM_FLAT_HOLE else 1.5)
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
	for argument in arguments:
		if argument.begins_with("crowd="):
			set_crowd(true, int(argument.trim_prefix("crowd=")))
		elif argument.begins_with("yaw="):
			set_camera_yaw(float(argument.trim_prefix("yaw=")))
	var world := find_child("WorldEnvironment", false, false) as WorldEnvironment
	if arguments.has("ssr=off"):
		world.environment.ssr_enabled = false
	if arguments.has("ssao=off"):
		world.environment.ssao_enabled = false
	if arguments.has("shadows=off"):
		for light in find_children("*", "Light3D", true, false):
			(light as Light3D).shadow_enabled = false
	if arguments.has("anim=off"):
		for player in find_children("*", "AnimationPlayer", true, false):
			(player as AnimationPlayer).active = false
	if arguments.has("bench"):
		_bench = true
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		_bench_started_usec = Time.get_ticks_usec()
		_bench_last_usec = _bench_started_usec
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)


## One frame of the measure: after the warm-up, every frame's time; at the end
## a line BENCH ... is printed and the game quits.
func _bench_step() -> void:
	var now := Time.get_ticks_usec()
	var frame_ms := (now - _bench_last_usec) / 1000.0
	_bench_last_usec = now
	var since := (now - _bench_started_usec) / 1000000.0
	if since < BENCH_WARMUP_SEC:
		return
	_bench_frames.append(frame_ms)
	var viewport := get_viewport().get_viewport_rid()
	_bench_sums["gpu"] += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
	_bench_sums["render_cpu"] += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
	_bench_sums["process"] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	_bench_sums["physics"] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	if since < BENCH_WARMUP_SEC + BENCH_MEASURE_SEC:
		return
	_bench = false
	var sorted := _bench_frames.duplicate()
	sorted.sort()
	var total := 0.0
	for ms in _bench_frames:
		total += ms
	var mean := total / _bench_frames.size()
	var frames := float(_bench_frames.size())
	print("BENCH room=%s crowd=%d frames=%d fps=%.1f mean_ms=%.2f p95_ms=%.2f worst_ms=%.2f gpu_ms=%.2f render_cpu_ms=%.2f process_ms=%.2f physics_ms=%.2f draw_calls=%d primitives=%d gpu=%s cpu=%s args=%s" % [
		room_kind, enemies().size() if crowd != null else 0, _bench_frames.size(), 1000.0 / mean, mean,
		sorted[int(sorted.size() * 0.95)], sorted[sorted.size() - 1],
		_bench_sums["gpu"] / frames, _bench_sums["render_cpu"] / frames,
		_bench_sums["process"] / frames, _bench_sums["physics"] / frames,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_video_adapter_name(), OS.get_processor_name(), " ".join(OS.get_cmdline_user_args()),
	])
	get_tree().quit()


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.name = "Hud"
	add_child(_hud)
	_help = _hud_label("Help", HELP, Control.PRESET_TOP_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	_counter = _hud_label("Triangles", "", Control.PRESET_TOP_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	_models = _hud_label("Models", "", Control.PRESET_BOTTOM_LEFT, HORIZONTAL_ALIGNMENT_LEFT)
	_highlight_label = _hud_label("Highlight", "", Control.PRESET_CENTER_TOP, HORIZONTAL_ALIGNMENT_CENTER)
	_highlight_label.add_theme_font_size_override(&"font_size", 22)
	_refresh_counter()


func _refresh_counter() -> void:
	var lines := PackedStringArray()
	if crowd != null:
		var crowd_triangles := 0
		for enemy in enemies():
			crowd_triangles += (enemy as ArtActor).triangles
		lines.append("толпа: %d врагов (крипов %d, громил %d), %d тр." % [
			enemies().size(), crowd.creeps.size(), crowd.brutes.size(), crowd_triangles,
		])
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
	var shown: Array[ArtActor] = [hero, brute]
	if crowd != null and not crowd.creeps.is_empty():
		shown.append(crowd.creeps[0] as ArtActor)
	for actor: ArtActor in shown:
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
