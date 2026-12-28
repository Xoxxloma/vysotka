## Rules §7а.12, §8яц.6: the Triple-Faced's combos - blows in order, no pause over `boss/combo_gap`, one window at the end,
## no walk or single blow between combos; a combo begins where she stands; her change cuts a combo off;
## the boiling water thrown along the hero's way; «round» throws no keys with 4 of her creeps out.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_boss_combos44"
const AT := Vector3(0.0, 0.0, 2.0)
const FRAME := 1.0 / 60.0

var _arena: Arena
var _player: Player


func _begin() -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	# Her turn long enough for a few combos (the change by its timer elsewhere).
	Tuning.add_modifier(SOURCE, &"boss/switch_sec_1", Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"boss/switch_sec_2", Tuning.Op.SET, 1000.0)
	# A wave of one combo, its window at its end.
	for phase in [1, 2, 3]:
		Tuning.add_modifier(SOURCE, StringName("boss/wave_min_%d" % phase), Tuning.Op.SET, 1.0)
		Tuning.add_modifier(SOURCE, StringName("boss/wave_max_%d" % phase), Tuning.Op.SET, 1.0)
		Tuning.add_modifier(SOURCE, StringName("boss/wave_single_%d" % phase), Tuning.Op.SET, 1.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [RoomLayout.ENTRY_DOOR, RoomLayout.ENTRY_DOOR] as Array[StringName]
	layout.hatches = [Rect2(-1.0, -9.0, 2.0, 1.2)] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = Vector3(0.0, 0.0, 6.0)
	add_node(_player)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = AT
	add_node(boss)
	return boss


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _player != null and is_instance_valid(_player):
		for group: StringName in [Groups.ENEMIES, WaterPuddle.GROUP, BossKeysThrow.GROUP, BossKnife.KNIFE_GROUP, FallingChunk.GROUP, Boss.BOILING.DROP_GROUP]:
			for node in _player.get_tree().get_nodes_in_group(group):
				if node is not Boss:
					node.queue_free()
	super()


## Her moves over `seconds`, the hero held `away` m before her (from her start):
## windups [{t, attack, combo, gap (from her last blow's end)}], windows [{t,
## attack, seconds}].
func _watch(boss: Boss, seconds: float, away: float) -> Dictionary:
	var out := {"windups": [], "windows": []}
	var t := [0.0]
	var on_window := func(attack: StringName, open: float) -> void:
		(out["windows"] as Array).append({"t": t[0], "attack": attack, "seconds": open})
	boss.window_opened.connect(on_window)
	var hero := Flat.of(boss.global_position) + Vector3(0.0, 0.0, away)
	var last_left := 0.0
	var free_since := 0.0
	while t[0] < seconds:
		await physics_frames(1)
		t[0] += FRAME
		_player.global_position = hero
		_player.health.heal(1000.0)
		var left := boss.windup_left()
		if left > last_left + 0.01:
			(out["windups"] as Array).append({"t": t[0], "attack": boss.attack, "combo": boss.combos.combo.get("name", &""), "gap": t[0] - free_since})
		last_left = left
		if boss.state == Boss.State.WINDUP or boss.state == Boss.State.CHARGE or boss.state == Boss.State.LUNGE:
			free_since = t[0]
	boss.window_opened.disconnect(on_window)
	return out


## `boss` to begin `combo` of hers (BossCombos.COMBOS) as her next move - set in
## her pause (between her moves), her pause cut short.
func _force(boss: Boss, persona: StringName, combo: StringName) -> void:
	boss.own_moves = false
	var waited := 0.0
	while waited < 8.0 and boss.state != Boss.State.RECOVERY and boss.state != Boss.State.IDLE:
		await physics_frames(1)
		waited += FRAME
		_player.health.heal(1000.0)
	boss.combos.cut(boss)
	for one: Dictionary in Boss.COMBO_RUN.COMBOS[persona]:
		if one["name"] == combo:
			boss.combos.combo = one
			boss.combos.step = 0
			boss.combos.last_name = combo
	boss.cut_state()
	boss.own_moves = true


## The first run of `combo` (up to its window) in `seen`: its windups.
func _first_run(seen: Dictionary, combo: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var until := float(_window_of(seen, combo).get("t", INF))
	for windup: Dictionary in seen["windups"]:
		if windup["combo"] == combo and float(windup["t"]) <= until:
			out.append(windup)
	return out


func _attacks(seen: Dictionary, combo: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for windup in _first_run(seen, combo):
		out.append(windup["attack"])
	return out


## Each windup of `combo` after its first no further than combo_gap from her last blow.
func _gaps(boss: Boss, seen: Dictionary, combo: StringName, gap_knob: StringName) -> void:
	var first := true
	for windup in _first_run(seen, combo):
		# The watch reads her state after each frame: her last windup frame and the
		# next one's add two frames to a pause, its float sum a third.
		if not first and windup["attack"] != Boss.SLAM and windup["attack"] != Boss.LADLE:
			check(float(windup["gap"]) <= boss.tune(gap_knob) + FRAME * 3.0, "§7а.12 %s: %s after a pause of %.2f s (combo_gap %.2f)" % [combo, windup["attack"], windup["gap"], boss.tune(gap_knob)])
		first = false


func _window_of(seen: Dictionary, combo: StringName) -> Dictionary:
	for window: Dictionary in seen["windows"]:
		if window["attack"] == combo:
			return window
	return {}


func test_the_cook_s_combos_in_order_one_window_then_the_next() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.COOK)
	# Near (within 4 m): «under_hand» - the boiling water, the ladle's series, the blow from above.
	var seen := await _watch(boss, 7.0, 2.5)
	var order := _attacks(seen, &"under_hand")
	check(not order.is_empty() and order[0] == Boss.BOIL, "§7а.12 «Под руку» begins with the boiling water: %s" % [order])
	check(order.count(Boss.LADLE) >= 3 and order.count(Boss.LADLE) <= 4 and order.back() == Boss.SLAM, "§7а.12 then the ladle's 3-4, the blow from above last: %s" % [order])
	_gaps(boss, seen, &"under_hand", &"boss/combo_gap")
	var window := _window_of(seen, &"under_hand")
	check_near(float(window.get("seconds", 0.0)), boss.tune(&"boss/combo_window"), "§7а.12 one window at its end: the ladle stuck combo_window (78.7: 3 s)", 0.001)
	check(seen["windows"].size() == 1, "§7а.12 no window inside it: %s" % [seen["windows"]])
	var row: Dictionary = boss.combos.tally.get("under_hand", {})
	check(int(row.get("started", 0)) >= 1 and int(row.get("finished", 0)) >= 1, "§7а.11 its record: started, ended in its window: %s" % [row])
	for windup: Dictionary in seen["windups"]:
		if float(windup["t"]) > float(window.get("t", INF)):
			check(float(windup["gap"]) <= boss.tune(&"boss/combo_window") + boss.tune(&"boss/combo_gap") + FRAME * 3.0, "§8яц.6 the next combo after the window, no walk: %.2f s" % windup["gap"])
			break
	# Far (§8яц.6: over 7 m): «serve» - the knives, the boiling water where he went (no second knives in phase 1).
	await _force(boss, Boss.COOK, &"serve")
	boss.global_position = AT
	seen = await _watch(boss, 3.5, 8.0)
	order = _attacks(seen, &"serve")
	check(order == ([Boss.KNIVES, Boss.BOIL] as Array[StringName]), "§7а.12 «Подача» in phase 1: knives, boiling water: %s" % [order])
	_gaps(boss, seen, &"serve", &"boss/combo_gap")
	check(not _window_of(seen, &"serve").is_empty(), "§7а.12 its window")
	return true


func test_the_cleaner_s_combos_in_order() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CLEANER)
	boss.combos.cut(boss)
	# Far: only «collapse_cleaning» fits - the collapse, then her run at him.
	var seen := await _watch(boss, 3.5, 8.0)
	var order := _attacks(seen, &"collapse_cleaning")
	check(order.size() >= 2 and order[0] == Boss.COLLAPSE and order[1] == Boss.CHARGE, "§7а.12 «Обвал и уборка»: the collapse, the charge: %s" % [order])
	_gaps(boss, seen, &"collapse_cleaning", &"boss/combo_gap")
	await _run_out(boss)
	await _force(boss, Boss.CLEANER, &"sweep_cleaning")
	boss.global_position = AT
	seen = await _watch(boss, 4.0, 2.0)
	order = _attacks(seen, &"sweep_cleaning")
	check(order.size() >= 2 and order[0] == Boss.MOP and order[1] == Boss.CHARGE, "§7а.12 «Мах и уборка»: the sweep, the charge: %s" % [order])
	_gaps(boss, seen, &"sweep_cleaning", &"boss/combo_gap")
	await _run_out(boss)
	# Phases 2-3: «flood» - the sweep, the collapse; combo_gap_late between.
	boss.phase = 2
	await _force(boss, Boss.CLEANER, &"flood")
	boss.global_position = AT
	seen = await _watch(boss, 3.5, 2.0)
	order = _attacks(seen, &"flood")
	check(order == ([Boss.MOP, Boss.COLLAPSE] as Array[StringName]), "§7а.12 «Потоп»: the sweep, the collapse: %s" % [order])
	_gaps(boss, seen, &"flood", &"boss/combo_gap_late")
	check_near(float(_window_of(seen, &"flood").get("seconds", 0.0)), boss.tune(&"boss/combo_window"), "§7а.12 its window combo_window (78.7: 3 s)", 0.001)
	return true


## §7а.12 «Потоп»: her wet zones close the way back while the chunks fall - they lie till the last of them is down.
func test_the_flood_s_zones_outlast_its_chunks() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CLEANER)
	for phase: int in [2, 3]:
		boss.hazards.dry()
		boss.phase = phase
		await _force(boss, Boss.CLEANER, &"flood")
		boss.global_position = AT
		var laid: Array[WaterPuddle] = []
		var fell := 0
		var waited := 0.0
		while waited < 5.0:
			await _hold(FRAME, AT + Vector3(0.0, 0.0, 2.0))
			waited += FRAME
			if laid.is_empty():
				laid = WaterPuddle.all(boss)
			var falling := tree.get_nodes_in_group(FallingChunk.GROUP).filter(func(chunk: Node) -> bool: return (chunk as FallingChunk).in_shadow())
			if falling.is_empty() and boss.hazards.falls().is_empty():
				continue
			fell += 1
			var lying := laid.filter(func(zone: WaterPuddle) -> bool: return WaterPuddle.all(boss).has(zone))
			check(not laid.is_empty() and lying.size() == laid.size(), "phase %d, %.2f s: the sweep's zones lie: %d of %d" % [phase, waited, lying.size(), laid.size()])
		check(fell > 30, "control: phase %d, the chunks fell: %d frames" % [phase, fell])
		await _run_out(boss)
	return true


