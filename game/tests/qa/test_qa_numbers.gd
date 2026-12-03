## Acceptance: the Numbers table of the rules is what the running game starts with.
extends "res://tests/qa/qa_base.gd"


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
	for key: StringName in RULES:
		if not Tuning.has_key(key):
			failures.append("Numbers: `%s` is not known to the running game" % key)
			continue
		var wanted: float = RULES[key]
		if key == &"psychosis/bonus_max" and not loop_default:
			wanted = 0.5
		check_near(Tuning.default_of(key), wanted, "Numbers: the default of `%s`" % key, 0.0001)
		# The values the acceptance written before keeps (LEGACY_8D) are its own, not the start's.
		if not LEGACY_8D.has(key):
			check_near(Tuning.base(key, 0.0), wanted, "Numbers: the value of `%s` at the start" % key, 0.0001)
	# Section 1.2 states the dash as 3.5 m in 0.2 s (8g.13): the knobs must agree.
	check_near(RULES[&"player/dash_speed"] * RULES[&"player/dash_duration"], 3.5, "§1.2 dash_speed x dash_duration is 3.5 m", 0.05)
	# Section 2.2: the finisher sends a creep about 2.4 m (12 m/s against friction 30).
	var slide: float = pow(RULES[&"fists/finisher_knockback"], 2.0) / (2.0 * RULES[&"enemy/knockback_friction"])
	check_near(slide, 2.4, "§2.2 the finisher knockback is about 2.4 m", 0.05)
	await finish()
	return true
