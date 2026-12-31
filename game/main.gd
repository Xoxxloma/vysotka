## Entry scene of the run: only composes room, player, camera, directors, story, drum, interface and run log;
## the rules live in those systems. After `--`: seed=123456 starts that run. F6 (`range_toggle`) goes to
## the shooting range and back; the public build (Tuning.public_build) has no F1 panel or host keys.
extends Node3D

const CAMERA_VIEW := preload("res://core/camera_view.gd")
const RANGE_SCENE := "res://range.tscn"
const RANGE_ACTION := &"range_toggle"

const PLAYER_SCENE := preload("res://player/player.tscn")
const CAMERA_SCENE := preload("res://camera/camera_rig.tscn")
const HUD_SIGNS := preload("res://ui/hud_signs.gd")
const STAGE_SHOWS := preload("res://story/stage_shows.gd")
const LESSON_LINE := preload("res://ui/lesson_line.gd")
const ALARM_LAMP := preload("res://ui/alarm_lamp.gd")

## Seed for the next scene load; 0 means "pick a random one". Static, so it
## survives reload_current_scene().
static var pending_seed: int = 0

var arena: Arena
var player: Player
var camera_rig: CameraRig
var waves: WaveDirector
var director: RunDirector
var story: StoryDirector
var stage: STAGE_SHOWS
var drum: DrumController
var effects: ModuleEffects
var hud: DebugHud
var overlay: RunOverlay
var run_log: RunLog
## The world's slow of this scene (WorldClock, П2): WorldTime's while the scene is in the tree.
var _clock := WorldClock.new()


func _enter_tree() -> void:
	_clock.enter()


func _exit_tree() -> void:
	_clock.leave()


func _ready() -> void:
	# Once per launch: the label of the player the host typed last time.
	RunLog.restore_player_label()
	FightCursor.ensure(get_tree())  # §8яд.5г: the game's own cursor (made once, with a window).
	Stage.add_lighting(self)

	hud = _add_host_panel()
	overlay = RunOverlay.new()
	overlay.name = "RunOverlay"
	add_child(overlay)
	# What the world asks the HUD to show (the Brigade's overheat marks, a heal's «+N»).
	var signs: Node = HUD_SIGNS.new()
	signs.name = "HudSigns"
	add_child(signs)
	var pause := PauseOverlay.new()
	pause.name = "PauseOverlay"
	add_child(pause)

	arena = Arena.new()
	arena.name = "Arena"
	add_child(arena)

	player = PLAYER_SCENE.instantiate()
	player.position = arena.get_player_spawn()
	add_child(player)

	camera_rig = CAMERA_SCENE.instantiate()
	camera_rig.target = player
	add_child(camera_rig)

	var feel := FeelDirector.new()
	feel.name = "FeelDirector"
	add_child(feel)

	waves = WaveDirector.new()
	waves.name = "WaveDirector"
	add_child(waves)

	# Before the drum in the tree: the director tells it whether there is a fight
	# in the same tick the drum reads its keys.
	director = RunDirector.new()
	director.name = "RunDirector"
	add_child(director)
	director.setup(arena, player, waves)
	_add_story()

	var rig := Stage.add_drum(self, player, func() -> RunState: return director.run)
	drum = rig.drum
	effects = rig.effects
	director.bind_drum(drum)

	director.room_started.connect(_on_room_started)
	director.state_changed.connect(_on_director_state_changed)
	director.restart_requested.connect(restart)
	overlay.bind_director(director)
	overlay.bind_drum(drum)
	_add_hints()
	_add_class_line()

	var audio := AudioDirector.new()
	audio.name = "AudioDirector"
	add_child(audio)

	# Before begin(): the log takes the run from its first room. Headless it
	# writes no file unless a folder is given.
	run_log = RunLog.new()
	run_log.name = "RunLog"
	add_child(run_log)
	run_log.setup(director, drum, player, waves, effects)
	# Rules §8яж (A6): the end screens' results are the log's sum.
	director.stats_source = run_log.end_stats

	var run_seed := _take_seed()
	# In the log on purpose: a bug report with this line can be replayed.
	print("run started: seed=%d" % run_seed)
	director.begin(run_seed)


