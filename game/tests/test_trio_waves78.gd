## Task 78.7 (rules §7а.13; the author on the Kadrovik's waves: «волнами атак», «1
## одинарная две двойные 1 одинарная 3 двойные - пауза»; on counts: «делай везде какой
## то ренж например 3-4-5 минимум но n*2 макс»): the Triple-Faced strikes in waves.
## No window between a wave's steps (combo_gap at most from one's last blow to the
## next's windup); one window at its end, `boss/combo_window` 3 s; a wave's steps from
## `boss/wave_min_<phase>` to `boss/wave_max_<phase>`, drawn by the seed, not the same on
## every seed; never two singles running; each face's doubles - a blow of her body and a
## throw at once - in her waves, and each double's throw comes with its blow.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_trio_waves78"
const FRAME := 1.0 / 60.0
const AT := Vector3(0.0, 0.0, 2.0)
const DOUBLES := preload("res://enemies/boss_doubles.gd")
const COMBOS := preload("res://enemies/boss_combos.gd")

var _arena: Arena
var _player: Player


func _begin() -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	# No change of persona while a test runs.
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(0.0, 6.0)
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [EntryPoint.KIND_DOOR, EntryPoint.KIND_DOOR] as Array[StringName]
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
		for group: StringName in [Groups.ENEMIES, WaterPuddle.GROUP, BossKeysThrow.GROUP, BossKnife.KNIFE_GROUP, BossChunk.GROUP, Boss.BOILING.DROP_GROUP]:
			for node in _player.get_tree().get_nodes_in_group(group):
				if node is not Boss:
					node.queue_free()
	super()


## `seconds` of the game, the hero held `away` m off her (+Z) and healed.
func _hold(boss: Boss, seconds: float, away: float) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += FRAME
		_player.global_position = Enemy.flat(boss.global_position) + Vector3(0.0, 0.0, away)
		_player.health.heal(1000.0)


## Her fight over `seconds`, the hero `away` m off her: each pause between her blows -
## {"sec", "window" (a window opened in it), "wave_left" (steps still to come as it
## began)}; each window - {"attack", "seconds", "wave_left", "played"}.
func _watch(boss: Boss, seconds: float, away: float) -> Dictionary:
	var out := {"pauses": [], "windows": []}
	var opened := [false]
	var on_window := func(attack: StringName, open: float) -> void:
		opened[0] = true
		(out["windows"] as Array).append({"attack": attack, "seconds": open, "wave_left": boss.combos.wave.size(), "played": boss.combos.played.duplicate(), "plan": boss.combos.wave_plan.size()})
	boss.window_opened.connect(on_window)
	var t := 0.0
	var free_since := -1.0
	var left_at := 0
	# Her pause before her first blow (boss/recover after become) is no wave's.
	var begun := false
	while t < seconds:
		await physics_frames(1)
		t += FRAME
		_player.global_position = Enemy.flat(boss.global_position) + Vector3(0.0, 0.0, away)
		_player.health.heal(1000.0)
		var busy := boss.state == Boss.State.WINDUP or boss.state == Boss.State.CHARGE or boss.state == Boss.State.LUNGE
		if busy and free_since >= 0.0:
			(out["pauses"] as Array).append({"sec": t - free_since, "window": opened[0], "wave_left": left_at})
		if busy:
			begun = true
			free_since = -1.0
			opened[0] = false
		elif free_since < 0.0 and begun:
			free_since = t
			left_at = boss.combos.wave.size() + (0 if boss.combos.combo.is_empty() else 1)
	boss.window_opened.disconnect(on_window)
	return out


func test_the_knobs() -> bool:
	var want: Dictionary[StringName, float] = {
		&"boss/combo_window": 3.0, &"boss/wave_min_1": 3.0, &"boss/wave_max_1": 5.0, &"boss/wave_min_2": 4.0,
		&"boss/wave_max_2": 7.0, &"boss/wave_min_3": 4.0, &"boss/wave_max_3": 7.0, &"boss/wave_single_1": 1.0,
		&"boss/wave_single_2": 0.5, &"boss/wave_single_3": 0.35, &"boss/cleaner/collapse_behind": 2.0,
	}
	for knob: StringName in want:
		check_near(float(COMBOS.TUNING.get(knob, -1.0)), want[knob], "78.7 %s" % knob)
	check(not COMBOS.TUNING.has(&"boss/single_chance"), "78.7 no single blows between combos: boss/single_chance gone")
	for phase in [1, 2, 3]:
		var low := float(COMBOS.TUNING[StringName("boss/wave_min_%d" % phase)])
		check(float(COMBOS.TUNING[StringName("boss/wave_max_%d" % phase)]) > low, "78.4 phase %d: a range, not a count" % phase)
	return true


