## The run's call for the house between the tiers (StageCue.tower) played: the game stands paused under TowerShow and
## INPUT_FRAMES more - a press that ends the show is no press of the room after it - then the call is done. The room
## under it, dark and unseen, is not drawn meanwhile: it costs several times the show. Its owner
## (StageShows) adds it to the tree and play()s it once; it frees itself. No class_name:
## preload("res://story/tower/tower_passage.gd").
extends Node

const STAGE_CUE := preload("res://core/stage_cue.gd")
const ROOM_SOUND := preload("res://core/room_sound.gd")
const PLACES := preload("res://story/tower/tower_places.gd")
## Ticks of the game's input after the show: E and the blows are polled on them.
const INPUT_FRAMES := 2
## The ambience of the room left behind goes out over this long: in the dark the show itself begins with.
const HUSH_SEC := 0.2

var show: TowerShow

var _cue: STAGE_CUE
var _was_paused: bool = false
var _left: int = -1
## The enemies the shelter still warms by drawing them, under the show too.
var _warmed: GroupList


func _init() -> void:
	name = "TowerPassage"
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(Groups.FILMS)


func play(cue: STAGE_CUE) -> void:
	_cue = cue
	_warmed = GroupList.new(get_tree(), Groups.WARMED_BODIES)
	_was_paused = get_tree().paused
	get_tree().paused = true
	var sound := ROOM_SOUND.find_in(get_tree().root) as ROOM_SOUND
	if sound != null:
		sound.hush(HUSH_SEC)
	show = TowerShow.new()
	add_child(show)
	show.began.connect(cue.begin)
	show.finished.connect(func() -> void: _left = INPUT_FRAMES)
	cue.take(is_running)
	show.play(place_of(cue.from_level), place_of(cue.to_level), not cue.full, cue.may_end)


func is_running() -> bool:
	return _cue != null


## The show's place of the run's level: the shelter 0, the tiers by their number, the roof the last whatever its level.
static func place_of(level: int) -> int:
	return PLACES.ROWS.size() - 1 if Tiers.is_roof(level) else level


func _process(_delta: float) -> void:
	if is_running():
		get_tree().root.disable_3d = _warmed.first() == null


func _physics_process(_delta: float) -> void:
	if _left < 0:
		return
	_left -= 1
	if _left < 0:
		_end()


## The show is over, the game not back yet: a press goes nowhere.
func _input(event: InputEvent) -> void:
	if is_running() and TowerShow.is_players(event):
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	# The scene changed in the middle: the next one is not left paused.
	if is_running():
		_give_back()


## The game as it was: the room drawn, the pause as before.
func _give_back() -> void:
	get_tree().root.disable_3d = false
	get_tree().paused = _was_paused


func _end() -> void:
	var cue := _cue
	_cue = null
	_give_back()
	queue_free()
	cue.done(false)