## Her run out (a crash's stun or a slip's window), her pause over.
func _run_out(boss: Boss) -> void:
	var waited := 0.0
	while waited < 6.0 and (boss.state == Boss.State.CHARGE or boss.state == Boss.State.WINDUP or not boss.combos.combo.is_empty()):
		await physics_frames(1)
		waited += FRAME
		_player.health.heal(1000.0)


func test_the_concierge_s_round_and_no_keys_in_a_crowd() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CONCIERGE)
	await _force(boss, Boss.CONCIERGE, &"round")
	var seen := await _watch(boss, 6.0, 6.0)
	var order := _attacks(seen, &"round")
	check(order.size() >= 2 and order[0] == Boss.KEYS and order[1] == Boss.KEYS, "§7а.12 «Обход»: the keys, then the keys again: %s" % [order])
	check(order.size() < 3 or order[2] == Boss.WHISTLE, "§7а.12 then her whistle (the room has doors): %s" % [order])
	check(not _window_of(seen, &"round").is_empty(), "§7а.12 its window")
	# Four of her creeps out: no keys of hers, in a combo or alone.
	boss.own_moves = false
	boss.perform(Boss.WHISTLE)
	var waited := 0.0
	while waited < 3.0 and boss.tenants.my_creeps().size() < 4:
		await physics_frames(1)
		waited += FRAME
	check(boss.tenants.my_creeps().size() >= 4, "control: 4 of her creeps out")
	boss.tenants.keys_in(0.0)
	check(not boss.tenants.keys_may(false) and not boss.tenants.keys_may(true), "§7а.12 no keys with 4 of her creeps out")
	boss.own_moves = true
	seen = await _watch(boss, 3.0, 6.0)
	var keys := 0
	for windup: Dictionary in seen["windups"]:
		if windup["attack"] == Boss.KEYS and boss.tenants.my_creeps().size() >= 4:
			keys += 1
	check_eq(keys, 0, "§7а.12 «Обход» throws no keys with 4 of her creeps out")
	return true


