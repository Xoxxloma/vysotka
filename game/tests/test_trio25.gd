## Task 25, section 7 (rules §8яд, the author after the playtest: 73 of 102 damage
## from the cook): the cleaner's general cleaning runs no further than 8 m - short
## of a wall she slips to a stop and stands open 1 s, into a wall stunned 2 s as
## before, the double run of phases 2-3 kept; the cook's ladle series - each blow
## a step of 0.7 m on to the hero (turned to him between), the full windup of
## 0.3 s before the first only, the rest 0.2 s apart, never a step into him.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_trio25"

var _arena: Arena
var _player: Player
var _taken: Dictionary = {}


func _begin(at: Vector3, hero: Vector3) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	# No change of persona while a test runs.
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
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
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _taken[hit.tag] = float(_taken.get(hit.tag, 0.0)) + hit.amount)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = at
	add_node(boss)
	return boss


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)
	for group: StringName in [Enemy.GROUP, WaterPuddle.GROUP, BossKeysThrow.GROUP, BossKnife.KNIFE_GROUP, BossChunk.GROUP]:
		for node in _player.get_tree().get_nodes_in_group(group):
			if node is Boss or not (node.has_meta(Boss.TENANT_META) or group != Enemy.GROUP):
				continue
			node.queue_free()


## Her runs from `at` across the room: [the runs, the longest of them from its
## start (m), slips, crashes]; the hero held at `hero`.
func _charge(boss: Boss, hero: Vector3, seconds: float) -> Array:
	var slips := [0]
	var crashes := [0]
	boss.slipped.connect(func() -> void: slips[0] += 1)
	boss.crashed.connect(func() -> void: crashes[0] += 1)
	boss.perform(Boss.CHARGE)
	var runs := 0
	var longest := 0.0
	var from := Vector3.ZERO
	var charging := false
	var waited := 0.0
	while waited < seconds and slips[0] + crashes[0] == 0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = hero
		_player.health.heal(1000.0)
		var now := boss.state == Boss.State.CHARGE
		if now and not charging:
			runs += 1
			from = Enemy.flat(boss.global_position)
		if now or charging:
			longest = maxf(longest, Enemy.flat(boss.global_position).distance_to(from))
		charging = now
	return [runs, longest, slips[0], crashes[0]]


func test_the_cleaner_s_run_ends_at_8_m_in_a_slip_open_1_s() -> bool:
	# 22 m of floor before the east wall: the run ends short of it.
	var hero := Vector3(9.0, 0.0, 0.0)
	var boss := await _begin(Vector3(-10.0, 0.0, 0.0), hero)
	boss.become(Boss.CLEANER)
	var windows: Array = []
	boss.window_opened.connect(func(blow: StringName, seconds: float) -> void: windows.append([blow, seconds]))
	check_near(boss.tune(&"boss/cleaner/charge_reach"), 8.0, "§8яд.7 a run no further than 8 m")
	check_near(boss.tune(&"boss/cleaner/slip_open"), 1.0, "§8яд.7 open 1 s after a slip")
	boss._aim = Vector3(1.0, 0.0, 0.0)
	var line := Enemy.flat(boss.global_position).distance_to(boss._charge_end())
	check_near(line, 8.0, "§8яд.7 her run's line on the floor 8 m long", 0.05)
	var got: Array = await _charge(boss, hero, 4.0)
	check_eq(got[0], 1, "phase 1: one run")
	check(float(got[1]) <= 8.0 + 0.1 and float(got[1]) >= 8.0 - 0.3, "§8яд.7 her run 8 m, no further: %.2f" % float(got[1]))
	check_eq(got[2], 1, "§8яд.7 short of the wall: a slip")
	check_eq(got[3], 0, "no crash")
	check(boss.state == Boss.State.RECOVERY and absf(boss._state_left - boss.tune(&"boss/cleaner/slip_open")) < 0.1, "§8яд.7 open 1 s: %s, %.2f" % [boss.state, boss._state_left])
	check(not boss.is_stunned(), "§8яд.7 open, not stunned (a stun is the wall's)")
	check(windows.size() == 1 and windows[0][0] == Boss.CHARGE and is_equal_approx(float(windows[0][1]), boss.tune(&"boss/cleaner/slip_open")), "the window counted: %s" % [windows])
	_end()
	return true


func test_into_a_near_wall_she_still_crashes_stunned_2_s() -> bool:
	# 5 m to the east wall (x 12): she meets it before her 8 m.
	var hero := Vector3(10.5, 0.0, 0.0)
	var boss := await _begin(Vector3(6.0, 0.0, 0.0), hero)
	boss.become(Boss.CLEANER)
	var got: Array = await _charge(boss, hero, 4.0)
	check_eq(got[3], 1, "§8яд.7 a wall within the reach: a crash")
	check_eq(got[2], 0, "no slip")
	check(boss.state == Boss.State.RECOVERY and absf(boss._state_left - boss.tune(&"boss/cleaner/charge_stun")) < 0.2, "§7а.4 stunned 2 s, as before")
	check(boss.is_stunned(), "stunned")
	_end()
	return true


