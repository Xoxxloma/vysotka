## The boss of tier 1, the Triple-Faced (rules §7а): her numbers, the change of
## persona at the thresholds of her health and by the timer with the violet
## glitch before it (stunned, x1.5 damage), a stun cutting the timer, her windup
## not broken by blows, each of her blows, and the finale where she stands (task 54).
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_boss"
const HERO := Vector3(0.0, 0.0, 6.0)
const AT := Vector3(0.0, 0.0, 2.0)
## Task 100: her heads by the names of their last words' keys.
const FALL_HEADS: Dictionary[StringName, String] = {&"cook": "COOK", &"cleaner": "CLEANER", &"concierge": "WARDEN"}
## Task 47: the keys' flight line's half width and more - its end inside its drawn box.
const LINE_GROW := 0.15

var _arena: Arena
var _player: Player
## The hero's hits: tag -> total amount.
var _taken: Dictionary = {}


func _begin(barrels: PackedVector2Array = PackedVector2Array()) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var layout := RoomLayout.new()
	layout.id = &"boss_room"
	layout.size = Vector2(24.0, 18.0)
	layout.player_spawn = Vector2(HERO.x, HERO.z)
	layout.barrels = barrels
	layout.entry_points = PackedVector2Array([Vector2(-12.0, 0.0), Vector2(12.0, 0.0)])
	layout.entry_kinds = [EntryPoint.KIND_DOOR, EntryPoint.KIND_DOOR] as Array[StringName]
	layout.hatches = [Rect2(-1.0, -9.0, 2.0, 1.2)] as Array[Rect2]
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_player = PLAYER_SCENE.instantiate() as Player
	_player.position = HERO
	add_node(_player)
	_taken.clear()
	_player.health.damaged.connect(func(hit: HitInfo) -> void: _taken[hit.tag] = float(_taken.get(hit.tag, 0.0)) + hit.amount)
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = AT
	add_node(boss)
	return boss


func _end() -> void:
	Tuning.remove_modifiers(SOURCE)
	# What she called, spilt and threw is no node of the test: freed here, not
	# left to the tests that run after.
	for group: StringName in [Enemy.GROUP, WaterPuddle.GROUP, BossKeysThrow.GROUP, BossKnife.KNIFE_GROUP, BossChunk.GROUP]:
		for node in _player.get_tree().get_nodes_in_group(group):
			if node is Boss or not (node.has_meta(Boss.TENANT_META) or group != Enemy.GROUP):
				continue
			node.queue_free()


func _hit(boss: Boss, amount: float) -> void:
	boss.hurtbox.take_hit(HitInfo.make(amount, HitInfo.KIND_MELEE, _player))


func _run(seconds: float, hold_hero: bool = true) -> void:
	var waited := 0.0
	while waited < seconds:
		await physics_frames(1)
		waited += 1.0 / 60.0
		if hold_hero:
			_player.global_position = HERO
		_player.health.heal(1000.0)


## Task 100: the lines of `head`'s last words (BOSS_FALL_<HEAD>_1-4; the concierge's are the warden's).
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
		var off := absf(wrapf(boss._figure._drum() - float(boss._figure._face_turn(head)), -PI, PI))
		if off < nearest:
			nearest = off
			best = head
	return best


func test_her_numbers_are_the_rules() -> bool:
	var boss := await _begin()
	# §8яу.11 (task 50): 2700 the code's default (task 32: 3000; was 1500, §7а.1's first playtest).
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
	check(not boss.can_be_grabbed(), "nobody grabs her")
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
	check(boss.switch_left() > boss.tune(&"boss/switch_sec_1") - 0.5, "§7а.5 the early change set the timer back: %.1f" % boss.switch_left())
	_end()
	return true


func test_the_timer_brings_the_change_and_a_stun_takes_5_s_off() -> bool:
	var boss := await _begin()
	var changes: Array = []
	boss.persona_changed.connect(func(p: StringName, r: StringName) -> void: changes.append([p, r]))
	await _run(1.0)
	var before := boss.switch_left()
	boss.stun(2.0)
	check_near(before - boss.switch_left(), 0.0, "§7а.5 in phase 1 a stun takes nothing off", 0.05)
	boss.phase = 2
	before = boss.switch_left()
	var hastened: Array[float] = []
	boss.change_hastened.connect(func(seconds: float) -> void: hastened.append(seconds))
	boss.stun(2.0)
	check_near(before - boss.switch_left(), 5.0, "§7а.5 in phase 2 a stun takes 5 s off her timer", 0.05)
	check_eq(hastened, [5.0] as Array[float], "§7а.11 and tells it")
	check(not boss.is_stunned(), "and does not stun her")
	before = boss.switch_left()
	boss.stun(2.0)
	check_near(before - boss.switch_left(), 0.0, "§7а.5 once a turn", 0.05)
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