func test_the_second_keys_turned_30_degrees_to_his_way() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CONCIERGE)
	_player.global_position = AT + Vector3(0.0, 0.0, 6.0)
	_player.velocity = Vector3(4.0, 0.0, 0.0)
	var way: Vector3 = boss.combos.second_keys(boss)
	var to := boss.direction_to_target()
	check_near(rad_to_deg(way.angle_to(to)), boss.tune(&"boss/concierge/keys_second_angle"), "§7а.12 the second keys 30° off the first's line", 0.5)
	check(way.x > to.x, "§7а.12 to the side he went (+X): %s" % way)
	return true


## No single blow of hers between combos in any phase - each blow begins within a combo.
func test_no_single_blow_in_any_phase() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.COOK)
	for phase in [1, 2]:
		boss.phase = phase
		# Out of her blow (a cut mid-series would leave its blow running with no combo).
		var waited := 0.0
		while waited < 6.0 and boss.state != Boss.State.RECOVERY and boss.state != Boss.State.IDLE:
			await _hold(FRAME, Flat.of(boss.global_position) + Vector3(0.0, 0.0, 2.5))
			waited += FRAME
		boss.combos.cut(boss)
		var seen := await _watch(boss, 8.0, 2.5)
		for windup: Dictionary in seen["windups"]:
			check(windup["combo"] != &"", "78.7 phase %d: no single blow: %s at %.1f s" % [phase, windup["attack"], windup["t"]])
	check(not Boss.COMBO_RUN.TUNING.has(&"boss/single_chance"), "78.7 boss/single_chance gone")
	return true


