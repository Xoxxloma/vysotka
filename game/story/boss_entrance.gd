## A boss's entrance (docs/engineering.md §14 П11; §8о.4, §8у.7, §8ф.5): the script of its BossDef's `intro`, made by
## the stage (StageShows) for the run's call (StageCue.entrance) and played by it - the call's boss held, the hero
## waiting meanwhile; over, it says so (finished). One script a boss's entrance from this one; the stage names no boss.
class_name BossEntrance
extends Node

const STAGE_CUE := preload("res://core/stage_cue.gd")

## Over: `skipped` - cut short (E held, its boss gone).
signal finished(skipped: bool)

## The game's HUD an entrance may hide (the stage's; null none).
var hud: CanvasItem
var _player: Node
var _running: bool = false


## The entrance of `boss` (its BossDef.intro script); null for none ("" or no such script, with an error then).
static func make(boss: BossDef) -> BossEntrance:
	if boss == null or boss.intro.is_empty():
		return null
	var script := load(boss.intro) as GDScript if ResourceLoader.exists(boss.intro) else null
	var show: BossEntrance = script.new() as BossEntrance if script != null else null
	if show == null:
		push_error("BossEntrance: %s has no entrance script %s" % [boss.id, boss.intro])
	return show


## Plays the run's call `cue` (its hero, and the boss's body, its waves and board as the entrance needs them); one with
## nothing to play is over at once.
func play(_cue: STAGE_CUE) -> void:
	finished.emit(true)


## True while it plays.
func is_running() -> bool:
	return _running


func _hold_hero(hold: bool) -> void:
	if is_instance_valid(_player) and _player is Hero:
		(_player as Hero).control_enabled = not hold