## Task 7 (§7а.4), the cook: the ladle's series of 3-4 blows and the blow from
## above, the ladle stuck in the floor after (the window); the boiling water
## thrown under the hero (§7а.12: red circles first, its puddles burn 6 s); the
## fan of 7 knives. She touches nothing of the arena. Her own moves off (each
## blow performed alone, with its pause).
func test_the_cook_s_ladle_boiling_water_and_knives() -> bool:
	var boss := await _begin(PackedVector2Array([Vector2(1.5, 6.5)]))
	var hero := AT + Vector3(0.0, 0.0, boss.body_radius + 1.2)
	_player.global_position = hero
	boss.become(Boss.COOK)
	boss.own_moves = false
	var windows: Array = []
	boss.window_opened.connect(func(blow: StringName, seconds: float) -> void: windows.append([blow, seconds]))
	check(boss.telegraph.ring_width > Telegraph.RING_WIDTH, "§7а.2 her outline thicker than the enemies'")
	boss.perform(Boss.LADLE)
	# Task 25, section 7: 0.3 s before the first blow, then 0.2 s between the rest.
	var series := boss.tune(&"boss/cook/ladle_windup") + boss.tune(&"boss/cook/ladle_between") * (boss.tune(&"boss/cook/ladle_hits_max") - 1.0) + boss.tune(&"boss/cook/slam_windup")
	await _run(series + 0.1, false)
	_player.global_position = hero
	# Task 25, section 7: each ladle blow steps her on to the hero - back to her
	# spot, so the boiling water and the knives below start as before.
	boss.global_position = AT
	var blows := roundi(float(_taken.get(Boss.LADLE_TAG, 0.0)) / boss.tune(&"boss/cook/ladle_damage"))
	check(blows >= 3 and blows <= 4, "§7а.4 the ladle: 3-4 quick blows: %d" % blows)
	check_near(float(_taken.get(Boss.SLAM_TAG, 0.0)), boss.tune(&"boss/cook/slam_damage"), "§7а.4 and one from above: 12", 0.01)
	check(not boss.is_stunned() and boss.windup_left() == 0.0, "the ladle stuck: no blow")
	check(windows.size() == 1 and windows[0][0] == Boss.SLAM and is_equal_approx(float(windows[0][1]), boss.tune(&"boss/cook/slam_stuck")), "§7а.11 the window after the blow from above: %s" % [windows])
	await _run(1.0)
	_taken.clear()
	_player.global_position = hero
	boss.perform(Boss.BOIL)
	await _run(boss.tune(&"boss/cook/boil_windup") + 0.05, false)
	var drops := _player.get_tree().get_nodes_in_group(Boss.BOILING.DROP_GROUP)
	check(drops.size() >= 3 and drops.size() <= 4, "§7а.12 3-4 drops of boiling water thrown: %d" % drops.size())
	check(float(_taken.get(Boss.BOIL_TAG, 0.0)) == 0.0, "§7а.12 their red circles first: no harm yet")
	await _run(boss.tune(&"boss/cook/boil_warn") + 0.05, false)
	check_near(float(_taken.get(Boss.BOIL_TAG, 0.0)), boss.tune(&"boss/cook/boil_damage"), "§7а.12 the boiling water under the hero: 12", 0.01)
	var puddles := WaterPuddle.all(boss)
	check(puddles.size() >= 3 and puddles.size() <= 4, "§7а.4 3-4 boiling puddles: %d" % puddles.size())
	if not puddles.is_empty():
		_player.global_position = puddles[0].centre
		var before := float(_taken.get(Boss.BOIL_PUDDLE_TAG, 0.0))
		var waited := 0.0
		while waited < 0.6:
			await physics_frames(1)
			waited += 1.0 / 60.0
			_player.global_position = puddles[0].centre
			_player.health.heal(1000.0)
		check(float(_taken.get(Boss.BOIL_PUDDLE_TAG, 0.0)) - before >= boss.tune(&"boss/cook/boil_puddle_damage"), "§7а.4 a step into one burns")
	await _run(boss.tune(&"boss/cook/boil_puddle_sec") + 0.2)
	check(WaterPuddle.all(boss).is_empty(), "§7а.12 the puddles go after 6 s")
	# Task 25, section 7: her ladle's steps took her on to the hero.
	boss.global_position = AT
	boss.perform(Boss.KNIVES)
	# QA Q-26: each knife starts in front of her, beyond her body, on its line.
	var centre := Enemy.flat(boss.global_position)
	for direction: Vector3 in boss._knife_directions():
		var start := boss.knife_start(direction) - centre
		check(start.dot(direction) >= boss.body_radius + Boss.KNIFE_FRONT - 0.01 and start.dot(boss._aim) > 0.0, "Q-26 a knife starts in front of her: %s" % start)
	await _run(boss.tune(&"boss/cook/knives_windup") + 0.02)
	var knives := _player.get_tree().get_nodes_in_group(BossKnife.KNIFE_GROUP)
	check_eq(knives.size(), roundi(boss.tune(&"boss/cook/knives_count")), "§7а.4 a fan of 7 knives")
	var widest := 0.0
	for a: BossKnife in knives:
		check_near(a.speed, boss.tune(&"boss/cook/knives_speed"), "§7а.4 at 18 m/s", 0.01)
		for b: BossKnife in knives:
			widest = maxf(widest, rad_to_deg(a.direction.angle_to(b.direction)))
	check_near(widest, boss.tune(&"boss/cook/knives_fan"), "§7а.4 in a fan of 70°", 0.5)
	if ObstacleLook.scene_of(BossKnife.MODEL) != null:
		# The author: a knife, not an arrow - the three of the model, cut apart.
		check_eq(BossKnife.knife_meshes().size(), 3, "the three knives of boss_knives")
		for knife: BossKnife in knives:
			var blade := knife.get_node_or_null(^"Blade") as MeshInstance3D
			check(blade != null and blade.mesh != null and blade.visible, "§7а.4 the knife is a knife of the model")
			if blade != null and blade.mesh != null:
				var box := blade.mesh.get_aabb()
				check(box.size.z > box.size.x * 1.5 and box.size.z > box.size.y * 3.0, "its blade along its flight, flat: %s" % box.size)
	await _run(1.5)
	var barrel := _player.get_tree().get_nodes_in_group(EnvTarget.GROUP)[0] as EnvTarget
	check(barrel.is_breakable(), "§7а.2 she touches nothing of the arena")
	_end()
	return true


