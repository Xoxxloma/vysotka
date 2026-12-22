## Rules §8яц.6-8 (task 59, the author on the Trio: «у легких атак кажется не хватает
## какого то заключительного удара или наскока на гг / тяжелая атака сильно
## предсказуема»; «П1 и П2 можно брать»; the yank «да можно добавить»; the cleaner «не
## более 4-5 раз»). The cook: her series ends by where the hero is (near - the blow
## from above, to 7 m - «Выпад», further - the knives); «Выпад» a red strip 0.5 s, a
## lunge no longer than 7 m and short of a wall, 12 and a push, his dash through it,
## open 1.2 s after; no walk after her window, «Под руку» begun with «Выпад» at 4-7 m;
## her ladle yanked out 0.6 s into the window after the blow from above - a red arc
## 0.3 s, it hits the one before her within 2.2 m, not at her side or her back. The
## cleaner: a slipped run turns back with a red strip 0.5 s, 4 runs a cleaning at
## most, stunned 2 s after the 4th, a crash stuns on any run (phases 2-3 one run
## more after the first), in every phase. The concierge: in her round's window her
## two nearest creeps go between her and the hero, her shield's wave does not; no
## creeps - the window as ever. The knobs `boss/cook/close_sec` and
## `boss/cleaner/slip_open` are gone.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_trio59"
const FRAME := 1.0 / 60.0
const COOK := preload("res://enemies/boss_cook.gd")

var _arena: Arena
var _player: Player
var _taken: Dictionary = {}
## The push of the hero's last hit of each tag.
var _pushed: Dictionary = {}


func _begin(at: Vector3, hero: Vector3) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	# No change of persona while a test runs.
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	# Task 78.7: a wave of one combo (its window at its end, as each combo's before the waves).
	for phase in [1, 2, 3]:
		Tuning.add_modifier(SOURCE, StringName("boss/wave_min_%d" % phase), Tuning.Op.SET, 1.0)
		Tuning.add_modifier(SOURCE, StringName("boss/wave_max_%d" % phase), Tuning.Op.SET, 1.0)
		Tuning.add_modifier(SOURCE, StringName("boss/wave_single_%d" % phase), Tuning.Op.SET, 1.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [EntryPoint.KIND_DOOR, EntryPoint.KIND_DOOR] as Array[StringName]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_taken.clear()
	_pushed.clear()
	_player.health.damaged.connect(func(hit: HitInfo) -> void:
		_taken[hit.tag] = float(_taken.get(hit.tag, 0.0)) + hit.amount
		_pushed[hit.tag] = hit.knockback)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = at
	add_node(boss)
	return boss


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _player != null and is_instance_valid(_player):
		for group: StringName in [Groups.ENEMIES, WaterPuddle.GROUP, BossKeysThrow.GROUP, BossKnife.KNIFE_GROUP, BossChunk.GROUP, Boss.BOILING.DROP_GROUP]:
			for node in _player.get_tree().get_nodes_in_group(group):
				if node is not Boss:
					node.queue_free()
	super()


## `seconds` of the game, the hero held at `at` (a Callable: where, each frame) and healed.
func _hold(seconds: float, at: Variant) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += FRAME
		_player.global_position = (at as Callable).call() if at is Callable else at
		_player.health.heal(1000.0)


func test_the_knobs_of_the_rules() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, 4.0))
	var want := {
		&"boss/cook/lunge_windup": 0.5, &"boss/cook/lunge_len": 7.0, &"boss/cook/lunge_width": 1.2, &"boss/cook/lunge_speed": 28.0,
		&"boss/cook/lunge_damage": 10.0, &"boss/cook/lunge_push": 8.0, &"boss/cook/lunge_open": 1.2, &"boss/cook/near": 4.0,
		&"boss/cook/yank_at": 0.6, &"boss/cook/yank_windup": 0.3, &"boss/cook/yank_arc": 120.0, &"boss/cook/yank_range": 2.2,
		&"boss/cook/yank_damage": 5.0, &"boss/cook/yank_push": 6.0, &"boss/combo_window": 3.0,  # 78.7: was 2, now a wave's
		&"boss/cleaner/turn_windup": 0.5, &"boss/cleaner/charge_turns": 4.0, &"boss/cleaner/charge_stun": 2.0,
		&"boss/concierge/guards": 2.0, &"boss/concierge/guard_from": 1.5,
	}
	for key: StringName in want:
		check_near(boss.tune(key), float(want[key]), "§8яц `%s`" % key)
	for gone: StringName in [&"boss/cook/close_sec", &"boss/cleaner/slip_open"]:
		check(not boss._tuning().has(gone), "§8яц.6-7 no knob `%s`" % gone)
	check(not Boss.State.has("CHASE"), "§8яц.6 no walk of hers to the hero")
	return true


