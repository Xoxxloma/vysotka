## Acceptance, rules 8b.17 as task 44.4 (step 2) has them (the author: «вноси всё, что запланировано»; code
## 58177954): the Trio's phase 2, her phase 3 and her fall pay reward/scrap_boss_phase 25 scrap each, at the
## moment of each - 75 a fight; the psychosis multiplier of the loop (§8в.12) not on it; its caption «ЛОМ +25»
## as a room's; the tier's record boss_scrap [{room, at, scrap}] - phase_2, phase_3, fall. (The Brigade's 38 on
## tier 2 and its leap over a phase: game-developer2's test_boss_scrap44.)
## One fight with her alone (run/start_at_boss 1), her turns short (boss/switch_sec_1, _2 2 s), the loop's drum
## at psychosis 80 (its x2 on a room's scrap); the hero strikes her to her phase 3 and fells her.
extends "res://tests/qa/qa_base.gd"

const PHASE_SCRAP := 25
const FIGHT := {
	&"run/structure": 1.0, &"run/start_at_boss": 1.0, &"run/rewards": 1.0, &"drum/preset": 7.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"creep/hp": 500.0, &"env/count_max": 0.0,
	&"boss/switch_sec_1": 2.0, &"boss/switch_sec_2": 2.0, &"psychosis/bonus_max": 0.0,
}
## §8в.12: the room's scrap x2 at psychosis 80 in the loop - kept here to show the boss's isn't.
const PSYCHOSIS := 80.0
const PHASE_3_FROM := 0.35

var _paid: Array = []


func _on_boss_scrap(at: StringName, scrap: int) -> void:
	_paid.append([String(at), scrap])


func _boss() -> Enemy:
	var until := clock.now + 6.0
	while clock.now < until:
		await physics_frames(1)
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy.has_signal(&"persona_changed") and (enemy as Enemy).is_active():
				return enemy as Enemy
	return null


## Waits up to `seconds` for her phase `phase` (psychosis kept at PSYCHOSIS, her creeps thinned).
func _until_phase(boss: Enemy, phase: int, seconds: float) -> void:
	var until := clock.now + seconds
	while is_instance_valid(boss) and int(boss.get(&"phase")) < phase and clock.now < until:
		drum.call(&"set_psychosis_total", PSYCHOSIS)
		for enemy in waves.get_enemies():
			if enemy != boss and is_instance_valid(enemy) and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)


## §8б.17: three payouts of 25 - her phase 2, her phase 3, her fall - at once, the loop's x2 of psychosis not
## on them; «ЛОМ +25» at each; the tier's record boss_scrap the three with their «at».
func test_her_phases_and_her_fall_pay_25_each() -> bool:
	await start_main(44431, FIGHT)
	no_hit_stop()
	_paid = []
	Events.boss_scrap.connect(_on_boss_scrap)
	var boss := await _boss()
	check(boss != null, "control: she is in her room")
	if boss == null:
		Events.boss_scrap.disconnect(_on_boss_scrap)
		await finish()
		return true
	drum.call(&"set_psychosis_total", PSYCHOSIS)
	var scrap := int(director.run.scrap)
	var said := captions.size()
	# Phase 2: after phase 1's three turns.
	await _until_phase(boss, 2, 20.0)
	check(is_instance_valid(boss) and int(boss.get(&"phase")) == 2, "control: her phase 2")
	check_eq(int(director.run.scrap) - scrap, PHASE_SCRAP, "§8б.17 her phase 2: 25 at once (not x2 by psychosis 80)")
	check(has_caption("ЛОМ +25", &"", said), "§8б.17 its caption «ЛОМ +25»")
	# Phase 3: her health brought under 35 % by small blows (4 % - multiplied in her change's glitch, never a
	# felling one), stopping at 30 %; it comes at her next change in phase 2.
	var health := boss.health
	var until := clock.now + 20.0
	while is_instance_valid(boss) and int(boss.get(&"phase")) < 3 and clock.now < until:
		if health.hp > health.max_hp * (PHASE_3_FROM - 0.05):
			boss.hurtbox.take_hit(HitInfo.make(health.max_hp * 0.04, HitInfo.KIND_MELEE, player))
		await _until_phase(boss, 3, 0.3)
	check(is_instance_valid(boss) and int(boss.get(&"phase")) == 3, "control: her phase 3, alive (phase %d, health %.0f %%)" % [int(boss.get(&"phase")) if is_instance_valid(boss) else -1, 100.0 * health.hp / maxf(health.max_hp, 1.0) if is_instance_valid(boss) else -1.0])
	check_eq(int(director.run.scrap) - scrap, 2 * PHASE_SCRAP, "§8б.17 her phase 3: 25 more")
	# Her fall.
	var fell_until := clock.now + 10.0
	while is_instance_valid(boss) and not boss.health.is_dead() and clock.now < fell_until:
		boss.hurtbox.take_hit(HitInfo.make(health.hp + 10.0, HitInfo.KIND_MELEE, player))
		await game_seconds(0.5)
	await game_seconds(3.0)
	check_eq(int(director.run.scrap) - scrap, 3 * PHASE_SCRAP, "§8б.17 her fall: 25 more - 75 the fight")
	check_eq(_paid.map(func(p: Array) -> String: return p[0]), ["phase_2", "phase_3", "fall"], "§8б.17 Events.boss_scrap at each: %s" % [_paid])
	var record: Array = (main.get(&"run_log") as RunLog).tier_snapshot().get("boss_scrap", [])
	check_eq(record.map(func(r: Dictionary) -> String: return String(r.get("at", ""))), ["phase_2", "phase_3", "fall"], "§8б.17 the tier's record boss_scrap: %s" % [record])
	check(record.all(func(r: Dictionary) -> bool: return int(r.get("scrap", -1)) == PHASE_SCRAP), "§8б.17 the record's scrap 25 each")
	Events.boss_scrap.disconnect(_on_boss_scrap)
	await finish()
	return true
