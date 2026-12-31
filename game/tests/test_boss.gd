## The boss of tier 1, the Triple-Faced (rules §7а): her numbers, the change of persona at the thresholds of her
## health and by the timer with the glitch before it (stunned, x1.5 damage), a stun cutting the timer, her windup
## not broken by blows, each of her blows, and the finale where she stands.
extends "res://tests/boss_case.gd"

## Her heads by the names of their last words' keys.
const FALL_HEADS: Dictionary[StringName, String] = {&"cook": "COOK", &"cleaner": "CLEANER", &"concierge": "WARDEN"}
## The lines of `head`'s last words (BOSS_FALL_<HEAD>_1-4; the concierge's are the warden's).
func _fall_lines(head: StringName) -> Array[String]:
	var out: Array[String] = []
	for n in range(1, 5):
		out.append(Strings.of(StringName("BOSS_FALL_%s_%d" % [FALL_HEADS[head], n])))
	return out


## The head whose face looks forward on her drum now (the face nearest its turn).
func _face_now(boss: Boss) -> StringName:
	var best := &""
	var nearest := INF
	for head in Boss.PERSONAS:
		var off := absf(wrapf(boss.figure.drum_angle() - float(boss.figure.face_turn(head)), -PI, PI))
		if off < nearest:
			nearest = off
			best = head
	return best


func test_her_numbers_are_the_rules() -> bool:
	var boss := await _begin()
	# §8яу.11: 2700 the code's default.
	check_eq(boss.tune(&"boss/hp"), 2700.0, "§8яу.11 2700 health")
	check_eq(boss.health.max_hp, 2700.0, "and she has it")
	check_eq(boss.tune(&"boss/phase_1_early"), 0.75, "§7а.5 phase 1: an early change at 75 %")
	check_eq(boss.tune(&"boss/phase_3_from"), 0.35, "§7а.5 phase 3 below 35 %")
	check_eq(boss.tune(&"boss/switch_sec_1"), 15.0, "§7а.5 phase 1, a turn of 15 s")
	check_eq(boss.tune(&"boss/after_change_3"), 0.3, "§7а.5 phase 3: her first blow 0.3 s after a change")
	check_eq(boss.tune(&"boss/switch_sec_2"), 20.0, "task 7: phase 2, every 20 s")
	check(boss.tune(&"boss/switch_sec_3_min") == 10.0 and boss.tune(&"boss/switch_sec_3_max") == 12.0, "task 7: phase 3, every 10-12 s")
	check(boss.tune(&"boss/glitch_sec_1") >= 1.5 and boss.tune(&"boss/glitch_sec_1") <= 2.0, "task 7: phase 1, stunned 1.5-2 s in a change")
	check_eq(boss.tune(&"boss/glitch_sec_2"), 1.5, "task 7: phase 2, 1.5 s")
	check(boss.tune(&"boss/glitch_sec_3") >= 0.8 and boss.tune(&"boss/glitch_sec_3") <= 1.0, "task 7: phase 3, 0.8-1 s")
	check_eq(boss.phase, 1, "task 7: she begins in phase 1")
	check_eq(boss.tune(&"boss/glitch_damage"), 1.5, "x1.5 damage in it")
	check_eq(boss.tune(&"boss/stun_cut"), 5.0, "a stun takes 5 s off")
	check_eq(boss.tune(&"boss/cleaner/sweep_recover"), 0.6, "§7а.4 the window after the sweep: 0.6 s (68.4; was 0.8)")
	check_eq(boss.role, Boss.ROLE, "her role")
	check_eq(boss.persona, Boss.COOK, "task 7: phase 1 begins with the cook")
	_end()
	return true