## The cook's series with the hero held `away` m before her (from where she is, each
## frame): the blow it ends with.
func _series_end(boss: Boss, away: float) -> StringName:
	boss.become(Boss.COOK)
	boss.own_moves = false
	var ahead := func() -> Vector3: return Enemy.flat(boss.global_position) + Vector3(0.0, 0.0, away)
	_player.global_position = ahead.call()
	boss.perform(Boss.LADLE)
	var waited := 0.0
	while waited < 3.0 and boss.attack == Boss.LADLE:
		await _hold(FRAME, ahead)
		waited += FRAME
	return boss.attack


func test_the_series_ends_by_where_he_is() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -6.0), Vector3(0.0, 0.0, -3.0))
	var reach: float = boss._cook.slam_reach()
	check_near(reach, boss.body_radius + 2.0 * boss.tune(&"boss/cook/slam_radius") + boss.tune(&"boss/cook/ladle_step"), "control: the blow from above's reach and a step")
	check_eq(await _series_end(boss, 2.5), Boss.SLAM, "§8яц.6 near (2.5 m): the blow from above")
	await _hold(2.0, _player.global_position)
	boss.global_position = Vector3(0.0, 0.0, -6.0)
	check_eq(await _series_end(boss, 5.5), Boss.LUNGE, "§8яц.6 within 7 m (5.5): «Выпад»")
	await _hold(2.0, Vector3(0.0, 0.0, 8.0))
	boss.global_position = Vector3(0.0, 0.0, -6.0)
	check_eq(await _series_end(boss, 8.5), Boss.KNIVES, "§8яц.6 further than 7 m (8.5): the knives")
	var ends: Dictionary = boss.combos.tally.get(COOK.ENDS, {})
	check(int(ends.get("slam", 0)) == 1 and int(ends.get("lunge", 0)) == 1 and int(ends.get("knives", 0)) == 1, "§8яц.6 the record: each end counted: %s" % [ends])
	return true


## «Выпад» alone with the hero `away` m before her (+X), held through its windup:
## [its windup's seconds, the strip seen red each frame of it, her way flown (m)].
func _lunge(boss: Boss, away: float, hold_after: bool) -> Array:
	var hero := Enemy.flat(boss.global_position) + Vector3(away, 0.0, 0.0)
	_player.global_position = hero
	boss.perform(Boss.LUNGE)
	var windup := 0.0
	var red := true
	while boss.state == Boss.State.WINDUP and windup < 2.0:
		await _hold(FRAME, hero)
		windup += FRAME
		# Her first tick of it after this frame's start: drawn from the second frame on.
		red = red and (boss.telegraph.visible or boss.state != Boss.State.WINDUP or windup <= FRAME * 1.5)
	var from := Enemy.flat(boss.global_position)
	var flown := 0.0
	var waited := 0.0
	while boss.state == Boss.State.LUNGE and waited < 1.0:
		await physics_frames(1)
		waited += FRAME
		if hold_after:
			_player.global_position = hero
		flown = maxf(flown, Enemy.flat(boss.global_position).distance_to(from))
	return [windup, red, flown]