## Task 7 (§7а.4), the cleaner: the sweep of the mop round her and its 2-3 wet
## zones (damage, the hero slower in them, dry at her change); the collapse of
## the ceiling (6-10 chunks, some aimed under the hero, lying in the way after);
## the general cleaning - a charge through the hero to the wall, stunned after
## it; two charges in phases 2-3.
func test_the_cleaner_s_sweep_collapse_and_charge() -> bool:
	var boss := await _begin()
	boss.become(Boss.CLEANER)
	var near := AT + Vector3(0.0, 0.0, boss.body_radius + 2.0)
	_player.global_position = near
	boss.perform(Boss.MOP)
	await _run(boss.tune(&"boss/cleaner/sweep_windup") + 0.05, false)
	check_near(float(_taken.get(Boss.MOP_TAG, 0.0)), boss.tune(&"boss/cleaner/sweep_damage"), "§7а.4 the sweep: 22", 0.01)
	var wet := WaterPuddle.all(boss).filter(func(puddle: WaterPuddle) -> bool: return puddle.is_wet())
	check(wet.size() >= 2 and wet.size() <= 3, "§7а.4 2-3 wet zones after it: %d" % wet.size())
	if not wet.is_empty():
		var zone: WaterPuddle = wet[0]
		var slowest := 1.0
		var waited := 0.0
		while waited < 1.1:
			await physics_frames(1)
			waited += 1.0 / 60.0
			_player.global_position = zone.centre
			_player.health.heal(1000.0)
			slowest = minf(slowest, _player.speed_scale)
		check(float(_taken.get(Boss.WET_TAG, 0.0)) >= boss.tune(&"boss/cleaner/wet_damage"), "§7а.4 a step into one hurts")
		check_near(slowest, boss.tune(&"boss/cleaner/wet_slow"), "§7а.4 and slows: x0.6 (68.4: x0.45)", 0.01)
		var away := AT + Vector3(0.0, 0.0, -7.0)
		waited = 0.0
		while waited < 0.3:
			await physics_frames(1)
			waited += 1.0 / 60.0
			_player.global_position = away
		check_near(_player.speed_scale, 1.0, "out of it, his walk again", 0.01)
	boss.change_now(Boss.COOK)
	await _run(boss.glitch_seconds() + 0.2)
	check(WaterPuddle.all(boss).filter(func(puddle: WaterPuddle) -> bool: return puddle.is_wet()).is_empty(), "§7а.5 the wet zones dry at her change")
	boss.become(Boss.CLEANER)
	_taken.clear()
	boss.perform(Boss.COLLAPSE)
	var fall := boss.tune(&"boss/cleaner/collapse_windup") + boss.tune(&"boss/cleaner/collapse_shadow") + boss.tune(&"boss/cleaner/collapse_every") * boss.tune(&"boss/cleaner/collapse_max") + 0.4
	await _run(fall)
	var chunks := _player.get_tree().get_nodes_in_group(BossChunk.GROUP)
	check(chunks.size() >= 6 and chunks.size() <= 10, "§7а.4 6-10 chunks of plaster: %d" % chunks.size())
	var big := 0
	for chunk: BossChunk in chunks:
		check(chunk.radius >= 0.5 - 0.001 and chunk.radius <= 1.5 + 0.001, "§7а.4 a chunk of 0.5-1.5 m: %.2f" % chunk.radius)
		var is_big := chunk.radius >= boss.tune(&"boss/cleaner/collapse_big_radius_min")
		big += 1 if is_big else 0
		check_near(chunk.damage, boss.tune(&"boss/cleaner/collapse_damage_big") if is_big else boss.tune(&"boss/cleaner/collapse_damage"), "§7а.4 a big one 20, the rest 15", 0.01)
		if ObstacleLook.scene_of("rubble_pile") != null:
			var piece := chunk.get_node_or_null(^"Piece")
			check(piece != null and piece.find_children("*", "MeshInstance3D", true, false).size() > 0 and piece.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return not ((m as MeshInstance3D).mesh is BoxMesh)), "§7а.4 debris of task 5, not a box")
	check(big >= 2 and big <= 3, "§7а.4 2-3 big ones: %d" % big)
	check(float(_taken.get(BossChunk.TAG, 0.0)) >= boss.tune(&"boss/cleaner/collapse_damage"), "§7а.4 some aimed under the hero")
	check(not _arena.layout.blocks.is_empty(), "§7а.4 the fallen ones lie in the way")
	await _run(boss.tune(&"boss/cleaner/collapse_block") + 0.5)
	check(_player.get_tree().get_nodes_in_group(BossChunk.GROUP).is_empty() and _arena.layout.blocks.is_empty(), "§8ян.8 gone after its 2 s")
	_taken.clear()
	var crashes := [0]
	boss.crashed.connect(func() -> void: crashes[0] += 1)
	boss.global_position = AT
	boss.perform(Boss.CHARGE)
	var charges := 0
	var charging := false
	var waited := 0.0
	# The author: she was gone through the charge - its clip's file stands its
	# armature otherwise, she lay in the floor. Her head stays at her height.
	var lowest_head := INF
	var head := boss.look.skeleton.find_bone("mixamorig_Head") if boss.look != null and boss.look.skeleton != null else -1
	while waited < 5.0 and crashes[0] == 0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = HERO
		_player.health.heal(1000.0)
		if boss.state == Boss.State.CHARGE and not charging:
			charges += 1
		charging = boss.state == Boss.State.CHARGE
		if charging and head >= 0:
			var at := boss.look.skeleton.to_global(boss.look.skeleton.get_bone_global_pose(head).origin)
			lowest_head = minf(lowest_head, at.y - boss.global_position.y)
			var off := Vector2(at.x - boss.global_position.x, at.z - boss.global_position.z).length()
			check(off < 1.0, "§7а.4 her model runs with her: %.2f m off" % off)
	if head >= 0:
		check(lowest_head > 1.6, "§7а.4 through the charge she stands: head at %.2f m" % lowest_head)
	check_near(float(_taken.get(Boss.CHARGE_TAG, 0.0)), boss.tune(&"boss/cleaner/charge_damage"), "§7а.4 the charge through the hero: 25", 0.01)
	check(crashes[0] == 1 and charges == 1, "§7а.4 phase 1: one charge, then the crash: %d, %d" % [charges, crashes[0]])
	check(boss.state == Boss.State.RECOVERY and absf(boss._state_left - boss.tune(&"boss/cleaner/charge_stun")) < 0.2, "§7а.4 stunned 2 s after it")
	await _run(2.5)
	boss.phase = 2
	boss._runs.charges_left = 0  # As a change into phase 2 leaves it (no charge of phase 1's AI armed); a fresh turn.
	boss.become(Boss.CLEANER)
	boss.global_position = AT
	crashes[0] = 0
	charges = 0
	boss.perform(Boss.CHARGE)
	waited = 0.0
	while waited < 8.0 and crashes[0] == 0 and not boss.is_stunned():
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.health.heal(1000.0)
		if boss.state == Boss.State.CHARGE and not charging:
			charges += 1
		charging = boss.state == Boss.State.CHARGE
	check(charges >= 2 and charges <= roundi(boss.tune(&"boss/cleaner/charge_turns")), "§7а.4 phases 2-3: a charge again after her first crash, 4 at most; till a stun (§8яц.7): %d" % charges)
	_end()
	return true