func test_a_threshold_brings_the_glitch_and_another_persona_and_resets_the_timer() -> bool:
	var boss := await _begin()
	var changes: Array = []
	boss.persona_changed.connect(func(p: StringName, r: StringName) -> void: changes.append([p, r]))
	var first := boss.persona
	await _run(3.0)
	_hit(boss, boss.health.max_hp * 0.26)
	check(boss.is_glitching(), "§7а.5 at 75 % in phase 1: the early change")
	var hp := boss.health.hp
	_hit(boss, 10.0)
	check_near(hp - boss.health.hp, 15.0, "§7а.3 x1.5 damage in the glitch", 0.01)
	_hit(boss, 1.0)
	check_eq(boss.phase, 1, "§7а.5 still phase 1")
	await _run(boss.glitch_seconds() + 0.1)
	check(not boss.is_glitching(), "the glitch is over")
	check_eq(boss.persona, Boss.CLEANER, "§7а.5 the next in order after %s" % first)
	check(changes.size() == 1 and changes[0][1] == Boss.REASON_HEALTH, "§7а.3 the change told, by her health: %s" % [changes])
	check(boss.turns.switch_left() > boss.tune(&"boss/switch_sec_1") - 0.5, "§7а.5 the early change set the timer back: %.1f" % boss.turns.switch_left())
	_end()
	return true


func test_the_timer_brings_the_change_and_a_stun_takes_5_s_off() -> bool:
	var boss := await _begin()
	var changes: Array = []
	boss.persona_changed.connect(func(p: StringName, r: StringName) -> void: changes.append([p, r]))
	await _run(1.0)
	var before := boss.turns.switch_left()
	boss.stun(2.0)
	check_near(before - boss.turns.switch_left(), 0.0, "§7а.5 in phase 1 a stun takes nothing off", 0.05)
	boss.phase = 2
	before = boss.turns.switch_left()
	var hastened: Array[float] = []
	boss.change_hastened.connect(func(seconds: float) -> void: hastened.append(seconds))
	boss.stun(2.0)
	check_near(before - boss.turns.switch_left(), 5.0, "§7а.5 in phase 2 a stun takes 5 s off her timer", 0.05)
	check_eq(hastened, [5.0] as Array[float], "§7а.11 and tells it")
	check(not boss.is_stunned(), "and does not stun her")
	before = boss.turns.switch_left()
	boss.stun(2.0)
	check_near(before - boss.turns.switch_left(), 0.0, "§7а.5 once a turn", 0.05)
	boss.become(boss.persona)
	Tuning.add_modifier(SOURCE, &"boss/stun_cut", Tuning.Op.SET, 100.0)
	boss.stun(2.0)
	await _run(0.2)
	check(boss.is_glitching(), "§7а.3 the timer out: the glitch")
	await _run(boss.glitch_seconds() + 0.1)
	var by_timer := changes.filter(func(change: Array) -> bool: return change[1] == Boss.REASON_TIMER)
	check_eq(by_timer.size(), 1, "the change told, by the timer: %s" % [changes])
	_end()
	return true


func test_her_windup_is_not_broken_by_blows() -> bool:
	var boss := await _begin()
	boss.become(Boss.CLEANER)
	boss.perform(Boss.MOP)
	check_eq(boss.state, Boss.State.WINDUP, "control: the mop's windup")
	_hit(boss, 5.0)
	_hit(boss, 5.0)
	await _run(0.1)
	check_eq(boss.state, Boss.State.WINDUP, "§7а.4 blows do not break her windup")
	check_eq(boss.attack, Boss.MOP, "still the mop")
	_end()
	return true


## At 0 she falls where she stood and is gone (not down the chute).
func test_at_0_she_falls_where_she_stood_and_is_gone() -> bool:
	var boss := await _begin()
	var fell := [0]
	boss.fell.connect(func() -> void: fell[0] += 1)
	await _run(0.5)
	var stood := boss.global_position
	BOSS_BLOWS.fell(boss.health, _player)
	check(not boss.health.is_dead(), "§7а.9 her last blow: the finale first")
	check(boss.is_falling(), "she falls")
	var at := stood
	var waited := 0.0
	var limit := boss.tune(&"boss/fall_glitch") + boss.tune(&"boss/death_sec") + 1.0
	while waited < limit and is_instance_valid(boss) and not boss.is_queued_for_deletion():
		at = boss.global_position
		await _run(1.0 / 60.0)
		waited += 1.0 / 60.0
	check_eq(fell[0], 1, "§7а.9 down, told once")
	check(not is_instance_valid(boss) or boss.health.is_dead(), "and gone")
	check(Flat.distance(at, stood) < 0.1, "task 54 where she stood, no way to the chute: %.2f m" % Flat.distance(at, stood))
	_end()
	return true


