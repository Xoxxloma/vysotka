## The boss of tier 1, the Triple-Faced (rules §7а): her numbers, the change of
## persona at the thresholds of her health and by the timer with the violet
## glitch before it (stunned, x1.5 damage), a stun cutting the timer, her windup
## not broken by blows, each of her blows, and the finale down the chute.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_boss"
const HERO := Vector3(0.0, 0.0, 6.0)
const AT := Vector3(0.0, 0.0, 2.0)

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
	for group: StringName in [Enemy.GROUP, WaterPuddle.GROUP, BossGrate.GROUP, BossKnife.KNIFE_GROUP]:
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


func test_her_numbers_are_the_rules() -> bool:
	var boss := await _begin()
	check_eq(boss.tune(&"boss/hp"), 900.0, "§7а.1 900 health")
	check_eq(boss.health.max_hp, 900.0, "and she has it")
	check_eq(boss.tune(&"boss/switch_sec"), 25.0, "§7а.3 a change every 25 s")
	check_eq(boss.tune(&"boss/glitch_sec"), 1.75, "§7а.3 the glitch 1.75 s")
	check_eq(boss.tune(&"boss/glitch_damage"), 1.5, "x1.5 damage in it")
	check_eq(boss.tune(&"boss/stun_cut"), 5.0, "a stun takes 5 s off")
	check_eq(boss.tune(&"boss/recover_mop"), 1.2, "§7а.4 the pause after the mop, the window")
	check_eq(boss.role, Boss.ROLE, "her role")
	check(Boss.PERSONAS.has(boss.persona), "she starts as one of the three: %s" % boss.persona)
	check(not boss.can_be_grabbed(), "nobody grabs her")
	_end()
	return true


func test_a_threshold_brings_the_glitch_and_another_persona_and_resets_the_timer() -> bool:
	var boss := await _begin()
	var changes: Array = []
	boss.persona_changed.connect(func(p: StringName, r: StringName) -> void: changes.append([p, r]))
	var first := boss.persona
	await _run(3.0)
	_hit(boss, 900.0 * 0.26)
	check(boss.is_glitching(), "§7а.3 at 75 % the glitch")
	var hp := boss.health.hp
	_hit(boss, 10.0)
	check_near(hp - boss.health.hp, 15.0, "§7а.3 x1.5 damage in the glitch", 0.01)
	_hit(boss, 1.0)
	await _run(boss.tune(&"boss/glitch_sec") + 0.1)
	check(not boss.is_glitching(), "the glitch is over")
	check(boss.persona != first, "§7а.3 another persona: %s after %s" % [boss.persona, first])
	check(changes.size() == 1 and changes[0][1] == Boss.REASON_HEALTH, "§7а.3 the change told, by her health: %s" % [changes])
	check(boss.switch_left() > boss.tune(&"boss/switch_sec") - 0.5, "§7а.3 the threshold set the timer back: %.1f" % boss.switch_left())
	_end()
	return true


func test_the_timer_brings_the_change_and_a_stun_takes_5_s_off() -> bool:
	var boss := await _begin()
	var changes: Array = []
	boss.persona_changed.connect(func(p: StringName, r: StringName) -> void: changes.append([p, r]))
	await _run(1.0)
	var before := boss.switch_left()
	boss.stun(2.0)
	check_near(before - boss.switch_left(), 5.0, "§7а.3 a stun takes 5 s off her timer", 0.05)
	check(not boss.is_stunned(), "and does not stun her")
	Tuning.add_modifier(SOURCE, &"boss/stun_cut", Tuning.Op.SET, 100.0)
	boss.stun(2.0)
	await _run(0.2)
	check(boss.is_glitching(), "§7а.3 the timer out: the glitch")
	await _run(boss.tune(&"boss/glitch_sec") + 0.1)
	check(changes.size() == 1 and changes[0][1] == Boss.REASON_TIMER, "the change told, by the timer: %s" % [changes])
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


func test_the_cook_s_boiling_water_knives_and_a_hazard_set_off() -> bool:
	var boss := await _begin(PackedVector2Array([Vector2(1.5, 6.5)]))
	_player.global_position = AT + Vector3(0.0, 0.0, 3.0)
	boss.become(Boss.COOK)
	boss.perform(Boss.BOIL)
	await _run(boss.tune(&"boss/boil_windup") + 0.05, false)
	check_near(float(_taken.get(Boss.BOIL_TAG, 0.0)), 18.0, "§7а.4 boiling water in the cone: 18", 0.01)
	await _run(1.0)
	boss.perform(Boss.KNIVES)
	await _run(boss.tune(&"boss/knife_windup") + 0.02)
	check_eq(_player.get_tree().get_nodes_in_group(BossKnife.KNIFE_GROUP).size(), 5, "§7а.4 a fan of 5 knives")
	await _run(1.5)
	boss.perform(Boss.IGNITE)
	var barrel := _player.get_tree().get_nodes_in_group(EnvTarget.GROUP)[0] as EnvTarget
	check(barrel.is_breakable(), "control: the cylinder by the hero is whole")
	await _run(boss.tune(&"boss/ignite_windup") + 0.05)
	check(not barrel.is_breakable(), "§7а.4 the cylinder near the hero went off")
	_end()
	return true