func test_the_lunge_a_red_strip_7_m_at_most_12_and_open_after() -> bool:
	var boss := await _begin(Vector3(-8.0, 0.0, 0.0), Vector3(-3.0, 0.0, 0.0))
	boss.become(Boss.COOK)
	boss.own_moves = false
	var windows: Array = []
	boss.window_opened.connect(func(blow: StringName, open: float) -> void: windows.append([blow, open]))
	var got: Array = await _lunge(boss, 5.0, false)
	check_near(float(got[0]), boss.tune(&"boss/cook/lunge_windup"), "§8яц.6 its windup 0.5 s", FRAME * 2.0)
	check(bool(got[1]), "§8яц.6 a red strip all through its windup (her telegraph)")
	check_near(float(_taken.get(COOK.LUNGE_TAG, 0.0)), boss.tune(&"boss/cook/lunge_damage"), "§8яц.6 12 to the one on it", 0.01)
	check(float(got[2]) <= 5.0 + 0.1 and float(got[2]) >= 5.0 - 0.6, "§8яц.6 her lunge to where he stood: %.2f m" % float(got[2]))
	check(boss.state == Boss.State.RECOVERY and absf(boss._state_left - boss.tune(&"boss/cook/lunge_open")) < FRAME * 2.0, "§8яц.6 open 1.2 s after: %s, %.2f" % [boss.state, boss._state_left])
	check(not boss.is_stunned(), "§8яц.6 open, not stunned")
	check(windows.size() == 1 and windows[0][0] == Boss.LUNGE and is_equal_approx(float(windows[0][1]), boss.tune(&"boss/cook/lunge_open")), "the window counted: %s" % [windows])
	check_near(float(_pushed.get(COOK.LUNGE_TAG, 0.0)), boss.tune(&"boss/cook/lunge_push"), "§8яц.6 and a push of 8")
	# 10 m off: no further than 7.
	await _hold(1.5, _player.global_position)
	boss.global_position = Vector3(-9.0, 0.0, 3.0)
	_taken.clear()
	got = await _lunge(boss, 10.0, true)
	check(float(got[2]) <= boss.tune(&"boss/cook/lunge_len") + 0.1 and float(got[2]) >= boss.tune(&"boss/cook/lunge_len") - 0.3, "§8яц.6 no further than 7 m: %.2f" % float(got[2]))
	check_near(float(_taken.get(COOK.LUNGE_TAG, 0.0)), 0.0, "short of him: no harm")
	# A wall: the east one at x 12, the hero by it - she stops short of it.
	await _hold(1.5, _player.global_position)
	boss.global_position = Vector3(5.0, 0.0, -3.0)
	got = await _lunge(boss, 6.7, true)
	check(Enemy.flat(boss.global_position).x <= 12.0 - boss.body_radius + 0.1, "§8яц.6 a wall stops her: x %.2f" % boss.global_position.x)
	return true


func test_his_dash_passes_through_the_lunge() -> bool:
	var boss := await _begin(Vector3(-6.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0))
	boss.become(Boss.COOK)
	boss.own_moves = false
	var hero := Vector3(-1.0, 0.0, 0.0)
	boss.perform(Boss.LUNGE)
	var waited := 0.0
	while boss.state == Boss.State.WINDUP and waited < 2.0:
		await _hold(FRAME, hero)
		waited += FRAME
	_player._start_dash(Vector3.LEFT)
	var through := false
	waited = 0.0
	while boss.state == Boss.State.LUNGE and waited < 1.0:
		await physics_frames(1)
		waited += FRAME
		through = through or _player.is_dash_invulnerable()
	check(through, "control: his dash's i-frames in her lunge")
	check_near(float(_taken.get(COOK.LUNGE_TAG, 0.0)), 0.0, "§8яц.6 (§1) his dash passes through «Выпад»")
	return true


