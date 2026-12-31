## Acceptance: the Numbers table of the rules is what the running game starts with.
extends "res://tests/qa/qa_base.gd"

## Rules 8ya-a, the floor: the modules' base 0 (8ya-a.1), a phantom none (3), the breakdown's floor +10 (4),
## no floor of a tier or the roof, a rest -10, the stairs and a boss down nothing, no ampoule; the
## ampoule's +5 and its 0.5 s (3). The Numbers table
## still says 3 / 8 - the rules' 8ya-a.1 rules. A clean shot's +3 and a handmade one's +5 (8ya-a.2, 8a) are gone
## with §8яу.7: the knobs psychosis/shot and shot_handmade are none.
const RULES_22: Dictionary[StringName, float] = {
	&"psychosis/base_normal": 0.0, &"psychosis/base_handmade": 0.0, &"psychosis/phantom_kill": 0.0,
	&"psychosis/breakdown_floor": 10.0,
	&"psychosis/floor_t1": 0.0, &"psychosis/floor_t2": 0.0, &"psychosis/floor_t3": 0.0,
	&"psychosis/floor_t4": 0.0, &"psychosis/floor_t5": 0.0, &"psychosis/floor_roof": 0.0,
	&"psychosis/rest_relief": 10.0, &"psychosis/stairs_relief": 0.0, &"psychosis/boss_relief": 0.0,
	&"psychosis/ampoules": 0.0,
	&"psychosis/ampoule_floor": 5.0, &"psychosis/ampoule_sec": 0.5,
}
## Rules §8яу: the overclock (3), its psychosis (4), the floor's cap (8), the
## breakdown's silence (9), the scrap by psychosis (10). The «Лента»'s
## reload (15) and the Three-Faced's 2700 (11) are read where their classes keep them (they register
## only with their card and her fight).
const RULES_50: Dictionary[StringName, float] = {
	&"overclock/damage": 1.5, &"overclock/area": 1.25, &"overclock/duration": 1.5,
	&"psychosis/overclock_shot": 10.0, &"psychosis/floor_max": 60.0, &"psychosis/break_silent": 1.0,
	&"scrap/psychosis_40": 1.25, &"scrap/psychosis_70": 1.5,
}
## §8яу.1, 7, 14-16: the knobs the rules take out - none of them in the running game.
const GONE_50: Array[StringName] = [
	&"overclock/passive", &"aug/overclock_t1", &"aug/overclock_t2", &"aug/overclock_risk",
	&"drum/cursed_unseal", &"drum/unseal_bought", &"drum/cursed_power", &"mod/cursed_damage", &"mod/cursed_radius",
	&"glitch/blind_alpha", &"glitch/blind_sec", &"psychosis/per_glitch", &"psychosis/black_recharge_low",
	&"psychosis/black_recharge_high", &"decree/roulette_cursed_weight", &"psychosis/shot", &"psychosis/shot_handmade",
	&"mod/heartburst_psychosis", &"glitch/shock_damage", &"glitch/shock_stun", &"glitch/enrage_sec", &"glitch/enrage_speed",
	&"glitch/enrage_recovery",
	&"drum/q_cost_mode", &"drum/q_recharge", &"drum/passive_skip_cost", &"drum/q_step_scale", &"belt/psychosis",
	&"drum/q_misfire_cost", &"drum/ratchet", &"meta/ratchet/price_1",
]
## Slice C's (the ampoule): PENDING till the code knows them.
const LATER_22: Array[StringName] = [&"psychosis/ampoule_floor", &"psychosis/ampoule_sec"]
## Scripts with no class name whose knobs the opening room never reads.
const BRIGADE_FIRE := preload("res://enemies/brigade_fire.gd")
const NIGHT_SHIFT := preload("res://run/easter/night_shift.gd")
const NIGHT_LOOK := preload("res://run/easter/night_look.gd")


