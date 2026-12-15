## Acceptance, rules 7a.11 «Запись плейтеста» (task 7; code ba2b069): the record of
## the fight with the boss is what happened in it. Kept apart from the record: every
## signal of hers and every blow of the hero on her. The record's tier.boss must
## agree: the turns (who, what she took, the phase it began in - R-38, a3d1ef7) with
## her last turn once; the
## windows opened, used, the hits and damage in them; the drum's stuns that hastened
## a change; the shield raised and broken by cause; the phases reached and their
## seconds; the attempt (from the meta file) and the attempt she fell on.
##
## One fight in the author's level of the boss alone (`run/start_at_boss` 1):
## turns of 20 s in phase 1, 6 s in phase 2 - her check of documents comes in her
## turn whichever of her combos she begins with (§7а.12, 44.3: «Обход» or «Проверка»
## at random, never twice running, no check in a turn's last seconds), so her shield
## comes; the hero strikes her 15 every 1.5 s, stuns her once in phase 2, brings her
## to 30 % for phase 3 and fells her.
extends "res://tests/qa/qa_base.gd"

var META_PATH: String = qa_meta_path("boss_log")
const FIGHT := {
	&"run/structure": 1.0, &"run/start_at_boss": 1.0, &"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0,
	&"creep/damage": 0.0, &"creep/hp": 500.0, &"env/count_max": 0.0,
	&"boss/switch_sec_1": 20.0, &"boss/switch_sec_2": 6.0,
}
## boss/concierge/check_first as the game has it (1 s since 44.3, ca642c95; the test pinned 2 s before, and her
## first move at 1 s let the check miss her turn); her turn of 20 s (12 before) leaves «Проверка» room after
## «Обход».

var _b: Enemy
## What happened, kept apart from the record.
var turns: Array = []
var phases: Array[int] = [1]
## The phase the turn under way began in: a turn belongs to the phase it is played in.
var turn_phase := 1
var raised := 0
var broken: Dictionary = {}
var hastened := 0
var windows_opened := 0
var window_until := -1.0
var window_used := false
var windows_used := 0
var window_hits := 0
var window_damage := 0.0
var turn_damage := 0.0
var boss_down := false


static func global_script(name: StringName) -> Script:
	for entry in ProjectSettings.get_global_class_list():
		if entry["class"] == name:
			return load(entry["path"])
	return null


func _on_turn(who: StringName, damage: float) -> void:
	turns.append({"who": String(who), "damage": damage, "mine": turn_damage, "phase": turn_phase})
	turn_damage = 0.0
	# The next turn is played in the phase she is in now (a switch may begin a phase).
	turn_phase = phases[-1]


func _on_phase(phase: int) -> void:
	phases.append(phase)


func _on_raised() -> void:
	raised += 1


func _on_broken(cause: StringName) -> void:
	broken[String(cause)] = int(broken.get(String(cause), 0)) + 1


func _on_window(_attack: StringName, seconds: float) -> void:
	windows_opened += 1
	window_until = clock.now + seconds
	window_used = false


func _on_hastened(_seconds: float) -> void:
	hastened += 1


func _on_fell(_who: Variant = null) -> void:
	boss_down = true


## One blow of the hero on her (15), counted as the record counts it: her turn's
## tally, and a window's when one is open.
func _strike(amount: float) -> void:
	var before := _b.health.hp
	_b.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, player))
	var took := before - _b.health.hp
	if took <= 0.0:
		return
	turn_damage += took
	if window_until >= 0.0 and clock.now <= window_until:
		window_hits += 1
		window_damage += took
		if not window_used:
			window_used = true
			windows_used += 1


func _her_creeps(shield_only: bool) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var names: Dictionary = _b.get_script().get_script_constant_map()
	for node in tree.get_nodes_in_group(Enemy.GROUP):
		var creep := node as Enemy
		if creep == null or creep == _b or not main.is_ancestor_of(creep) or creep.health == null or creep.health.is_dead():
			continue
		if not creep.has_meta(names.get("TENANT_META", &"tenant")):
			continue
		if shield_only != creep.has_meta(names.get("SHIELD_META", &"boss_shield")):
			continue
		out.append(creep)
	return out