## Her moves over `seconds` (own moves on), the hero held `away` m off her (+Z of her
## each frame): windups [{t, attack, combo}], windows [{t, attack, seconds}], the
## most she moved out of a windup or a lunge in a frame (m).
func _watch(boss: Boss, seconds: float, away: float) -> Dictionary:
	var out := {"windups": [], "windows": [], "drift": 0.0}
	var t := [0.0]
	boss.window_opened.connect(func(attack: StringName, open: float) -> void: (out["windows"] as Array).append({"t": t[0], "attack": attack, "seconds": open}))
	var last_left := 0.0
	var was := Enemy.flat(boss.global_position)
	while t[0] < seconds:
		var hero := Enemy.flat(boss.global_position) + Vector3(0.0, 0.0, away)
		await _hold(FRAME, hero)
		t[0] += FRAME
		var left := boss.windup_left()
		if left > last_left + 0.01:
			(out["windups"] as Array).append({"t": t[0], "attack": boss.attack, "combo": boss.combos.combo.get("name", &"")})
		last_left = left
		var now := Enemy.flat(boss.global_position)
		if boss.state == Boss.State.RECOVERY or boss.state == Boss.State.IDLE:
			out["drift"] = maxf(float(out["drift"]), now.distance_to(was))
		was = now
	return out


func test_no_walk_after_her_window_and_under_hand_begins_with_the_lunge() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -6.0), Vector3(0.0, 0.0, 0.0))
	await physics_frames(2)
	boss.become(Boss.COOK)
	boss.combos.cut(boss)
	var seen := await _watch(boss, 8.0, 5.5)
	var windups: Array = seen["windups"]
	check(not windups.is_empty() and windups[0]["combo"] == &"under_hand" and windups[0]["attack"] == Boss.LUNGE, "§8яц.6 at 4-7 m «Под руку» begins with «Выпад»: %s" % [windups.slice(0, 3)])
	check(windups.size() > 1 and windups[1]["attack"] == Boss.BOIL, "§8яц.6 the boiling water after it: %s" % [windups.slice(0, 3)])
	var window: Dictionary = (seen["windows"] as Array)[0] if not (seen["windows"] as Array).is_empty() else {}
	check(not window.is_empty(), "control: her window")
	for windup: Dictionary in windups:
		if not window.is_empty() and float(windup["t"]) > float(window["t"]):
			var gap := float(windup["t"]) - float(window["t"]) - float(window["seconds"])
			check(gap <= boss.tune(&"boss/combo_gap") + FRAME * 3.0, "§8яц.6 from her window's end to her next windup %.2f s, combo_gap %.2f at most" % [gap, boss.tune(&"boss/combo_gap")])
			break
	check(float(seen["drift"]) < 0.05, "§8яц.6 no walk: out of her blows she stands (%.3f m a frame)" % float(seen["drift"]))
	return true


## The blow from above alone, the hero before her in its circle; then held at
## `where` (from her middle, along her aim and to her side): [the yank's damage, when
## its red arc showed (s into her window), when it hit].
func _yank(boss: Boss, where: Vector2) -> Array:
	boss.global_position = Vector3(0.0, 0.0, -2.0)
	var front := Enemy.flat(boss.global_position) + Vector3(0.0, 0.0, boss.body_radius + 1.2)
	_player.global_position = front
	_taken.erase(COOK.YANK_TAG)
	boss.perform(Boss.SLAM)
	var waited := 0.0
	while boss.state == Boss.State.WINDUP and waited < 2.0:
		await _hold(FRAME, front)
		waited += FRAME
	var aim: Vector3 = boss._aim
	var side := aim.cross(Vector3.UP)
	var spot := Enemy.flat(boss.global_position) + aim * where.x + side * where.y
	var shown := -1.0
	var hit := -1.0
	var t := 0.0
	while t < boss.tune(&"boss/cook/slam_stuck") - FRAME:
		await physics_frames(1)
		t += FRAME
		_player.global_position = spot
		_player.health.heal(1000.0)
		if shown < 0.0 and boss.telegraph.visible:
			shown = t
		if hit < 0.0 and float(_taken.get(COOK.YANK_TAG, 0.0)) > 0.0:
			hit = t
	return [float(_taken.get(COOK.YANK_TAG, 0.0)), shown, hit]


