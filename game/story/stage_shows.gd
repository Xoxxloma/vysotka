## The run's calls for the stage played (StageCue, RunDirector.stage_due): a boss's entrance (the script of its
## BossDef's `intro`, a BossEntrance: §8о.4 the Trio's, §8у.7 the Brigade's, §8ф.5 the roof's) and a resident's talk
## (§8ш.2), the house between the tiers (tower_passage.gd), each call taken as its show starts. The scene's root makes it beside the director. No class_name:
## preload("res://story/stage_shows.gd").
extends Node

const SELF := preload("res://story/stage_shows.gd")
const STAGE_CUE := preload("res://core/stage_cue.gd")
const WARMING := preload("res://core/warming.gd")
const TOWER_PASSAGE := preload("res://story/tower/tower_passage.gd")
const GROUP := &"stage_shows"

## The game's HUD an entrance may hide (§8о.4 the Trio's full one); null none (a test).
var hud: CanvasItem
## The shows the run called for, the last of each.
var _entrance: BossEntrance
var _talk: ResidentTalk


func _init() -> void:
	name = "StageShows"
	add_to_group(GROUP)


## Listens to `director`'s calls; `p_hud` the HUD hidden under the Trio's full entrance.
func setup(director: RunDirector, p_hud: CanvasItem = null) -> void:
	hud = p_hud
	director.stage_due.connect(_on_stage_due)


## The stage in `tree` (the tests); null with none.
static func of(tree: SceneTree) -> SELF:
	return tree.get_first_node_in_group(GROUP) as SELF if tree != null else null


## A call of the run's for the stage: its show played here, the call taken.
func _on_stage_due(cue: STAGE_CUE) -> void:
	match cue.kind:
		STAGE_CUE.ENTRANCE:
			_play_entrance(cue)
		STAGE_CUE.TALK:
			_play_talk(cue)
		STAGE_CUE.TOWER:
			_play_tower(cue)


## A boss's entrance (its BossDef's `intro`), the last one gone; a boss with none - the call not taken (it passes).
func _play_entrance(cue: STAGE_CUE) -> void:
	var show := BossEntrance.make(cue.boss)
	if show == null:
		return
	if _entrance != null and is_instance_valid(_entrance):
		_entrance.queue_free()
	_entrance = show
	show.hud = hud
	add_child(show)
	cue.take(show.is_running)
	show.finished.connect(cue.done)
	show.play(cue)


## The house between the tiers; with nothing ever drawn (WARMING) there is nothing to watch - the call passes.
func _play_tower(cue: STAGE_CUE) -> void:
	if not WARMING.has_use():
		return
	var passage := TOWER_PASSAGE.new()
	add_child(passage)
	passage.play(cue)


## Rules §8ш.2: a resident's talk - one talk a room, made as he is first spoken to, gone with his room (the call
## dropped).
func _play_talk(cue: STAGE_CUE) -> void:
	if _talk == null or not is_instance_valid(_talk):
		_talk = ResidentTalk.new()
		_talk.name = "ResidentTalk"
		add_child(_talk)
	var talk := _talk
	cue.dropped.connect(func() -> void: _drop_talk(talk), CONNECT_ONE_SHOT)
	talk.play(cue)


func _drop_talk(talk: ResidentTalk) -> void:
	if not is_instance_valid(talk):
		return
	talk.unbind()
	talk.queue_free()
	if talk == _talk:
		_talk = null


## A boss's entrance playing now (§8о.4, §8у.7, §8ф.5); null outside one.
func entrance() -> BossEntrance:
	return _entrance if _entrance != null and is_instance_valid(_entrance) and _entrance.is_running() else null


## §8ш.2: the resident's talk going on; null outside it.
func resident_talk() -> ResidentTalk:
	return _talk if _talk != null and is_instance_valid(_talk) and _talk.is_running() else null
