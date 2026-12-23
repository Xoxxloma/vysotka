## Extension probe «a new drum module» (docs/tasks/112_target_plan.md §1.3; docs/engineering.md §14 П5, П8): a stand-in
## module goes into the drum through the extension point alone and its shot hits. Green means, with no file of the game
## edited:
## 1. the module is one ModuleDef row (title, category, style, its effect's script by path, its sound, directed or not,
##    an augment or not, open from the start or not, its levels' knobs), added at run time through the modules'
##    registry's own entry and taken out after; its effect a script from ModuleEffect under tests/extension/ with its
##    own aim shape (aim_shape()) and its own knobs (TUNING, its reach a Knob.REACH);
## 2. installed in a chamber on the game's defaults, its shot builds the Shot port and calls its cast(): an enemy on its
##    line takes its blow; Events.drum_fired carries a ShotResult with its id; the aim draws its shape;
## 3. the offer of augments may draw it, the cards' styles and the sounds read its row - no `match id`, no list of
##    modules by a property, no `has(&"<id>")` anywhere.
## Owner: step 2 (ModuleEffect and Shot, ModuleDef's fields in place of the lists, ShotResult on the bus).
extends TestCase

const MODULE := &"probe_module"


func test_a_new_module_fires_by_its_row_and_its_effect() -> bool:
	pending("task 112 step 2: a ModuleDb row at run time; the drum casts %s by ModuleEffect" % MODULE)
	return true