func test_the_ladle_yanked_out_of_the_floor() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -2.0), Vector3(0.0, 0.0, 0.0))
	boss.become(Boss.COOK)
	boss.own_moves = false
	var reach := boss.body_radius + boss.tune(&"boss/cook/yank_range")
	var got: Array = await _yank(boss, Vector2(reach - 0.3, 0.0))
	check_near(float(got[0]), boss.tune(&"boss/cook/yank_damage"), "§8яц.6 the one before her within 2.2 m: 6", 0.01)
	check_near(float(_pushed.get(COOK.YANK_TAG, 0.0)), boss.tune(&"boss/cook/yank_push"), "§8яц.6 and a push of 6")
	check_near(float(got[1]), boss.tune(&"boss/cook/yank_at"), "§8яц.6 its red arc 0.6 s into her window", FRAME * 2.0)
	check_near(float(got[2]), boss.tune(&"boss/cook/yank_at") + boss.tune(&"boss/cook/yank_windup"), "§8яц.6 its blow 0.3 s after", FRAME * 2.0)
	got = await _yank(boss, Vector2(0.0, 1.6))
	check_near(float(got[0]), 0.0, "§8яц.6 not at her side")
	got = await _yank(boss, Vector2(-1.6, 0.0))
	check_near(float(got[0]), 0.0, "§8яц.6 not at her back")
	got = await _yank(boss, Vector2(reach + 0.5, 0.0))
	check_near(float(got[0]), 0.0, "§8яц.6 not past its 2.2 m")
	var row: Dictionary = boss.combos.tally.get(COOK.YANK_ROW, {})
	check(int(row.get("count", 0)) == 4 and int(row.get("hits", 0)) == 1, "§8яц.6 the record: yanks and their hits: %s" % [row])
	return true


## One general cleaning of hers, the hero held at `hero` (at `then` after her first
## slip, when given): [runs, slips, crashes, the windups of her runs after the first
## (s), each run again's strip seen red].
func _cleaning(boss: Boss, hero: Vector3, then: Vector3 = Vector3.INF) -> Array:
	var slips := [0]
	var crashes := [0]
	boss.slipped.connect(func() -> void: slips[0] += 1)
	boss.crashed.connect(func() -> void: crashes[0] += 1)
	_player.global_position = hero
	boss.perform(Boss.CHARGE)
	var runs := 0
	var rewindups: Array[float] = []
	var red := true
	var was := boss.state
	var waited := 0.0
	while waited < 20.0 and not (boss.state == Boss.State.RECOVERY and boss.is_stunned()):
		await _hold(FRAME, then if slips[0] > 0 and then != Vector3.INF else hero)
		waited += FRAME
		if boss.state == Boss.State.CHARGE and was != Boss.State.CHARGE:
			runs += 1
		if boss.state == Boss.State.WINDUP and was == Boss.State.CHARGE:
			rewindups.append(boss.windup_left())
		if boss.state == Boss.State.WINDUP and was == Boss.State.WINDUP and runs > 0:
			red = red and boss.telegraph.visible
		was = boss.state
	return [runs, slips[0], crashes[0], rewindups, red]


