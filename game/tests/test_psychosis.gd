extends TestCase
## The psychosis model against docs/features/drum-brawl/design.md, section 5 with §8яа.1
## (no base of the modules: psychosis is the shots') and §8яу.1 (no glitches of a black
## chamber, their tiers and recharge).
## Numbers are the starting values of the rules; the tests run on default Tuning.

const NO_MODULES: Array[StringName] = []
const STARTERS: Array[StringName] = [&"wave", &"chain", &"stim"]
const START_KEY := &"psychosis/start_accumulated"


func test_knob_defaults_are_the_rules_numbers() -> bool:
	var rules: Dictionary[StringName, float] = {
		# §8яа.1 (task 22): no base of the modules - psychosis is the shots'.
		&"psychosis/base_normal": 0.0,
		&"psychosis/base_handmade": 0.0,
		&"psychosis/glitch_mid": 40.0,
		&"psychosis/glitch_high": 70.0,
		&"psychosis/start_accumulated": 0.0,
	}
	Psychosis.register_tuning()
	for key: StringName in rules:
		check(Psychosis.DEFAULTS.has(key), "`%s` is a psychosis knob" % key)
		check(Tuning.has_key(key), "`%s` is registered in Tuning" % key)
		check_near(Tuning.default_of(key), rules[key], "`%s` default" % key)
	return true


func test_total_is_base_plus_accumulated() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 0.0, "nothing accumulated at the start")
	check_near(psychosis.add(10.0, STARTERS), 10.0, "10 added")
	check_near(psychosis.accumulated, 10.0, "accumulated 10")
	check_near(psychosis.total(STARTERS), 10.0, "§8яа.1 no base: the starters add nothing to the 10")
	check_near(psychosis.total(NO_MODULES), 10.0, "the same on an empty drum")
	return true


func test_accumulated_stops_at_100() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(Psychosis.accumulated_cap(STARTERS), 100.0, "§5 with §8яа.1: the cap 100, no base under it")
	for i in 8:
		psychosis.add(12.0, STARTERS)
	check_near(psychosis.accumulated, 96.0, "eight twelves fit: 96")
	check_near(psychosis.add(12.0, STARTERS), 4.0, "the ninth adds only what is left")
	check_near(psychosis.accumulated, 100.0, "accumulated stops at 100")
	check_near(psychosis.total(STARTERS), 100.0, "psychosis is 100")
	check_near(psychosis.add(50.0, STARTERS), 0.0, "nothing more fits")
	check_near(psychosis.total(STARTERS), 100.0, "still 100")
	return true


func test_start_accumulated_knob() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 0.0, "the knob is 0 by default")
	Tuning.set_value(START_KEY, 50.0)
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 50.0, "a session can start at 50 accumulated")
	check_near(psychosis.total(STARTERS), 50.0, "§8яа.1 no base: 50")
	Tuning.set_value(START_KEY, 500.0)
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 100.0, "the start is cut to the cap")
	Tuning.set_value(START_KEY, 0.0)
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 0.0, "setup() starts over")
	return true

