## Rules §8як.8: the drum on the chamber choice and the reorder screens is drawn as the HUD's dial -
## each chamber the kind and colour the dial gives it (DialChamber.kind_of against
## DrumWidget.place_kind: active, passive, empty; §8яу.1 no cursed one).
extends TestCase

const CHAMBER_OFFER := preload("res://run/director/chamber_offer.gd")
const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const DIAL := preload("res://ui/dial_chamber.gd")
const REORDER_OFFER := preload("res://run/director/reorder_offer.gd")
const SOURCE := &"test_dial_chamber43"
const KNOBS: Dictionary[StringName, float] = {
	&"drum/cooldown": 6.0,
	&"drum/enabled": 1.0,
	&"drum/misfire_per_strong": 0.0,
	&"psychosis/start_accumulated": 0.0,
}


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if tree != null:
		tree.paused = false
	super()


func _drum() -> DrumController:
	for key: StringName in KNOBS:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, KNOBS[key])
	var controller := DrumController.new()
	add_node(controller)
	LoopDrum.start(controller, 43)
	controller.combat_active = false
	return controller


## Every chamber of `controller`'s drum drawn on the screens (ChamberChoiceScreen's
## look, the reorder's the same) as the HUD's dial draws it; `seen` counts the kinds.
func _as_the_dial(controller: DrumController, widget: DrumWidget, seen: Dictionary, when: String) -> void:
	widget.refresh()
	for chamber in controller.drum.chamber_count():
		var kind := ChamberChoiceScreen.look_of(controller.drum, chamber)
		check_eq(DIAL.kind_of(controller.drum, chamber), kind, "%s, chamber %d: drawn by DialChamber" % [when, chamber + 1])
		seen[kind] = int(seen.get(kind, 0)) + 1
	for index in widget.places().size():
		var kind := ChamberChoiceScreen.look_of(controller.drum, widget.places()[index].place)
		check_eq(kind, widget.place_kind(index), "§8як.8 (task 43) %s, place %d: as the HUD's dial draws it" % [when, index + 1])


func test_the_screens_chambers_are_the_dial_s() -> bool:
	var controller := _drum()
	var widget := DrumWidget.new()
	add_node(widget)
	widget.size = Vector2(164.0, 164.0)
	widget.bind(controller)
	await frames(1)
	var seen := {}
	_as_the_dial(controller, widget, seen, "the run's start")
	controller.install(1, &"nozzle")
	_as_the_dial(controller, widget, seen, "a passive one in 2")
	controller.install(2, &"chain")
	_as_the_dial(controller, widget, seen, "three in")
	# A trophy (§8яф.2): in its slot, no chamber - the chambers as they were.
	check(controller.take_trophy(&"counter_plan") == 1, "control: a trophy into its slot")
	_as_the_dial(controller, widget, seen, "a trophy in its slot")
	for kind: StringName in [&"active", &"passive", &"empty"]:
		check(int(seen.get(kind, 0)) > 0, "control: a chamber %s seen" % kind)
	# The dial's colours, not the cards' frames.
	check_eq(DIAL.DIAL_ACTIVE, Color("#2e7875"), "§8як.8 an active chamber #2E7875")
	check_eq(DIAL.DIAL_EMPTY, Color("#252b33"), "§8як.8 an empty one #252B33")
	return true


## Both screens open on the drum and draw it (DialChamber) - no error, the game held.
func test_both_screens_draw_it() -> bool:
	var controller := _drum()
	controller.install(1, &"nozzle")
	var choice := ChamberChoiceScreen.new()
	add_node(choice)
	await frames(1)
	choice.show_offer(CHAMBER_OFFER.new(&"chain", controller.drum, [2, 3, 4] as Array[int], false, 0))
	await frames(2)
	check(choice.is_open(), "the choice of a chamber open")
	check_eq(choice.allowed(), [2, 3, 4] as Array[int], "its own marks: where it may go")
	choice.close()
	await frames(1)
	var reorder := ChamberReorderScreen.new()
	add_node(reorder)
	await frames(1)
	reorder.show_offer(REORDER_OFFER.new(controller.drum, func(_a: int, _b: int) -> bool: return true))
	await frames(2)
	check(reorder.is_open(), "the reorder open")
	reorder.close()
	await frames(1)
	return true
