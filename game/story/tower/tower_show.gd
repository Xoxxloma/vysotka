## The show between the tiers (docs/tasks/139_tower_between_tiers.md): the house from the street, the way in, the
## cut, his light up the stair to the next place. play() it once in the tree; `finished` - it is over or skipped, the
## screen dark till its owner frees it. It holds the input, not the game: who calls it pauses what it must. What it
## covers may still load at its end: the last picture goes on till it may end.
class_name TowerShow
extends CanvasLayer

signal finished
## Its pictures are in and drawn, its clock goes: the loader is free for what it covers.
signal began

const WARMING := preload("res://core/warming.gd")
const HOUSE := preload("res://story/tower/tower_house.gd")
const PLACE := preload("res://story/tower/tower_place.gd")
const PLACES := preload("res://story/tower/tower_places.gd")
const VIEW := preload("res://story/tower/tower_view.gd")
const SOUND := preload("res://story/tower/tower_sound.gd")

## Over the door's dark it plays in (RoomFade.LAYER), under the pause.
const LAYER := 81
## The places by their number: 0 - the basement, then the tiers, the last - the roof.
const BASEMENT := 0
const FULL_SEC := 6.2
const REPEAT_SEC := 4.0
const FADE_SEC := 0.35
## A press counts from this second on; skipped, it is dark in this long.
const SKIP_FROM := 0.3
const SKIP_SEC := 0.14
## A repeat: starts at this second of the show, goes in this much faster, slows to its pace between these two.
const REPEAT_START := 0.75
const REPEAT_PACE := 1.7
const REPEAT_SLOWS := Vector2(1.6, 2.2)
## The most one frame moves the clock: a frame frozen by the loads under it slows the show, it never jumps.
const MOST_STEP := 0.05
## What it covers not ready at its end: it goes on this long at most, the last push of its camera going on by this
## share of itself a second.
const HOLD_MAX_SEC := 10.0
const HOLD_PUSH := 0.12
## Frames drawn in the dark before the clock starts: every picture and shader is ready by then.
const WARM_FRAMES := 2
## Settings.GLITCH_WEAK: the static this much paler.
const WEAK := 0.5
## The keys that are the window's, not the show's.
const WINDOW_ACTIONS: Array[StringName] = [&"toggle_fullscreen", &"quit_game"]

enum Step { IDLE, LOADING, WARMING, RUNNING, OVER }

var view: VIEW
var dark := ColorRect.new()

var _step := Step.IDLE
var _repeat: bool = false
var _clock: float = 0.0
var _skipped_at: float = -1.0
## The second of its clock it is over at, and what says so (empty: its own length).
var _ends_at: float = 0.0
var _may_end: Callable
## The push of the camera before the next place, as its row has it.
var _push: float = 0.0
var _warm: int = 0
var _last_usec: int = 0
var _sound: SOUND
var _house: HOUSE
var _places: Array[PLACE] = []
var _from: PLACE
var _to: PLACE
var _textures: Dictionary[StringName, Texture2D] = {}
## The pictures still being read.
var _asked: Array[StringName] = []


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	dark.name = "Dark"
	dark.color = Color.BLACK
	# By its z, not its place among the children: a child moved is drawn in its new place a frame late, and the picture
	# would flash over the dark.
	dark.z_index = 1
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dark)


func _exit_tree() -> void:
	# Freed while it reads: what was asked is taken, or the loader keeps it for good.
	for layer_name in _asked:
		ResourceLoader.load_threaded_get(_house.layers[layer_name].path)
	_asked.clear()


## The way from the place `from` to the next one, `to` (their numbers); `repeat` - the short one. `may_end`
## (func() -> bool) - false while what it covers still loads: it goes on past its length, HOLD_MAX_SEC at most.
func play(from: int, to: int, repeat: bool, may_end := Callable()) -> void:
	_house = HOUSE.new()
	_places = PLACES.of(_house)
	_from = _places[from]
	_to = _places[to]
	_repeat = repeat
	_may_end = may_end
	_ends_at = seconds()
	_push = _to.push
	_step = Step.LOADING
	for layer_name in VIEW.pictures(_places, _from, _to):
		var path := _house.layers[layer_name].path
		# With no renderer the engine's stand-in textures are not safe across threads: read here, one by one.
		if not WARMING.has_use():
			_textures[layer_name] = load(path) as Texture2D
		elif ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			_asked.append(layer_name)


