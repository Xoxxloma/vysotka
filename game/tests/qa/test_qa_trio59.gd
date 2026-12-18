## Acceptance, rules §8яц.6-7 (task 59, the author on the Trio: «у легких атак кажется не хватает какого то
## заключительного удара или наскока на гг / тяжелая атака сильно предсказуема»; «П1 и П2 - можно брать да»; the
## cleaner's turn «не более 4-5 раз, иначе это будет бесконечно»). Code bb0e001f, 8bf5e021 (the lunge's clip).
## Her room of tier 1 through the director (run/start_at_boss), the hero on the real move and punch keys:
## - the cook: the hero 5.5 m off her as her «Под руку» comes - it begins with «Выпад»; through her ladle he walks
##   off to 4-7 m - the series ends with «Выпад»: a red strip from her to him 1.2 m wide, 0.5 s; at its end he
##   steps aside on a move key - she lunges past (no 12), lands, stands open (her window, not stunned): he
##   walks up and his punch lands; no windup of hers in it, her next one within combo_gap 0.4 s after it. Task
##   78.7 (the lead): her window only at her wave's end, `boss/combo_window` 3 s (was «Выпад»'s own 1.2 s) - her
##   waves pinned to one combo here (`boss/wave_*_1`), so a series ended in «Выпад» ends her wave;
## - the cleaner: the hero standing mid-room through her general cleanings - each one 4 runs at most (the first
##   counted), each run again after a slip its own windup 0.5 s with a red strip, after the 4th she stands
##   stunned 2 s.
## The code by name: Boss signals window_opened(attack, seconds), slipped, crashed; attack, state (State.WINDUP,
## LUNGE, CHARGE, RECOVERY), windup_left(), is_stunned(), telegraph (a top-level MeshInstance3D).
extends "res://tests/qa/qa_base.gd"

const AT_HER := {
	&"run/structure": 1.0, &"run/start_at_boss": 1.0, &"wave/spawn_telegraph": 0.0,
	&"player/max_hp": 100000.0, &"psychosis/bonus_max": 0.0, &"env/count_max": 0.0, &"boss/switch_sec_1": 1000.0,
	&"boss/wave_min_1": 1.0, &"boss/wave_max_1": 1.0, &"boss/wave_single_1": 1.0,
}
## §8яц.6: «Выпад».
const NEAR := 4.0
const LUNGE_LEN := 7.0
const LUNGE_WINDUP := 0.5
const LUNGE_WIDTH := 1.2
const LUNGE_DAMAGE := 12.0
## Task 78.7: her wave's window (was «Выпад»'s own `boss/cook/lunge_open` 1.2 s).
const LUNGE_OPEN := 3.0
const COMBO_GAP := 0.4
const LUNGE_TAG := &"lunge"
## §8яц.7: the cleaner's runs.
const TURNS := 4
const TURN_WINDUP := 0.5
const CHARGE_STUN := 2.0
## The hero keeps this far off her for «Выпад».
const OFF := 5.5

var _windows: Array = []


func _on_window(attack: StringName, seconds: float) -> void:
	_windows.append([clock.now, attack, seconds])


## Her room; she in, the cook, hunting him.
func _to_her(run_seed: int) -> Enemy:
	await start_main(run_seed, AT_HER)
	no_hit_stop()
	var boss: Enemy = null
	var until := clock.now + 6.0
	while boss == null and clock.now < until:
		await physics_frames(1)
		for enemy in waves.get_enemies():
			if is_instance_valid(enemy) and enemy.has_signal(&"persona_changed") and (enemy as Enemy).is_active():
				boss = enemy
	if boss != null:
		_windows = []
		boss.connect(&"window_opened", _on_window)
	return boss


func _state(boss: Enemy, name: String) -> int:
	return int((boss.get_script().get_script_constant_map().get("State", {}) as Dictionary).get(name, -99))


## The hero OFF m from her, along whichever of ±X has more floor.
func _off_her(boss: Enemy) -> void:
	var side := Vector3.RIGHT if boss.global_position.x < 0.0 else Vector3.LEFT
	place_player(flat(boss.global_position) + side * OFF)


