## Rules §8л.1, §8л.9: the purchases laid at the shelter's door (RunDirector.meta_laid, the run's log): the steps
## bought, the teacher's tasks, the augmentations the run may draw, the stage of the cards' levels and the runs begun.
class_name MetaExit
extends RefCounted

## The lasting purchases' steps (id -> step, MetaPerks.bought_now).
var steps: Dictionary[StringName, int] = {}
## The teacher's tasks done in the save and those counted this run.
var tasks_done: Array[StringName] = []
var tasks_counted: Array[StringName] = []
## §8л.10: the active augmentations the run may draw; the teacher's perks of the run.
var augment_pool: Array[StringName] = []
var teacher_perks: Array[StringName] = []
## The purchases act (MetaPerks.acts).
var acting: bool = false
## The stage of the cards' levels opened for the run (CardLevels.stage), the runs begun.
var unlock_stage: int = -1
var runs: int = 0
