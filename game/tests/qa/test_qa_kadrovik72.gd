## Acceptance, rules §8яэ.4 «Кадровик» (task 72, `[АВТОР]` 17.12: «по центру стол и сам босс не двигается / тогда у
## него должны быть фазы когда его бить и когда он неуязвим»; «не нужно бафать ГГ штампом»; «просто делайть сайленс
## на f»; «нужно делать связки атак а не одиночность, чтобы была неприрывная картина боя»), in the real game:
## res://main.tscn, tier 3's last room as the director builds it (run/start_tier 3, run/start_at_boss 1), the
## hero's real keys (punch, F, the doors, E on the stairs).
##   - «ПРИЁМ ЗАКРЫТ»: the glass holds the hero's punch and his shot (no health off him);
##   - the pad's window (after a wave - task 78.5: its slots, 5-10 of them out of ranges by the seed, about 8-15 s,
##     never past kadr/wave_most 15 s but its last step; the sign's windows not counted - kadr/pad_sec 5 s; task
##     73.5): the glass out, the punch takes health;
##   - «ОТКАЗАНО» only hurts: its print burns kadr/refusal_damage 5 a kadr/refusal_tick 0.5 s, heals nothing, sets no
##     knob of the hero's;
##   - «Опечатать» (a single of «Характеристика»; task 78.5: the section's singles out of their bag, each once before
##     any comes again): F silent kadr/seal_sec 5 s, then F again;
##   - the chains go on with no pause longer than 1 s but a window (the rule: kadr/link 0.15 s);
##   - his finale (KADR_END_1..4 in kadr/final_sec 2.5 s - task 91, was 5), his fall: tier 3 won (the cards' stage 3), its door up the
##     roof's stairs, the roof; task 91: from his last blow nothing of his hurts the hero, he is gone 2.9 s after it
##     (final_sec 2.5 + kadr/vanish_sec 0.4), the hall clears with no blow of the harness (his clerks go), nothing
##     of him on the roof's stairs.
## The hero untouchable (player/max_hp). To go from section to section the harness hits him in his windows with the
## hero's own melee hit (HitInfo from the hero): 3000 health by punches is not the subject; the first blow in each
## window is a real punch.
extends "res://tests/qa/qa_base.gd"

## §8яэ.4 (task 78.5): the wave 5-15 s (kadr/wave_most 15 but its last step); (task 73.5) kadr/pad_sec 5, kadr/seal_sec 5, kadr/refusal_damage 5, kadr/refusal_tick 0.5,
## kadr/final_sec 2.5 (task 91, was 5), kadr/link 0.15; sections at 70 / 40 / 15 %.
const PAD_SEC := 5.0
const WAVE_SEC := 5.0
const WAVE_MOST := 15.0
## A wave's last step may begin before kadr/wave_most and run its own (a series of rings under stamps the longest).
const LAST_STEP := 3.5
const SEAL_SEC := 5.0
const REFUSAL_DAMAGE := 5.0
const FINAL_SEC := 2.5
## §8яэ.4 (task 91): kadr/vanish_sec 0.4 - «от удара до исчезновения 2,9 с»; his clerks go «как подручные Трёхликой»
## (§7а: in 2 s).
const VANISH_SEC := 0.4
const HELPERS_GO := 2.0
## The lead's bar for «без пауз» (task 72's acceptance): no gap longer than 1 s between his steps but a window.
const MOST_PAUSE := 1.0
const SECTIONS: Array[float] = [0.7, 0.4, 0.15]
const REFUSAL_TAG := &"kadr_refusal"
const T3_BOSS := {
	&"run/tiers": 3.0, &"run/roof": 1.0, &"player/max_hp": 100000.0,
	&"wave/spawn_telegraph": 0.0, &"roof/intro": 0.0, &"boss2/intro": 0.0,
	&"run/start_tier": 3.0, &"run/start_at_boss": 1.0, &"drum/cooldown": 0.5,
}
## The hero's numbers his stamp must leave alone (the author: «не нужно бафать ГГ штампом»).
const HERO_KNOBS: Array[StringName] = [&"player/damage_scale", &"player/damage_taken_scale", &"fists/damage_scale",
	&"player/speed", &"drum/cooldown", &"player/max_hp"]

