## Which ids are passive (ModuleDb.is_passive): the drum asks of its every chamber each tick, so the list is gathered
## once - and is the same as the registry's at every moment.
extends TestCase

const SOURCE := &"test_passive_list"
const CARD_MARKS := preload("res://run/card_marks.gd")
const TROPHY := &"passive_list_probe"
const ROUNDS := 20
const ASKS := 50


func cleanup() -> void:
	ModuleDb.take(TROPHY)
	Tuning.remove_modifiers(SOURCE)
	super()


func test_it_is_what_the_registry_holds() -> bool:
	for id in ModuleDb.passive_ids() + ModuleDb.own_passives() + ModuleDb.all_trophies():
		check(ModuleDb.is_passive(id), "`%s` is passive" % id)
	for id in ModuleDb.module_ids():
		check(not ModuleDb.is_passive(id), "`%s` fires" % id)
	check(not ModuleDb.is_passive(ModuleDb.NONE) and not ModuleDb.is_passive(&"no_such_module"), "no module: not passive")
	return true


func test_a_row_given_and_taken_is_known_at_once() -> bool:
	check(not ModuleDb.is_passive(TROPHY), "not there yet")
	check(ModuleDb.give({"id": TROPHY, "boss": &"trio"}), "control: given")
	check(ModuleDb.is_passive(TROPHY), "passive as soon as given")
	ModuleDb.take(TROPHY)
	check(not ModuleDb.is_passive(TROPHY), "forgotten as soon as taken")
	return true


## Rules §8яс.11: a row of step 2 is there only at step 2.
func test_the_step_of_the_styles_moves_it() -> bool:
	for step: float in [1.0, 2.0, 1.0]:
		Tuning.remove_modifiers(SOURCE)
		Tuning.add_modifier(SOURCE, CARD_MARKS.STEP_KEY, Tuning.Op.SET, step)
		for row in ModuleDb.PASSIVE_ROWS:
			var id: StringName = row["id"]
			check_eq(ModuleDb.is_passive(id), ModuleDb.passive_ids().has(id), "`%s` at step %d" % [id, step])
	return true


## Asking of one id is cheaper than going through the passive augments even once.
func test_asking_gathers_no_list() -> bool:
	var last: StringName = ModuleDb.all_trophies().back()
	ModuleDb.is_passive(last)
	var asked := INF
	var gathered := INF
	for round_index in ROUNDS:
		var from := Time.get_ticks_usec()
		for index in ASKS:
			ModuleDb.is_passive(last)
		asked = minf(asked, Time.get_ticks_usec() - from)
		from = Time.get_ticks_usec()
		for index in ASKS:
			ModuleDb.passive_ids()
		gathered = minf(gathered, Time.get_ticks_usec() - from)
	check(asked < gathered * 0.5, "%d asks %.0f us, as many lists %.0f us" % [ASKS, asked, gathered])
	return true
