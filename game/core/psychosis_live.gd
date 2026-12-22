## The run's live psychosis in the tree (rules §8в.12) as the world reads it: the screen's glitch level, the
## breakdown, the phantoms a wave brings. PsychosisLoop (drum/psychosis_loop.gd) is it and overrides every
## method; the look, the sound and the enemies name this contract, not the loop. The defaults are no psychosis.
class_name PsychosisLive
extends Node

const GROUP := &"psychosis_loop"


## The screen's glitch level now: 0, 1 (light), 2 (strong) - Psychosis' level of the run's psychosis.
func glitch_level() -> int:
	return 0


## True while a breakdown lasts (the phantoms glow no more).
func is_breaking() -> bool:
	return false


## The phantoms of a wave coming now.
func phantom_scenes() -> Array[PackedScene]:
	return []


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


static func _in(tree: SceneTree) -> PsychosisLive:
	return tree.get_first_node_in_group(GROUP) as PsychosisLive if tree != null else null
