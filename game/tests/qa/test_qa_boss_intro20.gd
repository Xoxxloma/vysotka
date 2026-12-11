## Acceptance, rules 8о.4-5 (task 20, D-057; 516785f, e8a5d30, dcf0230): the Trio's entry.
## - The first meeting (no boss_met in meta.cfg, read before her room is built): the heads
##   cook -> cleaner -> warden, a click each, each a line in the dialogue's window
##   (BOSS_INTRO_<HEAD>_1 by default); a fourth click with no line back to the cook - the
##   fight begins with the cook. While it runs: she cannot be hurt, stands; the hero not his
##   own; no waves. Input: a short E - on; a short Esc - the pause, the entry waits; E held
##   1 s - skipped to the fight.
## - The runs after: a short entry - one line of the cook, random of her five, not the same
##   twice in a row, no bars, the window shut by itself in 2.5 s; boss/intro_full 1 - the full
##   one always.
## - boss/intro 0: no entry, the fight at once (the acceptance written before).
## - Task 47.5 (4b68ff61): a short entry begun by another head keeps phase 1 three turns, one
##   a head (§7а.5); the record's first_persona that head, its switches her real changes (§7а.11).
##
## The code (game-developer, his names of 5 December): BossIntro (group &"boss_intros";
## RunDirector.boss_intro()): is_running(), full, head, step, line_key(), skipped,
## finished(skipped); the boss's persona. By name only: PENDING till `class_name BossIntro`.
extends "res://tests/qa/qa_base.gd"

const HEADS: Array[StringName] = [&"cook", &"cleaner", &"warden"]
const DIALOGUES := "res://text/dialogues.gd"
## Calls of a head's line: enough for all five to sound (the scriptwriter's five each).
const CALLS := 60
const AT_BOSS := {
	&"boss/intro": 1.0, &"run/structure": 1.0, &"run/start_at_boss": 1.0, &"run/end_screen": 0.0,
	&"player/max_hp": 100000.0, &"creep/damage": 0.0, &"env/count_max": 0.0,
}
const STEP := 1.0 / 60.0

var _finished: Array = []


func _fresh_meta(met: bool) -> void:
	MetaStore.path = qa_meta_path("boss_intro20")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	if met:
		MetaStore.set_boss_met()


func _done() -> void:
	await finish()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""


func _intro() -> Node:
	var running: Variant = director.call(&"boss_intro") if director.has_method(&"boss_intro") else null
	if running is Node:
		return running
	for node in tree.get_nodes_in_group(&"boss_intros"):
		if main.is_ancestor_of(node):
			return node
	return null


func _boss() -> Node:
	for enemy in waves.get_enemies():
		if enemy.get(&"persona") != null:
			return enemy
	return null


## A run at the Trio with her entry on (`knobs` more); waits for the entry to start.
func _to_the_boss(run_seed: int, knobs: Dictionary = {}) -> Node:
	_finished = []
	var all := AT_BOSS.duplicate()
	all.merge(knobs, true)
	await start_main(run_seed, all)
	no_hit_stop()
	catch_restarts()
	# The entry runs from the room's start but begins once she stands (her spawn done):
	# waited till its first head (before it no input of it counts).
	var intro: Node = null
	for i in 60 * 8:
		intro = _intro()
		if intro != null and bool(intro.call(&"is_running")) and StringName(intro.get(&"head")) != &"":
			break
		await physics_frames(1)
	if intro != null and not intro.is_connected(&"finished", _on_finished):
		intro.connect(&"finished", _on_finished)
	return intro


func _on_finished(skipped: Variant = null) -> void:
	_finished.append(skipped)