func test_her_change_cuts_the_combo_and_her_boiling_water() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.COOK)
	boss.own_moves = false
	for k in 3:
		boss.perform(Boss.BOIL)
		await _hold(boss.tune(&"boss/cook/boil_windup") + boss.tune(&"boss/cook/boil_warn") + 0.1, Vector3(-4.0 + 4.0 * k, 0.0, 6.0))
	var puddles := Boss.BOILING.puddles(boss)
	check(puddles.size() > 0 and puddles.size() <= roundi(boss.tune(&"boss/cook/boil_puddle_cap")), "§7а.12 no more than 8 of her puddles: %d" % puddles.size())
	await _hold(boss.tune(&"boss/cook/boil_puddle_sec") + 0.2, Vector3(0.0, 0.0, 6.0))
	check(Boss.BOILING.puddles(boss).is_empty(), "§7а.12 none of them after 6 s")
	await _force(boss, Boss.COOK, &"under_hand")
	await _hold(boss.tune(&"boss/cook/boil_windup") + boss.tune(&"boss/cook/boil_warn") + 0.1, Vector3(0.0, 0.0, 4.0))
	check(not Boss.BOILING.puddles(boss).is_empty(), "control: her puddles")
	boss.change_now(Boss.CLEANER)
	await physics_frames(2)
	check(boss.combos.combo.is_empty(), "§7а.12 her change cuts her combo off")
	check(Boss.BOILING.puddles(boss).is_empty(), "§7а.12 her boiling water gone at her change")
	return true


func test_the_boiling_water_under_him_and_along_his_way() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.COOK)
	boss.own_moves = false
	var hero := AT + Vector3(-3.0, 0.0, 5.0)
	_player.global_position = hero
	_player.velocity = Vector3(5.0, 0.0, 0.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var spots: Array[Vector3] = Boss.BOILING.spots(boss, rng)
	check(spots.size() >= 3 and spots.size() <= 4, "§7а.12 3-4 puddles: %d" % spots.size())
	if spots.is_empty():
		return true
	check(Flat.of(spots[0]).distance_to(Flat.of(hero)) < 0.01, "§7а.12 the first under him")
	for k in range(1, spots.size()):
		var along := Flat.of(spots[k]) - Flat.of(hero)
		check(along.x > 0.5 and absf(along.z) < 0.01, "§7а.12 the rest on his way (+X): %s" % along)
	_player.velocity = Vector3.ZERO
	spots = Boss.BOILING.spots(boss, rng)
	for k in range(1, spots.size()):
		check_near(Flat.of(spots[k]).distance_to(Flat.of(hero)), boss.tune(&"boss/cook/boil_ring"), "§7а.12 he stands: round him at 2.5 m", 0.01)
	return true


## `seconds` of the game with the hero held at `at`.
func _hold(seconds: float, at: Vector3) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += FRAME
		_player.global_position = at
		_player.health.heal(1000.0)


## §7а.12: her check may come at her first move after her change (her pause boss/recover) - her first combo
## the round or the check at random, her shield in phase 1.
func test_her_check_may_come_at_her_first_move() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CONCIERGE)
	boss.own_moves = false
	await _hold(boss.tune(&"boss/recover"), AT + Vector3(0.0, 0.0, 6.5))
	check(boss.tenants.check_may(), "§7а.12 her check may come at her first move (check_first %.1f)" % boss.tune(&"boss/concierge/check_first"))
	return true
