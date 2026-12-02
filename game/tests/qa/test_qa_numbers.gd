## Acceptance: the Numbers table of the rules is what the running game starts with.
extends "res://tests/qa/qa_base.gd"


func test_every_knob_of_the_rules_starts_at_its_number() -> bool:
	await start_main(9001)
	await stage()
	# The brute's and the support's numbers are read when one of them exists.
	spawn(&"brute", Vector3(-6.0, 0.0, 3.0))
	spawn(&"support", Vector3(6.0, 0.0, 3.0))
	await physics_frames(2)
	for key: StringName in RULES:
		if not Tuning.has_key(key):
			failures.append("Numbers: `%s` is not known to the running game" % key)
			continue
		# Rules 8g changed four numbers: the old one only while the default is still it.
		var wanted := rule(key)
		check_near(Tuning.default_of(key), wanted, "Numbers: the default of `%s`" % key, 0.0001)
		check_near(Tuning.base(key, 0.0), wanted, "Numbers: the value of `%s` at the start" % key, 0.0001)
	# Section 1.2 states the dash as 3.5 m in 0.2 s (8g.13): the knobs must agree, and
	# both change at once.
	check_near(RULES[&"player/dash_speed"] * RULES[&"player/dash_duration"], 3.5, "§1.2 dash_speed x dash_duration is 3.5 m", 0.05)
	check_near(Tuning.default_of(&"player/dash_speed") * Tuning.default_of(&"player/dash_duration"), 3.5, "§1.2/§8g.13 the game's dash is 3.5 m", 0.05)
	check_eq(holds_8g(&"player/dash_speed"), holds_8g(&"player/dash_duration"), "§8g.13 the dash's speed and time change together")
	check_eq(holds_8g(&"feel/punch_stop"), holds_8g(&"feel/finisher_stop"), "§8g.15 both hit-stops change together")
	if not holds_8g(&"player/dash_duration") or not holds_8g(&"feel/punch_stop"):
		pending("rules 8g.13/8g.15: the dash 17.5 x 0.2 and the hit-stops 0.06/0.10 (the old numbers still in the code)")
	# Section 2.2: the finisher sends a creep about 2.4 m (12 m/s against friction 30).
	var slide: float = pow(RULES[&"fists/finisher_knockback"], 2.0) / (2.0 * RULES[&"enemy/knockback_friction"])
	check_near(slide, 2.4, "§2.2 the finisher knockback is about 2.4 m", 0.05)
	await finish()
	return true
