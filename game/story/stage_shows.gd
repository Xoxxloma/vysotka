## The run's calls for the stage played (StageCue, RunDirector.stage_due): the bosses' entrances (§8о.4 the Trio's,
## §8у.7 the Brigade's, §8ф.5 the roof's) and a resident's talk (§8ш.2), each call taken as its show starts. The
## scene's root makes it beside the director. No class_name: preload("res://story/stage_shows.gd").
extends Node

const SELF := preload("res://story/stage_shows.gd")
const STAGE_CUE := preload("res://core/stage_cue.gd")
const GROUP := &"stage_shows"

## The game's HUD the Trio's full entrance hides (§8о.4); null none (a test).
var hud: CanvasItem
## The shows the run called for, the last of each.
var _boss_intro: BossIntro
var _brigade_intro: BrigadeIntro
var _roof_intro: RoofIntro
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
		STAGE_CUE.TRIO:
			_play_trio(cue)
		STAGE_CUE.BRIGADE:
			_play_brigade(cue)
		STAGE_CUE.ROOF:
			_play_roof(cue)
		STAGE_CUE.TALK:
			_play_talk(cue)


## Rules §8о.4: the Trio's entrance over the fight just begun.
func _play_trio(cue: STAGE_CUE) -> void:
	if _boss_intro != null and is_instance_valid(_boss_intro):
		_boss_intro.queue_free()
	_boss_intro = BossIntro.new()
	_boss_intro.hud = hud
	add_child(_boss_intro)
	cue.take(_boss_intro.is_running)
	_boss_intro.finished.connect(cue.done)
	_boss_intro.start(cue.hero, cue.waves as WaveDirector, cue.full, cue.remembered)


## Rules §8у.7: the Brigade's entrance as it comes in.
func _play_brigade(cue: STAGE_CUE) -> void:
	if _brigade_intro != null and is_instance_valid(_brigade_intro):
		_brigade_intro.queue_free()
	_brigade_intro = BrigadeIntro.new()
	add_child(_brigade_intro)
	cue.take(_brigade_intro.is_running)
	_brigade_intro.finished.connect(cue.done)
	_brigade_intro.start(cue.actor as Brigade, cue.hero)


## Rules §8ф.5: the roof's entrance over the core held.
func _play_roof(cue: STAGE_CUE) -> void:
	if _roof_intro != null and is_instance_valid(_roof_intro):
		_roof_intro.queue_free()
	_roof_intro = RoofIntro.new()
	add_child(_roof_intro)
	cue.take(_roof_intro.is_running)
	_roof_intro.finished.connect(cue.done)
	_roof_intro.start(cue.actor as HouseCore, cue.board as LedBoard, cue.hero)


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


## Rules §8о.4: the Trio's entrance playing now; null outside it.
func boss_intro() -> BossIntro:
	return _boss_intro if _boss_intro != null and is_instance_valid(_boss_intro) and _boss_intro.is_running() else null


## Rules §8у.7: the Brigade's entrance playing now; null outside it.
func brigade_intro() -> BrigadeIntro:
	return _brigade_intro if _brigade_intro != null and is_instance_valid(_brigade_intro) and _brigade_intro.is_running() else null


## §8ф.5: the roof's entrance playing now; null outside it.
func roof_intro() -> RoofIntro:
	return _roof_intro if _roof_intro != null and is_instance_valid(_roof_intro) and _roof_intro.is_running() else null


## §8ш.2: the resident's talk going on; null outside it.
func resident_talk() -> ResidentTalk:
	return _talk if _talk != null and is_instance_valid(_talk) and _talk.is_running() else null