func test_every_knob_of_the_rules_starts_at_its_number() -> bool:
	await start_main(9001)
	await stage()
	# The brute's and the support's numbers are read when one of them exists.
	spawn(&"brute", Vector3(-6.0, 0.0, 3.0))
	spawn(&"support", Vector3(6.0, 0.0, 3.0))
	await _owners_read()
	await physics_frames(2)
	# Rules 8d.21: the bonus of psychosis 0 by default with the loop's defaults.
	var rules := RULES.duplicate()
	rules.merge(RULES_22, true)
	rules.merge(RULES_50, true)
	for key: StringName in rules:
		if not Tuning.has_key(key):
			if LATER_22.has(key):
				pending("rules 8ya-a.3: `%s` - awaits slice C (the ampoule)" % key)
			else:
				failures.append("Numbers: `%s` is not known to the running game" % key)
			continue
		var wanted: float = rules[key]
		check_near(Tuning.default_of(key), wanted, "Numbers: the default of `%s`" % key, 0.0001)
		# A test's own pin (its pinned()) lays its own base: the default is the game's still.
		if not _pinned_was.has(key) and not _base_saved.has(key):
			check_near(Tuning.base(key, 0.0), wanted, "Numbers: the value of `%s` at the start" % key, 0.0001)
	# §8яу.11, 15: the Three-Faced's 2700 and the «Лента»'s ×0.8 (§8яяг.12), by the tables their knobs come from.
	var boss: Dictionary = (load("res://enemies/boss.gd") as GDScript).get_script_constant_map().get("TUNING", {})
	check_near(float(boss.get(&"boss/hp", -1.0)), 2700.0, "§8яу.11 boss/hp 2700", 0.0001)
	var shooter: Dictionary = (load("res://run/cards/shooter.gd") as GDScript).get_script_constant_map().get("TUNING", {})
	check_near(float(shooter.get(&"belt/reload", -1.0)), 0.8, "§8яяг.12 belt/reload 0.8", 0.0001)
	for key in GONE_50:
		check(not Tuning.has_key(key), "§8яу.1, 7, 14-16: `%s` is gone" % key)
	# Section 1.2 states the dash as 3.5 m in 0.2 s (8g.13): the knobs must agree.
	check_near(RULES[&"player/dash_speed"] * RULES[&"player/dash_duration"], 3.5, "§1.2 dash_speed x dash_duration is 3.5 m", 0.05)
	# Section 1.6: the strike out of a dash sends a creep about 2.4 m (12 m/s against friction 30).
	var slide: float = pow(RULES[&"player/dash_strike_knockback"], 2.0) / (2.0 * RULES[&"enemy/knockback_friction"])
	check_near(slide, 2.4, "§1.6 the strike out of a dash knocks back about 2.4 m", 0.05)
	await finish()
	return true


## The owners the opening room has none of read their knobs once (a first read registers a knob with its default),
## each by its public entry: the Trio's body (§7а), the fused and the welder their own on entering the tree,
## the Brigade, its fire and its chain (§8яв), the night shift (§8яяа), the slow (§8яо.2), the decoy (§8яо.1), the hall's board (§8н.15б), the wide
## corridor (§8яв.4), the props' categories (§8г.1).
func _owners_read() -> void:
	var boss: Enemy = (load("res://enemies/boss.tscn") as PackedScene).instantiate()
	boss.setup(null, arena.nav)
	boss.position = Vector3(0.0, 0.0, -30.0)
	waves.add_child(boss)
	# Tier 2's own (§8яв): no enemy of theirs in tier 1's opening room.
	var second_tier: Array[Enemy] = []
	for role: StringName in [&"fused", &"welder"]:
		var enemy := Roles.packed_scene_of(role).instantiate() as Enemy
		enemy.setup(null, arena.nav)
		enemy.position = Vector3(3.0 * second_tier.size(), 0.0, -30.0)
		waves.add_child(enemy)
		second_tier.append(enemy)
	await physics_frames(1)
	boss.queue_free()
	for enemy in second_tier:
		enemy.queue_free()
	Brigade.tuned(&"t2boss/star_settle")
	BRIGADE_FIRE.tuned(&"t2boss/fire_sec")
	HeroBite.tuned(&"t2boss/chain_rehit")
	NIGHT_SHIFT.register()
	NIGHT_LOOK.register()
	for key: StringName in [&"slowtime/sec", &"slowtime/slow", &"slowtime/boss_share"]:
		WorldTime.tuned(key)
	for key: StringName in [&"decoy/sec", &"decoy/radius"]:
		Decoy.tuned(key)
	HallBoard.hang(arena, Vector2.ZERO).queue_free()
	RoomTemplates.WideCorridors.tuned(&"tier/wide_corridor_weight")
	PropScale.tuned(&"props/scale_furniture")
