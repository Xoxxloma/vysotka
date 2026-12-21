## Rules §8яф.2-6 (task 55; the author: «посередине барабана сделать … отсеки под …
## перка от боссов (вне камор)», «можно сделать 4 слота под 4 улучшения в целом»,
## «нет конечно нельзя взять два трофея с одного босса»): the trophies' slots - four,
## outside the chambers, one a boss of tiers 1-4 (tier 1's the first), nothing
## replaced, empty in a new run; the two bosses the game has not yet - their slots
## closed; what the widget reads of a slot (DrumController.trophy_slot) and the
## signal of a change (Events.trophy_slots_changed).
extends TestCase

const SOURCE := &"test_trophy_slots55"
const PLAYER_SCENE := preload("res://player/player.tscn")

var _player: Player
var _controller: DrumController
var _trophies: Trophies
var _changes: int = 0


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	if Events.trophy_slots_changed.is_connected(_on_changed):
		Events.trophy_slots_changed.disconnect(_on_changed)


func _on_changed() -> void:
	_changes += 1


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, value)


## The hero and the rewards' drum as Stage.add_drum lays it, a run begun, in a fight.
func _stage() -> void:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	_knob(&"run/rewards", 1.0)
	_knob(&"run/structure", 1.0)
	_player = PLAYER_SCENE.instantiate() as Player
	add_node(_player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, _player)
	_controller = rig.drum
	_trophies = rig.trophies
	_changes = 0
	if not Events.trophy_slots_changed.is_connected(_on_changed):
		Events.trophy_slots_changed.connect(_on_changed)
	_begin()
	_controller.combat_active = true


func _begin() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	_controller.setup(rng)


func test_four_slots_outside_the_chambers_empty_as_a_run_begins() -> bool:
	_stage()
	var empty: Array[StringName] = [&"", &"", &"", &""]
	check_eq(_controller.trophy_slots(), empty, "§8яф.2 four slots, all empty as a run begins")
	check_eq(Drum.TROPHY_SLOTS, 4, "the author: four slots")
	check_eq(_changes, 1, "a run's start says the slots changed")
	return true


func test_a_trophy_stands_in_its_boss_s_slot_not_in_a_chamber() -> bool:
	_stage()
	var chambers_before := _controller.drum.module_ids()
	var count_before := _controller.drum.chamber_count()
	check_eq(_controller.take_trophy(&"watch_code"), 0, "§8яф.2 tier 1's boss: the first slot")
	check_eq(_controller.trophy_slots()[0], &"watch_code", "the Trio's trophy in slot 1")
	check_eq(_changes, 2, "taken: the slots changed")
	check_eq(_controller.drum.module_ids(), chambers_before, "§8яф.2 the chambers hold what they held: no chamber taken")
	check_eq(_controller.drum.chamber_count(), count_before, "six chambers still")
	check(not _controller.drum.module_ids().has(&"watch_code"), "the drum of six does not hold it")
	check_eq(_controller.take_trophy(&"counter_plan"), 1, "tier 2's boss: the second slot")
	check_eq(_controller.trophy_slots(), [&"watch_code", &"counter_plan", &"", &""] as Array[StringName], "each in its boss's slot")
	check(_trophies.has(&"watch_code") and _trophies.has(&"counter_plan"), "§8яф.2 a trophy in a slot works (Trophies.has)")
	check(not _trophies.has(&"thermo_loop"), "one not taken does not")
	return true


func test_one_trophy_a_boss_none_replaced() -> bool:
	_stage()
	check_eq(_controller.take_trophy(&"thermo_loop"), 0, "control: the Trio's first")
	for id: StringName in [&"ram_drive", &"watch_code", &"desync", &"thermo_loop"]:
		check_eq(_controller.take_trophy(id), -1, "§8яф.3 one trophy a boss (of her four, §8яф.18): %s refused" % id)
	check_eq(_controller.trophy_slots()[0], &"thermo_loop", "none replaced")
	check_eq(_changes, 2, "a refusal changes nothing")
	check_eq(_controller.take_trophy(&"wave"), -1, "an augmentation is no trophy")
	check_eq(_controller.take_trophy(&""), -1, "nor nothing")
	return true


func test_no_chamber_takes_a_trophy() -> bool:
	_stage()
	var drum := _controller.drum
	for id: StringName in [&"thermo_loop", &"ram_drive", &"watch_code", &"coupling", &"counter_plan", &"smoke_break"]:
		for chamber in drum.chamber_count():
			check(not drum.can_install(chamber, id), "§8яф.2 no chamber takes %s (chamber %d)" % [id, chamber + 1])
		check(not drum.can_exchange(0, id), "nor the storekeeper's exchange: %s" % id)
		check(not drum.replace_start(0, id), "nor the run's starting chamber: %s" % id)
	return true


func test_a_new_run_begins_with_empty_slots() -> bool:
	_stage()
	_controller.take_trophy(&"ram_drive")
	_controller.take_trophy(&"smoke_break")
	check_eq(_controller.trophy_slots(), [&"ram_drive", &"smoke_break", &"", &""] as Array[StringName], "control: two taken")
	_begin()
	check_eq(_controller.trophy_slots(), [&"", &"", &"", &""] as Array[StringName], "§8яф a new run in the same game: the slots empty")
	check(not _trophies.has(&"ram_drive") and not _trophies.has(&"smoke_break"), "and nothing of the last run works")
	check_eq(_controller.take_trophy(&"thermo_loop"), 0, "the Trio's slot free again")
	return true


func test_what_the_widget_reads_of_a_slot() -> bool:
	_stage()
	for index in 4:
		var slot := _controller.trophy_slot(index)
		for key: String in ["id", "boss", "locked", "ready", "plan"]:
			check(slot.has(key), "slot %d says «%s»" % [index + 1, key])
		check_eq(slot["id"], &"", "empty as the run begins")
		check_near(float(slot["plan"]), -1.0, "no plan in an empty slot")
	check_eq(_controller.trophy_slot(0)["boss"], &"trio", "slot 1 the Trio's")
	check_eq(_controller.trophy_slot(1)["boss"], &"brigade", "slot 2 the Brigade's")
	check(not bool(_controller.trophy_slot(0)["locked"]) and not bool(_controller.trophy_slot(1)["locked"]), "the two bosses the game has: their slots open")
	# §8яф.22 (task 101): the Kadrovik's trophies open the third.
	check_eq(_controller.trophy_slot(2)["boss"], &"kadrovik", "slot 3 the Kadrovik's")
	check(not bool(_controller.trophy_slot(2)["locked"]), "§8яф.22 the third slot open")
	check(bool(_controller.trophy_slot(3)["locked"]), "§8яф.3 tier 4 has no boss yet: its slot closed")
	check_eq(_controller.trophy_slot(3)["boss"], &"", "nobody's yet")
	check(bool(_controller.trophy_slot(7)["locked"]) and _controller.trophy_slot(-1)["id"] == &"", "an index outside the four: an empty closed one")
	_controller.take_trophy(&"thermo_loop")
	var taken := _controller.trophy_slot(0)
	check_eq(taken["id"], &"thermo_loop", "taken: the slot says which")
	check_near(float(taken["ready"]), 1.0, "§8яф.6 a trophy with no pause is ready always")
	check_near(float(taken["plan"]), -1.0, "no plan but «Встречный план»'s")
	return true