## [kind, opened at, closed at (INF open)] by the clock.
var window_rows: Array[Array] = []
## The clock at each of his steps (step_started).
var step_clock: Array[float] = []


func _start(run_seed: int, save: String) -> Kadrovik:
	MetaStore.path = qa_meta_path(save)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.reach_tier(3)
	code_defaults = true
	await start_main(run_seed, T3_BOSS)
	no_hit_stop()
	keyboard_device()
	window_rows = []
	step_clock = []
	check_eq(int(director.run.level), 3, "control: tier 3")
	check_eq(director.room_type(), TierPlan.BOSS, "control: tier 3's last room, its boss's")
	var kadr: Kadrovik = null
	var until := clock.now + 3.0
	while kadr == null and clock.now < until:
		await physics_frames(1)
		for node in tree.get_nodes_in_group(Groups.ENEMIES):
			if node is Kadrovik and main.is_ancestor_of(node):
				kadr = node
	check(kadr != null, "§8яэ.4 tier 3's boss room has the Kadrovik")
	if kadr != null:
		kadr.step_started.connect(func(_step: StringName, _chain: StringName) -> void: step_clock.append(clock.now))
		kadr.window_opened.connect(func(kind: StringName, _sec: float) -> void: window_rows.append([kind, clock.now, INF]))
		kadr.window_closed.connect(func(kind: StringName) -> void:
			for row in window_rows:
				if row[0] == kind and row[2] == INF:
					row[2] = clock.now)
	return kadr


func _done() -> void:
	await finish()
	if not MetaStore.path.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


## The hero before his desk, facing him.
func _at_desk(kadr: Kadrovik) -> void:
	place_player(kadr.desk_front())
	await physics_frames(2)
	aim_at(kadr.global_position)


## A real punch at him; the health it took.
func _punch(kadr: Kadrovik) -> float:
	await _at_desk(kadr)
	var hp := kadr.health.hp
	await tap(&"punch")
	await game_seconds(0.35)
	return hp - kadr.health.hp


## Until a window of `kinds` (any but «Раздел закрыт» when empty) opens; false none within `most` s.
func _until_window(kadr: Kadrovik, most: float, kinds: Array[StringName] = []) -> bool:
	var until := clock.now + most
	while clock.now < until and is_instance_valid(kadr):
		if kadr.window != &"" and kadr.window != Kadrovik.PAGE and (kinds.is_empty() or kinds.has(kadr.window)):
			return true
		await physics_frames(1)
	return false


## In a window: a real punch (it must take health), then the hero's melee hit down to the section's threshold.
func _break_section(kadr: Kadrovik, section: int) -> bool:
	if not await _until_window(kadr, 30.0):
		check(false, "§8яэ.4 a window in section %d within 30 s" % section)
		return false
	var kind := kadr.window
	var took := await _punch(kadr)
	if kadr.window == kind:
		check(took > 0.0, "§8яэ.4 the window «%s» (section %d): the punch takes health (%.1f)" % [kind, section, took])
	if kadr.window != &"" and kadr.window != Kadrovik.PAGE:
		kadr.health.apply_hit(HitInfo.make(kadr.health.hp, HitInfo.KIND_MELEE, player))
	elif not await _until_window(kadr, 30.0):
		return false
	else:
		kadr.health.apply_hit(HitInfo.make(kadr.health.hp, HitInfo.KIND_MELEE, player))
	var until := clock.now + 2.0
	while kadr.section != section + 1 and clock.now < until and not kadr.is_final():
		await physics_frames(1)
	return kadr.section == section + 1 or kadr.is_final()