func test_a_slipped_run_turns_back_4_runs_at_most_in_every_phase() -> bool:
	# The hero mid-room, she 4 m off: each run slips 4 m past him, none meets a wall.
	var hero := Vector3(0.0, 0.0, 0.0)
	for phase in [1, 2, 3]:
		var boss := await _begin(Vector3(-4.0, 0.0, 0.0), hero)
		boss.phase = phase
		boss.become(Boss.CLEANER)
		boss.own_moves = false
		var windows: Array = []
		boss.window_opened.connect(func(blow: StringName, open: float) -> void: windows.append([blow, open]))
		var got: Array = await _cleaning(boss, hero)
		check_eq(got[0], roundi(boss.tune(&"boss/cleaner/charge_turns")), "§8яц.7 phase %d: 4 runs a cleaning, the first counted" % phase)
		check_eq(got[1], 4, "§8яц.7 phase %d: each slipped" % phase)
		check_eq(got[2], 0, "control: no crash")
		for sec: float in got[3]:
			# Task 60.4: phase 3 ×boss/phase_3_pace (§7а.5).
			check_near(sec, boss.tune(&"boss/cleaner/turn_windup") / boss.combos.phase_pace(boss), "§8яц.7 phase %d: she turns back, its windup 0.5 s (÷1.15 in phase 3)" % phase, FRAME * 2.0)
		check_eq((got[3] as Array).size(), 3, "§8яц.7 phase %d: three turns" % phase)
		check(bool(got[4]), "§8яц.7 phase %d: a red strip in each turn's windup" % phase)
		check(boss.is_stunned() and absf(boss._state_left - boss.tune(&"boss/cleaner/charge_stun")) < FRAME * 2.0, "§8яц.7 phase %d: stunned 2 s after the 4th" % phase)
		check(windows.size() == 1 and windows[0][0] == Boss.CHARGE and is_equal_approx(float(windows[0][1]), boss.tune(&"boss/cleaner/charge_stun")), "§8яц.7 phase %d: one window, the stun: %s" % [phase, windows])
		var row: Dictionary = boss.combos.tally.get("cleaning", {})
		check(int(row.get("runs", 0)) == 4 and int(row.get("limit", 0)) == 1, "§8яц.7 the record: runs, ended by the limit: %s" % [row])
		boss.queue_free()
		_player.queue_free()
		_arena.queue_free()
		await physics_frames(2)
	return true


func test_a_crash_stuns_on_any_run_phases_2_3_one_run_more() -> bool:
	# 5 m to the east wall: the first run meets it.
	var hero := Vector3(10.5, 0.0, 0.0)
	var boss := await _begin(Vector3(6.0, 0.0, 0.0), hero)
	boss.become(Boss.CLEANER)
	boss.own_moves = false
	var got: Array = await _cleaning(boss, hero)
	check(got[0] == 1 and got[2] == 1, "§8яц.7 phase 1: a crash on the first run - the end: %s" % [got.slice(0, 3)])
	check(boss.is_stunned() and absf(boss._state_left - boss.tune(&"boss/cleaner/charge_stun")) < FRAME * 2.0, "§7а.4 stunned 2 s")
	# A slip first (8 m, short of him), then the crash: her run again at him meets the
	# west wall beyond him (off its door).
	await _hold(2.5, hero)
	boss.global_position = Vector3(4.0, 0.0, -5.0)
	got = await _cleaning(boss, Vector3(-6.0, 0.0, -5.0))
	check_eq(got[1], 1, "control: her first run slipped")
	check(got[0] == 2 and got[2] == 1 and boss.is_stunned(), "§8яц.7 a crash on her second run (the turn) stuns her: %s" % [got.slice(0, 3)])
	# Phase 2: after her first crash one run more.
	await _hold(2.5, hero)
	boss.phase = 2
	boss.global_position = Vector3(6.0, 0.0, 0.0)
	got = await _cleaning(boss, hero)
	check(int(got[0]) >= 2 and int(got[0]) <= roundi(boss.tune(&"boss/cleaner/charge_turns")), "§8яц.7 phases 2-3: one run more after the first crash, 4 at most: %d" % got[0])
	check(not (got[3] as Array).is_empty() and absf(float(got[3][0]) - boss.tune(&"boss/cleaner/charge_rewindup")) < FRAME * 2.0, "§7а.4 her run again after a crash: its short windup %s" % [got[3]])
	check(boss.is_stunned(), "and stunned at its end")
	return true


