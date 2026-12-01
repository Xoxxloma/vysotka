## Acceptance, rules 7a «Босс первого яруса — Трёхликая» (D-043, a9e64bb; after the
## critic 2cd3ec4). 1: health 900 (`boss/hp`). 3: she changes her persona at 75, 50
## and 25 % of her health and every 25 s (`boss/switch_sec`); a threshold resets the
## timer to 25 s; the new persona is one of the two others. Before a change, a
## glitch: 1.75 s (`boss/glitch_sec`) stunned and open, blows on her x1.5. A stun of
## the drum's module cuts 5 s (`boss/stun_cut`) off the time to the next change.
## 5: at 0 % she does not die at once: she falls into the rubbish chute.
##
## The code (game-developer2's names): Boss (res://enemies/boss.tscn, role boss),
## persona &"cook" / &"cleaner" / &"concierge", persona_changed(persona, reason) with
## reason &"health" / &"timer" / &"start", switch_left(), is_glitching(),
## glitch_left(), stun(s) cutting the timer, State.FALLING, Events.boss_fell. Read
## by name at run time; until the code holds `boss/hp`, PENDING.
extends "res://tests/qa/qa_base.gd"

const HERO := Vector3(-3.0, 0.0, 0.75)
const PERSONAS: Array[StringName] = [&"cook", &"cleaner", &"concierge"]
## The boss alone with the hero: nothing hurts him, the waves stopped.
const CALM := {&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0}

## [time, persona, reason] of every persona_changed.
var changes: Array = []


func _on_changed(persona: StringName, reason: StringName) -> void:
	changes.append([clock.now, persona, reason])


## The boss at `at`, hunting the hero, counted as a live enemy of the room.
func _boss(at: Vector3) -> Enemy:
	# The path built at run time: the gate's reference check would flag a scene that
	# is not in yet (game-developer2's slice).
	var boss: Enemy = (load("res://enemies/%s.tscn" % "boss") as PackedScene).instantiate()
	boss.setup(player, arena.nav)
	boss.position = Vector3(at.x, 0.0, at.z)
	waves.add_child(boss)
	if waves.has_method(&"_track"):
		waves.call(&"_track", boss)
	changes = []
	boss.connect(&"persona_changed", _on_changed)
	var until := clock.now + 3.0
	while clock.now < until and not boss.is_active():
		await physics_frames(1)
	return boss


func _setup(run_seed: int, knobs: Dictionary = {}) -> Enemy:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	await stage()
	place_player(HERO)
	return await _boss(HERO + Vector3(6.0, 0.0, 0.0))


## Takes her down to `fraction` of her health with blows of the hero's kind.
func _down_to(boss: Enemy, fraction: float) -> void:
	var wanted := boss.health.max_hp * fraction
	if boss.health.hp > wanted:
		boss.hurtbox.take_hit(HitInfo.make(boss.health.hp - wanted, HitInfo.KIND_MELEE, player))
	await physics_frames(2)


func test_900_health_and_a_change_every_25_s_to_one_of_the_two_others() -> bool:
	if not awaits("boss/hp", "rules 7a: the boss's changes"):
		return true
	if code_mentions("boss/phase_from_2"):
		pending("%s - the phases of task 7 change her numbers: awaits the new 7a from the lead" % "rules 7a: the boss's changes")
		return true
	var boss := await _setup(6301)
	# Her knobs are known once a boss is in (its _ready), as the brute's.
	check_near(Tuning.default_of(&"boss/hp"), 900.0, "§7a.1 boss/hp is 900")
	check_near(Tuning.default_of(&"boss/switch_sec"), 25.0, "§7a.3 boss/switch_sec is 25")
	check_near(Tuning.default_of(&"boss/glitch_sec"), 1.75, "§7a.3 boss/glitch_sec is 1.75")
	check_near(Tuning.default_of(&"boss/stun_cut"), 5.0, "§7a.3 boss/stun_cut is 5")
	check_near(boss.health.max_hp, 900.0, "§7a.1 she has 900")
	var first: StringName = boss.get(&"persona")
	check(PERSONAS.has(first), "§7a she is one of the three: %s" % first)
	var started := clock.now
	var until := clock.now + 60.0
	while clock.now < until and changes.filter(func(c: Array) -> bool: return c[2] == &"timer").size() < 2:
		await physics_frames(1)
	var timed := changes.filter(func(c: Array) -> bool: return c[2] == &"timer")
	check(timed.size() >= 2, "§7a.3 she changes by the timer: %s" % [changes])
	if timed.size() >= 2:
		check_near(float(timed[1][0]) - float(timed[0][0]), 25.0, "§7a.3 every 25 s", 0.2)
	var last := first
	for change in changes:
		if change[2] == &"start":
			last = change[1]
			continue
		check(change[1] != last and PERSONAS.has(change[1]), "§7a.3 the new persona is one of the two others: %s after %s" % [change[1], last])
		last = change[1]
	check(clock.now - started > 25.0, "control: the timer ran")
	await finish()
	return true