## §7а.6: the head a drum of three faces that turns
## 120 degrees in the glitch, the active face forward with its eyes lit, the
## active tool in her hand.
func test_her_head_drum_turns_to_the_new_face_and_the_tool_changes_hands() -> bool:
	var boss := await _begin()
	for name: String in ["Tool_Ladle", "Tool_Mop", "Tool_Keys"]:
		check(boss.find_child(name, true, false) != null, "her %s" % name)
	var first := boss.persona
	check_near(wrapf(boss.figure.drum_angle() - boss.figure.face_turn(first), -PI, PI), 0.0, "the face of %s forward" % first, 0.01)
	check(boss.figure.tool_in_hand(first), "its tool in her hand")
	await _run(0.5)
	_hit(boss, boss.health.max_hp * 0.26)
	await _run(boss.glitch_seconds() + 0.4)
	var now := boss.persona
	check(now != first, "control: another persona")
	check_near(wrapf(boss.figure.drum_angle() - boss.figure.face_turn(now), -PI, PI), 0.0, "§7а.6 the drum turned to the face of %s" % now, 0.01)
	check(boss.figure.tool_in_hand(now), "§7а.6 its tool in her hand now")
	check(not boss.figure.tool_in_hand(first), "the old one put away")
	_end()
	return true


## The author (§7а.7): her hands are empty through the change - the old tool
## goes onto her back with the first shock, the new one into her hand when she
## straightens; change_now() goes to the persona asked (the viewer's round).
func test_her_hands_are_empty_through_the_change() -> bool:
	var boss := await _begin()
	boss.become(Boss.COOK)
	await _run(0.3)
	check(boss.figure.tool_in_hand(Boss.COOK), "control: the ladle in her hand")
	boss.change_now(Boss.CLEANER)
	check(boss.is_glitching(), "the change begins")
	await _run(boss.tune(&"boss/anim_tool_out") + Boss.FIGURE.TOOL_FLIGHT + 0.1)
	check(not boss.figure.tool_in_hand(Boss.COOK) and not boss.figure.tool_in_hand(Boss.CLEANER), "§7а.7 empty hands after the first shock")
	await _run(boss.tune(&"boss/anim_tool_in") - boss.tune(&"boss/anim_tool_out") - Boss.FIGURE.TOOL_FLIGHT - 0.3)
	check(not boss.figure.tool_in_hand(Boss.CLEANER), "§7а.7 still empty before she straightens")
	await _run(boss.glitch_seconds() - boss.tune(&"boss/anim_tool_in") + 0.4)
	check_eq(boss.persona, Boss.CLEANER, "change_now: to the persona asked")
	check(boss.figure.tool_in_hand(Boss.CLEANER), "§7а.7 the mop in her hand")
	_end()
	return true


## The tester: her randomness replays by the run's seed - the same seed, the
## same persona after phase 1; never the clock.
func test_her_personas_replay_by_the_run_s_seed() -> bool:
	var seen: Array[String] = []
	for attempt in 2:
		var boss := await _begin()
		boss.seed_with(4242)
		boss.phase = 2
		boss.change_now()
		await _run(boss.glitch_seconds() + 0.2)
		seen.append(String(boss.persona))
		_end()
	check_eq(seen[0], seen[1], "the same seed, the same persona")
	var nexts := {}
	for value in [1, 2, 3, 4, 5, 6, 7, 8]:
		var boss := await _begin()
		boss.seed_with(value)
		boss.phase = 2
		boss.change_now()
		await _run(boss.glitch_seconds() + 0.2)
		nexts[boss.persona] = true
		_end()
	check(nexts.size() >= 2, "another seed, another persona in phase 2: %d of 2" % nexts.size())
	return true


