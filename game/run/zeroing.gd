## «Пристрелка» (rules §8яф.23, a shooter's card): the chance of a shot's crit grows with each shot that hit and was no
## crit; a crit begins the count anew. The count is the run's (RunState.shots_uncrit): it goes on over the rooms. The
## n-th shot since a crit has n steps of chance, the first one one. A shot that touches nobody and a module with no
## damage are not judged (ShotCrit.judged) and change nothing. No class_name: Stage makes it.
extends Node

const CARD := &"zeroing"
const SOURCE := &"zeroing"
const CHANCE := &"shot_crit/chance"

## () -> RunState: the run whose card it is.
var _run_of: Callable
## The chance laid on the knob now.
var _laid: float = 0.0


func setup(effects: ModuleEffects, run_of: Callable) -> void:
	_run_of = run_of
	effects.shot_judged.connect(_on_shot_judged)


func _exit_tree() -> void:
	_lay(0.0)


## The card may come and go in a choice, its level and the run with it: the chance follows them.
func _physics_process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var run := _holder()
	_lay(float(run.shots_uncrit + 1) * Upgrades.powered(&"upgrade/zeroing", run.upgrades) if run != null else 0.0)


## The run when it holds the card, null else.
func _holder() -> RunState:
	var run: RunState = _run_of.call() if _run_of.is_valid() else null
	return run if run != null and run.has_card(CARD) else null


func _on_shot_judged(crit: bool) -> void:
	var run := _holder()
	if run == null:
		return
	run.shots_uncrit = 0 if crit else run.shots_uncrit + 1
	refresh()


func _lay(chance: float) -> void:
	if is_equal_approx(chance, _laid):
		return
	_laid = chance
	Tuning.remove_modifiers(SOURCE)
	if chance > 0.0:
		Tuning.add_modifier(SOURCE, CHANCE, Tuning.Op.ADD, chance)