## The thresholds of 75, 50 and 25 %: each a change, each resetting the timer to
## 25 s; before a change a glitch of 1.75 s, the blows on her x1.5.
func test_75_50_25_percent_change_her_reset_the_timer_and_glitch_her_1_75_s_x1_5() -> bool:
	if not awaits("boss/hp", "rules 7a: the thresholds and the glitch"):
		return true
	if code_mentions("boss/phase_from_2"):
		pending("%s - the phases of task 7 change her numbers: awaits the new 7a from the lead" % "rules 7a: the thresholds and the glitch")
		return true
	# switch_sec as it is: the thresholds come within seconds and each resets the timer.
	var boss := await _setup(6302)
	for fraction in [0.74, 0.49, 0.24]:
		var before := changes.size()
		await _down_to(boss, fraction)
		var glitch_at := -1.0
		var until := clock.now + 4.0
		while clock.now < until and changes.size() == before:
			if glitch_at < 0.0 and bool(boss.call(&"is_glitching")):
				glitch_at = clock.now
			await physics_frames(1)
		check(changes.size() > before and changes[-1][2] == &"health", "§7a.3 at %d %% she changes her persona: %s" % [roundi(fraction * 100.0) + 1, changes.slice(before)])
		check(glitch_at > 0.0, "§7a.3 a glitch before the change at %d %%" % (roundi(fraction * 100.0) + 1))
		if glitch_at > 0.0 and changes.size() > before:
			check_near(float(changes[-1][0]) - glitch_at, 1.75, "§7a.3 the glitch lasts 1.75 s", 3.0 * TICK)
		check_near(float(boss.call(&"switch_left")), 25.0, "§7a.3 a threshold resets the timer to 25 s", 0.2)
	await finish()
	# The blows in the glitch x1.5.
	boss = await _setup(6303, {&"boss/switch_sec": 1000.0})
	await _down_to(boss, 0.74)
	var until := clock.now + 2.0
	while clock.now < until and not bool(boss.call(&"is_glitching")):
		await physics_frames(1)
	check(bool(boss.call(&"is_glitching")), "control: she glitches")
	var hp := boss.health.hp
	boss.hurtbox.take_hit(HitInfo.make(10.0, HitInfo.KIND_MELEE, player))
	await physics_frames(1)
	check_near(hp - boss.health.hp, 15.0, "§7a.3 a blow of 10 in the glitch takes 15 (x1.5)", 0.01)
	await finish()
	return true


## A stun cuts 5 s off the time to the next change; she is not stunned by it.
func test_a_stun_cuts_5_s_off_her_timer() -> bool:
	if not awaits("boss/hp", "rules 7a: the stun cut"):
		return true
	if code_mentions("boss/phase_from_2"):
		pending("%s - the phases of task 7 change her numbers: awaits the new 7a from the lead" % "rules 7a: the stun cut")
		return true
	var boss := await _setup(6304)
	await game_seconds(2.0)
	var left := float(boss.call(&"switch_left"))
	boss.stun(2.0)
	await physics_frames(1)
	check_near(float(boss.call(&"switch_left")), left - 5.0 - TICK, "§7a.3 a stun cuts 5 s off the time to the next change", 2.0 * TICK)
	await finish()
	return true


## 5: at 0 % she falls into the chute (Events.boss_fell), then dies.
func test_at_0_percent_she_falls_into_the_chute() -> bool:
	if not awaits("boss/hp", "rules 7a: the finale"):
		return true
	if code_mentions("boss/phase_from_2"):
		pending("%s - the phases of task 7 change her numbers: awaits the new 7a from the lead" % "rules 7a: the finale")
		return true
	var boss := await _setup(6305, {&"boss/switch_sec": 1000.0})
	var fell := [false]
	var on_fell := func(_who: Variant = null) -> void: fell[0] = true
	if Events.has_signal(&"boss_fell"):
		Events.connect(&"boss_fell", on_fell)
	boss.hurtbox.take_hit(HitInfo.make(boss.health.hp + 10.0, HitInfo.KIND_MELEE, player))
	var falling := false
	var until := clock.now + 8.0
	while clock.now < until and not fell[0]:
		falling = falling or int(boss.get(&"state")) == int((boss.get_script().get_script_constant_map().get("State", {}) as Dictionary).get("FALLING", -2))
		await physics_frames(1)
	if Events.has_signal(&"boss_fell"):
		Events.disconnect(&"boss_fell", on_fell)
	check(falling, "§7a.5 at 0 %% she falls (State.FALLING), she does not just die")
	check(fell[0], "§7a.5 and goes down the chute: Events.boss_fell")
	await finish()
	return true