# --- the glass and the pad ----------------------------------------------------------------

func test_the_glass_holds_punch_and_shot_the_pad_opens_it() -> bool:
	var kadr := await _start(7201, "kadr72a")
	if kadr == null:
		await _done()
		return true
	var full := kadr.health.max_hp
	# The glass up (his entrance and «Анкета»'s first chain): punches and shots, each counted only if no window
	# came round it.
	var punched := 0
	var reached := 0
	var shots := 0
	var shot_reached := 0
	var lost := 0.0
	var until := clock.now + 6.0
	var turn := 0
	while clock.now < until and (punched < 4 or shots < 3):
		await _at_desk(kadr)
		if kadr.window != &"" or not kadr.glass_up:
			await physics_frames(1)
			continue
		var hp := kadr.health.hp
		var refused := kadr.refused
		var shots_before := fired.size()
		var shooting := turn % 2 == 1 and shots < 3
		turn += 1
		await tap(&"drum_fire" if shooting else &"punch")
		await game_seconds(0.4)
		if kadr.window != &"" or not kadr.glass_up:
			continue
		lost += hp - kadr.health.hp
		if shooting:
			if fired.size() > shots_before:
				shots += 1
				shot_reached += 1 if kadr.refused > refused else 0
		else:
			punched += 1
			reached += 1 if kadr.refused > refused else 0
	check(punched >= 3, "control: punches while the glass stood (%d)" % punched)
	check(reached >= 1, "control: the punch reached his glass (it flashed: %d of %d)" % [reached, punched])
	check(shots >= 1, "control: F fired while the glass stood (%d)" % shots)
	check(shot_reached >= 1, "control: a shot reached his glass (%d of %d)" % [shot_reached, shots])
	check_near(lost, 0.0, "§8яэ.4 «ПРИЁМ ЗАКРЫТ»: neither punch nor shot takes his health", 0.001)
	check_near(kadr.health.hp, full, "§8яэ.4 still whole behind the glass", 0.001)
	# The pad's window: after a wave (task 78.5: 5-15 s, the sign's windows not counted).
	place_player(kadr.desk_front() + Vector3(5.0, 0.0, 3.0))
	var got := await _until_window(kadr, 40.0, [Kadrovik.PAD])
	check(got, "§8яэ.4 the pad's window comes (after a wave)")
	if got:
		var pad_at := float(_last_row(Kadrovik.PAD)[1])
		var first := step_clock[0] if not step_clock.is_empty() else pad_at
		var signs := 0.0
		for row in window_rows:
			if row[0] == Kadrovik.SIGN and float(row[1]) >= first and float(row[1]) < pad_at:
				signs += minf(float(row[2]), pad_at) - float(row[1])
		var wave := pad_at - first - signs
		check(wave >= WAVE_SEC - 0.05 and wave <= WAVE_MOST + LAST_STEP,
			"§8яэ.4 (78.5) the pad after a wave of 5-15 s: %.2f s (steps %d, sign windows %.2f s)" % [wave, step_clock.size(), signs])
		var windows_before := 0
		for row in window_rows:
			windows_before += 1 if row[0] != Kadrovik.SIGN and float(row[1]) < pad_at else 0
		check_eq(windows_before, 0, "§8яэ.4 no other window in the wave before the pad")
		check(not kadr.glass_up, "§8яэ.4 the pad: the glass out")
		var took := await _punch(kadr)
		check(took > 0.0, "§8яэ.4 the pad's window: the punch takes his health (%.1f)" % took)
		var close_until := clock.now + PAD_SEC + 1.0
		while kadr.window == Kadrovik.PAD and clock.now < close_until:
			await physics_frames(1)
		var row := _last_row(Kadrovik.PAD)
		check(not row.is_empty() and row[2] < INF, "§8яэ.4 the pad's window closes")
		if not row.is_empty() and row[2] < INF:
			check_near(float(row[2]) - float(row[1]), PAD_SEC, "§8яэ.4 the pad's window kadr/pad_sec 5 s", 0.1)
		check(kadr.glass_up or kadr.window != &"", "§8яэ.4 after the pad the glass is back")
	await _done()
	return true