func test_the_cook_s_lunge_a_red_strip_then_open_1_2_s_after_he_steps_aside() -> bool:
	var boss := await _to_her(59201)
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		await finish()
		return true
	var windup := _state(boss, "WINDUP")
	var lunge := _state(boss, "LUNGE")
	var lunges: Array[Dictionary] = []
	var current: Dictionary = {}
	var stepping := &""
	var walking := &""
	var opened: Dictionary = {}
	var windows_seen := 0
	var trace: Array[String] = []
	var last_state := -1
	var last_attack := &""
	_off_her(boss)
	var until := clock.now + 60.0
	while clock.now < until and opened.is_empty():
		await physics_frames(1)
		var state := int(boss.get(&"state"))
		var attack := StringName(boss.get(&"attack"))
		var distance := flat_distance(player.global_position, boss.global_position)
		if state == windup and (state != last_state or attack != last_attack):
			trace.append("%.2f %s %.1fm left%d" % [clock.now, attack, distance, int(boss.get(&"_combo_left"))])
		last_state = state
		last_attack = attack
		# Her window of another blow: the hero put OFF m off - her next «Под руку» begins with «Выпад».
		if _windows.size() > windows_seen:
			windows_seen = _windows.size()
			if not current.has("windup"):
				_off_her(boss)
		# Through her ladle he walks off (a move key away from her) to 5 m.
		if state == windup and attack == Boss.LADLE and distance < 5.0 and walking == &"":
			walking = move_action(flat(player.global_position) - flat(boss.global_position))
			hold(walking)
		if walking != &"" and (distance >= 5.0 or attack != Boss.LADLE):
			release(walking)
			walking = &""
		if state == windup and attack == Boss.LUNGE:
			if current.is_empty():
				current = {"from": clock.now, "red": true, "frames": 0, "hits": player_hits.size(), "distance": distance}
			current["frames"] = int(current["frames"]) + 1
			var tele := boss.get(&"telegraph") as MeshInstance3D
			# Its first frame aside (the strip drawn in her tick after her state's change).
			if int(current["frames"]) > 1:
				current["red"] = bool(current["red"]) and tele != null and tele.visible
			if tele != null and tele.mesh != null and stepping == &"" and int(current["frames"]) > 1:
				current["box"] = tele.mesh.get_aabb()
				current["aim"] = flat(player.global_position) - flat(boss.global_position)
			# At its end he steps aside: a move key across her aim.
			if float(boss.call(&"windup_left")) <= 0.12 and stepping == &"":
				var aim: Vector3 = (flat(player.global_position) - flat(boss.global_position)).normalized()
				var across := aim.cross(Vector3.UP)
				stepping = move_action(across if player.global_position.dot(across) < 0.0 else -across)
				hold(stepping)
		elif state == lunge and not current.is_empty():
			current["windup"] = float(current.get("windup", clock.now - float(current["from"])))
		elif not current.is_empty() and state != lunge and current.has("windup"):
			if stepping != &"":
				release(stepping)
				stepping = &""
			await physics_frames(1)
			var hit := 0.0
			for n in range(int(current["hits"]), player_hits.size()):
				if player_hits[n].tag == LUNGE_TAG:
					hit += player_hits[n].amount
			current["hit"] = hit
			# Her window (the signal names the combo, «Под руку») opened as she landed: «Выпад» ended the series.
			current["window"] = not _windows.is_empty() and float(_windows[-1][0]) >= clock.now - 3.0 * TICK
			lunges.append(current)
			if bool(current["window"]) and hit == 0.0:
				opened = await _in_her_window(boss, float(_windows[-1][0]), float(_windows[-1][2]), windup)
			current = {}
	release_all()
	print("NOTE §8яц.6 her windups: %s; windows %s" % [trace, _windows.map(func(w: Array) -> String: return "%.2f %s %.1f" % [float(w[0]), w[1], float(w[2])])])
	_check_lunges(lunges, opened)
	await finish()
	return true


