## docs/engineering.md §8.2: every test runs on the game's defaults - no shared pins, no list of files under
## them; a test names the knobs its rule needs in its pinned(), set before each of its tests and given back after.
extends TestCase

## The knobs the shared pins held last (tier 2's stand-in boss §8у, event rooms §8ш.1) and two read through the game.
const ONCE_SHARED: Array[StringName] = [&"t2boss/brigade", &"tier/event_rooms", &"run/tiers", &"decree/enabled"]


## A file of its own pins: what pinned() names, set by pin() and given back by unpin().
class OwnPins:
	extends TestCase

	func pinned() -> Dictionary:
		return {&"tier/event_rooms": 0.0, &"t2boss/brigade": 0.0}


func test_a_test_runs_on_the_game_s_defaults() -> bool:
	check(pinned().is_empty(), "this file names no knob of its own")
	_read_through_the_game()
	var checked := 0
	for key: StringName in ONCE_SHARED:
		if not Tuning.has_key(key):
			continue
		checked += 1
		check_near(Tuning.base(key, 0.0), Tuning.default_of(key), "%s at its default" % key)
	check_eq(checked, ONCE_SHARED.size(), "the knobs read here are registered")
	check_eq(Tiers.count(), clampi(roundi(Tuning.default_of(&"run/tiers")), 1, Tiers.MOST), "the run's tiers the game's")
	check_eq(Decree.enabled(), Tuning.default_of(&"decree/enabled") >= 0.5, "decrees laid as in the game")
	check(not FileAccess.file_exists("res://tests/legacy_pins.txt"), "no list of test files under shared pins")
	return true


func test_a_file_s_own_pins_are_set_and_given_back() -> bool:
	_read_through_the_game()
	var own := OwnPins.new()
	own.tree = tree
	var expected: Dictionary[StringName, float] = {}
	for key: StringName in own.pinned():
		var value: float = own.pinned()[key]
		expected[key] = value
	var before: Dictionary[StringName, float] = {}
	for key: StringName in expected:
		before[key] = Tuning.base(key, 0.0)
		check(not is_equal_approx(before[key], expected[key]), "%s differs from its pin, so the check can fail" % key)
	own.pin()
	for key: StringName in expected:
		check_near(Tuning.base(key, 0.0), expected[key], "%s pinned by the file" % key)
	check_near(Tuning.base(&"run/tiers", 0.0), Tuning.default_of(&"run/tiers"), "a knob the file does not name stays the game's")
	own.unpin()
	for key: StringName in before:
		check_near(Tuning.base(key, 0.0), before[key], "%s back after the file" % key)
	own.cleanup()
	return true


## The knobs read through the game, so Tuning registers them with the defaults of their owners' tables.
func _read_through_the_game() -> void:
	Tiers.count()
	Decree.enabled()
	ResidentEvents.rooms()
	for key: StringName in ONCE_SHARED:
		Tuning.f(key, Knob.default_of(key))