## §7а.5: phase 1 is one turn each, the cook, the cleaner, the concierge; after
## the concierge's turn phase 2 (either of the other two); below 35 % phase 3
## (from phase 1 only after the concierge's turn) - its glitch shorter, the drum spinning, a turn of 10-12 s,
## her first blow 0.3 s after the change at the soonest. Each turn tells what
## she took in it.
func test_the_three_phases() -> bool:
	var boss := await _begin()
	Tuning.add_modifier(SOURCE, &"boss/switch_sec_1", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"boss/switch_sec_2", Tuning.Op.SET, 3.0)
	boss.become(Boss.COOK)
	var phases: Array[int] = []
	boss.phase_changed.connect(func(p: int) -> void: phases.append(p))
	var turns: Array = []
	boss.turn_ended.connect(func(who: StringName, damage: float) -> void: turns.append([who, damage]))
	var order: Array[StringName] = [boss.persona]
	_hit(boss, 30.0)
	for change in 3:
		await _run(3.0 + 0.2)
		order.append(boss.persona)
	check_eq(order.slice(0, 3), [Boss.COOK, Boss.CLEANER, Boss.CONCIERGE] as Array[StringName], "§7а.5 phase 1, a turn each in order")
	check(order[3] != Boss.CONCIERGE, "§7а.5 then another: %s" % order[3])
	check_eq(phases, [2] as Array[int], "§7а.5 after the concierge's turn phase 2")
	check(turns.size() == 3 and turns[0][0] == Boss.COOK and is_equal_approx(float(turns[0][1]), 30.0), "§7а.11 each turn tells what she took: %s" % [turns])
	await _run(0.5)
	# §8в.16г: phase 3 no sooner than the end of the first turn of phase 2.
	var waited_turn := 0.0
	while (boss.turns.phase2_turns() < 1 or boss.is_glitching()) and waited_turn < 8.0:
		await _run(0.1)
		waited_turn += 0.1
	check(boss.phase == 2 and boss.turns.phase2_turns() >= 1, "control: the second turn of phase 2")
	_hit(boss, boss.health.max_hp * 0.7)
	check(boss.phase == 3 and boss.is_glitching(), "§7а.5 below 35 %% phase 3 and a change: %d" % boss.phase)
	check_near(boss.state_left(), boss.tune(&"boss/glitch_sec_3"), "its glitch, shorter", 0.05)
	# §7а.7: in phase 3 the drum spins by itself, 1-2 turns over the 120 degrees.
	var from := boss.figure.drum_angle()
	var widest := 0.0
	var waited := 0.0
	while boss.is_glitching() and waited < 2.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.health.heal(1000.0)
		widest = maxf(widest, absf(boss.figure.drum_angle() - from))
	check(widest > TAU, "§7а.7 phase 3: the drum spins over a turn: %.0f degrees" % rad_to_deg(widest))
	check_near(wrapf(boss.figure.drum_angle() - boss.figure.face_turn(boss.persona), -PI, PI), 0.0, "and clicks onto the new face", 0.01)
	check(boss.windup_left() == 0.0, "§7а.5 no blow at once after the change")
	await _run(0.2)
	check(boss.turns.switch_left() >= 10.0 - 0.5 and boss.turns.switch_left() <= 12.0, "§7а.5 phase 3 every 10-12 s: %.1f" % boss.turns.switch_left())
	check_eq(phases, [2, 3] as Array[int], "each phase told once")
	_end()
	# In phase 1 even 35 % only ends the turn early; after the concierge's turn
	# phase 2 all the same, and phase 3 at the end of its first turn (rules
	# §8в.16г: the bot at 3000 had phase 1 end below 35 % and phase 2 gone).
	var early := await _begin()
	Tuning.add_modifier(SOURCE, &"boss/switch_sec_1", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"boss/switch_sec_2", Tuning.Op.SET, 3.0)
	var seen: Array[int] = []
	early.phase_changed.connect(func(p: int) -> void: seen.append(p))
	early.become(Boss.COOK)
	# A blow stops at each mark of her health: one for 75 %, one for 35 %.
	for _mark in 2:
		_hit(early, early.health.max_hp * 0.7)
	check(early.phase == 1 and early.is_glitching(), "§7а.5 in phase 1 35 %% is an early change: phase %d" % early.phase)
	await _run(early.glitch_seconds() + 0.2)
	check_eq(early.persona, Boss.CLEANER, "the next in turn")
	await _run(3.2)
	check(early.persona == Boss.CONCIERGE and early.phase == 1, "§7а.5 the concierge's turn still: %s, %d" % [early.persona, early.phase])
	await _run(3.2)
	check_eq(early.phase, 2, "§8в.16г after her turn phase 2, though below 35 %")
	_hit(early, early.health.max_hp * 0.05)
	await _run(0.3)
	check_eq(early.phase, 2, "§8в.16г a blow in the first turn of phase 2: phase 3 waits")
	await _run(3.2)
	check_eq(early.phase, 3, "§8в.16г phase 3 at the end of the first turn of phase 2")
	check_eq(seen, [2, 3] as Array[int], "every phase seen, each told once")
	_end()
	return true