## Her lunges seen ({windup, red, box, aim, hit, window}) and her window after the one that missed ({} without).
func _check_lunges(lunges: Array[Dictionary], opened: Dictionary) -> void:
	check(lunges.size() >= 2, "control: her lunges seen: %d" % lunges.size())
	check(lunges.any(func(row: Dictionary) -> bool: return not bool(row["window"])), "§8яц.6 «Под руку» at 4-7 m begins with «Выпад» (no window after it): %s" % [_brief(lunges)])
	for row in lunges:
		check(bool(row["red"]), "§8яц.6 the strip all through its windup: %s" % [_brief([row])])
		check_near(float(row.get("windup", 0.0)), LUNGE_WINDUP, "§8яц.6 its windup 0.5 s", 3.0 * TICK)
		if row.has("box"):
			# A strip L long and W wide at angle a to X has a box of L|cos a| + W|sin a| by L|sin a| + W|cos a|.
			var box: AABB = row["box"]
			var aim: Vector3 = (row["aim"] as Vector3).normalized()
			var c := absf(aim.x)
			var s := absf(aim.z)
			if absf(c * c - s * s) > 0.3:
				var width := (box.size.z * c - box.size.x * s) / (c * c - s * s)
				var length := (box.size.x * c - box.size.z * s) / (c * c - s * s)
				check_near(width, LUNGE_WIDTH, "§8яц.6 the strip 1.2 m wide", 0.1)
				check(length <= LUNGE_LEN + 0.1 and length >= float(row["distance"]) - 1.5, "§8яц.6 the strip from her to him (%.1f m off), no longer than 7 m: %.2f m" % [float(row["distance"]), length])
	check(not opened.is_empty(), "control: a series ended in «Выпад» that missed him, her window after it")
	if not opened.is_empty():
		check_near(float(opened["seconds"]), LUNGE_OPEN, "78.7 open combo_window 3 s after «Выпад» ending her wave (her window)", 0.01)
		check(not bool(opened["stunned"]), "§8яц.6 open, not stunned")
		check(float(opened["landed"]) > 0.0, "§8яц.6 in it his punch lands: %.1f" % float(opened["landed"]))
		check(float(opened["first_windup"]) >= LUNGE_OPEN - 2.0 * TICK, "§8яц.6 no windup of hers in the window: the next %.2f s after it opened" % float(opened["first_windup"]))
		check(float(opened["first_windup"]) <= LUNGE_OPEN + COMBO_GAP + 3.0 * TICK, "§8яц.6 her next windup within combo_gap 0.4 s of its end: %.2f s after it opened" % float(opened["first_windup"]))


## In her window after «Выпад» (opened at `at`, `seconds` long): he walks up on a move key, aims and punches.
## {seconds, stunned, landed (his damage on her in it), first_windup (s from `at` to her next windup)}.
func _in_her_window(boss: Enemy, at: float, seconds: float, windup: int) -> Dictionary:
	var out := {"seconds": seconds, "stunned": bool(boss.call(&"is_stunned")), "landed": 0.0, "first_windup": INF}
	var hits_from := enemy_hits.size()
	var key := move_action(flat(boss.global_position) - flat(player.global_position))
	hold(key)
	var punched := false
	while clock.now < at + seconds + COMBO_GAP + 0.3:
		await physics_frames(1)
		if not punched and flat_distance(player.global_position, boss.global_position) <= 2.0:
			release(key)
			aim_at(boss.global_position)
			await tap(&"punch")
			punched = true
		if clock.now > at + 0.4 and not punched:
			release(key)
			aim_at(boss.global_position)
			await tap(&"punch")
			punched = true
		if int(boss.get(&"state")) == windup and is_inf(float(out["first_windup"])):
			out["first_windup"] = clock.now - at
			break
	release(key)
	for hit in hits_on(boss, hits_from):
		if float(hit["t"]) <= at + seconds:
			out["landed"] = float(out["landed"]) + float(hit["amount"])
	return out


static func _brief(rows: Array) -> Array:
	return rows.map(func(row: Dictionary) -> String: return "%.1f m, windup %.2f, hit %s, window %s" % [float(row.get("distance", -1.0)), float(row.get("windup", -1.0)), row.get("hit", "?"), row.get("window", "?")])