func is_running() -> bool:
	return _step != Step.IDLE and _step != Step.OVER


## Its whole length, seconds.
func seconds() -> float:
	return REPEAT_SEC if _repeat else FULL_SEC


## The real clock: neither the tree's pause nor the game's time scale holds it.
func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var passed := (now - _last_usec) / 1000000.0
	_last_usec = now
	match _step:
		Step.LOADING:
			_take_pictures()
		Step.WARMING:
			_warm -= 1
			if _warm <= 0:
				_step = Step.RUNNING
				began.emit()
		Step.RUNNING:
			advance(minf(passed, MOST_STEP))


## The show on by `passed` seconds.
func advance(passed: float) -> void:
	_clock += passed
	if _clock > _ends_at - FADE_SEC and _clock < seconds() + HOLD_MAX_SEC and not _is_ready():
		_ends_at = _clock + FADE_SEC
	_to.push = _push * (1.0 + HOLD_PUSH * maxf(_clock - seconds(), 0.0))
	var skipping := 0.0 if _skipped_at < 0.0 else (_clock - _skipped_at) / SKIP_SEC
	if _clock >= _ends_at or skipping >= 1.0:
		_end()
		return
	_draw_second(show_second(_clock, _repeat))
	var fade := maxf(1.0 - _clock / FADE_SEC, (_clock - _ends_at) / FADE_SEC + 1.0)
	dark.color.a = clampf(maxf(fade, skipping), 0.0, 1.0)


## What it covers is ready.
func _is_ready() -> bool:
	if not _may_end.is_valid():
		return true
	var answer: bool = _may_end.call()
	return answer


## The show's second at `clock` seconds of its playing: a repeat hurries through the way in, no more.
static func show_second(clock: float, repeat: bool) -> float:
	if not repeat:
		return clock
	var fast := minf(clock, REPEAT_SLOWS.x)
	var slowing := clampf(clock - REPEAT_SLOWS.x, 0.0, REPEAT_SLOWS.y - REPEAT_SLOWS.x)
	var after := maxf(clock - REPEAT_SLOWS.y, 0.0)
	var braked := (REPEAT_PACE - 1.0) * slowing * slowing / (2.0 * (REPEAT_SLOWS.y - REPEAT_SLOWS.x))
	return REPEAT_START + REPEAT_PACE * (fast + slowing) - braked + after


## The player's press and not the window's: the show keeps it from the game.
static func is_players(event: InputEvent) -> bool:
	return event.is_action_type() and not WINDOW_ACTIONS.any(event.is_action.bind(true))


## A press anew skips; one held since the fight comes only as an echo. All of the player's input stops here.
func _input(event: InputEvent) -> void:
	if not is_running() or not is_players(event):
		return
	get_viewport().set_input_as_handled()
	if _is_press(event) and _step == Step.RUNNING and _clock >= SKIP_FROM and _skipped_at < 0.0:
		_skipped_at = _clock


static func _is_press(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	if button != null and button.button_index >= MOUSE_BUTTON_WHEEL_UP and button.button_index <= MOUSE_BUTTON_WHEEL_RIGHT:
		return false
	return event.is_action_type() and event.is_pressed() and not event.is_echo() and event is not InputEventJoypadMotion


func _take_pictures() -> void:
	for layer_name: StringName in _asked.duplicate():
		var path := _house.layers[layer_name].path
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_textures[layer_name] = ResourceLoader.load_threaded_get(path) as Texture2D
			_asked.erase(layer_name)
	if not _asked.is_empty():
		return
	view = VIEW.new()
	add_child(view)
	move_child(view, 0)
	view.build(_house, _places, _from, _to, _textures)
	_sound = SOUND.new()
	add_child(_sound)
	_sound.build(_house, _from, _to)
	_draw_second(show_second(0.0, _repeat))
	_warm = WARM_FRAMES
	_step = Step.WARMING


func _draw_second(second: float) -> void:
	var strength := 1.0
	if Settings.glitches() == Settings.GLITCH_WEAK:
		strength = WEAK
	elif Settings.glitches() == Settings.GLITCH_OFF:
		strength = 0.0
	view.show_at(second, strength, not Settings.flicker())
	_sound.show_at(second, strength, 1.0 - dark.color.a)


## Dark and silent, its pictures let go.
func _end() -> void:
	_step = Step.OVER
	dark.color.a = 1.0
	view.queue_free()
	view = null
	_sound.queue_free()
	_textures.clear()
	finished.emit()