func test_the_cleaner_s_mop_water_and_the_current() -> bool:
	var boss := await _begin()
	# Only the blows the test asks for: long pauses after each.
	for key: StringName in [&"boss/recover", &"boss/recover_mop"]:
		Tuning.add_modifier(SOURCE, key, Tuning.Op.SET, 100.0)
	boss.become(Boss.CLEANER)
	_player.global_position = AT + Vector3(0.0, 0.0, 2.5)
	boss.perform(Boss.MOP)
	await _run(boss.tune(&"boss/mop_windup") + 0.05, false)
	check_near(float(_taken.get(Boss.MOP_TAG, 0.0)), 20.0, "§7а.4 the mop: 20", 0.01)
	await _run(1.3)
	boss.perform(Boss.WATER)
	await _run(boss.tune(&"boss/water_windup") + 0.05)
	var puddles := WaterPuddle.all(boss)
	check(puddles.size() >= 3 and puddles.size() <= 4, "§7а.4 3-4 puddles: %d" % puddles.size())
	check_near(puddles[0].radius, 2.0, "of 2 m", 0.01)
	_player.global_position = puddles[0].centre
	boss.perform(Boss.PANEL)
	var left := boss.tune(&"boss/shock_windup")
	var waited := 0.0
	while waited < left + 0.05:
		await physics_frames(1)
		waited += 1.0 / 60.0
		_player.global_position = puddles[0].centre
	check_near(float(_taken.get(Boss.SHOCK_TAG, 0.0)), 15.0, "§7а.4 the current through the puddles: 15", 0.01)
	check(_player.is_stunned(), "and the stun")
	_end()
	return true


func test_the_concierge_s_tenants_and_grate() -> bool:
	var boss := await _begin()
	boss.become(Boss.CONCIERGE)
	var raised := [0]
	boss.alarm_raised.connect(func() -> void: raised[0] += 1)
	boss.perform(Boss.TENANTS)
	check_eq(raised[0], 1, "§7а.4 the scream before the tenants")
	await _run(boss.tune(&"boss/alarm_sec") + 0.05)
	var tenants: Array[Node] = _player.get_tree().get_nodes_in_group(Enemy.GROUP).filter(func(n: Node) -> bool: return n.has_meta(Boss.TENANT_META))
	check(tenants.size() >= 4 and tenants.size() <= 6, "§7а.4 4-6 tenants: %d" % tenants.size())
	check(boss.tenants_called, "once a persona")
	await _run(1.0)
	boss.perform(Boss.LOCK)
	await _run(boss.tune(&"boss/lock_windup") + 0.05)
	var grates: Array[Node] = _player.get_tree().get_nodes_in_group(BossGrate.GROUP)
	check_eq(grates.size(), 1, "§7а.4 a grate")
	var grate := grates[0] as BossGrate
	check_near(grate.rect.size.y, 18.0, "across the room", 0.01)
	check(not _arena.layout.is_free(grate.rect.get_center(), 0.4), "in everybody's way")
	await _run(boss.tune(&"boss/lock_sec") + 0.1)
	check(_player.get_tree().get_nodes_in_group(BossGrate.GROUP).is_empty(), "§7а.4 gone after 8 s")
	check(_arena.layout.is_free(grate.rect.get_center(), 0.4) if is_instance_valid(grate) else _arena.layout.blocks.is_empty(), "and the way open")
	_end()
	return true


func test_at_0_she_falls_down_the_chute_and_is_gone() -> bool:
	var boss := await _begin()
	var fell := [0]
	boss.fell.connect(func() -> void: fell[0] += 1)
	await _run(0.5)
	_hit(boss, 2000.0)
	check(not boss.health.is_dead(), "§7а.5 at 0 % she does not die")
	check(boss.is_falling(), "she falls")
	await _run(boss.tune(&"boss/fall_glitch") + 4.0)
	check_eq(fell[0], 1, "§7а.5 down the chute, told once")
	check(not is_instance_valid(boss) or boss.health.is_dead(), "and gone")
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
	check_near(wrapf(boss.drum_angle() - boss._face_turn(first), -PI, PI), 0.0, "the face of %s forward" % first, 0.01)
	check(boss.tool_in_hand(first), "its tool in her hand")
	await _run(0.5)
	_hit(boss, 900.0 * 0.26)
	await _run(boss.tune(&"boss/glitch_sec") + 0.4)
	var now := boss.persona
	check(now != first, "control: another persona")
	check_near(wrapf(boss.drum_angle() - boss._face_turn(now), -PI, PI), 0.0, "§7а.6 the drum turned to the face of %s" % now, 0.01)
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
	await _run(boss.tune(&"boss/glitch_sec") - boss.tune(&"boss/anim_tool_in") + 0.4)
	check_eq(boss.persona, Boss.CLEANER, "change_now: to the persona asked")
	check(boss.tool_in_hand(Boss.CLEANER), "§7а.7 the mop in her hand")
	_end()
	return true


## The tester: her randomness replays by the run's seed - the same seed, the
## same first persona and the same next one; never the clock.
func test_her_personas_replay_by_the_run_s_seed() -> bool:
	var seen: Array[String] = []
	for attempt in 2:
		var boss := await _begin()
		boss.seed_with(4242)
		var first := boss.persona
		boss.change_now()
		await _run(boss.tune(&"boss/glitch_sec") + 0.2)
		seen.append("%s>%s" % [first, boss.persona])
		_end()
	check_eq(seen[0], seen[1], "the same seed, the same personas")
	var firsts := {}
	for value in [1, 2, 3, 4, 5, 6, 7, 8]:
		var boss := await _begin()
		boss.seed_with(value)
		firsts[boss.persona] = true
		_end()
	check(firsts.size() >= 2, "another seed, another first persona: %d of 3" % firsts.size())
	return true