func test_the_cleaner_runs_4_times_at_most_then_stands_stunned_2_s() -> bool:
	var boss := await _to_her(59202)
	check(boss != null, "control: the Trio in her room")
	if boss == null:
		await finish()
		return true
	# The cleaner by the early switch at 75 % (the next in turn); boss/switch_sec_1 1000 keeps her.
	boss.hurtbox.take_hit(HitInfo.make(boss.health.hp - boss.health.max_hp * 0.74, HitInfo.KIND_MELEE, player))
	var until := clock.now + 4.0
	while clock.now < until and (boss.get(&"persona") != &"cleaner" or bool(boss.call(&"is_glitching"))):
		await physics_frames(1)
	check_eq(boss.get(&"persona"), &"cleaner", "control: the cleaner")
	var windup := _state(boss, "WINDUP")
	var charge := _state(boss, "CHARGE")
	var middle := flat(arena.global_position)
	place_player(middle)
	# Each cleaning: {runs, rewindups (s each), red, stun (s), crashed}.
	var cleanings: Array[Dictionary] = []
	var current: Dictionary = {}
	var was := int(boss.get(&"state"))
	var windup_from := -1.0
	var stun_from := -1.0
	var crashes := [0]
	boss.connect(&"crashed", func() -> void: crashes[0] += 1)
	until = clock.now + 100.0
	while clock.now < until and cleanings.size() < 5:
		await physics_frames(1)
		var state := int(boss.get(&"state"))
		var attack := StringName(boss.get(&"attack"))
		if state == windup and was != windup:
			windup_from = clock.now
		if state == charge and was != charge:
			if current.is_empty():
				current = {"runs": 0, "rewindups": [], "red": true, "stun": -1.0, "crashes": crashes[0]}
			elif was == windup:
				(current["rewindups"] as Array).append(clock.now - windup_from)
			current["runs"] = int(current["runs"]) + 1
		# Each windup of a run after its first frame (the strip drawn in her tick after her state's change).
		if not current.is_empty() and state == windup and was == windup and attack == Boss.CHARGE:
			var tele := boss.get(&"telegraph") as MeshInstance3D
			current["red"] = bool(current["red"]) and tele != null and tele.visible
		if not current.is_empty() and stun_from < 0.0 and bool(boss.call(&"is_stunned")):
			stun_from = clock.now
		if stun_from >= 0.0 and not bool(boss.call(&"is_stunned")):
			current["stun"] = clock.now - stun_from
			current["crashes"] = crashes[0] - int(current["crashes"])
			cleanings.append(current)
			current = {}
			stun_from = -1.0
			place_player(middle)
		# The hero stands mid-room between her cleanings (her other blows push him).
		if current.is_empty() and state != windup and flat_distance(player.global_position, middle) > 3.0:
			place_player(middle)
		was = state
	check(not cleanings.is_empty(), "control: her cleanings seen: %d" % cleanings.size())
	check(cleanings.any(func(row: Dictionary) -> bool: return int(row["runs"]) >= 2), "control: a slipped run turned back: %s" % [cleanings])
	for row in cleanings:
		check(int(row["runs"]) <= TURNS, "§8яц.7 a cleaning 4 runs at most, the first counted: %s" % [row])
		for sec: float in row["rewindups"]:
			check_near(sec, TURN_WINDUP, "§8яц.7 her turn back its own windup 0.5 s", 3.0 * TICK)
		check(bool(row["red"]), "§8яц.7 a red strip in each windup of her runs: %s" % [row])
		check_near(float(row["stun"]), CHARGE_STUN, "§8яц.7 at a cleaning's end she stands stunned 2 s (the 4th run or a crash): %s" % [row], 3.0 * TICK)
		if int(row["crashes"]) == 0:
			check_eq(int(row["runs"]), TURNS, "§8яц.7 no crash: she ran 4 times and stood stunned: %s" % [row])
	print("NOTE §8яц.7 cleanings %s" % [cleanings])
	await finish()
	return true