## 4: the first meeting - cook, cleaner, warden, each its line (number 1); a fourth click to
## the cook; she cannot be hurt and stands, the hero not his own, no waves; then the fight,
## with the cook (M5).
func test_the_first_meeting_turns_the_three_heads() -> bool:
	_fresh_meta(false)
	var intro := await _to_the_boss(20201)
	check(intro != null and bool(intro.call(&"is_running")), "§8о.4 the first meeting: the entry")
	if intro == null:
		await _done()
		return true
	check(bool(intro.get(&"full")), "§8о.4 the first meeting: the full entry")
	var boss := _boss()
	var hp: float = float(boss.get(&"health").get(&"hp")) if boss != null and boss.get(&"health") != null else -1.0
	var heads: Array[StringName] = []
	var lines: Array[String] = []
	var hero_at := player.global_position
	var enemies_most := 0
	var steps := 0
	hold(&"move_right")
	while is_instance_valid(intro) and bool(intro.call(&"is_running")) and steps < 60 * 40:
		var head := StringName(intro.get(&"head"))
		if head != &"" and (heads.is_empty() or heads[heads.size() - 1] != head):
			heads.append(head)
		var key := String(intro.call(&"line_key"))
		if not key.is_empty() and not lines.has(key):
			lines.append(key)
		# She cannot be hurt while it runs.
		if boss != null and steps == 60 and boss.get(&"hurtbox") != null:
			(boss.get(&"hurtbox") as Object).call(&"take_hit", HitInfo.make(50.0, HitInfo.KIND_MELEE, player))
		# No waves: none come; the phantoms of 40+ (none here, psychosis under 40) only stopped.
		enemies_most = maxi(enemies_most, waves.get_enemies().size())
		# A short E now and then: on through the lines.
		if steps % 90 == 45:
			release(&"move_right")
			await tap(&"interact")
			hold(&"move_right")
		await physics_frames(1)
		steps += 1
	release(&"move_right")
	check_eq(heads, [&"cook", &"cleaner", &"warden", &"cook"] as Array[StringName], "§8о.4 (e8a5d30) cook, cleaner, warden and a fourth click back to the cook")
	# §8як.7а (the author, 7 Dec): each head a random line of its five, not number 1 always.
	check(lines.size() == 3, "§8о.4, §8як.7а a line each head: %s" % [lines])
	for i in mini(lines.size(), HEADS.size()):
		check(RegEx.create_from_string("^BOSS_INTRO_%s_[1-5]$" % String(HEADS[i]).to_upper()).search(lines[i]) != null, "§8як.7а the %s's line one of its five: %s" % [HEADS[i], lines[i]])
	check(flat_distance(player.global_position, hero_at) <= 0.05, "§8о.4 the hero not his own during the entry: moved %.2f m" % flat_distance(player.global_position, hero_at))
	if boss != null and hp >= 0.0:
		check_near(float(boss.get(&"health").get(&"hp")), hp, "§8о.4 she cannot be hurt during the entry", 0.01)
	check(enemies_most <= 1, "§8о.4 no waves during the entry: %d enemies" % enemies_most)
	check_eq(_finished.size(), 1, "§8о.4 the entry finished")
	await physics_frames(10)
	boss = _boss()
	check(boss != null and StringName(boss.get(&"persona")) == &"cook", "§8о.4 (M5) the fight begins with the cook: %s" % (boss.get(&"persona") if boss != null else "no boss"))
	check(MetaStore.boss_met(), "§8о.4 boss_met set after the entry")
	await _done()
	return true


## 4 (e8a5d30): E held 1 s skips the entry to the fight; a short Esc pauses it, the entry
## waits while paused.
## §8як.7а: each head's line on her entry - one of its five (BOSS_INTRO_<HEAD>_1..5), never the one
## before again, all five heard over many entries.
func test_each_head_a_random_line_of_its_five_never_twice_running() -> bool:
	MetaStore.path = qa_meta_path("boss_intro20_7a")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	var lines := load(DIALOGUES) as GDScript
	for head in HEADS:
		var heard := {}
		var last := ""
		var pattern := RegEx.create_from_string("^BOSS_INTRO_%s_[1-5]$" % String(head).to_upper())
		for i in CALLS:
			var said: Variant = lines.call(&"boss_line", head)
			var key := String((said as Dictionary).get("text", "")) if said is Dictionary else String(said)
			check(pattern.search(key) != null, "§8як.7а the %s says one of its five: %s" % [head, key])
			check(key != last, "§8як.7а the %s never the same line twice running: %s" % [head, key])
			last = key
			heard[key] = true
		check(heard.size() == 5, "§8як.7а the %s's five all heard over %d entries: %s" % [head, CALLS, heard.keys()])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MetaStore.path))
	MetaStore.path = ""
	return true


