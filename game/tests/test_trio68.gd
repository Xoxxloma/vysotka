## Task 68.4 (the author 16.12: «уборщица медленная, плюс пар вокруг просто не позволяет
## подходить, но никак не мешает; разгоны тоже её медленные и предсказуемые»; «правь, как
## написал»), rules §7а.3-4: the cleaner's walk 0.6 of the hero's (68.4's 0.8 back: no fight of
## hers walks since 44.3 - the lead); her sweep quicker, 0.75 / 0.6 s windup (was 0.9 / 0.7), 0.6 s
## after it (was 0.8); her runs 18 m/s
## (was 15), the first run's windup 0.7 / 0.6 s (was 0.9 / 0.7); mid-run she bends to the
## hero, 60°/s at most (`boss/cleaner/charge_steer`), while he is ahead of her and this run
## has not reached him; her wet zones («пар» - the zones round her after the sweep) burn 5
## every 0.5 s (was 6 every 1 s) and slow him to x0.45 (was x0.6).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_trio68"
const FRAME := 1.0 / 60.0
const STEER := 60.0
const WET_DAMAGE := 4.0  # Task 85.3: was 5
const WET_EVERY := 0.5
const WET_SLOW := 0.45

var _arena: Arena
var _player: Player
## The hero's hits: [seconds since the test began, HitInfo].
var _hits: Array[Array] = []
var _clock: float = 0.0


func _begin(at: Vector3, hero: Vector3, knobs: Dictionary = {}) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	for knob: StringName in knobs:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, float(knobs[knob]))
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(30.0, 24.0)
	layout.player_spawn = Vector2(hero.x, hero.z)
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = hero
	add_node(_player)
	_hits = []
	_clock = 0.0
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _hits.append([_clock, hit]))
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = at
	add_node(boss)
	await physics_frames(2)
	boss.own_moves = false
	boss.become(Boss.CLEANER)
	return boss


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _player != null and is_instance_valid(_player):
		for group: StringName in [Groups.ENEMIES, WaterPuddle.GROUP, BossChunk.GROUP]:
			for node in _player.get_tree().get_nodes_in_group(group):
				if node is not Boss:
					node.queue_free()
	super()


func _end(boss: Boss) -> void:
	for node: Node in [boss, _arena, _player]:
		if is_instance_valid(node):
			node.queue_free()
	await physics_frames(2)


## One frame on, the hero healed and held at `hero` (none: where he is).
func _frame(hero: Variant = null) -> void:
	if hero is Vector3:
		_player.global_position = hero
		_player.velocity = Vector3.ZERO
	await physics_frames(1)
	_clock += FRAME
	_player.health.heal(1000.0)


## Her run begun (its windup over), the hero held at `hero` meanwhile.
func _run_begun(boss: Boss, hero: Vector3) -> bool:
	boss.perform(Boss.CHARGE)
	var waited := 0.0
	while boss.state != Boss.State.CHARGE and waited < 2.0:
		await _frame(hero)
		waited += FRAME
	return boss.state == Boss.State.CHARGE


## Her way each frame of the run, the hero put by `place` (a Callable of her position) each frame.
func _ways(boss: Boss, place: Callable) -> Array[Vector3]:
	var ways: Array[Vector3] = [boss._aim]
	var waited := 0.0
	while boss.state == Boss.State.CHARGE and waited < 3.0:
		var hero: Variant = place.call(Enemy.flat(boss.global_position))
		await _frame(hero)
		waited += FRAME
		if boss.state == Boss.State.CHARGE:
			ways.append(boss._aim)
	return ways


static func _turn(from: Vector3, to: Vector3) -> float:
	return rad_to_deg(from.signed_angle_to(to, Vector3.UP))


func _wet_hits() -> Array:
	return _hits.filter(func(row: Array) -> bool: return (row[1] as HitInfo).tag == Boss.WET_TAG)


