## Task 43 (rules §8як.8; the author: «когда поднимаешь новую камору и ставишь в
## ячейку - там рисуется старый барабан со старым виженом»; the lead's [РЕШЕНИЕ]):
## the drum on the choice of a chamber and on the reorder drawn as the HUD's dial -
## each chamber the kind the dial draws it as (DialChamber.kind_of against
## DrumWidget.dial_kind of the same drum: active, passive, empty, the cursed one
## sealed and open), in the dial's colours; both screens drawn with it, open.
extends TestCase

const DIAL := preload("res://ui/dial_chamber.gd")
const KNOBS: Dictionary[StringName, float] = {
	&"run/rewards": 1.0,
	&"drum/cooldown": 6.0,
	&"drum/enabled": 1.0,
	&"drum/empty_mode": 0.0,
	&"drum/cursed_always": 1.0,
	&"drum/cursed_unseal": 3.0,
	&"drum/misfire_per_strong": 0.0,
	&"psychosis/start_accumulated": 0.0,
}


func pinned() -> Dictionary:
	return OLD_PSYCHOSIS


func cleanup() -> void:
	Tuning.set_value(&"run/rewards", 1.0)
	Tuning.set_value(&"drum/preset", 1.0)
	if tree != null:
		tree.paused = false
	super()


func _drum() -> DrumController:
	for key: StringName in KNOBS:
		Tuning.set_value(key, KNOBS[key])
	Tuning.set_value(&"drum/preset", 3.0)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 43
	controller.setup(rng)
	return controller


## Every chamber of `controller`'s drum drawn on the screens (ChamberChoiceScreen's
## look, the reorder's the same) as the HUD's dial draws it; `seen` counts the kinds.
func _as_the_dial(controller: DrumController, widget: DrumWidget, seen: Dictionary, when: String) -> void:
	widget.refresh()
	for chamber in controller.drum.chamber_count():
		var kind := ChamberChoiceScreen.look_of(controller.drum, chamber)
		check_eq(kind, widget.dial_kind(chamber), "§8як.8 (task 43) %s, chamber %d: as the HUD's dial draws it" % [when, chamber + 1])
		check_eq(DIAL.kind_of(controller.drum, chamber), kind, "%s, chamber %d: drawn by DialChamber" % [when, chamber + 1])
		seen[kind] = int(seen.get(kind, 0)) + 1


func test_the_screens_chambers_are_the_dial_s() -> bool:
	var controller := _drum()
	var widget := DrumWidget.new()
	widget.dial_look = true
	add_node(widget)
	widget.size = Vector2(164.0, 164.0)
	widget.bind(controller)
	await frames(1)
	var seen := {}
	_as_the_dial(controller, widget, seen, "the run's start")
	controller.install(1, &"kinetic")
	_as_the_dial(controller, widget, seen, "a passive one in 2")
	controller.install(2, &"chain")
	_as_the_dial(controller, widget, seen, "three in: the cursed one open")
	# A trophy (§8щ.4): its chamber's kind, the gear its card's - the frames' drum had it.
	controller.install(3, &"counter_plan")
	_as_the_dial(controller, widget, seen, "a passive trophy in 4")
	for kind: StringName in [&"active", &"passive", &"empty", &"sealed", &"cursed"]:
		check(int(seen.get(kind, 0)) > 0, "control: a chamber %s seen" % kind)
	# The dial's colours, not the cards' frames.
	check_eq(DrumWidget.DIAL_ACTIVE, Color("#2e7875"), "§8як.8 an active chamber #2E7875")
	check_eq(DrumWidget.DIAL_EMPTY, Color("#252b33"), "§8як.8 an empty one #252B33")
	return true


## Both screens open on the drum and draw it (DialChamber) - no error, the game held.
func test_both_screens_draw_it() -> bool:
	var controller := _drum()
	controller.install(1, &"kinetic")
	var choice := ChamberChoiceScreen.new()
	add_node(choice)
	await frames(1)
	choice.open(&"chain", controller.drum, [2, 3, 4] as Array[int], false, 0)
	await frames(2)
	check(choice.is_open(), "the choice of a chamber open")
	check_eq(choice.allowed(), [2, 3, 4] as Array[int], "its own marks: where it may go")
	choice.close()
	await frames(1)
	var reorder := ChamberReorderScreen.new()
	add_node(reorder)
	await frames(1)
	reorder.open(controller.drum, func(_a: int, _b: int) -> bool: return true)
	await frames(2)
	check(reorder.is_open(), "the reorder open")
	reorder.close()
	await frames(1)
	return true
