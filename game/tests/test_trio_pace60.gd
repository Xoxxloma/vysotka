## Rules §7а.5 (task 60.4, the author: «трехликая стала интереснее, может ей скорости
## добавить в последней трети в разбегах и атаках как у бригады чтоб было интереснее»):
## in phase 3 (from `boss/phase_3_from`) the Triple-Faced goes ×`boss/phase_3_pace`
## 1.15, as the Brigade's phase 3 (Brigade.PACE): her walk, the cleaner's runs, the
## cook's «Выпад» faster; the windups of all three faces shorter. Phases 1-2 as before.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const BOSS_SCENE := preload("res://enemies/boss.tscn")
const SOURCE := &"test_trio_pace60"
const FRAME := 1.0 / 60.0
const PACE := 1.15

var _arena: Arena
var _player: Player


func _begin(at: Vector3, hero: Vector3) -> Boss:
	Tuning.remove_modifiers(SOURCE)
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	for knob: StringName in [&"boss/switch_sec_1", &"boss/switch_sec_2", &"boss/switch_sec_3_min", &"boss/switch_sec_3_max"]:
		Tuning.add_modifier(SOURCE, knob, Tuning.Op.SET, 1000.0)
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
	var boss := BOSS_SCENE.instantiate() as Boss
	boss.setup(_player, _arena.nav)
	boss.position = at
	add_node(boss)
	await physics_frames(2)
	boss.own_moves = false
	return boss


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	if _player != null and is_instance_valid(_player):
		for group: StringName in [Groups.ENEMIES, WaterPuddle.GROUP, BossKeysThrow.GROUP, BossKnife.KNIFE_GROUP, BossChunk.GROUP, Boss.BOILING.DROP_GROUP]:
			for node in _player.get_tree().get_nodes_in_group(group):
				if node is not Boss:
					node.queue_free()
	super()


func _until(condition: Callable, limit: float) -> bool:
	var waited := 0.0
	while not condition.call() and waited < limit:
		await physics_frames(1)
		waited += FRAME
		_player.health.heal(1000.0)
	return condition.call()


## The windup of `blow` as `who` in `phase`, seconds.
func _windup_of(boss: Boss, who: StringName, blow: StringName, phase: int) -> float:
	boss.phase = phase
	boss.become(who)
	boss.perform(blow)
	return boss.windup_left()


func test_the_knob() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, 4.0))
	check_near(boss.tune(&"boss/phase_3_pace"), PACE, "task 60.4: ×1.15 as the Brigade's phase 3")
	check_near(Brigade.PACE[2], PACE, "control: the Brigade's phase 3")
	return true


func test_the_windups_of_all_three_shorter_in_phase_3() -> bool:
	var boss := await _begin(Vector3(0.0, 0.0, -4.0), Vector3(0.0, 0.0, 4.0))
	var blows := {Boss.COOK: Boss.KNIVES, Boss.CLEANER: Boss.MOP, Boss.CONCIERGE: Boss.KEYS}
	for who: StringName in blows:
		var late := _windup_of(boss, who, blows[who], 2)
		var quick := _windup_of(boss, who, blows[who], 3)
		check(late > 0.3, "control: %s's %s winds up %.2f s in phase 2" % [who, blows[who], late])
		check_near(quick, late / PACE, "task 60.4: %s's %s in phase 3 ÷1.15" % [who, blows[who]], 0.02)
	# Phase 1 as before: the keys' own windup.
	check_near(_windup_of(boss, Boss.CONCIERGE, Boss.KEYS, 1), boss.tune(&"boss/concierge/keys_windup"), "phase 1 as before", 0.02)
	return true


func test_the_cleaner_runs_faster_in_phase_3() -> bool:
	var speeds: Array[float] = []
	for phase: int in [2, 3]:
		var boss := await _begin(Vector3(-10.0, 0.0, 0.0), Vector3(10.0, 0.0, 0.0))
		boss.phase = phase
		boss.become(Boss.CLEANER)
		boss.perform(Boss.CHARGE)
		check(await _until(func() -> bool: return boss.state == Boss.State.CHARGE, 2.0), "control: phase %d, her run" % phase)
		await physics_frames(4)
		speeds.append(Enemy.flat(boss.velocity).length())
		boss.queue_free()
		await physics_frames(2)
	check_near(speeds[0], 18.0, "control: phase 2 at charge_speed 18 (68.4; was 15)", 0.3)
	check_near(speeds[1], 18.0 * PACE, "task 60.4: phase 3 ×1.15", 0.3)
	return true


func test_the_cook_s_lunge_faster_in_phase_3() -> bool:
	var speeds: Array[float] = []
	for phase: int in [2, 3]:
		var boss := await _begin(Vector3(-4.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0))
		boss.phase = phase
		boss.become(Boss.COOK)
		boss.perform(Boss.LUNGE)
		check(await _until(func() -> bool: return boss.state == Boss.State.LUNGE, 2.0), "control: phase %d, «Выпад»" % phase)
		var fastest := 0.0
		while boss.state == Boss.State.LUNGE:
			await physics_frames(1)
			fastest = maxf(fastest, Enemy.flat(boss.velocity).length())
		speeds.append(fastest)
		boss.queue_free()
		await physics_frames(2)
	check_near(speeds[0], 28.0, "control: phase 2 at lunge_speed 28", 0.5)
	check_near(speeds[1], 28.0 * PACE, "task 60.4: phase 3 ×1.15", 0.5)
	return true


func test_her_walk_faster_in_phase_3() -> bool:
	var speeds: Array[float] = []
	for phase: int in [2, 3]:
		var boss := await _begin(Vector3(-12.0, 0.0, 0.0), Vector3(12.0, 0.0, 0.0))
		boss.phase = phase
		boss.become(Boss.CONCIERGE)
		await _until(func() -> bool: return Enemy.flat(boss.velocity).length() > 1.0, 2.0)
		await physics_frames(10)
		speeds.append(Enemy.flat(boss.velocity).length())
		boss.queue_free()
		await physics_frames(2)
	check(speeds[0] > 1.0, "control: phase 2, the concierge walks to him: %.2f m/s" % speeds[0])
	check_near(speeds[1], speeds[0] * PACE, "task 60.4: phase 3 ×1.15", 0.15)
	return true