## A wave of 3 pinned (the cook, near): between its steps no pause longer than combo_gap
## and no window; at its end one window, combo_window long, all its steps played.
func test_no_window_inside_a_wave_one_at_its_end() -> bool:
	var boss := _begin()
	Tuning.add_modifier(SOURCE, &"boss/wave_min_1", Tuning.Op.SET, 3.0)
	Tuning.add_modifier(SOURCE, &"boss/wave_max_1", Tuning.Op.SET, 3.0)
	await physics_frames(2)
	boss.become(Boss.COOK)
	var seen := await _watch(boss, 24.0, 2.5)
	var windows: Array = seen["windows"]
	check(windows.size() >= 2, "control: two waves or more in 24 s: %d" % windows.size())
	for window: Dictionary in windows:
		check(int(window["wave_left"]) == 0 and int(window["plan"]) == 3 and (window["played"] as Array).size() == 3, "78.7 a window only at a wave's end, its 3 steps played: %s" % [window])
		check_near(float(window["seconds"]), boss.tune(&"boss/combo_window"), "78.7 the wave's window combo_window 3 s")
	var inside := 0
	for pause: Dictionary in seen["pauses"]:
		if bool(pause["window"]):
			continue
		inside += 1
		# Two frames of the watch over a pause (the state read after each), a third of float.
		check(float(pause["sec"]) <= boss.tune(&"boss/combo_gap") + FRAME * 3.0, "78.7 inside a wave no pause over combo_gap: %.2f s" % float(pause["sec"]))
	check(inside >= 4, "control: pauses inside her waves: %d" % inside)
	return true


## The wave's steps from the phase's min to its max, not one length on every seed; a
## single never after a single (as drawn, and as played).
func test_the_wave_s_length_by_the_seed_within_its_range_no_two_singles() -> bool:
	var boss := _begin()
	await physics_frames(2)
	for phase in [1, 2, 3]:
		boss.phase = phase
		var low := roundi(boss.tune(StringName("boss/wave_min_%d" % phase)))
		var high := roundi(boss.tune(StringName("boss/wave_max_%d" % phase)))
		var sizes: Dictionary[int, bool] = {}
		var doubles := 0
		for value in 40:
			boss.rng().seed = 7800 + value
			boss.combos._draw_wave(boss)
			var plan: Array[StringName] = boss.combos.wave_plan
			sizes[plan.size()] = true
			check(plan.size() >= low and plan.size() <= high, "78.4 phase %d: %d steps within %d-%d" % [phase, plan.size(), low, high])
			for k in range(1, plan.size()):
				check(not (plan[k] == COMBOS.SINGLE and plan[k - 1] == COMBOS.SINGLE), "78.7 phase %d: never two singles running: %s" % [phase, plan])
			doubles += plan.count(COMBOS.DOUBLE)
			check(plan.count(COMBOS.DOUBLE) >= 1, "78.7 a double in every wave: %s" % [plan])
		check(sizes.size() >= 2, "78.4 phase %d: not one length on every seed: %s" % [phase, sizes.keys()])
	boss.combos.cut(boss)
	boss.phase = 1
	# As played: the cook near, the waves of phase 1.
	boss.become(Boss.COOK)
	var played: Array = []
	var waited := 0.0
	while waited < 20.0:
		await _hold(boss, FRAME, 2.5)
		waited += FRAME
		if boss.combos.played.size() > 0 and (played.is_empty() or played.back() != boss.combos.played):
			played.append(boss.combos.played.duplicate())
	for steps: Array in played:
		for k in range(1, steps.size()):
			check(not (steps[k] == COMBOS.SINGLE and steps[k - 1] == COMBOS.SINGLE), "78.7 never two singles running as played: %s" % [steps])
	return true


## Each face's doubles come in her waves (phase 1, no change of persona).
func test_each_face_strikes_doubles_in_her_waves() -> bool:
	for face: StringName in [Boss.COOK, Boss.CLEANER, Boss.CONCIERGE]:
		var boss := _begin()
		# Her waves begin with a double (phase 3's way); the concierge's check (her shield
		# holds her till its wave is dead) not in these 20 s.
		Tuning.add_modifier(SOURCE, &"boss/wave_single_1", Tuning.Op.SET, 0.0)
		Tuning.add_modifier(SOURCE, &"boss/concierge/check_first", Tuning.Op.SET, 1000.0)
		await physics_frames(2)
		boss.become(face)
		boss.combos.cut(boss)
		await _hold(boss, 20.0, 3.0 if face != Boss.CONCIERGE else 6.0)
		var started := 0
		for one: Dictionary in DOUBLES.DOUBLES[face]:
			started += int(boss.combos.tally.get(String(one["name"]), {}).get("started", 0))
		check(started >= 1, "78.7 %s: her doubles in her waves (%d)" % [face, started])
		check(int(boss.combos.tally.get(COMBOS.WAVES, {}).get("doubles", 0)) >= 1, "78.7 %s: the waves' record counts them" % face)
		boss.queue_free()
		_player.queue_free()
		_arena.queue_free()
		await physics_frames(2)
	return true