func _last_row(kind: StringName) -> Array:
	for index in range(window_rows.size() - 1, -1, -1):
		if window_rows[index][0] == kind:
			return window_rows[index]
	return []


# --- «ОТКАЗАНО» -----------------------------------------------------------------------------

func test_the_refusal_print_only_hurts() -> bool:
	var kadr := await _start(7202, "kadr72b")
	if kadr == null:
		await _done()
		return true
	# The hero stands still on open floor: «Анкета»'s stamps fall on him, their prints stay under him.
	place_player(kadr.desk_front() + Vector3(4.0, 0.0, 3.0))
	var before: Array[float] = []
	for key in HERO_KNOBS:
		before.append(Tuning.f(key, -1.0))
	var health := player.get_node(^"Health") as Health
	var hits_from := player_hits.size()
	var healed_from := healed.size()
	var lowest := health.hp
	var rose := 0.0
	var until := clock.now + 14.0
	while clock.now < until:
		await physics_frames(1)
		rose = maxf(rose, health.hp - lowest)
		lowest = minf(lowest, health.hp)
	var burns: Array[HitInfo] = []
	for index in range(hits_from, player_hits.size()):
		var hit := player_hits[index]
		if hit != null and hit.tag == REFUSAL_TAG:
			burns.append(hit)
	check(burns.size() >= 2, "control: the hero burnt in «ОТКАЗАНО» (%d)" % burns.size())
	for hit in burns:
		check_near(hit.amount, REFUSAL_DAMAGE, "§8яэ.4 «ОТКАЗАНО» burns kadr/refusal_damage 5", 0.01)
	check_near(rose, 0.0, "§8яэ.4 «ОТКАЗАНО» only hurts: the hero's health never rose", 0.001)
	check_eq(healed.size(), healed_from, "§8яэ.4 «ОТКАЗАНО» only hurts: no heal")
	var after: Array[float] = []
	for key in HERO_KNOBS:
		after.append(Tuning.f(key, -1.0))
	check_eq(after, before, "§8яэ.4 «не нужно бафать ГГ штампом»: the hero's numbers untouched %s" % [HERO_KNOBS])
	await _done()
	return true


# --- «Опечатать» ----------------------------------------------------------------------------

