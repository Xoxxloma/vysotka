## The run's own chamber stands apart from the six places of its passives (rules §8яяг.2, .5, .10): it takes none of them,
## keeps its own level, and nothing that is done with the places touches it.
extends TestCase

const LoopDrum := preload("res://tests/stubs/loop_drum.gd")
const OWN := &"rail"

var _controller: DrumController


## A run's drum of OWN with `count` of its passives, in a fight.
func _drum(count: int) -> Drum:
	_controller = DrumController.new()
	add_node(_controller)
	LoopDrum.start(_controller, 137, ([OWN] as Array[StringName]) + _passives().slice(0, count))
	return _controller.drum


func _passives() -> Array[StringName]:
	return ModuleDb.own_passives(OWN)


func _held(drum: Drum) -> Array[StringName]:
	var out: Array[StringName] = []
	for slot in drum.slots():
		out.append(slot.module)
	return out


func test_a_new_run_has_its_chamber_and_six_empty_places() -> bool:
	_controller = DrumController.new()
	add_node(_controller)
	_controller.setup(RandomNumberGenerator.new())
	var drum := _controller.drum
	check(drum.own_chamber() != ModuleDb.NONE and not ModuleDb.is_passive(drum.own_chamber()), "a chamber that fires: %s" % drum.own_chamber())
	check_eq(drum.slots().size(), 6, "§8яяг.2 six places")
	check(drum.slots().all(func(slot: Drum.Slot) -> bool: return slot.is_empty() and slot.place != Drum.OWN), "all empty, none of them the chamber's")
	check(drum.choose_own(OWN) and drum.own_chamber() == OWN and _held(drum).all(func(id: StringName) -> bool: return id == ModuleDb.NONE), "§8яяг.1 the one chosen in its stead, the places as they were")
	check(not drum.choose_own(_passives()[0]) and drum.own_chamber() == OWN, "a passive is no run's chamber")
	return true


func test_six_passives_beside_it_and_no_seventh() -> bool:
	var drum := _drum(6)
	var six := _passives().slice(0, 6)
	check_eq(_held(drum), six, "six of its passives, a place each")
	check_eq(drum.own_chamber(), OWN, "the chamber beside them")
	check(not drum.has_empty() and drum.module_ids().size() == 7, "the drum is full")
	check(not drum.can_install(Drum.OWN, _passives()[6]) and not drum.can_install(6, _passives()[6]), "no place for a seventh")
	check_eq(_controller.install(2, _passives()[6]), six[2], "it comes in place of another alone")
	check_eq(drum.module_ids().size(), 7, "six again")
	return true


func test_each_has_its_own_level() -> bool:
	var drum := _drum(6)
	check(drum.open_levels(3), "the chamber's level grew with the tier")
	check_eq(drum.own_level(), 3, "§8яяг.10 with no choice")
	check(drum.slots().all(func(slot: Drum.Slot) -> bool: return slot.level == 1), "the passives' stand")
	check(not drum.open_levels(3), "once")
	check(drum.raise_level(_passives()[1], 3), "a passive a level up")
	check_eq(drum.slots().map(func(slot: Drum.Slot) -> int: return slot.level), [1, 2, 1, 1, 1, 1], "that one's alone")
	_controller.install(1, _passives()[6])
	check_eq(drum.level_of(_passives()[6]), 2, "§8яяг.5 the place gives its level to the new one")
	check_eq(drum.own_level(), 3, "the chamber's as it was")
	return true


func test_no_deal_touches_the_chamber() -> bool:
	var drum := _drum(6)
	drum.open_levels(2)
	check_eq(AugmentDraw.chambers_held(drum), [0, 1, 2, 3, 4, 5] as Array[int], "the storekeeper takes a passive, never the chamber")
	check_eq(_controller.exchange(Drum.OWN, _passives()[6]), ModuleDb.NONE, "§8ш.3 it is not exchanged")
	check_eq(_controller.exchange(Drum.OWN, Drum.EMPTY), ModuleDb.NONE, "§8ш.10 nor given")
	for place in 6:
		check(not _controller.swap_chambers(Drum.OWN, place) and not _controller.swap_chambers(place, Drum.OWN), "§8м.3 nor moved to %d" % place)
	check(_controller.swap_chambers(0, 5), "two passives trade places")
	for place in 6:
		_controller.exchange(place, Drum.EMPTY)
	check_eq([drum.own_chamber(), drum.own_level(), drum.module_ids()], [OWN, 2, [OWN] as Array[StringName]], "all the passives given: the chamber at its level")
	return true


func test_the_chamber_fires_every_shot() -> bool:
	var drum := _drum(6)
	var fired: Array[ShotResult] = []
	var hear := func(result: ShotResult) -> void: fired.append(result)
	Events.drum_fired.connect(hear)
	for i in 8:
		_controller.cut_cooldown(1000.0)
		_controller.advance(100.0)
		check(_controller.fire(), "shot %d" % (i + 1))
	Events.drum_fired.disconnect(hear)
	check(fired.size() == 8 and fired.all(func(result: ShotResult) -> bool: return result.outcome == Drum.OUT_MODULE and result.module == OWN), "the chamber's all: %s" % [fired])
	check_eq(drum.hammer, Drum.OWN, "the hammer stays on it")
	var copy := CopyDrum.of(drum, 0.0, 0.0)
	check_eq([copy.fire()["module"], copy.layout()], [OWN, drum.module_ids()], "§8яе.3 a copy's drum begins with it, his passives after")
	return true