func test_the_knobs_of_the_task() -> bool:
	var boss := await _begin(Vector3.ZERO, Vector3(0.0, 0.0, 6.0))
	var want := {
		&"boss/cleaner/speed": 0.6, &"boss/cleaner/charge_speed": 18.0, &"boss/cleaner/charge_windup": 0.7,
		&"boss/cleaner/charge_windup_late": 0.6, &"boss/cleaner/charge_steer": STEER,
		&"boss/cleaner/wet_damage": WET_DAMAGE, &"boss/cleaner/wet_every": WET_EVERY, &"boss/cleaner/wet_slow": WET_SLOW,
		&"boss/cleaner/sweep_windup": 0.75, &"boss/cleaner/sweep_windup_late": 0.6, &"boss/cleaner/sweep_recover": 0.6,
		# As they were (68.4 names only the run's speed and windup).
		&"boss/cleaner/turn_windup": 0.5, &"boss/cleaner/charge_rewindup": 0.35, &"boss/cleaner/charge_reach": 8.0,
	}
	for key: StringName in want:
		check_near(boss.tune(key), float(want[key]), "68.4 `%s`" % key)
	return true


## 68.4 (the lead): her sweep winds up 0.75 s in phase 1, 0.6 in phase 2, and the window
## after it (a single sweep's) is 0.6 s.
func test_her_sweep_quicker() -> bool:
	for phase: int in [1, 2]:
		var boss := await _begin(Vector3.ZERO, Vector3(0.0, 0.0, 6.0))
		boss.phase = phase
		var windows: Array[Array] = []
		boss.window_opened.connect(func(blow: StringName, seconds: float) -> void: windows.append([blow, seconds]))
		# A sweep alone, no combo of hers begun before (§8яц: inside one no pause after it).
		boss.combos.cut(boss)
		boss.perform(Boss.MOP)
		check_near(boss.windup_left(), [0.75, 0.6][phase - 1], "68.4 phase %d: her sweep winds up %.2f s" % [phase, [0.75, 0.6][phase - 1]], 0.02)
		var waited := 0.0
		while windows.is_empty() and waited < 2.0:
			await _frame()
			waited += FRAME
		check(not windows.is_empty() and windows[0][0] == Boss.MOP, "control: the sweep's window opened: %s" % [windows])
		if not windows.is_empty():
			check_near(float(windows[0][1]), 0.6, "68.4 phase %d: the window after her sweep 0.6 s (was 0.8)" % phase, 0.02)
		await _end(boss)
	return true


## The first run winds up 0.7 s in phase 1, 0.6 in phase 2, and runs at 18 m/s.
func test_her_run_quicker() -> bool:
	for phase: int in [1, 2]:
		var boss := await _begin(Vector3(-10.0, 0.0, 0.0), Vector3(10.0, 0.0, 0.0))
		boss.phase = phase
		boss.perform(Boss.CHARGE)
		check_near(boss.windup_left(), [0.7, 0.6][phase - 1], "68.4 phase %d: her run winds up %.1f s" % [phase, [0.7, 0.6][phase - 1]], 0.02)
		var waited := 0.0
		while boss.state != Boss.State.CHARGE and waited < 2.0:
			await _frame()
			waited += FRAME
		await _frame()
		await _frame()
		check_near(Enemy.flat(boss.velocity).length(), 18.0, "68.4 phase %d: 18 m/s" % phase, 0.3)
		await _end(boss)
	return true


## He steps aside as she starts: she bends to him, no faster than 60°/s, and her
## body follows her way.
func test_she_bends_her_run_to_him() -> bool:
	var boss := await _begin(Vector3(-10.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0))
	check(await _run_begun(boss, Vector3(6.0, 0.0, 0.0)), "control: her run")
	var aside := Vector3(6.0, 0.0, 4.0)
	var ways := await _ways(boss, func(_her: Vector3) -> Variant: return aside)
	check(ways.size() > 10, "control: a run of %d frames" % ways.size())
	var most := 0.0
	for i in range(1, ways.size()):
		most = maxf(most, absf(_turn(ways[i - 1], ways[i])))
	check(most <= STEER * FRAME * 1.05, "68.4 no faster than 60°/s: %.2f° a frame" % most)
	var total := _turn(ways[0], ways[-1])
	check(ways[-1].z > 0.05 and absf(total) >= 10.0, "68.4 she bent towards him: %.1f° (%s)" % [total, ways[-1]])
	check(absf(total) <= STEER * FRAME * float(ways.size()) + 0.5, "68.4 within 60°/s over the run: %.1f°" % total)
	return true