## Her creep from the door, in at `at` (a creep of her shield's wave with `shield`).
func _creep(boss: Boss, at: Vector3, shield: bool) -> Enemy:
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(_player, _arena.nav)
	creep.set_meta(Boss.TENANT_META, true)
	if shield:
		creep.set_meta(Boss.SHIELD_META, true)
	creep.position = at
	add_node(creep)
	return creep


## Her «round» to its end now (its whistle the last step): its window.
func _round_window(boss: Boss) -> float:
	for one: Dictionary in Boss.COMBO_RUN.COMBOS[Boss.CONCIERGE]:
		if one["name"] == &"round":
			boss.combos.combo = one
	boss.combos.step = 2
	return boss.combos.after(boss, Boss.WHISTLE, 0.5)


func test_her_two_nearest_creeps_stand_between_her_and_him() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, 3.0))
	boss.become(Boss.CONCIERGE)
	boss.own_moves = false
	var hero := Vector3(0.0, 0.0, 3.0)
	var shield := _creep(boss, Vector3(-1.5, 0.0, -4.0), true)
	var near := _creep(boss, Vector3(3.0, 0.0, -5.0), false)
	var next := _creep(boss, Vector3(-3.5, 0.0, -3.0), false)
	var far := _creep(boss, Vector3(9.0, 0.0, -7.0), false)
	await physics_frames(3)
	var open := _round_window(boss)
	check_near(open, boss.tune(&"boss/combo_window"), "control: her round's window 2 s")
	var guards: Array = boss._guards.guards
	check(guards.size() == 2 and guards.has(near) and guards.has(next), "§8яц.8 her two nearest creeps (her shield's wave not): %s" % [guards])
	await _hold(1.4, hero)
	var here := Enemy.flat(boss.global_position)
	var way := (Enemy.flat(hero) - here).normalized()
	for guard: Enemy in [near, next]:
		var off := Enemy.flat(guard.global_position) - here
		var along := off.dot(way)
		var aside := absf(off.dot(way.cross(Vector3.UP)))
		check(absf(along - boss.tune(&"boss/concierge/guard_from")) < 0.5 and absf(aside - Boss.GUARDS.SIDE) < 0.5, "§8яц.8 on her line to him 1.5 m off her, 0.8 to a side: %.2f along, %.2f aside" % [along, aside])
	check(not shield.is_walking_off() and not guards.has(shield), "§8яц.8 her shield's wave does not go")
	check(not far.is_walking_off(), "§8яц.8 the third does not go")
	# He comes within a guard's reach: it strikes as any creep.
	var struck := false
	var spot := Enemy.flat(near.global_position) + way * 1.0
	var waited := 0.0
	while waited < 0.5 and not struck:
		await _hold(FRAME, spot)
		waited += FRAME
		struck = (near as Creep).state == Creep.State.WINDUP or (near as Creep).state == Creep.State.LUNGE
	check(struck, "§8яц.8 standing there they strike him within their reach")
	await _hold(open, hero)
	check(boss._guards.guards.is_empty() and not near.is_walking_off() and not next.is_walking_off(), "§8яц.8 her window over: their own minds again")
	var row: Dictionary = boss.combos.tally.get("guards", {})
	check_eq(int(row.get("windows", 0)), 1, "§8яц.8 the record: a window with guards")
	return true


func test_no_creeps_the_window_as_ever() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, 3.0))
	boss.become(Boss.CONCIERGE)
	boss.own_moves = false
	var windows: Array = []
	boss.window_opened.connect(func(blow: StringName, open: float) -> void: windows.append([blow, open]))
	var open := _round_window(boss)
	check(windows.size() == 1 and windows[0][0] == &"round" and is_equal_approx(open, boss.tune(&"boss/combo_window")), "§8яц.8 no creeps: her round's window as ever: %s" % [windows])
	check(boss._guards.guards.is_empty(), "§8яц.8 nobody on guard")
	return true