func test_holding_e_skips_and_esc_pauses() -> bool:
	_fresh_meta(false)
	var intro := await _to_the_boss(20202)
	check(intro != null, "control: the entry")
	if intro == null:
		await _done()
		return true
	await press_key(KEY_ESCAPE)
	await frames(3)
	var step_paused: Variant = intro.get(&"step")
	var head_paused: Variant = intro.get(&"head")
	for i in 120:
		await frames(1)
	check(tree.paused and intro.get(&"step") == step_paused and intro.get(&"head") == head_paused and bool(intro.call(&"is_running")), "§8о.4 (e8a5d30) a short Esc: the pause, the entry waits")
	await press_key(KEY_ESCAPE)
	await frames(3)
	check(not tree.paused or bool(intro.call(&"is_running")), "control: back from the pause")
	# On by short E to another head than the cook: a skip mid-way still begins with the cook
	# (game-developer: the fight always with the cook after the full entry, §7а).
	var taps := 0
	while is_instance_valid(intro) and bool(intro.call(&"is_running")) and StringName(intro.get(&"head")) == &"cook" and taps < 12:
		await tap(&"interact")
		await physics_frames(30)
		taps += 1
	check(StringName(intro.get(&"head")) != &"cook", "control: the entry on to another head before the skip: %s" % intro.get(&"head"))
	# E held: the action and its key (the entry may read either).
	hold(&"interact")
	key_event(KEY_E, true)
	await physics_frames(roundi(1.1 / STEP))
	key_event(KEY_E, false)
	release(&"interact")
	await physics_frames(5)
	check(_finished.size() == 1 and bool(_finished[0]), "§8о.4 E held 1 s skips the entry (finished, skipped)")
	await physics_frames(10)
	var boss := _boss()
	check(boss != null and StringName(boss.get(&"persona")) == &"cook", "§8о.4 skipped: the fight with the cook")
	await _done()
	return true


## The head a key of the entry speaks for (BOSS_INTRO_<HEAD>_<N>) as the Trio's persona.
const PERSONA_OF := {"COOK": &"cook", "CLEANER": &"cleaner", "WARDEN": &"concierge"}