## §7а.5 (no head left out of the fight): phase 1
## a turn of each of the three whatever head she began with - a short entrance's
## remembered or random one (§8ц.2, §8о.4) - phase 2 after the third, not after
## the concierge's (from the cleaner it was two turns and no cook, from the
## concierge one).
func test_phase_1_a_turn_each_whatever_head_began() -> bool:
	for first: StringName in [Boss.CLEANER, Boss.CONCIERGE]:
		var boss := await _begin()
		Tuning.add_modifier(SOURCE, &"boss/switch_sec_1", Tuning.Op.SET, 3.0)
		boss.become(first)
		var phases: Array[int] = []
		boss.phase_changed.connect(func(p: int) -> void: phases.append(p))
		var order: Array[StringName] = [boss.persona]
		var phase_at := []
		for change in 3:
			await _run(3.0 + 0.2)
			order.append(boss.persona)
			phase_at.append(boss.phase)
		var label := "from the %s" % first
		var three := order.slice(0, 3)
		check(three.has(Boss.COOK) and three.has(Boss.CLEANER) and three.has(Boss.CONCIERGE), "§7а.5 %s: phase 1 a turn of each of the three: %s" % [label, three])
		check_eq(phase_at.slice(0, 2), [1, 1], "%s: phase 1 through its first two changes" % label)
		check_eq(phases, [2] as Array[int], "§7а.5 %s: phase 2 after its third turn" % label)
		_end()
	return true


## §7а.6: her lines over her head for 1.5 s - at her change, when she calls
## creeps, when her shield is broken, in the finale; §7а.2: each persona's sound.
func test_her_lines_and_sounds() -> bool:
	var boss := await _begin()
	var said: Array[String] = []
	boss.line_said.connect(func(text: String) -> void: said.append(text))
	boss.change_now(Boss.CLEANER)
	await _run(boss.glitch_seconds() + 0.1)
	# §8о.4: in phase 1 a line of the head's from the entrance's (docs/characters.md).
	check(String(boss.line_key).begins_with("BOSS_INTRO_CLEANER_"), "§7а.6, §8о.4 a line at her change, the cleaner's: %s" % boss.line_key)
	check_eq(said.back() if not said.is_empty() else "", tr(boss.line_key), "said from the table")
	var line := boss.get_node(^"Line") as Label3D
	check(line.visible and line.text == tr(boss.line_key), "over her head")
	await _run(Boss.FIGURE.LINE_SEC + 0.1)
	check(not line.visible, "§7а.6 for 1.5 s")
	boss.become(Boss.CONCIERGE)
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 0.1)
	check_eq(said.back(), Strings.of(Boss.LINE_CALL), "§7а.6 a line when she calls creeps")
	boss.fall_now()
	# Her last words, a line of the head in front (test_her_last_words_*).
	check(_fall_lines(boss.persona).has(said.back()), "§7а.6 a line in the finale, her last words: %s" % said.back())
	for sound: StringName in Boss.FIGURE.VOICES.values():
		check(SfxSynth.SOUNDS.has(sound) and AudioDirector.TUNING_DEFAULTS.has(StringName("audio/%s" % sound)), "§7а.2 her sound %s is synthesized" % sound)
	_end()
	return true