func test_f_is_silent_under_the_seal() -> bool:
	var kadr := await _start(7203, "kadr72c")
	if kadr == null:
		await _done()
		return true
	check(await _break_section(kadr, 0), "control: «Характеристика» (section 1)")
	place_player(kadr.desk_front() + Vector3(5.0, 0.0, 3.0))
	# Control: F fires before the seal (so its silence is the seal's).
	var before_seal := fired.size()
	var try_until := clock.now + 3.0
	while fired.size() == before_seal and clock.now < try_until and not KadrSeal.sealed():
		await tap(&"drum_fire")
		await game_seconds(0.3)
	check(fired.size() > before_seal, "control: F fires in «Характеристика» before the seal (%s)" % _drum_state())
	# Task 78.5: «Опечатать» comes once in «Характеристика»'s first bag of singles (7, one to three a wave,
	# with the pads between the waves).
	var until := clock.now + 120.0
	while not KadrSeal.sealed() and clock.now < until:
		await physics_frames(1)
	check(KadrSeal.sealed(), "§8яэ.4 С3: «Опечатать» comes in «Характеристика»")
	if not KadrSeal.sealed():
		await _done()
		return true
	var sealed_at := clock.now
	var denied_from := denied
	var taps := 0
	var next_tap := clock.now
	# F every 0.5 s; the seal's end seen to the frame.
	while KadrSeal.sealed() and clock.now < sealed_at + SEAL_SEC + 2.0:
		if clock.now >= next_tap:
			next_tap = clock.now + 0.5
			taps += 1
			await tap(&"drum_fire")
		else:
			await physics_frames(1)
	var free_at := clock.now
	var shots_sealed := 0
	for row in fired:
		shots_sealed += 1 if float(row["t"]) >= sealed_at and float(row["t"]) < free_at - 0.05 else 0
	check(taps >= int(SEAL_SEC / 0.5) - 1, "control: F pressed through the seal every 0.5 s (%d)" % taps)
	check_eq(shots_sealed, 0, "§8яэ.4 «Опечатать»: F is silent (%d presses)" % taps)
	check(denied > denied_from, "§8яэ.4 «Опечатать»: F denied, as a drum that cannot act (%d)" % (denied - denied_from))
	check_near(free_at - sealed_at, SEAL_SEC, "§8яэ.4 «Опечатать» holds kadr/seal_sec 5 s", 0.2)
	# The seal out: F at once.
	var shots := fired.size()
	await tap(&"drum_fire")
	await physics_frames(2)
	var again := fired.size() > shots
	# How long F stays free: till his next seal (С3 comes round again after С4 and the pad).
	var resealed_at := INF
	var watch_until := clock.now + 20.0
	while clock.now < watch_until and resealed_at == INF and kadr.section == 1:
		await physics_frames(1)
		resealed_at = clock.now if KadrSeal.sealed() else INF
	var free_sec := resealed_at - free_at
	check(again, "§8яэ.4 the seal out: F fires again (%s; free for %.2f s till his next seal)" % [_drum_state(), free_sec])
	print("QA-72 seal: held %.2f s, F free %.2f s before his next seal (section %d)" % [free_at - sealed_at, free_sec, kadr.section])
	await _done()
	return true


## Why F would not act: the drum's state.
func _drum_state() -> String:
	return "sealed %s, ready %s, combat %s, silenced %s, jammed %s, loop %s, cooldown %.2f, fired %d, denied %d" % [KadrSeal.sealed(),
		drum.is_ready(), drum.combat_active, drum.is_silenced(), drum.is_jammed(), drum.is_enabled(), drum.cooldown_left(), fired.size(), denied]


# --- the chains, his finale, the roof -----------------------------------------------------

