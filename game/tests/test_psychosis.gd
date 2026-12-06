extends TestCase
## The psychosis model against docs/features/drum-brawl/design.md, sections 5 and 6.
## Numbers are the starting values of the rules; the tests run on default Tuning.

const NO_MODULES: Array[StringName] = []
const STARTERS: Array[StringName] = [&"wave", &"chain", &"stim"]
const START_KEY := &"psychosis/start_accumulated"


## Rules §8д.21 (task 13): the bonus of psychosis is 0 by default with the loop;
## these tests are about the bonus (0.5, the old presets) - pinned.
func pinned() -> Dictionary:
	# §8яа (task 22): about the old model of psychosis - its base, its rest.
	return {&"psychosis/bonus_max": 0.5}.merged(OLD_PSYCHOSIS)


func _drum(start_modules: int = 3) -> Drum:
	var drum := Drum.new()
	drum.setup(start_modules)
	return drum


## A psychosis of exactly `value` with no modules installed (base 0).
func _at(value: float) -> Psychosis:
	var psychosis := Psychosis.new()
	psychosis.setup(NO_MODULES)
	psychosis.add(value, NO_MODULES)
	return psychosis


func test_knob_defaults_are_the_rules_numbers() -> bool:
	var rules: Dictionary[StringName, float] = {
		# §8яа.1 (task 22): no base of the modules - psychosis is the shots'.
		&"psychosis/base_normal": 0.0,
		&"psychosis/base_handmade": 0.0,
		&"psychosis/per_glitch": 12.0,
		&"psychosis/black_recharge_low": 30.0,
		&"psychosis/black_recharge_high": 8.0,
		&"psychosis/glitch_mid": 40.0,
		&"psychosis/glitch_high": 70.0,
		# Rules §8д.21, Numbers (fed4dcc): 0 with the loop; 0.5 stays the old presets'.
		&"psychosis/bonus_max": 0.0,
		&"psychosis/start_accumulated": 0.0,
		&"rest/psychosis_relief": 25.0,
	}
	Psychosis.register_tuning()
	for key: StringName in rules:
		check(Psychosis.DEFAULTS.has(key), "`%s` is a psychosis knob" % key)
		check(Tuning.has_key(key), "`%s` is registered in Tuning" % key)
		check_near(Tuning.default_of(key), rules[key], "`%s` default" % key)
	return true


func test_base_of_the_starting_drum() -> bool:
	check_near(Psychosis.base(NO_MODULES), 0.0, "no modules, no base")
	check_near(Psychosis.base(_drum(3).module_ids()), 9.0, "the starting set gives 9")
	check_near(Psychosis.base(_drum(1).module_ids()), 3.0, "the wave alone gives 3")
	# Wave, chain, stim, casing are normal (3 each), the ram is handmade (8).
	check_near(Psychosis.base(_drum(5).module_ids()), 20.0, "five starters give 20")
	return true


func test_base_is_3_per_normal_and_8_per_handmade() -> bool:
	var handmade: Array[StringName] = [&"ram", &"arson", &"heartburst"]
	for id in ModuleDb.ids():
		var one: Array[StringName] = [id]
		check_near(Psychosis.base(one), 8.0 if handmade.has(id) else 3.0, "base of `%s` alone" % id)
	return true


func test_base_changes_at_once_on_install_and_replace() -> bool:
	var drum := _drum(3)
	var psychosis := Psychosis.new()
	psychosis.setup(drum.module_ids())
	check_near(psychosis.total(drum.module_ids()), 9.0, "the run starts at the base")
	drum.install(1, &"heartburst")
	check_near(Psychosis.base(drum.module_ids()), 17.0, "a handmade module in an empty chamber: +8")
	check_near(psychosis.total(drum.module_ids()), 17.0, "psychosis follows the base")
	drum.install(0, &"rage")
	check_near(Psychosis.base(drum.module_ids()), 17.0, "normal replaced by normal: the same")
	drum.install(2, &"arson")
	check_near(Psychosis.base(drum.module_ids()), 22.0, "normal replaced by handmade: -3 +8")
	drum.install(1, &"wave")
	check_near(Psychosis.base(drum.module_ids()), 17.0, "handmade replaced by normal: -8 +3")
	check_near(psychosis.accumulated, 0.0, "installing does not accumulate anything")
	return true