## §7а.6: at her last blow the head in front says one of its four lines (BOSS_FALL_<HEAD>_1-4), over her the whole
## finale - boss/fall_line_sec 2.95 s, the glitch 1.5 and her fall 1.45; the drum's turns of the
## finale (§7а.7: 2-3) stop on the face they began from, so the head that speaks is the one the house
## remembers her falling under (§8ц.1).
func test_her_last_words_hang_over_her_the_whole_finale() -> bool:
	check_near(Boss.DEATH.TUNING[&"boss/fall_line_sec"], 2.95, "task 100: her last words 2.95 s")
	check_near(Boss.DEATH.TUNING[&"boss/fall_line_sec"], Boss.TUNING[&"boss/fall_glitch"] + Boss.DEATH.TUNING[&"boss/death_sec"], "the glitch and her fall")
	var spins: float = Boss.FIGURE.TUNING[&"boss/anim_spins"]
	check(spins >= 2.0 and spins <= 3.0 and is_equal_approx(spins, roundf(spins)), "§7а.7 2-3 whole turns: %s" % spins)
	var boss := await _begin()
	boss.change_now(Boss.CLEANER)
	await _run(boss.glitch_seconds() + 0.1)
	check_eq(boss.persona, Boss.CLEANER, "control: the cleaner in front")
	var said: Array[String] = []
	boss.line_said.connect(func(text: String) -> void: said.append(text))
	boss.fall_now()
	check(said.size() == 1 and _fall_lines(Boss.CLEANER).has(said[0]), "task 100: one line of the cleaner's four at her last blow: %s" % [said])
	var line := boss.get_node(^"Line") as Label3D
	await _run(boss.tune(&"boss/fall_glitch") + 0.05)
	check_eq(_face_now(boss), Boss.CLEANER, "the drum stopped on the face that speaks")
	check(line.visible and said.size() == 1 and line.text == said[0], "over her as the drum stops")
	await _run(boss.tune(&"boss/death_sec") - 0.45)
	check(is_instance_valid(boss) and line.visible and line.text == said[0], "over her as she falls, 2.5 s in")
	_end()
	return true


## The same head never says the same last words twice running, and all four of them come round.
func test_her_last_words_never_the_same_twice_running() -> bool:
	var boss := await _begin()
	var said: Array[String] = []
	boss.line_said.connect(func(text: String) -> void: said.append(text))
	for i in 40:
		boss.death.last_words()
	check_eq(said.size(), 40, "control: a line each death")
	var seen := {}
	for i in said.size():
		check(_fall_lines(Boss.COOK).has(said[i]), "the cook's lines (in front): %s" % said[i])
		check(i == 0 or said[i] != said[i - 1], "task 100: never the line she said last time: %s twice" % said[i])
		seen[said[i]] = true
	check_eq(seen.size(), 4, "all four come round")
	_end()
	return true


## The rule's other half: with the drum stopping on another face (anim_spins off a whole turn),
## that head speaks - the face looking forward as it stops, not the one at her last blow.
func test_her_last_words_by_the_face_the_drum_stops_on() -> bool:
	var boss := await _begin()
	Tuning.add_modifier(SOURCE, &"boss/anim_spins", Tuning.Op.SET, 2.0 + 1.0 / 3.0)
	var said: Array[String] = []
	boss.line_said.connect(func(text: String) -> void: said.append(text))
	check_eq(boss.persona, Boss.COOK, "control: the cook in front at her last blow")
	boss.fall_now()
	await _run(boss.tune(&"boss/fall_glitch") + 0.05)
	var face := _face_now(boss)
	check(face != Boss.COOK, "control: the drum stopped on another face: %s" % face)
	check(said.size() == 1 and _fall_lines(face).has(said[0]), "task 100: the %s's line, the face in front as the drum stops: %s" % [face, said])
	_end()
	return true