## The knob at 0: the run straight, as before 68.4.
func test_no_bend_at_0() -> bool:
	var boss := await _begin(Vector3(-10.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0), {&"boss/cleaner/charge_steer": 0.0})
	check(await _run_begun(boss, Vector3(6.0, 0.0, 0.0)), "control: her run")
	var ways := await _ways(boss, func(_her: Vector3) -> Variant: return Vector3(6.0, 0.0, 4.0))
	check_near(_turn(ways[0], ways[-1]), 0.0, "charge_steer 0: straight", 0.1)
	return true


## He is behind her (she passed him): she runs on straight.
func test_no_bend_to_him_behind() -> bool:
	var boss := await _begin(Vector3(-10.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0))
	check(await _run_begun(boss, Vector3(6.0, 0.0, 0.0)), "control: her run")
	var ways := await _ways(boss, func(her: Vector3) -> Variant: return her + Vector3(-2.5, 0.0, 2.0))
	check(ways.size() > 10, "control: a run of %d frames" % ways.size())
	check_near(_turn(ways[0], ways[-1]), 0.0, "68.4 him behind her: straight on", 0.1)
	return true


## Her run reached him (her blow): she bends to him no more, though he is ahead again.
func test_no_bend_once_she_reached_him() -> bool:
	var boss := await _begin(Vector3(-10.0, 0.0, 0.0), Vector3(-5.0, 0.0, 0.0))
	check(await _run_begun(boss, Vector3(-5.0, 0.0, 0.0)), "control: her run")
	var struck := [-1]
	var ways := await _ways(boss, func(her: Vector3) -> Variant:
		var hit := _hits.any(func(row: Array) -> bool: return (row[1] as HitInfo).tag == Boss.CHARGE_TAG)
		if not hit:
			return null
		if struck[0] is int:
			struck[0] = boss._aim
		return her + Vector3(3.0, 0.0, 2.5))
	check(struck[0] is Vector3, "control: her run struck him")
	if struck[0] is Vector3:
		check_near(_turn(struck[0], ways[-1]), 0.0, "68.4 after her blow: straight on", 0.1)
	return true


## A wet zone round her after the sweep: 5 on stepping in, then 5 every 0.5 s; x0.45.
func test_her_wet_zones_burn_and_slow() -> bool:
	var boss := await _begin(Vector3.ZERO, Vector3(0.0, 0.0, 10.0))
	boss.perform(Boss.MOP)
	var waited := 0.0
	var wet: Array = []
	while wet.is_empty() and waited < 2.0:
		await _frame(Vector3(0.0, 0.0, 10.0))
		waited += FRAME
		wet = WaterPuddle.all(boss).filter(func(puddle: WaterPuddle) -> bool: return puddle.is_wet())
	check(not wet.is_empty(), "control: her sweep left wet zones")
	check(_hits.is_empty(), "control: the sweep and her zones missed him 10 m off")
	if wet.is_empty():
		return true
	var zone: WaterPuddle = wet[0]
	var from := _clock
	var slowest := 1.0
	while _clock - from < 1.6:
		await _frame(zone.centre)
		slowest = minf(slowest, _player.speed_scale)
	var burns := _wet_hits().filter(func(row: Array) -> bool: return float(row[0]) >= from - 0.001)
	check_eq(burns.size(), 4, "68.4 1.6 s in it: on stepping in and every 0.5 s - 4 burns")
	for i in burns.size():
		check_near((burns[i][1] as HitInfo).amount, WET_DAMAGE, "68.4 each 5", 0.01)
		if i == 0:
			check(float(burns[i][0]) - from <= 2.0 * FRAME, "68.4 the first on stepping in: %.3f s" % (float(burns[i][0]) - from))
		else:
			check_near(float(burns[i][0]) - float(burns[i - 1][0]), WET_EVERY, "68.4 every 0.5 s", 1.5 * FRAME)
	check_near(slowest, WET_SLOW, "68.4 he walks x0.45 in it", 0.01)
	return true