## `boss` to begin the double `name` of her face as her next move (a wave of it alone).
func _force(boss: Boss, name: StringName, away: float) -> void:
	boss.own_moves = false
	var waited := 0.0
	while waited < 8.0 and boss.state != Boss.State.RECOVERY and boss.state != Boss.State.IDLE:
		await _hold(boss, FRAME, away)
		waited += FRAME
	boss.combos.cut(boss)
	# The concierge's keys and whistle due now (her pauses between them are not this test's).
	boss.set(&"_keys_wait", 0.0)
	boss.set(&"_whistle_wait", 0.0)
	for one: Dictionary in DOUBLES.DOUBLES[boss.persona]:
		if one["name"] == name:
			boss.combos.combo = one
			boss.combos.step = 0
			boss.combos.last_name = name
			boss.combos.doubles.begin(one)
	boss.set(&"_state_left", 0.0)
	boss.own_moves = true


## Frames till her windup of `blow` begins (6 s at most); true when it did.
func _till_windup(boss: Boss, blow: StringName, away: float) -> bool:
	var waited := 0.0
	while waited < 6.0:
		if boss.state == Boss.State.WINDUP and boss.attack == blow:
			return true
		await _hold(boss, FRAME, away)
		waited += FRAME
	return false


func test_the_cook_s_doubles_throw_with_the_blow() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.COOK)
	# «Ковш + ножи»: the knives' red lines over the blow from above, the knives as it lands.
	await _force(boss, &"ladle_knives", 2.5)
	check(await _till_windup(boss, Boss.SLAM, 2.5), "control: the blow from above")
	await _hold(boss, FRAME * 2.0, 2.5)
	var look := boss.get_node_or_null(^"TelegraphDouble") as Telegraph
	check(look != null and look.visible, "78.7 «ковш + ножи»: the knives' lines red over the windup")
	check(_player.get_tree().get_nodes_in_group(BossKnife.KNIFE_GROUP).is_empty(), "control: no knife before the blow")
	var waited := 0.0
	while waited < 2.0 and boss.state == Boss.State.WINDUP:
		await _hold(boss, FRAME, 2.5)
		waited += FRAME
	check(not _player.get_tree().get_nodes_in_group(BossKnife.KNIFE_GROUP).is_empty(), "78.7 the fan of knives with the blow from above")
	check(look == null or not look.visible, "78.7 their lines gone with the throw")
	await _hold(boss, 3.5, 2.5)
	# «Выпад + кипяток»: as its windup begins the boiling water each side of its strip and past him.
	boss.global_position = AT
	await _force(boss, &"lunge_boil", 5.0)
	check(await _till_windup(boss, Boss.LUNGE, 5.0), "control: «Выпад»")
	var drops: Array = _player.get_tree().get_nodes_in_group(Boss.BOILING.DROP_GROUP)
	check(drops.size() >= 2, "78.7 «выпад + кипяток»: thrown as its windup begins: %d" % drops.size())
	var hero := Enemy.flat(_player.global_position)
	var way := boss.direction_to_target()
	var sides := 0
	for drop: Node in drops:
		var off := Enemy.flat(drop.get(&"spot") as Vector3) - hero
		if absf(off.dot(way.cross(Vector3.UP))) > boss.tune(&"boss/cook/lunge_width") * 0.5:
			sides += 1
	check(sides >= 2, "78.7 to where he dodges: off her strip each side (%d)" % sides)
	return true


func test_the_cleaner_s_doubles_bring_the_collapse() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CLEANER)
	# «Швабра + обвал»: the collapse as the sweep's windup begins.
	await _force(boss, &"mop_collapse", 2.0)
	check(await _till_windup(boss, Boss.MOP, 2.0), "control: the sweep")
	check(not boss._falls.is_empty(), "78.7 «швабра + обвал»: the collapse with the sweep")
	await _hold(boss, 4.0, 2.0)
	# «Разгон + обвал за спиной»: the aimed chunks behind him on her line.
	boss.global_position = AT
	await _force(boss, &"charge_collapse", 3.0)
	check(await _till_windup(boss, Boss.CHARGE, 3.0), "control: her run")
	check(not boss._falls.is_empty(), "78.7 «разгон + обвал»: the collapse with her run")
	var hero := Enemy.flat(_player.global_position)
	var way := boss.direction_to_target()
	var behind := 0
	var spots: Array[Vector3] = []
	for fall: Dictionary in boss._falls:
		if not bool(fall["aimed"]):
			spots.append(fall["at"])
	# The first may have begun to fall already: its chunk.
	for chunk: Node in _player.get_tree().get_nodes_in_group(BossChunk.GROUP):
		spots.append(Enemy.flat((chunk as BossChunk).at))
	for at in spots:
		if at != Vector3.ZERO and (at - hero).dot(way) > 1.0 and absf((at - hero).dot(way.cross(Vector3.UP))) < 4.0:
			behind += 1
	check(behind >= roundi(boss.tune(&"boss/cleaner/collapse_aimed")), "78.7 «обвал за спиной»: its aimed chunks behind him (%d)" % behind)
	return true