func test_phases_2_3_keep_the_double_run() -> bool:
	var hero := Vector3(9.0, 0.0, 0.0)
	var boss := await _begin(Vector3(-10.0, 0.0, 0.0), hero)
	boss.phase = 2
	boss.become(Boss.CLEANER)
	var slips := [0]
	var crashes := [0]
	boss.slipped.connect(func() -> void: slips[0] += 1)
	boss.crashed.connect(func() -> void: crashes[0] += 1)
	boss.perform(Boss.CHARGE)
	var runs := 0
	var charging := false
	var waited := 0.0
	while waited < 6.0 and slips[0] + crashes[0] == 0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = hero
		_player.health.heal(1000.0)
		var now := boss.state == Boss.State.CHARGE
		if now and not charging:
			runs += 1
		charging = now
	check_eq(runs, 2, "§8яд.7 phases 2-3: the double run kept, a slip between")
	_end()
	return true


## The ladle's series: [blows, its time from the first windup to the blow from
## above's, how far she went (m), her x at the end]; the hero held at `hero`, at
## `aside` after the first blow.
func _series(boss: Boss, hero: Vector3, aside: Vector3) -> Array:
	var from := Enemy.flat(boss.global_position)
	boss.perform(Boss.LADLE)
	var blows: int = boss._combo_left
	var waited := 0.0
	var first_done := false
	while waited < 3.0 and boss.attack != Boss.SLAM:
		await physics_frames(1)
		waited += 1.0 / 60.0
		if boss._combo_left < blows:
			first_done = true
		_player.global_position = aside if first_done else hero
		_player.health.heal(1000.0)
	var at := Enemy.flat(boss.global_position)
	return [blows, waited, at.distance_to(from), at.x]


func test_the_cook_s_ladle_steps_on_and_quickens() -> bool:
	var at := Vector3(0.0, 0.0, -4.0)
	var hero := Vector3(0.0, 0.0, 2.0)
	var boss := await _begin(at, hero)
	boss.become(Boss.COOK)
	check_near(boss.tune(&"boss/cook/ladle_windup"), 0.3, "§8яд.7 0.3 s before the first blow")
	check_near(boss.tune(&"boss/cook/ladle_between"), 0.2, "§8яд.7 0.2 s between the rest")
	check_near(boss.tune(&"boss/cook/ladle_step"), 0.7, "§8яд.7 a step of 0.7 m a blow")
	var got: Array = await _series(boss, hero, hero + Vector3(2.5, 0.0, 0.0))
	var blows := int(got[0])
	check(blows >= 3 and blows <= 4, "§7а.4 3-4 blows: %d" % blows)
	var expected := boss.tune(&"boss/cook/ladle_windup") + boss.tune(&"boss/cook/ladle_between") * (blows - 1)
	# A frame or two a blow for the strike itself between the windups.
	check(absf(float(got[1]) - expected) <= 0.05 + blows * 1.5 / 60.0, "§8яд.7 the series: 0.3 s, then 0.2 s a blow: %.2f s, not %.2f" % [float(got[1]), expected])
	check(absf(float(got[2]) - 0.7 * blows) <= 0.2, "§8яд.7 a step of 0.7 m each blow: %.2f m for %d" % [float(got[2]), blows])
	check(float(got[3]) > 0.2, "§8яд.7 she turns to him between blows: her x %.2f" % float(got[3]))
	_end()
	return true


func test_the_ladle_s_step_never_into_the_hero() -> bool:
	var at := Vector3(0.0, 0.0, 0.0)
	var boss := await _begin(at, Vector3(0.0, 0.0, 3.0))
	var hero := at + Vector3(0.0, 0.0, boss.body_radius + Player.BODY_RADIUS + 0.6)
	_player.global_position = hero
	boss.become(Boss.COOK)
	var got: Array = await _series(boss, hero, hero)
	var gap := Enemy.flat(boss.global_position).distance_to(Enemy.flat(hero)) - boss.body_radius - Player.BODY_RADIUS
	check(gap >= Boss.LADLE_STEP_GAP - 0.05, "§8яд.7 never a step into him: %.2f m between their bodies" % gap)
	check(float(_taken.get(Boss.LADLE_TAG, 0.0)) >= boss.tune(&"boss/cook/ladle_damage") * int(got[0]), "her blows still reach him: %s" % [_taken])
	_end()
	return true
