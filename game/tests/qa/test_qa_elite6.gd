## Acceptance, rules 7 «Элита» as task 6 changed it (D-043, a9e64bb): health x2,
## damage x1.3, size x1.2, a glowing augmentation, a brighter red glow and a bigger
## dark red spot; no gold any more. The role as usual (creep, brute, shooter,
## healer). Until the code holds `elite/damage_scale` (game-developer), PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)


func test_an_elite_has_2x_health_1_3x_damage_and_is_1_2x_bigger() -> bool:
	if not awaits("elite/damage_scale", "rules 7 (task 6): the elite"):
		return true
	# No psychosis: its bonus of defence would cut the blow (rules 5.4).
	await start_main(6201, {&"player/max_hp": 100000.0, &"creep/hp": 40.0, &"psychosis/bonus_max": 0.0})
	await stage()
	place_player(HERO)
	var plain := spawn(&"creep", HERO + Vector3(8.0, 0.0, 4.0))
	var elite := spawn(&"creep", HERO + Vector3(1.6, 0.0, 0.0), true, true)
	await physics_frames(3)
	# The knobs are known once an enemy is in.
	check_near(Tuning.default_of(&"elite/hp_scale"), 2.0, "§7 the elite's health x2")
	check_near(Tuning.default_of(&"elite/size_scale"), 1.2, "§7 (task 6) the elite x1.2 bigger")
	check_near(Tuning.default_of(&"elite/damage_scale"), 1.3, "§7 (task 6) the elite's blows x1.3")
	check_near(elite.health.max_hp, 2.0 * 40.0, "§7 an elite creep has twice the health (80 of 40)")
	check_near(plain.health.max_hp, 40.0, "control: a plain creep has 40")
	# Its blow: creep/damage x1.3.
	var hp := player.health.hp
	var until := clock.now + 4.0
	while clock.now < until and is_equal_approx(player.health.hp, hp):
		place_player(HERO)
		await physics_frames(1)
	check_near(hp - player.health.hp, RULES[&"creep/damage"] * 1.3, "§7 (task 6) an elite creep strikes x1.3", 0.01)
	await finish()
	return true