## 4 (82c55c8, the author: «случайная реплика любой из трёх голов»): the runs after - the short
## entry: a random head and a random line of her five, not the same line twice in a row;
## shut by itself in 2.5 s; the fight begins with the head that spoke (M5 for the short
## entry). boss/intro_full 1 - the full one (M3: not without the knob).
func test_the_short_entry_after_the_first_meeting() -> bool:
	var keys: Array[String] = []
	var wrong_head: Array[String] = []
	# One save for the eight runs: the line said last is kept in it ([talks] boss/short_last).
	_fresh_meta(true)
	for i in 8:
		var intro := await _to_the_boss(20211 + i)
		check(intro != null, "control: the entry %d" % i)
		if intro == null:
			await finish()
			continue
		check(not bool(intro.get(&"full")), "§8о.4 (M3) the meeting again: the short entry")
		# Its line comes after the head's turn: the window's 2.5 s from it.
		var key := ""
		var waited := 0
		while is_instance_valid(intro) and bool(intro.call(&"is_running")) and key.is_empty() and waited < 60 * 3:
			key = String(intro.call(&"line_key"))
			await physics_frames(1)
			waited += 1
		keys.append(key)
		var steps := 0
		while is_instance_valid(intro) and bool(intro.call(&"is_running")) and steps < 60 * 6:
			await physics_frames(1)
			steps += 1
		check_near(steps * STEP, 2.5, "§8о.4 the short entry's window shut by itself in 2.5 s", 0.2)
		await physics_frames(10)
		var boss := _boss()
		var parts := key.split("_")
		var head := parts[2] if parts.size() >= 4 else ""
		if boss == null or StringName(boss.get(&"persona")) != PERSONA_OF.get(head, &"?"):
			wrong_head.append("%s -> %s" % [key, boss.get(&"persona") if boss != null else "no boss"])
		await finish()
	check(keys.all(func(k: String) -> bool: return k.begins_with("BOSS_INTRO_")), "§8о.4 the short entry: a head's line: %s" % [keys])
	var heads := {}
	for key in keys:
		heads[key.split("_")[2] if key.split("_").size() >= 4 else "?"] = true
	check(heads.size() >= 2, "§8о.4 (82c55c8) a random head, not always one: %s" % [heads.keys()])
	var twice := false
	for i in range(1, keys.size()):
		twice = twice or keys[i] == keys[i - 1]
	check(not twice, "§8о.4 (82c55c8) not the same line twice in a row: %s" % [keys])
	check(wrong_head.is_empty(), "§8о.4 (82c55c8, M5) the fight begins with the head that spoke: %s" % [wrong_head])
	# boss/intro_full 1: the full entry always.
	_fresh_meta(true)
	var full := await _to_the_boss(20221, {&"boss/intro_full": 1.0})
	check(full != null and bool(full.get(&"full")), "§8о.4 boss/intro_full 1: the full entry at a meeting again")
	await _done()
	return true


## 4 (e8a5d30): the captions of phase 1 come from the heads' lines of characters.md that the
## entry did not say (game-developer: boss.line_key, boss.intro_said[head]) - not the stubs
## of §7а.6 («Обед не готов!», «Кто натоптал?!», «Документы!»).
func test_phase_1_captions_from_the_lines_not_said() -> bool:
	_fresh_meta(false)
	var intro := await _to_the_boss(20241, {&"boss/switch_sec_1": 6.0})
	check(intro != null, "control: the entry")
	if intro == null:
		await _done()
		return true
	# Through the entry by E.
	var steps := 0
	while is_instance_valid(intro) and bool(intro.call(&"is_running")) and steps < 60 * 30:
		if steps % 60 == 30:
			await tap(&"interact")
		await physics_frames(1)
		steps += 1
	var boss := _boss()
	check(boss != null, "control: the Trio in her fight")
	if boss == null:
		await _done()
		return true
	var said: Dictionary = boss.get(&"intro_said") if boss.get(&"intro_said") is Dictionary else {}
	check_eq(said.size(), 3, "control: what the entry said, a line a head: %s" % [said])
	var spoken := said.values().map(func(k: Variant) -> String: return String(k))
	var captions: Array[String] = []
	var texts: Array[String] = []
	var last := ""
	place_player(boss.global_position + Vector3.BACK * 9.0)
	for t in 60 * 30:
		await physics_frames(1)
		var key := String(boss.get(&"line_key"))
		if not key.is_empty() and key != last:
			captions.append(key)
			texts.append(ui_text(StringName(key)))
		last = key
	check(not captions.is_empty(), "control: captions in phase 1 in 30 s")
	for key in captions:
		check(key.begins_with("BOSS_INTRO_"), "§8о.4 (e8a5d30) a caption of phase 1 from the heads' lines: %s" % key)
		check(not spoken.has(key), "§8о.4 (e8a5d30) a caption not the entry's own line: %s" % key)
	for text in texts:
		check(not ["Обед не готов!", "Кто натоптал?!", "Документы!"].has(text), "§8о.4 not the old stub: «%s»" % text)
	await _done()
	return true


