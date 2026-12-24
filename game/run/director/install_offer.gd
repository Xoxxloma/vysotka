## A module to put into the drum (§8а.11: an elite's picked up, or bought before the climb; §8у.13: the start's pick
## of the run's pool) as an offer (docs/engineering.md §14 П11): the modules, the drum they go into, the house's guard;
## the screen answers by install or scrap. The run closes it as the choice is made, whoever made it.
## No class_name: preload("res://run/director/install_offer.gd").
extends Offer

const KIND := &"install"

## The modules on offer (the screen's tabs), the first chosen first.
var modules: Array[StringName] = []
## The drum they go into.
var drum: Drum
## §8у.13: the start's pick - Esc keeps «Импульс Гарина» (scrap).
var start_pick: bool = false
## §8ц.8: the module the house guards against this run (&"" none).
var house_guard: StringName = &""
## The run's answers: a module into a chamber (true when done), none put in.
var _install: Callable
var _scrap: Callable


func _init(p_modules: Array[StringName], p_drum: Drum, p_install: Callable, p_scrap: Callable) -> void:
	super(KIND)
	modules = p_modules
	drum = p_drum
	_install = p_install
	_scrap = p_scrap


## Puts `module` into `chamber` (0-based); false - not done (the offer answered, the run turned it down).
func install(module: StringName, chamber: int) -> bool:
	if answered() or not modules.has(module):
		return false
	var done: bool = _install.call(module, chamber)
	return done


## Puts none in: scrap (§8а.11), or «Импульс» kept (§8у.13).
func scrap() -> void:
	if not answered():
		_scrap.call()


## The modules on offer.
func options() -> Array[StringName]:
	return modules.duplicate()