func test_the_concierge_s_doubles_throw_with_the_keys() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CONCIERGE)
	await _hold(boss, boss.tune(&"boss/recover") + FRAME, 6.0)
	# «Две связки крест-накрест»: two bunches at once, keys_second_angle apart.
	await _force(boss, &"keys_cross", 6.0)
	check(await _till_windup(boss, Boss.KEYS, 6.0), "control: her keys")
	var windows: Array = []
	boss.window_opened.connect(func(attack: StringName, open: float) -> void: windows.append([attack, open]))
	var waited := 0.0
	while waited < 2.0 and boss.state == Boss.State.WINDUP:
		await _hold(boss, FRAME, 6.0)
		waited += FRAME
	# A wave of it alone: its window at once, and she is seen shaken in it (the shock clip).
	check(windows.size() == 1 and windows[0][0] == &"keys_cross" and is_equal_approx(float(windows[0][1]), boss.tune(&"boss/combo_window")), "78.7 the wave's window as it ends: %s" % [windows])
	if boss.look != null and boss.look.has_model():
		check_eq(String(boss.look.animation_player.current_animation), Boss.CLIP_SHOCK, "78.7 the window reads: her shock clip")
	var thrown: Array = _player.get_tree().get_nodes_in_group(BossKeysThrow.GROUP)
	check(thrown.size() == 2, "78.7 «крест-накрест»: two bunches at once: %d" % thrown.size())
	if thrown.size() == 2:
		var apart := rad_to_deg((thrown[0] as BossKeysThrow).aim.angle_to((thrown[1] as BossKeysThrow).aim))
		check_near(apart, boss.tune(&"boss/concierge/keys_second_angle"), "78.7 keys_second_angle apart", 1.0)
	while not _player.get_tree().get_nodes_in_group(BossKeysThrow.GROUP).is_empty():
		await _hold(boss, FRAME, 6.0)
	# «Ключи + свисток»: her creeps come as the keys fly.
	await _force(boss, &"keys_whistle", 6.0)
	check(await _till_windup(boss, Boss.KEYS, 6.0), "control: her keys")
	var before: int = boss.call(&"_my_creeps").size()
	waited = 0.0
	while waited < 2.0 and boss.state == Boss.State.WINDUP:
		await _hold(boss, FRAME, 6.0)
		waited += FRAME
	await _hold(boss, FRAME * 2.0, 6.0)
	check(not _player.get_tree().get_nodes_in_group(BossKeysThrow.GROUP).is_empty(), "78.7 «ключи + свисток»: the keys fly")
	check(boss.call(&"_my_creeps").size() > before, "78.7 and her creeps come with them")
	return true


## Her crowd out (keys_crowd of her creeps): no double of hers may come after a single -
## her wave ends there, its window then (she does not stand with a wave owed).
func test_the_concierge_s_wave_ends_short_in_her_crowd() -> bool:
	var boss := _begin()
	await physics_frames(2)
	boss.become(Boss.CONCIERGE)
	boss.own_moves = false
	boss.perform(Boss.WHISTLE)
	var waited := 0.0
	while waited < 3.0 and boss.call(&"_my_creeps").size() < roundi(boss.tune(&"boss/concierge/keys_crowd")):
		await _hold(boss, FRAME, 6.0)
		waited += FRAME
	check(not boss.keys_may(true), "control: her crowd out, no keys")
	await _hold(boss, 1.0, 6.0)
	boss.combos.cut(boss)
	boss.combos.wave.assign([COMBOS.DOUBLE, COMBOS.SINGLE])
	boss.combos.last_kind = COMBOS.SINGLE
	boss.combos.last_name = &"round"
	var windows: Array = []
	boss.window_opened.connect(func(attack: StringName, open: float) -> void: windows.append([attack, open]))
	var move: Dictionary = boss.combos.next(boss)
	check(not move.has("blow") and is_equal_approx(float(move.get("wait", 0.0)), boss.tune(&"boss/combo_window")), "78.7 no double after a single: her window now: %s" % [move])
	check(windows.size() == 1 and windows[0][0] == &"round", "78.7 the wave's window opened: %s" % [windows])
	check(boss.combos.wave.is_empty(), "78.7 her wave over")
	check_eq(int(boss.combos.tally.get(COMBOS.WAVES, {}).get("short", 0)), 1, "78.7 the record: a wave ended short")
	return true