func test_the_record_of_the_fight_is_what_happened() -> bool:
	var meta := global_script(&"MetaStore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	meta.set(&"path", META_PATH)
	await start_main(7201, FIGHT)
	no_hit_stop()
	var run_log := main.get(&"run_log") as RunLog
	var until := clock.now + 5.0
	while clock.now < until and _b == null:
		await physics_frames(1)
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy.has_signal(&"persona_changed"):
				_b = enemy as Enemy
	check(_b != null, "control: the run starts in her room")
	if _b == null:
		meta.set(&"path", "")
		await finish()
		return true
	for hook: Array in [[&"turn_ended", _on_turn], [&"phase_changed", _on_phase], [&"shield_raised", _on_raised], [&"shield_broken", _on_broken], [&"window_opened", _on_window], [&"change_hastened", _on_hastened]]:
		_b.connect(hook[0], hook[1])
	Events.boss_fell.connect(_on_fell)
	check_eq(int(meta.call(&"boss_attempts")), 1, "§7a.11 her room entered once: attempt 1 in the meta file")
	var stunned_in_2 := false
	var brought_to_30 := false
	var next_strike := clock.now + 1.5
	until = clock.now + 150.0
	while clock.now < until and not boss_down:
		await physics_frames(1)
		if not is_instance_valid(_b):
			break
		var falling := int((_b.get_script().get_script_constant_map().get("State", {}) as Dictionary).get("FALLING", -1))
		if int(_b.get(&"state")) == falling:
			continue
		# Her plain creeps thinned (the shield needs room); her shield's wave killed
		# once it is in - a break by the wave.
		for creep in _her_creeps(false):
			kill(creep)
		if bool(_b.get(&"shielded")):
			var wave := _her_creeps(true)
			if not wave.is_empty() and wave.all(func(c: Enemy) -> bool: return c.is_active()):
				for creep in wave:
					kill(creep)
		if clock.now >= next_strike and not bool(_b.call(&"is_glitching")):
			next_strike = clock.now + 1.5
			_strike(15.0)
		var phase := phases[-1]
		if phase == 2 and not stunned_in_2 and not bool(_b.call(&"is_glitching")):
			stunned_in_2 = true
			_b.stun(2.0)
		if phase == 2 and stunned_in_2 and hastened > 0 and not brought_to_30 and not bool(_b.call(&"is_glitching")):
			brought_to_30 = true
			_strike(maxf(_b.health.hp - _b.health.max_hp * 0.30, 0.0))
		if phase == 3 and turns.size() >= 6 and not bool(_b.call(&"is_glitching")):
			_strike(_b.health.hp + 10.0)
	var wait := clock.now + 6.0
	while clock.now < wait and not boss_down:
		await physics_frames(1)
	check(boss_down, "control: she fell")
	# The felling blow: her last turn ends inside it (turn_ended at her fall), so my
	# tally of it came after - it belongs to her last turn.
	if not turns.is_empty() and turn_damage > 0.0:
		turns[-1]["mine"] = float(turns[-1]["mine"]) + turn_damage
		turn_damage = 0.0
	var boss: Dictionary = run_log.tier_snapshot().get("boss", {})
	# The turns: as she reported them, her last once, each what the hero struck in it.
	var recorded: Array = boss.get("turns", [])
	# Q-20 (fixed): her last turn once, the felling blow in it.
	check_eq(recorded.size(), turns.size(), "§7a.11 (Q-20) one record a turn, her last once: %d recorded, %d turns" % [recorded.size(), turns.size()])
	for i in mini(recorded.size(), turns.size()):
		var row: Dictionary = recorded[i]
		check_eq(row.get("who"), turns[i]["who"], "§7a.11 turn %d: who" % (i + 1))
		# R-38 (a3d1ef7), Q-21 (fixed): a turn in the phase it began in - the turn whose
		# switch begins a phase is the old phase's.
		check_eq(int(row.get("phase", 0)), int(turns[i]["phase"]), "§7a.11 (R-38) turn %d (%s) recorded in the phase it began in" % [i + 1, turns[i]["who"]])
		check_near(float(row.get("damage", -1.0)), float(turns[i]["mine"]), "§7a.11 turn %d: the damage she took in it (%s)" % [i + 1, turns[i]["who"]], 0.06)
	check(recorded.filter(func(r: Dictionary) -> bool: return r.get("last", false)).size() <= 1, "§7a.11 her last turn marked once at most")
	# The windows.
	var windows: Dictionary = boss.get("windows", {})
	check(windows_opened > 0, "control: windows opened in the fight")
	check_eq(int(windows.get("opened", -1)), windows_opened, "§7a.11 the windows opened")
	check_eq(int(windows.get("used", -1)), windows_used, "§7a.11 the windows used (a hit in one)")
	check_eq(int(windows.get("hits", -1)), window_hits, "§7a.11 the hits in windows")
	check_near(float(windows.get("damage", -1.0)), window_damage, "§7a.11 the damage in windows", 0.06)
	# The stuns that hastened a change.
	check(hastened >= 1, "control: a stun hastened a change")
	check_eq(int(boss.get("hastened", -1)), hastened, "§7a.11 the drum's stuns that hastened a change")
	# The shield.
	var shield: Dictionary = boss.get("shield", {})
	check(raised >= 1, "control: her shield came")
	check_eq(int(shield.get("raised", -1)), raised, "§7a.11 the shields raised")
	check_eq(shield.get("broken", {}), broken, "§7a.11 the shields broken by cause")
	# The phases, the attempt.
	check_eq(int(boss.get("phase_reached", 0)), 3, "§7a.11 the phase reached")
	var phase_sec: Dictionary = boss.get("phase_sec", {})
	var total := 0.0
	for key: String in phase_sec:
		total += float(phase_sec[key])
	check_near(total, float(boss.get("fight_sec", -1.0)), "§7a.11 the phases' seconds add up to the fight's", 0.5)
	check_eq(int(boss.get("attempt", 0)), 1, "§7a.11 the attempt from the meta file")
	check_eq(int(boss.get("won_on_attempt", 0)), 1, "§7a.11 she fell on attempt 1")
	Events.boss_fell.disconnect(_on_fell)
	await finish()
	meta.set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	return true


## The boss of the run, once she has stepped in and can be struck (5 s at most);
## null when she is not in the room.
func _her() -> Enemy:
	var until := clock.now + 5.0
	while clock.now < until:
		await physics_frames(1)
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy.has_signal(&"persona_changed") and (enemy as Enemy).is_active():
				return enemy as Enemy
	return null


## The attempt: every entry into her room counts, a death too; the record of each run
## names its attempt, and the win names the one she fell on. Attempt 1 the hero dies,
## the next run (in her room again) is attempt 2 and fells her.
func test_a_death_is_an_attempt_and_the_win_names_the_attempt() -> bool:
	var meta := global_script(&"MetaStore")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	meta.set(&"path", META_PATH)
	await start_main(7202, FIGHT)
	no_hit_stop()
	var first := await _her()
	check(first != null, "control: run 1 starts in her room")
	check_eq(int(meta.call(&"boss_attempts")), 1, "§7a.11 her room entered: attempt 1 in the meta file")
	# The hero dies in her room.
	var dead := int((RunDirector.State as Dictionary).get("DEAD", -1))
	var hero_health := player.get_node(^"Health") as Health
	hero_health.invulnerable = false
	hero_health.apply_hit(HitInfo.make(hero_health.hp + 10.0, HitInfo.KIND_MELEE, first))
	var until := clock.now + 3.0
	while clock.now < until and int(director.state) != dead:
		await physics_frames(1)
	check_eq(int(director.state), dead, "control: the hero died in run 1")
	var lost: Dictionary = (main.get(&"run_log") as RunLog).tier_snapshot().get("boss", {})
	check_eq(int(lost.get("attempt", 0)), 1, "§7a.11 run 1's record: attempt 1")
	check_eq(int(lost.get("won_on_attempt", -1)), 0, "§7a.11 run 1's record: no win")
	check(float(lost.get("fight_sec", 0.0)) < 0.0, "§7a.11 run 1's record: she did not fall")
	# The next run, as the death screen's restart brings it.
	await reload(7203, FIGHT)
	no_hit_stop()
	var second := await _her()
	check(second != null, "control: run 2 starts in her room again")
	if second == null:
		meta.set(&"path", "")
		await finish()
		return true
	check_eq(int(meta.call(&"boss_attempts")), 2, "§7a.11 the death counted: attempt 2 in the meta file")
	var run_log := main.get(&"run_log") as RunLog
	check_eq(int(run_log.tier_snapshot()["boss"].get("attempt", 0)), 2, "§7a.11 run 2's record: attempt 2")
	boss_down = false
	Events.boss_fell.connect(_on_fell)
	until = clock.now + 5.0
	while clock.now < until and bool(second.call(&"is_glitching")):
		await physics_frames(1)
	second.hurtbox.take_hit(HitInfo.make(second.health.hp + 10.0, HitInfo.KIND_MELEE, player))
	until = clock.now + 6.0
	while clock.now < until and not boss_down:
		await physics_frames(1)
	check(boss_down, "control: she fell in run 2")
	var won: Dictionary = run_log.tier_snapshot().get("boss", {})
	check_eq(int(won.get("attempt", 0)), 2, "§7a.11 run 2's record after the win: attempt 2")
	check_eq(int(won.get("won_on_attempt", 0)), 2, "§7a.11 she fell on attempt 2")
	check_eq(int(meta.call(&"boss_attempts")), 2, "§7a.11 the win adds no attempt")
	Events.boss_fell.disconnect(_on_fell)
	await finish()
	meta.set(&"path", "")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(META_PATH))
	return true