func test_total_is_base_plus_accumulated() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 0.0, "nothing accumulated at the start")
	check_near(psychosis.add(10.0, STARTERS), 10.0, "10 added")
	check_near(psychosis.accumulated, 10.0, "accumulated 10")
	check_near(psychosis.total(STARTERS), 19.0, "9 base + 10")
	check_near(psychosis.total(NO_MODULES), 10.0, "the same accumulated on an empty drum")
	return true


func test_every_glitch_adds_12() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(psychosis.add_glitch(STARTERS), 12.0, "a glitch adds 12")
	check_near(psychosis.add_glitch(STARTERS), 12.0, "and the next one 12 more")
	check_near(psychosis.accumulated, 24.0, "24 accumulated")
	check_near(psychosis.total(STARTERS), 33.0, "9 + 24")
	return true


func test_accumulated_stops_at_100_minus_base() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(Psychosis.accumulated_cap(STARTERS), 91.0, "the cap with a base of 9")
	var added := 0.0
	for i in 7:
		added += psychosis.add_glitch(STARTERS)
	check_near(psychosis.accumulated, 84.0, "seven glitches fit: 84")
	check_near(psychosis.add_glitch(STARTERS), 7.0, "the eighth adds only what is left")
	check_near(psychosis.accumulated, 91.0, "accumulated stops at 100 - 9")
	check_near(psychosis.total(STARTERS), 100.0, "psychosis is 100")
	check_near(psychosis.add(50.0, STARTERS), 0.0, "nothing more fits")
	check_near(psychosis.accumulated, 91.0, "still 91")
	check_near(psychosis.total(STARTERS), 100.0, "still 100")
	return true


func test_a_larger_base_lowers_the_cap() -> bool:
	var drum := _drum(3)
	var psychosis := Psychosis.new()
	psychosis.setup(drum.module_ids())
	psychosis.add(200.0, drum.module_ids())
	check_near(psychosis.accumulated, 91.0, "full with the starters")
	drum.install(1, &"heartburst")
	check_near(psychosis.total(drum.module_ids()), 100.0, "psychosis never reads above 100")
	psychosis.fit(drum.module_ids())
	check_near(psychosis.accumulated, 83.0, "accumulated is cut to 100 - 17")
	check_near(psychosis.total(drum.module_ids()), 100.0, "psychosis is still 100")
	check_near(psychosis.relieve(25.0), 25.0, "a rest takes the full 25")
	check_near(psychosis.total(drum.module_ids()), 75.0, "17 + 58 after the rest")
	psychosis.fit(drum.module_ids())
	check_near(psychosis.accumulated, 58.0, "fit() changes nothing below the cap")
	return true


func test_rest_takes_25_but_not_below_zero() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	psychosis.add(60.0, STARTERS)
	check_near(psychosis.relieve_rest(), 25.0, "a rest room takes 25")
	check_near(psychosis.accumulated, 35.0, "60 - 25")
	check_near(psychosis.relieve_rest(), 25.0, "the second rest takes 25")
	check_near(psychosis.relieve_rest(), 10.0, "the third only the 10 that are left")
	check_near(psychosis.accumulated, 0.0, "accumulated does not go below zero")
	check_near(psychosis.relieve_rest(), 0.0, "nothing left to take")
	check_near(psychosis.total(STARTERS), 9.0, "the base is not relieved")
	check_near(psychosis.relieve(7.5), 0.0, "relieve() of an empty scale")
	return true