func test_his_fight_goes_on_without_pauses_and_his_fall_leads_to_the_roof() -> bool:
	var kadr := await _start(7204, "kadr72d")
	if kadr == null:
		await _done()
		return true
	var stage_before: int = Upgrades.LEVELS.saved_stage()
	# Each section a while with the hero on open floor - task 78.5: till every slot of its bags came - then broken in a window.
	for section in SECTIONS.size():
		place_player(kadr.desk_front() + Vector3(5.0, 0.0, 3.0))
		# The bag's last slot comes as the seed's draws have it (kadr_wave: bags, counts by his rng): up to 180 s.
		await _until_every_chain(kadr, section, 180.0)
		check(await _break_section(kadr, section), "control: section %d broken" % section)
		check_near(kadr.health.hp, kadr.health.max_hp * SECTIONS[section], "§8яэ.4 section %d ends at its threshold %.0f %%" % [section, SECTIONS[section] * 100.0], 0.5)
	place_player(kadr.desk_front() + Vector3(5.0, 0.0, 3.0))
	await game_seconds(8.0)
	_check_no_pauses(kadr)
	# «Приказ» to 0: his finale, then his fall.
	if not await _until_window(kadr, 40.0):
		check(false, "§8яэ.4 «Приказ»: a window within 40 s")
		await _done()
		return true
	await _at_desk(kadr)
	kadr.health.apply_hit(HitInfo.make(kadr.health.hp + 100.0, HitInfo.KIND_MELEE, player))
	await physics_frames(1)
	check(kadr.is_final(), "§8яэ.4 «Приказ» to 0: his finale")
	check(not kadr.glass_up, "§8яэ.4 the finale: the glass out")
	check(not KadrSeal.sealed(), "§8яэ.4 the finale: F free")
	var final_at := clock.now
	var hero_hp := player.health.hp
	var said: Array[String] = []
	var fell_at := INF
	var gone_at := INF
	var until := clock.now + FINAL_SEC + VANISH_SEC + 3.0
	while clock.now < until and gone_at == INF:
		var line := kadr.line_text() if is_instance_valid(kadr) else ""
		if line != "" and (said.is_empty() or said[-1] != line):
			said.append(line)
		if fell_at == INF and (not is_instance_valid(kadr) or kadr.is_fallen()):
			fell_at = clock.now
		if not is_instance_valid(kadr) or not kadr.is_inside_tree() or kadr.is_queued_for_deletion():
			gone_at = clock.now
		await physics_frames(1)
	var ends: Array[String] = []
	for index in range(1, 5):
		ends.append(ui_text(StringName("KADR_END_%d" % index)))
	var heard: Array[String] = []
	for line in said:
		if ends.has(line):
			heard.append(line)
	check_eq(heard, ends, "§8яэ.4 the finale: KADR_END_1..4 in turn")
	check(fell_at < INF and absf(fell_at - final_at - FINAL_SEC) <= 0.3, "§8яэ.4 he falls kadr/final_sec 2.5 s after (%.2f)" % (fell_at - final_at))
	check(gone_at < INF and absf(gone_at - final_at - FINAL_SEC - VANISH_SEC) <= 0.3,
		"§8яэ.4 (91) his blow to his being gone 2.9 s (%.2f)" % (gone_at - final_at))
	check_near(player.health.hp, hero_hp, "§8яэ.4 (91) after his last blow nothing of his hurts the hero", 0.01)
	# «Комната зачищена»: his clerks and courier go by themselves - the harness strikes no one first.
	until = clock.now + HELPERS_GO + 1.0
	while director.state == RunDirector.State.FIGHT and clock.now < until:
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.4 (91) his fall: the hall clears with his clerks gone, no blow of the harness")
	until = clock.now + 6.0
	while director.state == RunDirector.State.FIGHT and clock.now < until:
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy is Enemy and not enemy is Kadrovik and (enemy as Enemy).is_active():
				kill(enemy)
		await physics_frames(1)
	check_eq(director.state, RunDirector.State.CLEARED, "§8яэ.4 his fall: the room cleared, the run goes on")
	check_eq(Upgrades.LEVELS.saved_stage(), 3, "§8яэ.4 his fall is tier 3's win: the cards' stage 3 (was %d)" % stage_before)
	var kind := _next_door()
	check(kind != &"", "§8яэ.4 his room opens its door")
	if kind != &"" and await walk_through(kind, 3.0):
		await physics_frames(10)
		check_eq(int(director.run.level), 4, "§8яэ.1 up his door: level 4")
		check(Tiers.is_roof(4) and director.on_stairs(), "§8яэ.1 the roof's stairs (%s)" % room_label())
		check(not _any_of_him(), "§8яэ.4 (91) nothing of him (his figure, desk) on the roof's stairs")
		if await _up_the_stairs():
			check(director.on_roof(), "§8яэ.1 up the stairs: the roof (%s)" % room_label())
	await _done()
	return true


## Any figure of his in the tree (his desk, file, paw and glass are under him).
func _any_of_him() -> bool:
	for node in tree.root.find_children("*", "CharacterBody3D", true, false):
		if node is Kadrovik and not node.is_queued_for_deletion():
			return true
	return false