## Rules §8в.12 (the critic's review): no waves at the boss - the loop's
## phantoms come with the concierge's whistle (3-4 at psychosis 80), within her
## 8; the wave of her shield never brings one.
func test_the_loop_s_phantoms_come_with_her_whistle() -> bool:
	var boss := await _begin()
	for knob: StringName in [&"boss/switch_sec_1", &"boss/concierge/check_first", &"boss/concierge/check_every",
			&"boss/concierge/whistle_every_min", &"boss/concierge/whistle_every_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	Tuning.add_modifier(SOURCE, &"drum/preset", Tuning.Op.SET, 7.0)
	Tuning.add_modifier(SOURCE, &"drum/enabled", Tuning.Op.SET, 1.0)
	var controller := DrumController.new()
	add_node(controller)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var psychosis := PsychosisLoop.new()
	add_node(psychosis)
	psychosis.setup(controller)
	controller.setup(rng)
	controller.add_psychosis(80.0, false)
	check(controller.is_loop() and controller.psychosis_total() >= 70.0, "the loop at psychosis 80")
	boss.become(Boss.CONCIERGE)
	boss._whistle_wait = 1000.0
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	var mine := boss._my_creeps()
	var phantoms := mine.filter(func(creep: Node) -> bool: return Phantom.is_phantom(creep))
	check(phantoms.size() >= 3 and phantoms.size() <= 4, "§8в.12 3-4 phantoms with her whistle at 70+: %d" % phantoms.size())
	check(mine.size() - phantoms.size() >= 4 and mine.size() - phantoms.size() <= 5, "her 4-5 creeps as before")
	check(mine.size() <= 8, "§8в.12 within her 8: %d" % mine.size())
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	check(boss._my_creeps().size() <= 8, "§8в.12 a second whistle: still no more than 8: %d" % boss._my_creeps().size())
	for creep in boss._my_creeps():
		creep.queue_free()
	await _run(0.2)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	var wave := boss._shield_wave()
	check(not wave.is_empty() and wave.all(func(creep: Node) -> bool: return not Phantom.is_phantom(creep)), "§8в.12 never a phantom in her shield's wave")
	check(boss._my_creeps().all(func(creep: Node) -> bool: return not Phantom.is_phantom(creep)), "nor with it")
	Tuning.set_value(&"drum/preset", 1.0)
	_end()
	return true


## Rules §8в.16 (the author: the hero stuck in the stone): a chunk landing on
## the hero, standing still, sets him out of its footprint - free to walk - and
## by a wall not into the wall; a creep under one is set out too.
func test_a_chunk_does_not_shut_the_hero_in() -> bool:
	var boss := await _begin()
	boss.become(Boss.CLEANER)
	boss.global_position = AT + Vector3(-8.0, 0.0, -4.0)
	var spots := [HERO, Vector3(11.0, 0.0, 6.0), Vector3(-6.0, 0.0, 7.6)]
	for spot: Vector3 in spots:
		_player.global_position = spot
		_player.velocity = Vector3.ZERO
		var chunk := BossChunk.new().setup(boss, spot, 0.3, 0.0, 1.5, 5.0)
		_arena.add_child(chunk)
		var waited := 0.0
		while waited < 1.0 and not chunk.is_lying():
			await physics_frames(1)
			waited += 1.0 / 60.0
		await physics_frames(2)
		var half := chunk.radius * BossChunk.FOOTPRINT * 0.5
		var off := _player.global_position - spot
		check(chunk.is_lying() and (absf(off.x) >= half + 0.4 or absf(off.z) >= half + 0.4),
			"§8в.16 set out of the stone from %s: %.2f, %.2f off" % [spot, off.x, off.z])
		var room := _arena.layout.bounds().grow(-0.4 + 0.001)
		var local := _arena.to_local(_player.global_position)
		check(room.has_point(Vector2(local.x, local.z)), "§8в.16 not into the wall: %s" % _player.global_position)
		var away := Vector3(off.x, 0.0, off.z).normalized()
		check(not _player.test_move(_player.global_transform, away * 0.5), "§8в.16 free to walk away from %s" % spot)
		chunk.queue_free()
		await physics_frames(2)
	var creep := (load("res://enemies/creep.tscn") as PackedScene).instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(4.0, 0.0, -3.0)
	add_node(creep)
	await physics_frames(2)
	var under := creep.global_position
	var fallen := BossChunk.new().setup(boss, under, 0.3, 0.0, 1.2, 5.0)
	_arena.add_child(fallen)
	var left := 1.0
	while left > 0.0 and not fallen.is_lying():
		await physics_frames(1)
		left -= 1.0 / 60.0
	var gone := creep.global_position - under
	var reach := 1.2 * BossChunk.FOOTPRINT * 0.5 + creep.body_radius
	check(absf(gone.x) >= reach or absf(gone.z) >= reach, "§8в.16 a creep set out too: %.2f, %.2f" % [gone.x, gone.z])
	fallen.queue_free()
	creep.queue_free()
	_end()
	return true



## QA's seed 86 (boss_lobby): two chunks on one spot - a small one, then a big
## one - with three lying round, the hero standing there at a dash's end (his
## body off PLAYER_BODY): each sets him out of its footprint, never inside one
## lying - free to walk.
func test_two_chunks_on_one_spot_never_shut_him_in() -> bool:
	var boss := await _begin()
	boss.become(Boss.CLEANER)
	boss.global_position = AT + Vector3(-8.0, 0.0, -4.0)
	var spot := Vector3(0.5, 0.0, 4.0)
	# The three lying round, as at seed 86 (from the hero: +0.6/+1.8, -0.9/+1.5).
	for lying_at: Array in [[Vector3(1.13, 0.0, 5.79), 1.39], [Vector3(1.13, 0.0, 5.79), 0.75], [Vector3(-0.43, 0.0, 5.51), 1.38]]:
		var lying := BossChunk.new().setup(boss, lying_at[0], 0.05, 0.0, lying_at[1], 30.0)
		_arena.add_child(lying)
	await physics_frames(30)
	_player.global_position = spot
	_player.velocity = Vector3.ZERO
	await physics_frames(2)
	var small := BossChunk.new().setup(boss, spot, 0.2, 0.0, 0.74, 30.0)
	var big := BossChunk.new().setup(boss, spot, 0.5, 0.0, 1.48, 30.0)
	_arena.add_child(small)
	_arena.add_child(big)
	# At a dash's end held by a body near: his body off PLAYER_BODY.
	_player.collision_layer = _player.collision_layer & ~Layers.PLAYER_BODY
	var waited := 0.0
	while waited < 1.0 and not small.is_lying():
		await physics_frames(1)
		waited += 1.0 / 60.0
	await physics_frames(2)
	# As at seed 86: the small one down, the big one still to come - he is out of it now.
	check(small.is_lying() and not big.is_lying(), "control: the small one lies first")
	var small_half := small.radius * BossChunk.FOOTPRINT * 0.5
	var first := _player.global_position - spot
	check(absf(first.x) >= small_half + 0.3 or absf(first.z) >= small_half + 0.3, "out of the small one as it lands: %.2f, %.2f off" % [first.x, first.z])
	check(_player.blocking_body(_player.global_position) == null, "inside nothing as it lands: %s" % _player.blocking_body(_player.global_position))
	_player.collision_layer = _player.collision_layer | Layers.PLAYER_BODY
	while waited < 2.0 and not big.is_lying():
		await physics_frames(1)
		waited += 1.0 / 60.0
	await physics_frames(2)
	check(small.is_lying() and big.is_lying(), "control: both lie")
	for chunk: BossChunk in [small, big]:
		var half := chunk.radius * BossChunk.FOOTPRINT * 0.5
		var off := _player.global_position - spot
		check(absf(off.x) >= half + 0.3 or absf(off.z) >= half + 0.3, "out of the r %.2f one: %.2f, %.2f off" % [chunk.radius, off.x, off.z])
	check(_player.blocking_body(_player.global_position) == null, "inside nothing: %s in %s" % [_player.global_position, _player.blocking_body(_player.global_position)])
	_end()
	return true


## QA's seed 6 (boss_lobby, abdfe88): no way out free even further (a corner of
## things) - the last way out is the nav's open cell for the body's radius, out
## of the chunk's square, free in the layout; never the nearest taken one.
func test_the_last_way_out_is_an_open_cell_out_of_the_square() -> bool:
	var boss := await _begin()
	var spot := Vector3(-9.0, 0.0, -6.0)
	var chunk := BossChunk.new().setup(boss, spot, 5.0, 0.0, 1.48, 30.0)
	_arena.add_child(chunk)
	await physics_frames(2)
	var half := chunk.radius * BossChunk.FOOTPRINT * 0.5
	var radius := boss.body_radius
	var reach := half + radius + BossChunk.SET_OUT_GAP
	var way := chunk._nav_way(chunk._ways(Vector2.ZERO, reach), reach, radius)
	check(way.is_finite(), "an open cell found")
	if way.is_finite():
		check(absf(way.x) >= reach - 0.01 or absf(way.y) >= reach - 0.01, "out of the square: %s (reach %.2f)" % [way, reach])
		var local := _arena.to_local(Vector3(spot.x + way.x, 0.0, spot.z + way.y))
		check(_arena.layout.is_free(Vector2(local.x, local.z), radius), "free in the layout for her: %s" % local)
	chunk.queue_free()
	_end()
	return true


## Task 47 (§7: each blow its red telegraph; the author's fight - the keys' way back
## unseen): in flight a live thin red line from the keys to where they go - the
## turn out, her hand back, where she stands now even moved - paler and thinner
## than her windup's strip; gone with the keys. They fly bigger, a red trail.
func test_the_keys_flight_drawn_to_where_they_go() -> bool:
	var boss := await _begin()
	for knob: StringName in [&"boss/switch_sec_1", &"boss/concierge/check_first", &"boss/concierge/check_every",
			&"boss/concierge/whistle_every_min", &"boss/concierge/whistle_every_max", &"boss/concierge/keys_pause_min",
			&"boss/concierge/keys_pause_max", &"boss/concierge/keys_pause_crowd"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	boss.become(Boss.CONCIERGE)
	boss._whistle_wait = 1000.0
	_player.global_position = AT + Vector3(0.0, 0.0, 5.0)
	boss.perform(Boss.KEYS)
	var keys: BossKeysThrow = null
	var out_ends: Array[float] = []
	var back_misses: Array[float] = []
	var moved := false
	var line: Telegraph = null
	var seen := false
	var frames := 0
	while frames < 300:
		await physics_frames(1)
		frames += 1
		_player.health.heal(1000.0)
		var flying := _player.get_tree().get_nodes_in_group(BossKeysThrow.GROUP)
		if flying.is_empty():
			if seen:
				break
			continue
		seen = true
		keys = flying[0] as BossKeysThrow
		line = keys.line()
		if out_ends.is_empty() and back_misses.is_empty():
			check(line.visible, "47 a line as they leave her hand")
		var far := Vector2(keys.line_end.x, keys.line_end.z)
		if keys._out:
			out_ends.append(far.distance_to(Vector2(keys._turn.x, keys._turn.z)))
		else:
			if not moved:
				# She steps aside as they come back: the line follows her.
				boss.global_position += Vector3(2.5, 0.0, 0.0)
				moved = true
				continue
			var her := Vector2(boss.global_position.x, boss.global_position.z)
			back_misses.append(far.distance_to(her))
			var drawn := line.mesh.get_aabb().grow(LINE_GROW)
			if back_misses.size() == 2:
				check(drawn.has_point(Vector3(her.x, Telegraph.FLOOR_Y, her.y)), "47 the line drawn to her, moved: %s" % her)
	check(not out_ends.is_empty() and out_ends.max() < 0.01, "47 out: to their turn")
	check(back_misses.size() >= 2 and back_misses.max() < 0.01, "47 back: to her, where she stands now (moved 2.5 m): %s" % [back_misses.slice(0, 3)])
	check(seen and frames < 300 and not is_instance_valid(line), "47 the keys in her hand: no line")
	check(BossKeysThrow.LINE_WIDTH < Telegraph.LINE_MAX_WIDTH and BossKeysThrow.LINE_ALPHA < Telegraph.ALPHA_ZONE, "47 thinner and paler than her windup's strip")
	_end()
	return true


## Task 7 (§7а.4), the concierge: her keys out and back (hit twice); her whistle
## (4-5 of her creeps, no more than 8 on the floor); her check of documents -
## her shield while its amber wave lives, nothing hurts her, broken by the wave
## dead (stunned 2 s) or by a creep flung into her; at her change her shield
## falls and her creeps go out through the doors.
func test_the_concierge_s_keys_whistle_and_check() -> bool:
	var boss := await _begin()
	# Her own blows held off: the test calls each.
	for knob: StringName in [&"boss/switch_sec_1", &"boss/concierge/check_first", &"boss/concierge/check_every",
			&"boss/concierge/whistle_every_min", &"boss/concierge/whistle_every_max", &"boss/concierge/keys_pause_min",
			&"boss/concierge/keys_pause_max", &"boss/concierge/keys_pause_crowd"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
	boss.become(Boss.CONCIERGE)
	# Task 78.7: her waves' keys wait for no pause between keys - her own moves off.
	boss.own_moves = false
	boss._whistle_wait = 1000.0
	var line := AT + Vector3(0.0, 0.0, 5.0)
	_player.global_position = line
	boss.perform(Boss.KEYS)
	var waited := 0.0
	while waited < boss.tune(&"boss/concierge/keys_windup") + 2.5:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = line
		_player.health.heal(1000.0)
	check_near(float(_taken.get(BossKeysThrow.TAG, 0.0)), boss.tune(&"boss/concierge/keys_damage") * 2.0, "§7а.4 the keys hit him out and back: 2 x 10", 0.01)
	check(_player.get_tree().get_nodes_in_group(BossKeysThrow.GROUP).is_empty(), "and are back in her hand")
	var shields: Array = []
	boss.shield_broken.connect(func(cause: StringName) -> void: shields.append(cause))
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	var mine := boss._my_creeps().size()
	check(mine >= 4 and mine <= 5, "§7а.4 the whistle: 4-5 creeps of hers: %d" % mine)
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 2.5)
	check(boss._my_creeps().size() <= 8, "§7а.4 no more than 8 on the floor: %d" % boss._my_creeps().size())
	for creep in boss._my_creeps():
		creep.queue_free()
	await _run(0.2)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	check(boss.shielded, "§7а.4 the check: her shield")
	var wave := boss._shield_wave()
	check(wave.size() >= 4 and wave.size() <= 6, "its own wave of 4-6: %d" % wave.size())
	check(wave.all(func(creep: Enemy) -> bool: return creep.get_node_or_null(^"Armband") != null), "with amber armbands")
	var hp := boss.health.hp
	_hit(boss, 50.0)
	check_near(boss.health.hp, hp, "§7а.4 under the shield nothing hurts her", 0.01)
	for creep in wave:
		creep.hurtbox.take_hit(HitInfo.make(1000.0, HitInfo.KIND_MELEE, _player))
	await _run(0.2)
	check(not boss.shielded and shields == [&"wave"], "§7а.4 its wave dead: the shield broken: %s" % [shields])
	check(boss.state == Boss.State.RECOVERY and boss._state_left > boss.tune(&"boss/concierge/check_stun") - 0.4, "§7а.4 stunned 2 s")
	await _run(2.5)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	check(boss.shielded, "control: the shield again")
	Events.throw_hit.emit(boss, boss._shield_wave()[0])
	check(not boss.shielded and shields.back() == &"thrown", "§7а.4 a creep flung into her breaks it: %s" % [shields])
	await _run(2.5)
	for creep in boss._my_creeps():
		creep.queue_free()
	await _run(0.2)
	boss.perform(Boss.CHECK)
	await _run(boss.tune(&"boss/concierge/check_windup") + 2.5)
	boss.change_now(Boss.COOK)
	check(not boss.shielded and shields.back() == &"change", "§7а.5 her change: the shield falls: %s" % [shields])
	var going := boss._leaving.size()
	check(going >= 4, "§7а.5 her creeps go: %d" % going)
	await _run(boss.tune(&"boss/concierge/leave_sec") + 0.3)
	var left := _player.get_tree().get_nodes_in_group(Enemy.GROUP).filter(func(n: Node) -> bool: return n.has_meta(Boss.TENANT_META) and not n.is_queued_for_deletion())
	check(left.is_empty(), "§7а.5 out through the doors in 2 s: %d left" % left.size())
	_end()
	return true


## Task 54 (the author: «она просто умирает на месте»; to task 53 - down the chute).
func test_at_0_she_falls_where_she_stood_and_is_gone() -> bool:
	var boss := await _begin()
	var fell := [0]
	boss.fell.connect(func() -> void: fell[0] += 1)
	await _run(0.5)
	var stood := boss.global_position
	# Past her health (§8яу.11: 2700 by default; task 32: 3000).
	_hit(boss, boss.health.max_hp + 500.0)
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
	check(Enemy.flat_distance(at, stood) < 0.1, "task 54 where she stood, no way to the chute: %.2f m" % Enemy.flat_distance(at, stood))
	_end()
	return true


## §7а.6, the design of the author: the head a drum of three faces that turns
## 120 degrees in the glitch, the active face forward with its eyes lit, the
## active tool in her hand.
func test_her_head_drum_turns_to_the_new_face_and_the_tool_changes_hands() -> bool:
	var boss := await _begin()
	for name: String in ["Tool_Ladle", "Tool_Mop", "Tool_Keys"]:
		check(boss.find_child(name, true, false) != null, "her %s" % name)
	var first := boss.persona
	check_near(wrapf(boss.drum_angle() - boss._figure._face_turn(first), -PI, PI), 0.0, "the face of %s forward" % first, 0.01)
	check(boss.tool_in_hand(first), "its tool in her hand")
	await _run(0.5)
	_hit(boss, boss.health.max_hp * 0.26)
	await _run(boss.glitch_seconds() + 0.4)
	var now := boss.persona
	check(now != first, "control: another persona")
	check_near(wrapf(boss.drum_angle() - boss._figure._face_turn(now), -PI, PI), 0.0, "§7а.6 the drum turned to the face of %s" % now, 0.01)
	check(boss.tool_in_hand(now), "§7а.6 its tool in her hand now")
	check(not boss.tool_in_hand(first), "the old one put away")
	_end()
	return true


## The author (§7а.7): her hands are empty through the change - the old tool
## goes onto her back with the first shock, the new one into her hand when she
## straightens; change_now() goes to the persona asked (the viewer's round).
func test_her_hands_are_empty_through_the_change() -> bool:
	var boss := await _begin()
	boss.become(Boss.COOK)
	await _run(0.3)
	check(boss.tool_in_hand(Boss.COOK), "control: the ladle in her hand")
	boss.change_now(Boss.CLEANER)
	check(boss.is_glitching(), "the change begins")
	await _run(boss.tune(&"boss/anim_tool_out") + Boss.TOOL_FLIGHT + 0.1)
	check(not boss.tool_in_hand(Boss.COOK) and not boss.tool_in_hand(Boss.CLEANER), "§7а.7 empty hands after the first shock")
	await _run(boss.tune(&"boss/anim_tool_in") - boss.tune(&"boss/anim_tool_out") - Boss.TOOL_FLIGHT - 0.3)
	check(not boss.tool_in_hand(Boss.CLEANER), "§7а.7 still empty before she straightens")
	await _run(boss.glitch_seconds() - boss.tune(&"boss/anim_tool_in") + 0.4)
	check_eq(boss.persona, Boss.CLEANER, "change_now: to the persona asked")
	check(boss.tool_in_hand(Boss.CLEANER), "§7а.7 the mop in her hand")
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
	while (boss._phase2_turns < 1 or boss.is_glitching()) and waited_turn < 8.0:
		await _run(0.1)
		waited_turn += 0.1
	check(boss.phase == 2 and boss._phase2_turns >= 1, "control: the second turn of phase 2")
	_hit(boss, boss.health.max_hp * 0.7)
	check(boss.phase == 3 and boss.is_glitching(), "§7а.5 below 35 %% phase 3 and a change: %d" % boss.phase)
	check_near(boss.glitch_left(), boss.tune(&"boss/glitch_sec_3"), "its glitch, shorter", 0.05)
	# §7а.7: in phase 3 the drum spins by itself, 1-2 turns over the 120 degrees.
	var from := boss.drum_angle()
	var widest := 0.0
	var waited := 0.0
	while boss.is_glitching() and waited < 2.0:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.health.heal(1000.0)
		widest = maxf(widest, absf(boss.drum_angle() - from))
	check(widest > TAU, "§7а.7 phase 3: the drum spins over a turn: %.0f degrees" % rad_to_deg(widest))
	check_near(wrapf(boss.drum_angle() - boss._figure._face_turn(boss.persona), -PI, PI), 0.0, "and clicks onto the new face", 0.01)
	check(boss.windup_left() == 0.0, "§7а.5 no blow at once after the change")
	await _run(0.2)
	check(boss.switch_left() >= 10.0 - 0.5 and boss.switch_left() <= 12.0, "§7а.5 phase 3 every 10-12 s: %.1f" % boss.switch_left())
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


## §7а.5 (47.5, the critic on the author's fight: the cook gone 120 s of 171): phase 1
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
	# §8о.4 (task 20): in phase 1 a line of the head's from the entrance's (docs/characters.md).
	check(String(boss.line_key).begins_with("BOSS_INTRO_CLEANER_"), "§7а.6, §8о.4 a line at her change, the cleaner's: %s" % boss.line_key)
	check_eq(said.back() if not said.is_empty() else "", tr(boss.line_key), "said from the table")
	var line := boss.get_node(^"Line") as Label3D
	check(line.visible and line.text == tr(boss.line_key), "over her head")
	await _run(Boss.LINE_SEC + 0.1)
	check(not line.visible, "§7а.6 for 1.5 s")
	boss.become(Boss.CONCIERGE)
	boss.perform(Boss.WHISTLE)
	await _run(boss.tune(&"boss/concierge/whistle_windup") + 0.1)
	check_eq(said.back(), Strings.of(Boss.LINE_CALL), "§7а.6 a line when she calls creeps")
	boss.fall_now()
	# Task 100: her last words, a line of the head in front (test_her_last_words_*).
	check(_fall_lines(boss.persona).has(said.back()), "§7а.6 a line in the finale, her last words: %s" % said.back())
	for sound: StringName in Boss.VOICES.values():
		check(SfxSynth.SOUNDS.has(sound) and AudioDirector.TUNING_DEFAULTS.has(StringName("audio/%s" % sound)), "§7а.2 her sound %s is synthesized" % sound)
	_end()
	return true


## Task 100 (the author: «фразы трехликой ок»; the scriptwriter's t98 §1.2 variant A, §1.3): at her
## last blow the head in front says one of its four lines (BOSS_FALL_<HEAD>_1-4), over her the whole
## finale - boss/fall_line_sec 2.95 s, the glitch 1.5 and her fall 1.45; the drum's turns of the
## finale (§7а.7: 2-3) stop on the face they began from, so the head that speaks is the one the house
## remembers her falling under (§8ц.1).
func test_her_last_words_hang_over_her_the_whole_finale() -> bool:
	check_near(Boss.TUNING[&"boss/fall_line_sec"], 2.95, "task 100: her last words 2.95 s")
	check_near(Boss.TUNING[&"boss/fall_line_sec"], Boss.TUNING[&"boss/fall_glitch"] + Boss.TUNING[&"boss/death_sec"], "the glitch and her fall")
	var spins: float = Boss.TUNING[&"boss/anim_spins"]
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
		boss._death.last_words()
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