func test_start_accumulated_knob() -> bool:
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 0.0, "the knob is 0 by default")
	Tuning.set_value(START_KEY, 50.0)
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 50.0, "a session can start at 50 accumulated")
	check_near(psychosis.total(STARTERS), 59.0, "9 + 50")
	Tuning.set_value(START_KEY, 500.0)
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 91.0, "the start is cut to the cap")
	Tuning.set_value(START_KEY, 0.0)
	psychosis.setup(STARTERS)
	check_near(psychosis.accumulated, 0.0, "setup() starts over")
	return true


func test_bonus_is_linear_up_to_half() -> bool:
	check_near(_at(0.0).bonus(NO_MODULES), 0.0, "no psychosis, no bonus")
	check_near(_at(50.0).bonus(NO_MODULES), 0.25, "25 % at 50")
	check_near(_at(100.0).bonus(NO_MODULES), 0.5, "50 % at 100")
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(psychosis.bonus(STARTERS), 0.045, "the starting base of 9 gives 4.5 %")
	return true


func test_damage_scales() -> bool:
	check_near(_at(0.0).damage_scale(NO_MODULES), 1.0, "plain damage at 0")
	check_near(_at(0.0).damage_taken_scale(NO_MODULES), 1.0, "plain incoming damage at 0")
	check_near(_at(100.0).damage_scale(NO_MODULES), 1.5, "+50 % damage at 100")
	check_near(_at(100.0).damage_taken_scale(NO_MODULES), 1.0 / 1.5, "incoming damage / 1.5 at 100")
	check_near(_at(100.0).damage_taken_scale(NO_MODULES), 0.667, "which is -33 %", 0.001)
	check_near(_at(40.0).damage_scale(NO_MODULES), 1.2, "+20 % at 40")
	check_near(_at(40.0).damage_taken_scale(NO_MODULES), 1.0 / 1.2, "incoming / 1.2 at 40")
	return true


func test_glitch_tiers() -> bool:
	check_eq(_at(0.0).tier(NO_MODULES), 0, "0: blindness")
	check_eq(_at(39.0).tier(NO_MODULES), 0, "39: still blindness")
	check_eq(_at(40.0).tier(NO_MODULES), 1, "40: shock")
	check_eq(_at(69.0).tier(NO_MODULES), 1, "69: still shock")
	check_eq(_at(70.0).tier(NO_MODULES), 2, "70: shock and enraged enemies")
	check_eq(_at(100.0).tier(NO_MODULES), 2, "100: the same")
	# The base counts: 9 + 31 = 40.
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	psychosis.add(30.0, STARTERS)
	check_eq(psychosis.tier(STARTERS), 0, "9 + 30 = 39 is the low tier")
	psychosis.add(1.0, STARTERS)
	check_eq(psychosis.tier(STARTERS), 1, "9 + 31 = 40 is the middle tier")
	return true


func test_tier_is_taken_before_the_glitch_adds() -> bool:
	# Section 6: severity by psychosis at the moment of the shot, +12 after.
	var psychosis := _at(30.0)
	check_eq(psychosis.tier(NO_MODULES), 0, "the glitch at 30 is the mild one")
	psychosis.add_glitch(NO_MODULES)
	check_eq(psychosis.tier(NO_MODULES), 1, "and the next one, at 42, is the shock")
	return true


func test_black_chamber_recharge_time() -> bool:
	check_near(_at(0.0).recharge_time(NO_MODULES), 30.0, "30 s at 0")
	check_near(_at(100.0).recharge_time(NO_MODULES), 8.0, "8 s at 100")
	check_near(_at(50.0).recharge_time(NO_MODULES), 19.0, "19 s in the middle")
	check_near(_at(25.0).recharge_time(NO_MODULES), 24.5, "24.5 s at 25")
	check_near(_at(75.0).recharge_time(NO_MODULES), 13.5, "13.5 s at 75")
	var psychosis := Psychosis.new()
	psychosis.setup(STARTERS)
	check_near(psychosis.recharge_time(STARTERS), 30.0 - 22.0 * 0.09, "28.02 s at the starting 9")
	psychosis.add(500.0, STARTERS)
	check_near(psychosis.recharge_time(STARTERS), 8.0, "8 s with the scale full")
	return true
