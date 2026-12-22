## The run's live psychosis in the tree (rules §8в.12) as the world reads it: the screen's glitch level, the
## breakdown, the phantoms a wave brings. PsychosisLoop (drum/psychosis_loop.gd) is it and overrides every
## method; the look, the sound and the enemies name this contract, not the loop. The defaults are no psychosis.
class_name PsychosisLive
extends Node

const GROUP := &"psychosis_loop"

## «Порог» (§8л): the source of how far the ladder's thresholds are moved now (MetaPerks.threshold_shift), the
## meta's registry filled as it loads. Here, in a script with no dependencies: Psychosis is loaded through
## ModuleDb with the meta, so a static of its own set from the meta's static init would be reset after it.
static var _threshold_shift: Callable
## The psychosis ladder's step now (§8яу.36: 0-4; 0 with no ladder or out of the drum's loop): the ladder
## (drum/psychosis_ladder.gd) sets it, the boards' «Шум» and the run's log read it.
static var _ladder_step: int = 0


## The screen's glitch level now: 0, 1 (light), 2 (strong) - Psychosis' level of the run's psychosis.
func glitch_level() -> int:
	return 0


## True while a breakdown lasts (the phantoms glow no more).
func is_breaking() -> bool:
	return false


## The phantoms of a wave coming now.
func phantom_scenes() -> Array[PackedScene]:
	return []


## The run's psychosis as the HUD shows it: its total, 0 while its scale is hidden.
func shown_total() -> float:
	return 0.0


## The screen's glitch level of the live psychosis in `tree`; 0 with none.
static func glitch_level_in(tree: SceneTree) -> int:
	var live := _in(tree)
	return live.glitch_level() if live != null else 0


## True while a breakdown lasts in `tree`.
static func breaking(tree: SceneTree) -> bool:
	var live := _in(tree)
	return live != null and live.is_breaking()


## The phantoms a wave brings now in `tree` (none without the live psychosis).
static func phantoms_now(tree: SceneTree) -> Array[PackedScene]:
	var live := _in(tree)
	return live.phantom_scenes() if live != null else ([] as Array[PackedScene])


## The run's psychosis as the HUD shows it in `tree`; 0 with no live psychosis.
static func shown_total_in(tree: SceneTree) -> float:
	var live := _in(tree)
	return live.shown_total() if live != null else 0.0


## The psychosis ladder's step now (0-4).
static func ladder_step() -> int:
	return _ladder_step


## The ladder's node tells its step (0 as it leaves the tree).
static func set_ladder_step(step: int) -> void:
	_ladder_step = step


## Registers «Порог»'s source (MetaPerks as it loads).
static func shift_thresholds_by(source: Callable) -> void:
	_threshold_shift = source


## How far the ladder's thresholds are moved now; 0 with no source.
static func threshold_shift() -> float:
	if not _threshold_shift.is_valid():
		return 0.0
	var shift: float = _threshold_shift.call()
	return shift


static func _in(tree: SceneTree) -> PsychosisLive:
	return tree.get_first_node_in_group(GROUP) as PsychosisLive if tree != null else null