## Until every slot of `section` came in his steps (task 78.5: its singles and doubles, each once in its bag; the late
## single stamps aside), `most` s at most.
func _until_every_chain(kadr: Kadrovik, section: int, most: float) -> void:
	var until := clock.now + most
	var wanted: Array = Kadrovik.section_slots(section)
	# From «Взыскания» the single stamps come in every second bag only («штампов под конец меньше», kadr/stamp_late_share):
	# the first bag's slots are waited for.
	if section >= 2:
		wanted = wanted.filter(func(id: StringName) -> bool: return not (id in [&"stamp", &"stamp_run"]))
	# Called as the section begins (its page window still open, or the fight's start): its steps from here on.
	var from := kadr.steps.size()
	var came: Array = []
	while clock.now < until and is_instance_valid(kadr) and kadr.section == section:
		came = []
		for row: Dictionary in kadr.steps.slice(from):
			if not came.has(row["chain"]):
				came.append(row["chain"])
		if wanted.all(func(id: StringName) -> bool: return came.has(id)):
			return
		await physics_frames(1)
	var missing := wanted.filter(func(id: StringName) -> bool: return not came.has(id))
	check(false, "§8яэ.4 (78.5) every slot of section %d within %.0f s: %s missing of %s" % [section, most, missing, wanted])


## His steps' record: between two steps with no window between them, no pause longer than 1 s.
func _check_no_pauses(kadr: Kadrovik) -> void:
	var looked := 0
	var longest := 0.0
	var worst := ""
	for index in range(1, kadr.steps.size()):
		var before: Dictionary = kadr.steps[index - 1]
		var now: Dictionary = kadr.steps[index]
		var between := false
		for row: Dictionary in kadr.windows:
			between = between or (float(row["t"]) >= float(before["t"]) - 0.001 and float(row["t"]) <= float(now["t"]) + 0.001)
		if between:
			continue
		looked += 1
		var pause := float(now["t"]) - float(before["until"])
		if pause > longest:
			longest = pause
			worst = "%s(%s) -> %s(%s) at %.1f s" % [before["step"], before["chain"], now["step"], now["chain"], float(now["t"])]
	check(looked >= 15, "control: his steps looked at (%d of %d)" % [looked, kadr.steps.size()])
	check(longest <= MOST_PAUSE, "§8яэ.4 «без пауз»: no pause over 1 s between his steps but a window: %.2f s %s" % [longest, worst])
	# Every attack of his came in the fight (eight, «Архив» both ways).
	var seen: Array[String] = []
	for row: Dictionary in kadr.steps:
		if not seen.has(String(row["step"])):
			seen.append(String(row["step"]))
	for step: String in ["stamp", "visa", "sheets", "sign", "seal", "call", "resolution"]:
		check(seen.has(step), "§8яэ.4 his attack «%s» in the fight: %s" % [step, seen])
	check(seen.any(func(s: String) -> bool: return s.begins_with("archive")), "§8яэ.4 his «Архив» in the fight: %s" % [seen])


func _next_door() -> StringName:
	for kind: StringName in [Door.KIND_NEXT, Door.KIND_FIGHT, Door.KIND_STAIRS, Door.KIND_FLATS, Door.KIND_VENT, Door.KIND_REST]:
		if door_of(kind) != null:
			return kind
	return &""


## E at the stairs' way up (room 0 of a tier): the next room.
func _up_the_stairs() -> bool:
	var exit: Node3D = director.call(&"basement_exit")
	if exit == null:
		failures.append("no way up the stairs in %s" % room_label())
		return false
	var nearest: Door = null
	for door in arena.get_doors():
		if nearest == null or door.global_position.distance_to(exit.global_position) < nearest.global_position.distance_to(exit.global_position):
			nearest = door
	var stand := exit.global_position
	if nearest != null:
		stand = nearest.get_entry_point() + nearest.global_basis.z * 0.8
	place_player(Vector3(stand.x, 0.0, stand.z))
	await physics_frames(3)
	var level := int(director.run.level)
	await tap(&"interact")
	var until := clock.now + 3.0
	while int(director.run.room) == 0 and int(director.run.level) == level and clock.now < until:
		await physics_frames(1)
	await physics_frames(4)
	return int(director.run.room) > 0
