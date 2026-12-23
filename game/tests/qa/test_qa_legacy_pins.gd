## The shared pins of the tests (docs/engineering.md §8.2): a test file not in tests/legacy_pins.txt -
## every new one, this one too - runs on the game's defaults; a listed one gets TestCase.LEGACY_PINS as
## the bases before each test, and the bases it found back after it.
extends TestCase


func test_a_new_file_runs_on_the_game_s_defaults() -> bool:
	check(not is_legacy(), "this file is not in %s" % LEGACY_LIST)
	_read_two_knobs()
	var pins := _typed(LEGACY_PINS)
	var checked := 0
	var unlike := 0
	for key: StringName in pins:
		if not Tuning.has_key(key):
			continue
		checked += 1
		check_near(Tuning.base(key, 0.0), Tuning.default_of(key), "%s at its default" % key)
		if not is_equal_approx(Tuning.default_of(key), pins[key]):
			unlike += 1
	check(checked >= 2, "the knobs read here are registered (%d)" % checked)
	check(unlike >= 1, "some default differs from its legacy pin, so the check above can fail (%d)" % unlike)
	check_eq(Tiers.count(), clampi(roundi(Tuning.default_of(&"run/tiers")), 1, Tiers.MOST), "the run's tiers the game's")
	check_eq(Decree.enabled(), Tuning.default_of(&"decree/enabled") >= 0.5, "decrees laid as in the game")
	return true


func test_a_listed_file_runs_under_the_legacy_pins_and_gives_them_back() -> bool:
	var path := _first_listed()
	check(not path.is_empty(), "%s lists a file" % LEGACY_LIST)
	if path.is_empty():
		return true
	var listed_script := load("res://tests/" + path) as GDScript
	check(listed_script != null and listed_script.can_instantiate(), "%s loads" % path)
	if listed_script == null or not listed_script.can_instantiate():
		return true
	var listed := listed_script.new() as TestCase
	listed.tree = tree
	check(listed.is_legacy(), "%s is a listed file" % path)
	_read_two_knobs()
	var expected := _typed(LEGACY_PINS)
	expected.merge(_typed(listed.pinned()), true)
	var before: Dictionary[StringName, float] = {}
	for key: StringName in LEGACY_PINS:
		if Tuning.has_key(key):
			before[key] = Tuning.base(key, 0.0)
	listed.pin()
	for key: StringName in before:
		check_near(Tuning.base(key, 0.0), expected[key], "%s pinned for %s" % [key, path])
	# A knob the pins no longer hold (§8.2: the list only shrinks) is the game's under them too.
	var tiers: float = expected.get(&"run/tiers", Tuning.default_of(&"run/tiers"))
	var decrees: float = expected.get(&"decree/enabled", Tuning.default_of(&"decree/enabled"))
	check_eq(Tiers.count(), clampi(roundi(tiers), 1, Tiers.MOST), "the run's tiers under the pins")
	check_eq(Decree.enabled(), decrees >= 0.5, "decrees under the pins")
	listed.unpin()
	for key: StringName in before:
		check_near(Tuning.base(key, 0.0), before[key], "%s back after %s" % [key, path])
	return true


## Two knobs of the pins read through the game, so Tuning registers them with the game's defaults.
func _read_two_knobs() -> void:
	Tiers.count()
	Decree.enabled()


## Pins as key -> float (a pin may be written as an int).
func _typed(pins: Dictionary) -> Dictionary[StringName, float]:
	var out: Dictionary[StringName, float] = {}
	for key: StringName in pins:
		var value: float = pins[key]
		out[key] = value
	return out


func _first_listed() -> String:
	for line in FileAccess.get_file_as_string(LEGACY_LIST).split("\n"):
		var path := line.strip_edges()
		if not path.is_empty() and not path.begins_with("#"):
			return path
	return ""
