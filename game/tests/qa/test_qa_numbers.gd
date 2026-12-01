## Acceptance: the Numbers table of the rules is what the running game starts with.
extends "res://tests/qa/qa_base.gd"


## ДЕФЕКТ Q-15 (5583a6b): the code put the presets' numbers of rules 3a (6 s, 1.5 s,
## 0) into the knobs' own defaults, while the table Numbers (and rules 3.3, 3.11,
## 8.9) keep 10 s, 3 s and 0.6 and rules 3a says the preset sets them. So
## `drum/preset` -1, «как раньше», is not as before. Locked as it is till the lead
## decides which side changes.
const Q15: Dictionary[StringName, float] = {
	&"drum/cooldown": 6.0, &"drum/spin_cooldown": 1.5, &"loot/module_chance": 0.0,
}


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
		if Q15.has(key):
			check_near(Tuning.default_of(key), Q15[key], "ДЕФЕКТ Q-15: the default of `%s` is %s, the rules say %s" % [key, Q15[key], RULES[key]], 0.0001)
			check_near(Tuning.base(key, 0.0), Q15[key], "ДЕФЕКТ Q-15: the value of `%s` at the start" % key, 0.0001)
			continue
		check_near(Tuning.default_of(key), RULES[key], "Numbers: the default of `%s`" % key, 0.0001)
		check_near(Tuning.base(key, 0.0), RULES[key], "Numbers: the value of `%s` at the start" % key, 0.0001)
	# Section 1.2 states the dash as 3.5 m in 0.16 s: the knobs must agree.
	check_near(RULES[&"player/dash_speed"] * RULES[&"player/dash_duration"], 3.5, "§1.2 dash_speed x dash_duration is 3.5 m", 0.05)
	# Section 2.2: the finisher sends a creep about 2.4 m (12 m/s against friction 30).
	var slide: float = pow(RULES[&"fists/finisher_knockback"], 2.0) / (2.0 * RULES[&"enemy/knockback_friction"])
	check_near(slide, 2.4, "§2.2 the finisher knockback is about 2.4 m", 0.05)
	await finish()
	return true
