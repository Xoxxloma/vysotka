## Acceptance: the Numbers table of the rules is what the running game starts with.
extends "res://tests/qa/qa_base.gd"

## Rules 8ya-a (task 22, D-073) once the code has the floor (qa_base PSY_22): the modules' base
## 0 (8ya-a.1), a shot +3 and a handmade one's +5 (8ya-a.2, 8a), a phantom -3 (3), the breakdown's
## floor +10 (4), the tiers' floors 0/10/20/30/40 and the roof's 20 (5); the ampoule's +5 and its
## 0.5 s (3) once slice C names them. The Numbers table still says 3 / 8 - the rules' 8ya-a.1 rules.
const RULES_22: Dictionary[StringName, float] = {
	&"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0,
	&"psychosis/shot": 3.0, &"psychosis/shot_handmade": 5.0, &"psychosis/phantom_kill": 3.0,
	&"psychosis/breakdown_floor": 10.0,
	&"psychosis/floor_t1": 0.0, &"psychosis/floor_t2": 10.0, &"psychosis/floor_t3": 20.0,
	&"psychosis/floor_t4": 30.0, &"psychosis/floor_t5": 40.0, &"psychosis/floor_roof": 20.0,
	&"psychosis/ampoule_floor": 5.0, &"psychosis/ampoule_sec": 0.5,
}
## Slice C's (the ampoule): PENDING till the code knows them.
const LATER_22: Array[StringName] = [&"psychosis/ampoule_floor", &"psychosis/ampoule_sec"]


func test_every_knob_of_the_rules_starts_at_its_number() -> bool:
	await start_main(9001)
	await stage()
	# The brute's and the support's numbers are read when one of them exists.
	spawn(&"brute", Vector3(-6.0, 0.0, 3.0))
	spawn(&"support", Vector3(6.0, 0.0, 3.0))
	await physics_frames(2)
	# Rules 8d.21 (task 13, fed4dcc): the bonus of psychosis 0 by default once the loop's
	# defaults are in (the interface's words with them); 0.5 before.
	var loop_default := code_holds("провернуть камору")
	var floor_default := code_holds(PSY_22)
	var rules := RULES.duplicate()
	if floor_default:
		rules.merge(RULES_22, true)
	for key: StringName in rules:
		if not Tuning.has_key(key):
			if LATER_22.has(key):
				pending("rules 8ya-a.3: `%s` - awaits slice C (the ampoule)" % key)
			else:
				failures.append("Numbers: `%s` is not known to the running game" % key)
			continue
		var wanted: float = rules[key]
		if key == &"psychosis/bonus_max" and not loop_default:
			wanted = 0.5
		check_near(Tuning.default_of(key), wanted, "Numbers: the default of `%s`" % key, 0.0001)
		# The values the acceptance written before keeps (LEGACY_8D, LEGACY_22) are its own, not
		# the start's.
		if not LEGACY_8D.has(key) and not (floor_default and LEGACY_22.has(key)):
			check_near(Tuning.base(key, 0.0), wanted, "Numbers: the value of `%s` at the start" % key, 0.0001)
	# Section 1.2 states the dash as 3.5 m in 0.2 s (8g.13): the knobs must agree.
	check_near(RULES[&"player/dash_speed"] * RULES[&"player/dash_duration"], 3.5, "§1.2 dash_speed x dash_duration is 3.5 m", 0.05)
	# Section 2.2: the finisher sends a creep about 2.4 m (12 m/s against friction 30).
	var slide: float = pow(RULES[&"fists/finisher_knockback"], 2.0) / (2.0 * RULES[&"enemy/knockback_friction"])
	check_near(slide, 2.4, "§2.2 the finisher knockback is about 2.4 m", 0.05)
	await finish()
	return true