## Rules §8н.8-12: the story's ends of a run; the shows the run calls for (StageCue: the entrances, a resident's
## talk) after it. Next to the director in the tree, before the drum (the frame's order); the films and the Trio's
## entrance hide the interface (§8н.10, §8о.4).
func _add_story() -> void:
	story = StoryDirector.new()
	add_child(story)
	story.setup(director)
	story.bind_overlay(overlay, overlay.hud)
	stage = STAGE_SHOWS.new()
	add_child(stage)
	stage.setup(director, overlay.hud)


## The first meeting's hints: they read the live run and the drum, the director's word they wait out comes here. The
## tier's alarm: its lamp on the hero's instrument (§8яю.2).
func _add_hints() -> void:
	var hints := FirstHints.new().setup(director, drum)
	director.house_plate.connect(hints.on_house_plate)
	director.decree_started.connect(hints.on_decree_started)
	director.style_rung.connect(hints.on_style_rung)
	add_child(hints)
	var lamp := ALARM_LAMP.new()
	overlay.hud.get_node(^"Resources").add_child(lamp)
	lamp.bind(director)


## The host's F1 panel; null in the build for people.
func _add_host_panel() -> DebugHud:
	if Tuning.public_build:
		return null
	var panel := DebugHud.new()
	panel.name = "DebugHud"
	add_child(panel)
	return panel


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(RANGE_ACTION):
		get_viewport().set_input_as_handled()
		# The run ends as "session": the log keeps what was played.
		run_log.end_for_session()
		get_tree().change_scene_to_file(RANGE_SCENE)


## Reloads the scene and starts a run with `run_seed` (0 = a random seed).
## Tuning is an autoload, so values tuned in the debug HUD survive.
func restart(run_seed: int) -> void:
	pending_seed = run_seed
	get_tree().reload_current_scene()


func _take_seed() -> int:
	var run_seed := pending_seed
	pending_seed = 0
	if run_seed == 0:
		run_seed = _user_argument("seed", 0)
	if run_seed == 0:
		run_seed = RunState.random_seed()
	return run_seed


## The class's lines on the screen (rules §8яяв), its rooms seen as the shelter is; its skip is the lessons' own.
func _add_class_line() -> void:
	var lessons := director.services.lessons
	var line := LESSON_LINE.new()
	line.setup(overlay.hud)
	add_child(line)
	lessons.room_opened.connect(line.on_room_opened)
	lessons.room_opened.connect(_near_camera.unbind(1))
	line.skip_asked.connect(lessons.skip)


## Rules §8з: in the basement, no fight - the camera nearer
## (CameraRig.close), its bounds the basement's, on the hero at once.
func _on_director_state_changed(state: RunDirector.State) -> void:
	# Rules §8н.7: the hall as the shelter - near, on its own bounds.
	if state != RunDirector.State.BASEMENT and state != RunDirector.State.HALL or state == RunDirector.State.BASEMENT and camera_rig.close:
		return
	_near_camera()


## A small room of no fight: the camera near, on the room's own bounds, on the hero at once.
func _near_camera() -> void:
	camera_rig.close = true
	camera_rig.set_bounds(CAMERA_VIEW.bounds(arena.get_view_bounds()))
	camera_rig.snap_to_target()


## Integer value of `name=123` given after `--` on the command line, or `fallback`.
static func _user_argument(argument_name: String, fallback: int) -> int:
	var prefix := argument_name + "="
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(prefix):
			return int(argument.trim_prefix(prefix))
	return fallback


func _on_room_started(_info: RoomInfo) -> void:
	# Out of the basement: the camera at the fight's distance again (rules §8з);
	# §8яп.2: the event's small room nearer (EventRoom.camera_share).
	camera_rig.close = false
	camera_rig.near = EventRoom.camera_share(arena.layout)
	# A rewind never leads out of the room, and its fire does not follow the player (each effect's new_room()).
	effects.reset_history()
	camera_rig.set_bounds(CAMERA_VIEW.bounds(arena.get_view_bounds()))
	camera_rig.snap_to_target()