## boss/intro 0 (dcf0230): no entry, the fight at once.
func test_no_entry_with_boss_intro_0() -> bool:
	_fresh_meta(false)
	var intro := await _to_the_boss(20231, {&"boss/intro": 0.0})
	check(intro == null or not bool(intro.call(&"is_running")), "§8о.4 boss/intro 0: no entry")
	check_eq(int(director.state), int(RunDirector.State.FIGHT), "§8о.4 boss/intro 0: the fight at once")
	await _done()
	return true


## §7а.5 with §8о.4 and §7а.11 (task 47.5, game-developer's 4b68ff61; the lead: a return to
## §7а.5, not a new rule; QA's find of 11 December in the critic's run 356473): a short entry
## may begin with any head - phase 1 is still three turns, one a head, in her order from the
## head that spoke, and phase 2 only after the third; the record's first_persona is the head
## the fight began with (not ORDER[0], what she was before the entry), its switches her real
## changes alone (the entry's turns of the head none), its phase-1 turns those three.
func test_a_short_entry_with_another_head_keeps_phase_1_three_turns() -> bool:
	_fresh_meta(true)
	var boss: Node = null
	var tries := 0
	for i in 8:
		tries += 1
		var intro := await _to_the_boss(20241 + i, {&"boss/switch_sec_1": 3.0})
		var waited := 0
		while intro != null and is_instance_valid(intro) and bool(intro.call(&"is_running")) and waited < 60 * 6:
			await physics_frames(1)
			waited += 1
		await physics_frames(5)
		var her := _boss()
		if intro != null and not bool(intro.get(&"full")) and her != null and StringName(her.get(&"persona")) != &"cook":
			boss = her
			break
		await finish()
	check(boss != null, "control: a short entry begun by another head than the cook in %d runs" % tries)
	if boss == null:
		await _done()
		return true
	var first := StringName(boss.get(&"persona"))
	var at := Boss.ORDER.find(first)
	var expected: Array = [first, Boss.ORDER[(at + 1) % 3], Boss.ORDER[(at + 2) % 3]]
	# Kept apart from the record: each turn's head and the phase it began in; her real changes.
	var turns: Array[Array] = [[first, int(boss.get(&"phase"))]]
	var changes := [0]
	var on_change := func(persona: StringName, reason: StringName) -> void:
		if reason == Boss.REASON_START:
			return
		changes[0] += 1
		turns.append([persona, int(boss.get(&"phase"))])
	boss.connect(&"persona_changed", on_change)
	var until := clock.now + 60.0
	while clock.now < until and turns.size() < 4 and is_instance_valid(boss):
		await physics_frames(1)
	if is_instance_valid(boss):
		boss.disconnect(&"persona_changed", on_change)
	check_eq(turns.size(), 4, "control: four turns begun in 60 s: %s" % [turns])
	var phase_1: Array = turns.filter(func(t: Array) -> bool: return int(t[1]) == 1).map(func(t: Array) -> StringName: return t[0])
	check_eq(phase_1, expected, "§7а.5 (47.5) the short entry with «%s»: phase 1 a turn of each head, in her order from it" % first)
	if turns.size() >= 4:
		check_eq(int(turns[3][1]), 2, "§7а.5 (47.5) phase 2 only after the third turn: the fourth begins in phase 2")
	# The record.
	var record: Dictionary = (main.get(&"run_log") as RunLog).tier_snapshot().get("boss", {})
	check_eq(String(record.get("first_persona", "")), String(first), "§7а.11 (47.5) first_persona: the head the fight began with")
	check_eq(int(record.get("switches", -1)), int(changes[0]), "§7а.11 (47.5) switches: her real changes alone, not the entry's head")
	var recorded: Array = (record.get("turns", []) as Array).filter(func(t: Dictionary) -> bool: return int(t.get("phase", 0)) == 1).map(func(t: Dictionary) -> String: return String(t.get("who", "")))
	check_eq(recorded, expected.map(func(p: StringName) -> String: return String(p)), "§7а.11 (47.5) the record's turns of phase 1: the three heads from «%s»" % first)
	await _done()
	return true
