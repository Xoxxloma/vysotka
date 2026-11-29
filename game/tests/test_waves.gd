extends TestCase

const DT := 1.0 / 60.0


## Stands in for the Enemy contract (setup / spawn_in / is_active) so these tests
## do not depend on the real enemies.
class WaveStubEnemy:
	extends Node3D

	var target: Node3D
	var nav: RoomNav
	var spawn_duration: float = -1.0
	var set_up_before_tree: bool = false
	var in_tree_at_spawn_in: bool = false

	func setup(p_target: Node3D, p_nav: RoomNav) -> void:
		target = p_target
		nav = p_nav
		set_up_before_tree = not is_inside_tree()

	func spawn_in(duration: float) -> void:
		spawn_duration = duration
		in_tree_at_spawn_in = is_inside_tree()

	func is_active() -> bool:
		return true


## A boss-like stub: announces reinforcements with summoned() before they enter the tree.
class SummonerStub:
	extends WaveStubEnemy

	@warning_ignore("unused_signal")
	signal summoned(enemy: Node3D)


## Follows the garrison contract of the real enemies: spawn_dormant / wake / is_dormant.
class SleeperStub:
	extends WaveStubEnemy

	var dormant: bool = false
	var put_to_sleep: bool = false
	var wake_delay: float = -1.0
	var wake_calls: int = 0

	func spawn_dormant() -> void:
		dormant = true
		put_to_sleep = true

	func wake(delay: float) -> void:
		dormant = false
		wake_delay = delay
		wake_calls += 1

	func is_dormant() -> bool:
		return dormant


## The halls of the garrison tests: a plain 40 x 20 m room, a hall at each end
## and a corridor between them where the target starts.
const WEST := Rect2(-20.0, -10.0, 12.0, 20.0)
const EAST := Rect2(8.0, -10.0, 12.0, 20.0)
const WEST_POSTS: Array[Vector3] = [Vector3(-15.0, 0.0, -5.0), Vector3(-15.0, 0.0, 5.0), Vector3(-12.0, 0.0, 0.0)]
const EAST_POSTS: Array[Vector3] = [Vector3(15.0, 0.0, -5.0), Vector3(15.0, 0.0, 5.0), Vector3(12.0, 0.0, 0.0)]

var _arena: Arena
var _target: Node3D
var _director: WaveDirector


func _stub_node(kind: StringName, summoner: bool = false, sleeper: bool = false) -> WaveStubEnemy:
	var root: WaveStubEnemy = SummonerStub.new() if summoner else WaveStubEnemy.new()
	if sleeper:
		root.free()
		root = SleeperStub.new()
	root.name = "Stub"
	root.set_meta(&"kind", kind)
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	root.add_child(health)
	health.owner = root
	return root


func _stub_scene(kind: StringName, summoner: bool = false, sleeper: bool = false) -> PackedScene:
	var root := _stub_node(kind, summoner, sleeper)
	var scene := PackedScene.new()
	var error := scene.pack(root)
	root.free()
	if error != OK:
		failures.append("could not pack the stub enemy scene: %s" % error)
	return scene


func _wave(scene: PackedScene, count: int) -> WaveDef:
	return WaveDef.new().add(scene, count)


## Arena, a target with Health and a director. `layout` null means the default test room.
func _setup(target_at: Vector3, layout: RoomLayout = null) -> void:
	_arena = Arena.new()
	_arena.layout = layout
	add_node(_arena)
	_target = Node3D.new()
	var health := Health.new()
	health.name = "Health"
	_target.add_child(health)
	add_node(_target)
	_target.global_position = target_at
	_director = WaveDirector.new()
	add_node(_director)


func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _kill(enemy: Node3D) -> void:
	var health := enemy.get_node(^"Health") as Health
	health.apply_hit(HitInfo.make(99.0, HitInfo.KIND_MELEE))


func _kill_all() -> void:
	for enemy in _director.get_enemies():
		_kill(enemy)


func _tuned(key: StringName) -> float:
	if not Tuning.has_key(key):
		failures.append("Tuning key `%s` is not registered by the director" % key)
		return 0.0
	return Tuning.f(key, 0.0)


func _is_room_spawn(point: Vector3) -> bool:
	for spawn in _arena.get_enemy_spawns():
		if spawn.distance_to(point) < 0.001:
			return true
	return false


func test_tuning_keys_are_registered_on_ready() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	for key: StringName in WaveDirector.TUNING_DEFAULTS:
		check(Tuning.has_key(key), "`%s` is registered in _ready" % key)
	return true


func test_first_wave_follows_the_enemy_contract() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var started: Array[Vector2i] = []
	var bus_started: Array[Vector2i] = []
	var on_started := func(index: int, total: int) -> void: started.append(Vector2i(index, total))
	var on_bus := func(index: int, total: int) -> void: bus_started.append(Vector2i(index, total))
	_director.wave_started.connect(on_started)
	Events.wave_started.connect(on_bus)
	check_eq(_director.wave_index, -1, "no wave before start")
	check(not _director.is_running(), "not running before start")

	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 3)]
	_director.start(waves, _arena, _target, _rng(1))
	Events.wave_started.disconnect(on_bus)

	check(_director.is_running(), "running after start")
	check_eq(_director.wave_index, 0, "first wave index")
	check_eq(_director.wave_count, 1, "wave count")
	check_eq(_director.alive_count(), 3, "all enemies of the wave are alive")
	check_eq(str(started), str([Vector2i(0, 1)]), "wave_started(0, 1) on the director")
	check_eq(str(bus_started), str([Vector2i(0, 1)]), "wave_started(0, 1) on Events")

	var telegraph := _tuned(&"wave/spawn_telegraph")
	var seen_points: Array[Vector3] = []
	for node in _director.get_enemies():
		var enemy := node as WaveStubEnemy
		check(enemy.target == _target, "setup passes the target")
		check(enemy.nav == _arena.nav, "setup passes the room nav")
		check(enemy.set_up_before_tree, "setup runs before add_child")
		check(enemy.in_tree_at_spawn_in, "spawn_in runs after add_child")
		check_near(enemy.spawn_duration, telegraph, "spawn_in gets wave/spawn_telegraph")
		check(_is_room_spawn(enemy.global_position), "enemy stands on a room spawn point")
		check(not seen_points.has(enemy.global_position), "three enemies use three different points")
		seen_points.append(enemy.global_position)
	return true


func test_next_wave_only_after_the_whole_wave_is_dead() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 3), _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	var first := _director.get_enemies()
	_kill(first[0])
	_kill(first[1])
	_director.advance(1.0)
	check_eq(_director.wave_index, 0, "one survivor holds the wave")
	check_eq(_director.alive_count(), 1, "one enemy left")
	_kill(first[2])
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "next wave right after the last kill")
	check_eq(_director.alive_count(), 2, "second wave is alive")
	for node in _director.get_enemies():
		check_eq(node.get_meta(&"kind"), &"b", "second wave spawns its own enemies")
	return true


func test_next_wave_on_timeout() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 3), _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	var timeout := _tuned(&"wave/timeout")
	_director.advance(timeout - 0.5)
	check_eq(_director.wave_index, 0, "still the first wave before the timeout")
	_director.advance(1.0)
	check_eq(_director.wave_index, 1, "timeout brings the next wave")
	check_eq(_director.alive_count(), 5, "survivors stay next to the new wave")
	return true


func test_cleared_once_and_only_after_the_clear_beat() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	var bus_count := [0]
	var on_bus := func() -> void: bus_count[0] += 1
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	Events.room_cleared.connect(on_bus)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	var beat := _tuned(&"wave/clear_beat")
	check(beat > 0.3, "the default clear beat leaves room for this test")

	_director.advance(5.0)
	check_eq(cleared_count[0], 0, "not cleared while enemies live")
	_kill_all()
	_director.advance(DT)
	check_eq(cleared_count[0], 0, "not cleared on the tick of the last kill")
	check(_director.is_running(), "the clear beat still counts as running")
	_director.advance(beat - 0.1)
	check_eq(cleared_count[0], 0, "not cleared before the clear beat ends")
	_director.advance(0.2)
	check_eq(cleared_count[0], 1, "cleared after the clear beat")
	check_eq(bus_count[0], 1, "room_cleared on Events")
	check(not _director.is_running(), "not running once cleared")
	_director.advance(10.0)
	check_eq(cleared_count[0], 1, "cleared is emitted once")
	check_eq(bus_count[0], 1, "room_cleared is emitted once")
	Events.room_cleared.disconnect(on_bus)
	return true


func test_last_wave_waits_for_survivors_of_earlier_waves() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2), _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	var timeout := _tuned(&"wave/timeout")
	_director.advance(timeout + 0.1)
	check_eq(_director.wave_index, 1, "the last wave came by timeout")
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"b":
			_kill(node)
	_director.advance(timeout * 3.0)
	check_eq(cleared_count[0], 0, "the last wave has no timeout and survivors block the clear")
	check(_director.is_running(), "still running")
	_kill_all()
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "cleared when everyone is dead")
	return true


## Order of enemy kinds and their positions for one seed.
func _spawn_record(seed_value: int) -> Array[String]:
	_setup(Vector3(0.0, 0.0, 4.5))
	var wave := WaveDef.new().add(_stub_scene(&"a"), 3).add(_stub_scene(&"b"), 4)
	var waves: Array[WaveDef] = [wave]
	_director.start(waves, _arena, _target, _rng(seed_value))
	var record: Array[String] = []
	for node in _director.get_enemies():
		record.append("%s@%.3f,%.3f" % [node.get_meta(&"kind"), node.global_position.x, node.global_position.z])
	return record


func test_same_seed_gives_the_same_points_and_order() -> bool:
	seed(1)
	var first := _spawn_record(77)
	seed(2)  # the global generator must not matter
	var second := _spawn_record(77)
	check_eq(first.size(), 7, "all seven enemies spawned")
	check_eq(second, first, "same seed, same kinds and positions")
	var different := false
	for other_seed in [78, 79, 80, 81]:
		different = different or _spawn_record(other_seed) != first
	check(different, "other seeds change the layout")
	var kinds: Array[String] = []
	for line in first:
		kinds.append(line.get_slice("@", 0))
	check_eq("".join(kinds), "aaabbbb", "enemies come in entry order")
	return true


func test_target_death_stops_the_director() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2), _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	(_target.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_BULLET))
	check(not _director.is_running(), "stops when the target dies")
	check_eq(_director.alive_count(), 2, "living enemies are left alone")
	_kill_all()
	_director.advance(100.0)
	check_eq(_director.wave_index, 0, "no new wave after the target died")
	check_eq(_director.alive_count(), 0, "nothing was spawned")
	check_eq(cleared_count[0], 0, "a dead target never clears the room")
	return true


func test_spawns_keep_the_minimum_distance() -> bool:
	# Default spawns: (-4, -3.5), (0, -4.5), (4, -3.5). Only the first is 5 m away from here.
	_setup(Vector3(4.0, 0.0, -3.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 4)]
	_director.start(waves, _arena, _target, _rng(5))
	var only_valid := Vector3(-4.0, 0.0, -3.5)
	var spread := _tuned(&"wave/spawn_spread")
	var enemies := _director.get_enemies()
	check_eq(enemies.size(), 4, "all four spawned")
	var on_the_point := 0
	for i in enemies.size():
		var at := enemies[i].global_position
		check(at.distance_to(only_valid) <= spread + 0.001, "enemy %d is at the only far point" % i)
		check(_arena.layout.is_free(Vector2(at.x, at.z), WaveDirector.ENEMY_RADIUS), "enemy %d is on free floor" % i)
		if at.distance_to(only_valid) < 0.001:
			on_the_point += 1
		for j in range(i + 1, enemies.size()):
			check(at.distance_to(enemies[j].global_position) > 0.5, "enemies %d and %d do not overlap" % [i, j])
	check_eq(on_the_point, 1, "only the first enemy stands exactly on the point")
	return true


func test_farthest_point_when_all_are_too_close() -> bool:
	var layout := RoomLayout.new()
	layout.size = Vector2(12.0, 8.0)
	layout.enemy_spawns = PackedVector2Array([Vector2(1.0, 0.0), Vector2(-3.0, 0.0), Vector2(0.0, 2.0)])
	_setup(Vector3.ZERO, layout)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(3))
	var enemy := _director.get_enemies()[0]
	check(enemy.global_position.distance_to(Vector3(-3.0, 0.0, 0.0)) < 0.001, "the farthest point is the fallback")
	return true


func test_stop_removes_living_enemies() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 3)]
	_director.start(waves, _arena, _target, _rng(1))
	var enemies := _director.get_enemies()
	_director.stop()
	check_eq(_director.alive_count(), 0, "no enemies after stop")
	check(not _director.is_running(), "not running after stop")
	check_eq(_director.wave_index, -1, "wave index is reset")
	await frames(2)
	for enemy in enemies:
		check(not is_instance_valid(enemy), "stopped enemies are freed")
	_director.advance(100.0)
	check_eq(cleared_count[0], 0, "stop never reports a clear")
	return true


func test_enemy_freed_without_dying_does_not_hold_the_wave() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2), _wave(_stub_scene(&"b"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	for enemy in _director.get_enemies():
		enemy.free()
	check_eq(_director.alive_count(), 0, "freed enemies are not counted")
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "the next wave starts")
	return true


func test_summoned_enemy_holds_the_floor() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"boss", true), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	var boss := _director.get_enemies()[0]
	check(boss.has_signal(&"summoned"), "the stub boss can summon")

	# The boss announces the summon before adding it to the tree, as the contract says.
	var summon := _stub_node(&"summon")
	boss.emit_signal(&"summoned", summon)
	check_eq(_director.alive_count(), 2, "the summon is counted before it enters the tree")
	_director.add_child(summon)
	boss.emit_signal(&"summoned", summon)
	check_eq(_director.alive_count(), 2, "announcing it twice does not count it twice")

	_kill(boss)
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.5)
	check_eq(cleared_count[0], 0, "the floor is not cleared while the summon lives")
	check(_director.is_running(), "still running")
	_kill(summon)
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "cleared once the summon is dead")
	_director.advance(5.0)
	check_eq(cleared_count[0], 1, "and only once")
	return true


func test_adopted_enemy_freed_before_entering_the_tree() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	var orphan := _stub_node(&"orphan")
	_director.adopt(orphan)
	check_eq(_director.alive_count(), 2, "adopted")
	orphan.free()
	_kill_all_valid()
	_director.advance(DT)
	check_eq(_director.alive_count(), 0, "a freed adoptee does not hold the floor")
	return true


func _kill_all_valid() -> void:
	for enemy: Variant in _director.get_enemies():
		if is_instance_valid(enemy):
			_kill(enemy)


func test_adopt_is_ignored_when_not_running() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var stray := _stub_node(&"stray")
	add_node(stray)
	_director.adopt(stray)
	check_eq(_director.alive_count(), 0, "nothing is adopted before start()")
	return true


func test_reinforcement_joins_the_fight_and_holds_the_floor() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	var started_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2), _wave(_stub_scene(&"b"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(3.0)
	_director.wave_started.connect(func(_index: int, _total: int) -> void: started_count[0] += 1)

	var added := _director.reinforce(WaveDef.new().add(_stub_scene(&"r"), 2).add(_stub_scene(&"s"), 1))
	check_eq(added, 3, "reinforce returns how many it spawned")
	check_eq(_director.alive_count(), 5, "the reinforcement stands next to the wave")
	check_eq(_director.wave_index, 0, "the wave index is untouched")
	check_eq(_director.wave_count, 2, "the wave count is untouched")
	check_eq(started_count[0], 0, "a reinforcement is not a wave: no wave_started")
	var telegraph := _tuned(&"wave/spawn_telegraph")
	var min_distance := _tuned(&"wave/min_spawn_distance")
	var spread := _tuned(&"wave/spawn_spread")
	var kinds := ""
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"a":
			continue
		kinds += String(node.get_meta(&"kind"))
		var enemy := node as WaveStubEnemy
		check(enemy.target == _target, "a reinforcement gets the target")
		check(enemy.set_up_before_tree, "setup runs before add_child")
		check_near(enemy.spawn_duration, telegraph, "a reinforcement is telegraphed like a wave")
		var from_target := enemy.global_position.distance_to(_target.global_position)
		check(from_target >= min_distance - spread - 0.001, "a reinforcement keeps away from the target")
	check_eq(kinds, "rrs", "reinforcements come in entry order")

	# The wave timer was not reset: 3 s were spent before the reinforcement.
	_director.advance(_tuned(&"wave/timeout") - 3.5)
	check_eq(_director.wave_index, 0, "still the first wave just before its timeout")
	_director.advance(1.0)
	check_eq(_director.wave_index, 1, "the timeout counts from the wave start, not from the reinforcement")

	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"a" or node.get_meta(&"kind") == &"b":
			_kill(node)
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.5)
	check_eq(cleared_count[0], 0, "the floor is not cleared while the reinforcement lives")
	check(_director.is_running(), "still running")
	_kill_all()
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "cleared once the reinforcement is dead")
	return true


func test_reinforce_does_nothing_outside_a_fight() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var extra := _wave(_stub_scene(&"r"), 2)
	check_eq(_director.reinforce(extra), 0, "nothing before start()")
	check_eq(_director.alive_count(), 0, "and nobody was spawned")

	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.reinforce(null), 0, "a null wave spawns nothing")
	check_eq(_director.reinforce(WaveDef.new()), 0, "an empty wave spawns nothing")
	_kill_all()
	_director.advance(DT)
	check_eq(_director.reinforce(extra), 0, "nothing during the clear beat")
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(_director.reinforce(extra), 0, "nothing on a cleared floor")
	check_eq(_director.alive_count(), 0, "the cleared floor stays empty")

	_director.start(waves, _arena, _target, _rng(1))
	(_target.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_BULLET))
	check_eq(_director.reinforce(extra), 0, "nothing once the target is dead")
	check_eq(_director.alive_count(), 1, "only the wave enemy is there")
	_director.stop()
	check_eq(_director.reinforce(extra), 0, "nothing after stop()")
	return true


## A target removed from the game between two ticks: the director has not noticed yet.
func test_reinforce_does_nothing_when_the_target_is_gone() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 1, "the wave is being fought")
	_target.free()
	check_eq(_director.reinforce(_wave(_stub_scene(&"r"), 2)), 0, "nothing when the target is gone")
	check_eq(_director.alive_count(), 1, "nobody was spawned for a missing target")
	return true


## Positions of a reinforcement called after the first wave of one seed.
func _reinforcement_record(seed_value: int) -> Array[String]:
	_setup(Vector3(0.0, 0.0, 4.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2)]
	_director.start(waves, _arena, _target, _rng(seed_value))
	_director.reinforce(WaveDef.new().add(_stub_scene(&"r"), 3).add(_stub_scene(&"s"), 4))
	var record: Array[String] = []
	for node in _director.get_enemies():
		if node.get_meta(&"kind") != &"a":
			record.append("%s@%.3f,%.3f" % [node.get_meta(&"kind"), node.global_position.x, node.global_position.z])
	return record


func test_same_seed_gives_the_same_reinforcement_points() -> bool:
	seed(1)
	var first := _reinforcement_record(77)
	seed(2)  # the global generator must not matter
	var second := _reinforcement_record(77)
	check_eq(first.size(), 7, "all seven reinforcements spawned")
	check_eq(second, first, "same seed, same reinforcement positions")
	var different := false
	for other_seed in [78, 79, 80, 81]:
		different = different or _reinforcement_record(other_seed) != first
	check(different, "other seeds change the reinforcement layout")
	return true


func _sleeper_scene(kind: StringName) -> PackedScene:
	return _stub_scene(kind, false, true)


func _garrison(scene: PackedScene, count: int, zone: Rect2, posts: Array[Vector3], awake: bool = false) -> WaveDef:
	var def := WaveDef.new().add(scene, count)
	def.zone = zone
	def.posts = PackedVector3Array(posts)
	def.awake_at_start = awake
	return def


## The plain two-hall room with the target in the corridor between the halls.
func _setup_halls() -> void:
	var layout := RoomLayout.new()
	layout.size = Vector2(40.0, 20.0)
	_setup(Vector3.ZERO, layout)


func _garrison_kinds(index: int) -> String:
	var kinds := ""
	for node in _director.get_garrison_enemies(index):
		kinds += String(node.get_meta(&"kind"))
	return kinds


func _dormant_count(index: int) -> int:
	var count := 0
	for node in _director.get_garrison_enemies(index):
		if (node as SleeperStub).is_dormant():
			count += 1
	return count


func test_garrisons_stand_asleep_from_the_start() -> bool:
	_setup_halls()
	check(_tuned(&"wave/alert_delay") > 0.0, "wave/alert_delay is registered")
	var started := [0]
	var woken: Array[int] = []
	_director.wave_started.connect(func(_index: int, _total: int) -> void: started[0] += 1)
	_director.garrison_woken.connect(func(index: int) -> void: woken.append(index))
	var waves: Array[WaveDef] = [
		_garrison(_sleeper_scene(&"w"), 3, WEST, WEST_POSTS),
		_garrison(_sleeper_scene(&"e"), 2, EAST, EAST_POSTS),
	]
	check(waves[0].is_garrison(), "a wave with a zone is a garrison")
	check(not WaveDef.new().is_garrison(), "a wave without a zone is not")
	_director.start(waves, _arena, _target, _rng(1))

	check(_director.is_running(), "a floor of garrisons is running")
	check_eq(_director.garrison_count(), 2, "both garrisons are counted")
	check_eq(_director.garrisons_cleared(), 0, "none is cleared")
	check_eq(_director.wave_count, 0, "garrisons are not counted as waves")
	check_eq(_director.wave_index, -1, "there is no current wave")
	check_eq(started[0], 0, "no wave_started for a garrison")
	check_eq(_director.alive_count(), 5, "every garrison is placed at start()")
	check_eq(_director.get_enemies().size(), 5, "get_enemies includes the sleepers")
	check_eq(_garrison_kinds(0), "www", "the first garrison has its own enemies")
	check_eq(_garrison_kinds(1), "ee", "and the second its own")

	var seen: Array[Vector3] = []
	for index in 2:
		var posts := WEST_POSTS if index == 0 else EAST_POSTS
		check(not _director.is_garrison_awake(index), "garrison %d is asleep" % index)
		for node in _director.get_garrison_enemies(index):
			var enemy := node as SleeperStub
			check(enemy.put_to_sleep and enemy.is_dormant(), "a garrison enemy is spawned dormant")
			check_near(enemy.spawn_duration, -1.0, "and gets no spawn telegraph")
			check(enemy.target == _target, "setup passes the target")
			check(enemy.set_up_before_tree, "setup runs before add_child")
			check(posts.has(enemy.global_position), "it stands on a post of its garrison")
			check(not seen.has(enemy.global_position), "one enemy per post")
			seen.append(enemy.global_position)

	_director.advance(_tuned(&"wave/timeout") * 3.0)
	check_eq(_dormant_count(0) + _dormant_count(1), 5, "time alone wakes nobody, the wave timeout included")
	check_eq(woken.size(), 0, "no garrison_woken")
	check(not _director.is_garrison_awake(-1) and not _director.is_garrison_awake(2), "an index out of range is not awake")
	return true


func test_target_entering_a_zone_wakes_only_that_garrison() -> bool:
	_setup_halls()
	var woken: Array[int] = []
	_director.garrison_woken.connect(func(index: int) -> void: woken.append(index))
	var waves: Array[WaveDef] = [
		_garrison(_sleeper_scene(&"w"), 3, WEST, WEST_POSTS),
		_garrison(_sleeper_scene(&"e"), 2, EAST, EAST_POSTS),
	]
	_director.start(waves, _arena, _target, _rng(1))
	_target.global_position = Vector3(-7.5, 0.0, 0.0)
	_director.advance(DT)
	check_eq(woken.size(), 0, "half a metre outside the zone wakes nobody")

	_target.global_position = Vector3(-8.5, 0.0, 9.0)
	_director.advance(DT)
	check_eq(str(woken), str([0]), "entering the west hall wakes garrison 0")
	check(_director.is_garrison_awake(0), "it is awake")
	check(not _director.is_garrison_awake(1), "the other garrison is not")
	check_eq(_dormant_count(0), 0, "every member of the entered garrison is woken")
	check_eq(_dormant_count(1), 2, "the other garrison sleeps on")
	for node in _director.get_garrison_enemies(0):
		var enemy := node as SleeperStub
		check_near(enemy.wake_delay, _tuned(&"wave/alert_delay"), "wake gets wave/alert_delay")
		check_eq(enemy.wake_calls, 1, "woken once")

	_director.advance(DT)
	_director.advance(DT)
	check_eq(str(woken), str([0]), "staying in the zone does not wake it again")
	check_eq((_director.get_garrison_enemies(0)[0] as SleeperStub).wake_calls, 1, "and wake is not called again")

	_target.global_position = Vector3(10.0, 0.0, -3.0)
	_director.advance(DT)
	check_eq(str(woken), str([0, 1]), "the east hall wakes garrison 1")
	check_eq(_dormant_count(1), 0, "all of it")
	return true


func test_hurting_a_member_wakes_its_garrison() -> bool:
	_setup_halls()
	var woken: Array[int] = []
	_director.garrison_woken.connect(func(index: int) -> void: woken.append(index))
	var waves: Array[WaveDef] = [
		_garrison(_sleeper_scene(&"w"), 3, WEST, WEST_POSTS),
		_garrison(_sleeper_scene(&"e"), 3, EAST, EAST_POSTS),
	]
	_director.start(waves, _arena, _target, _rng(1))
	var west := _director.get_garrison_enemies(0)
	(west[1].get_node(^"Health") as Health).apply_hit(HitInfo.make(0.25, HitInfo.KIND_BULLET))
	check_eq(str(woken), str([0]), "a hurt member wakes its garrison at once, without a tick")
	check_eq(_dormant_count(0), 0, "the whole group is up")
	check_eq(_dormant_count(1), 3, "the other garrison is not")
	(west[1].get_node(^"Health") as Health).apply_hit(HitInfo.make(0.25, HitInfo.KIND_BULLET))
	(west[2].get_node(^"Health") as Health).apply_hit(HitInfo.make(0.25, HitInfo.KIND_BULLET))
	check_eq(str(woken), str([0]), "more hits do not wake it again")
	check_eq((west[0] as SleeperStub).wake_calls, 1, "wake is called once per enemy")

	var east := _director.get_garrison_enemies(1)
	_kill(east[0])
	check_eq(str(woken), str([0, 1]), "killing a sleeper in one hit wakes the rest of its garrison")
	check_eq(_director.get_garrison_enemies(1).size(), 2, "the dead one is no longer a member")
	check_eq(_dormant_count(1), 0, "the survivors are awake")
	return true


func test_awake_at_start_garrison_fights_at_once() -> bool:
	_setup_halls()
	var woken: Array[int] = []
	_director.garrison_woken.connect(func(index: int) -> void: woken.append(index))
	var waves: Array[WaveDef] = [
		_garrison(_sleeper_scene(&"w"), 2, WEST, WEST_POSTS, true),
		_garrison(_sleeper_scene(&"e"), 2, EAST, EAST_POSTS),
	]
	_director.start(waves, _arena, _target, _rng(1))
	check(_director.is_garrison_awake(0), "it is awake from the start")
	check(not _director.is_garrison_awake(1), "the ordinary garrison is asleep")
	for node in _director.get_garrison_enemies(0):
		var enemy := node as SleeperStub
		check(not enemy.put_to_sleep, "an awake garrison is never put to sleep")
		check_near(enemy.spawn_duration, _tuned(&"wave/spawn_telegraph"), "it gets the usual spawn telegraph")
		check(WEST_POSTS.has(enemy.global_position), "and still stands on its posts")
	_target.global_position = Vector3(-12.0, 0.0, 3.0)
	_director.advance(DT)
	(_director.get_garrison_enemies(0)[0].get_node(^"Health") as Health).apply_hit(HitInfo.make(0.25, HitInfo.KIND_MELEE))
	check_eq(woken.size(), 0, "a garrison that starts awake never reports waking")
	check_eq((_director.get_garrison_enemies(0)[0] as SleeperStub).wake_calls, 0, "and wake is never called on it")
	return true


func test_garrison_without_the_dormant_contract_starts_awake() -> bool:
	_setup_halls()
	var woken: Array[int] = []
	_director.garrison_woken.connect(func(index: int) -> void: woken.append(index))
	var waves: Array[WaveDef] = [_garrison(_stub_scene(&"plain"), 2, WEST, WEST_POSTS)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 2, "the garrison is placed")
	check(_director.is_garrison_awake(0), "enemies that cannot sleep make an awake garrison")
	for node in _director.get_garrison_enemies(0):
		check_near((node as WaveStubEnemy).spawn_duration, _tuned(&"wave/spawn_telegraph"), "they come in through spawn_in")
	_target.global_position = Vector3(-12.0, 0.0, 3.0)
	_director.advance(DT)
	check_eq(woken.size(), 0, "and it is not reported as woken later")
	return true


func test_floor_is_cleared_only_when_the_sleepers_are_dead() -> bool:
	_setup_halls()
	var cleared_count := [0]
	var garrisons_done: Array[int] = []
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	_director.garrison_cleared.connect(func(index: int) -> void: garrisons_done.append(index))
	var waves: Array[WaveDef] = [
		_garrison(_sleeper_scene(&"w"), 2, WEST, WEST_POSTS),
		_garrison(_sleeper_scene(&"e"), 2, EAST, EAST_POSTS),
	]
	_director.start(waves, _arena, _target, _rng(1))
	var east := _director.get_garrison_enemies(1)
	_kill(east[0])
	check_eq(garrisons_done.size(), 0, "one survivor keeps its garrison uncleared")
	_kill(east[1])
	check_eq(str(garrisons_done), str([1]), "garrison_cleared when its last member dies")
	check_eq(_director.garrisons_cleared(), 1, "one garrison is cleared")
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 1.0)
	check_eq(cleared_count[0], 0, "the floor is not cleared while a sleeping garrison lives")
	check(_director.is_running(), "still running")
	check_eq(_dormant_count(0), 2, "the far garrison is still asleep")

	for enemy in _director.get_garrison_enemies(0):
		_kill(enemy)
	check_eq(str(garrisons_done), str([1, 0]), "the second garrison is cleared")
	check_eq(_director.garrisons_cleared(), 2, "both are")
	_director.advance(DT)
	check_eq(cleared_count[0], 0, "not before the clear beat")
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "cleared when everybody is dead")
	return true


func test_ordinary_waves_run_next_to_a_garrison() -> bool:
	_setup_halls()
	var cleared_count := [0]
	var started: Array[Vector2i] = []
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	_director.wave_started.connect(func(index: int, total: int) -> void: started.append(Vector2i(index, total)))
	var waves: Array[WaveDef] = [
		_wave(_stub_scene(&"a"), 2),
		_garrison(_sleeper_scene(&"g"), 2, EAST, EAST_POSTS),
		_wave(_stub_scene(&"b"), 1),
	]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.wave_count, 2, "only the ordinary waves are counted")
	check_eq(_director.garrison_count(), 1, "one garrison")
	check_eq(_director.alive_count(), 4, "the first wave and the garrison are there from the start")
	check_eq(str(started), str([Vector2i(0, 2)]), "wave_started(0, 2)")

	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"a":
			_kill(node)
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "a living garrison does not hold the next wave back")
	check_eq(str(started), str([Vector2i(0, 2), Vector2i(1, 2)]), "wave_started(1, 2)")
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"b":
			_kill(node)
	_director.advance(DT)
	_director.advance(_tuned(&"wave/timeout") * 2.0)
	check_eq(cleared_count[0], 0, "the waves are over but the garrison lives: not cleared")
	check_eq(_dormant_count(0), 2, "and the timeout did not wake it")
	check(_director.is_running(), "still running")
	check_eq(_director.reinforce(_wave(_stub_scene(&"r"), 1)), 1, "a reinforcement can still come")
	check_eq(_director.get_garrison_enemies(0).size(), 2, "it is not a member of the garrison")
	_kill_all()
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "cleared once everybody is dead")
	return true


func test_wave_timeout_ignores_the_garrison() -> bool:
	_setup_halls()
	var waves: Array[WaveDef] = [
		_garrison(_sleeper_scene(&"g"), 2, EAST, EAST_POSTS),
		_wave(_stub_scene(&"a"), 2),
		_wave(_stub_scene(&"b"), 1),
	]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/timeout") - 0.5)
	check_eq(_director.wave_index, 0, "still the first wave before its timeout")
	_director.advance(1.0)
	check_eq(_director.wave_index, 1, "the timeout brings the next ordinary wave")
	check_eq(_director.alive_count(), 5, "next to the survivors and the garrison")
	check_eq(_dormant_count(0), 2, "the garrison sleeps through it")
	return true


func test_empty_floor_of_garrisons_is_cleared_at_once() -> bool:
	_setup_halls()
	var cleared_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var empty := WaveDef.new()
	empty.zone = WEST
	var waves: Array[WaveDef] = [empty]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.garrison_count(), 1, "the empty garrison is counted")
	check_eq(_director.garrisons_cleared(), 1, "and counts as cleared")
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "a floor with nobody on it is cleared after the beat")
	return true


func test_stop_forgets_the_garrisons_quietly() -> bool:
	_setup_halls()
	var signals := [0]
	_director.garrison_cleared.connect(func(_index: int) -> void: signals[0] += 1)
	_director.garrison_woken.connect(func(_index: int) -> void: signals[0] += 1)
	var waves: Array[WaveDef] = [_garrison(_sleeper_scene(&"w"), 3, WEST, WEST_POSTS)]
	_director.start(waves, _arena, _target, _rng(1))
	var old := _director.get_garrison_enemies(0)
	_director.stop()
	check_eq(_director.garrison_count(), 0, "no garrisons after stop")
	check_eq(_director.get_garrison_enemies(0).size(), 0, "and no members")

	# The next floor starts in the same tick; the old enemies are still waiting to be freed.
	_director.start(waves, _arena, _target, _rng(2))
	(old[0].get_node(^"Health") as Health).apply_hit(HitInfo.make(0.25, HitInfo.KIND_BULLET))
	check(not _director.is_garrison_awake(0), "a leftover of the old floor does not wake the new garrison")
	await frames(2)
	check_eq(signals[0], 0, "stop reports no garrison as cleared or woken")
	check_eq(_director.alive_count(), 3, "the new garrison is intact")
	return true


## Positions of a garrison of `count` on three posts for one seed.
func _garrison_record(seed_value: int, count: int = 5) -> Array[String]:
	_setup_halls()
	var waves: Array[WaveDef] = [_garrison(_sleeper_scene(&"w"), count, WEST, WEST_POSTS)]
	_director.start(waves, _arena, _target, _rng(seed_value))
	var record: Array[String] = []
	for node in _director.get_garrison_enemies(0):
		record.append("%.3f,%.3f" % [node.global_position.x, node.global_position.z])
	return record


func test_same_seed_gives_the_same_posts() -> bool:
	seed(1)
	var first := _garrison_record(77)
	seed(2)  # the global generator must not matter
	var second := _garrison_record(77)
	check_eq(first.size(), 5, "all five stand")
	check_eq(second, first, "same seed, same posts")
	var different := false
	for other_seed in [78, 79, 80, 81]:
		different = different or _garrison_record(other_seed) != first
	check(different, "other seeds change who stands where")
	# Two enemies on three posts: nothing is spread, only the order of the posts differs.
	var pair := _garrison_record(77, 2)
	check_eq(_garrison_record(77, 2), pair, "same seed, same two posts")
	var other_posts := false
	for other_seed in [78, 79, 80, 81, 82, 83]:
		other_posts = other_posts or _garrison_record(other_seed, 2) != pair
	check(other_posts, "the order of the posts comes from the seed")
	_garrison_record(77)
	var spread := _tuned(&"wave/spawn_spread")
	for node in _director.get_garrison_enemies(0):
		var at := node.global_position
		var nearest := INF
		for post in WEST_POSTS:
			nearest = minf(nearest, at.distance_to(post))
		check(nearest <= spread + 0.001, "more enemies than posts: the extra ones stand around a post")
		check(WEST.has_point(Vector2(at.x, at.z)), "inside the zone")
	return true


## The zone is a rectangle on the floor: its y is world Z, not height.
func test_zone_is_measured_along_world_z() -> bool:
	_setup_halls()
	var north := Rect2(-20.0, -10.0, 40.0, 8.0)  # z from -10 to -2
	var posts: Array[Vector3] = [Vector3(-5.0, 0.0, -6.0), Vector3(5.0, 0.0, -6.0)]
	var waves: Array[WaveDef] = [_garrison(_sleeper_scene(&"n"), 2, north, posts)]
	_target.global_position = Vector3(0.0, 0.0, 5.0)
	_director.start(waves, _arena, _target, _rng(1))
	_target.global_position = Vector3(0.0, 0.0, -1.0)
	_director.advance(DT)
	check(not _director.is_garrison_awake(0), "one metre south of the zone: asleep")
	_target.global_position = Vector3(0.0, 0.0, -5.0)
	_director.advance(DT)
	check(_director.is_garrison_awake(0), "inside the zone along Z: awake")
	return true


func test_started_is_sent_once_the_floor_is_placed() -> bool:
	_setup_halls()
	var seen: Array[Vector3i] = []
	_director.started.connect(func() -> void:
		seen.append(Vector3i(_director.alive_count(), _director.garrison_count(), _director.wave_index)))
	var waves: Array[WaveDef] = [
		_garrison(_sleeper_scene(&"w"), 3, WEST, WEST_POSTS),
		_wave(_stub_scene(&"a"), 2),
	]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(str(seen), str([Vector3i(5, 1, 0)]), "started comes once, after the garrisons and the first wave are in")
	var empty: Array[WaveDef] = []
	_director.start(empty, _arena, _target, _rng(1))
	check_eq(seen.size(), 2, "an empty floor is started too")
	(_target.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_BULLET))
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(seen.size(), 2, "nothing is started for a dead target")
	return true


## A floor the player leaves instead of clearing: it stays in the fight with nobody alive.
func test_open_floor_is_never_cleared() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	var bus_count := [0]
	var on_bus := func() -> void: bus_count[0] += 1
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	Events.room_cleared.connect(on_bus)
	check(not _director.keep_open, "a floor is cleared unless told otherwise")
	_director.keep_open = true
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	check(_director.keep_open, "start() leaves the flag alone")
	_kill_all()
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.5)
	_director.advance(30.0)
	check_eq(_director.alive_count(), 0, "nobody is alive")
	check(_director.is_running(), "an open floor keeps running with nobody alive")
	check_eq(cleared_count[0], 0, "cleared is not sent")
	check_eq(bus_count[0], 0, "room_cleared is not sent on Events")

	check_eq(_director.reinforce(_wave(_stub_scene(&"r"), 2)), 2, "reinforcements come to the empty open floor")
	_kill_all()
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.5)
	check(_director.is_running(), "and it stays open after they are dead")
	check_eq(cleared_count[0], 0, "still no cleared")

	_director.stop()
	check(not _director.is_running(), "stop() ends an open floor")
	check(_director.keep_open, "stop() leaves the flag alone")
	_director.start(waves, _arena, _target, _rng(1))
	(_target.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_BULLET))
	check(not _director.is_running(), "the death of the target ends an open floor")
	check_eq(cleared_count[0], 0, "without cleared")
	Events.room_cleared.disconnect(on_bus)
	return true


func test_open_floor_with_nobody_on_it_runs() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var counts := {"started": 0, "cleared": 0}
	_director.started.connect(func() -> void: counts["started"] += 1)
	_director.cleared.connect(func() -> void: counts["cleared"] += 1)
	_director.keep_open = true
	var nobody: Array[WaveDef] = []
	_director.start(nobody, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/clear_beat") + 0.5)
	check_eq(counts["started"], 1, "the empty open floor has started")
	check(_director.is_running(), "and runs")
	check_eq(counts["cleared"], 0, "it is not cleared at once")
	var points: Array[Vector3] = [Vector3(3.0, 0.0, 0.0)]
	check_eq(_director.reinforce_at(_wave(_stub_scene(&"r"), 1), points).size(), 1, "somebody can arrive on it")
	return true


func test_open_floor_of_garrisons_outlives_them() -> bool:
	_setup_halls()
	var counts := {"cleared": 0, "halls": 0}
	_director.cleared.connect(func() -> void: counts["cleared"] += 1)
	_director.garrison_cleared.connect(func(_index: int) -> void: counts["halls"] += 1)
	_director.keep_open = true
	var floor_waves: Array[WaveDef] = [_garrison(_sleeper_scene(&"w"), 2, WEST, WEST_POSTS)]
	_director.start(floor_waves, _arena, _target, _rng(1))
	_kill_all()
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.5)
	check_eq(counts["halls"], 1, "the hall is reported as cleared")
	check_eq(counts["cleared"], 0, "the floor is not")
	check(_director.is_running(), "the open floor runs on")
	return true


## Closing the floor again lets it be cleared by the usual rules.
func test_closing_an_open_floor_clears_it() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	_director.keep_open = true
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	_kill_all()
	_director.advance(5.0)
	check_eq(cleared_count[0], 0, "open: not cleared")
	_director.keep_open = false
	_director.advance(DT)
	check_eq(cleared_count[0], 0, "closed: the clear beat comes first")
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "then the floor is cleared")
	return true


func test_reinforce_at_puts_enemies_on_the_given_points_in_turn() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	var started_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(3.0)
	_director.wave_started.connect(func(_index: int, _total: int) -> void: started_count[0] += 1)

	# The second point is right next to the target: the caller chose it, it is used.
	var near := _target.global_position + Vector3(1.0, 0.0, 0.0)
	var points: Array[Vector3] = [Vector3(-4.0, 0.0, -2.0), near]
	var arrived := _director.reinforce_at(WaveDef.new().add(_sleeper_scene(&"r"), 2).add(_sleeper_scene(&"s"), 3), points)
	check_eq(arrived.size(), 5, "everybody who appeared is returned")
	check_eq(_director.alive_count(), 6, "they stand next to the wave")
	check_eq(_director.wave_index, 0, "the wave index is untouched")
	check_eq(started_count[0], 0, "not a wave: no wave_started")
	var kinds := ""
	for node in arrived:
		kinds += String(node.get_meta(&"kind"))
		var enemy := node as WaveStubEnemy
		check(enemy.target == _target, "the arrival gets the target")
		check(enemy.set_up_before_tree, "setup runs before add_child")
		check(enemy.in_tree_at_spawn_in, "spawn_in runs in the tree")
		check_near(enemy.spawn_duration, _tuned(&"wave/spawn_telegraph"), "the arrival is telegraphed like a wave")
		check(_director.get_enemies().has(node), "and is counted as alive")
		check(not (node as SleeperStub).put_to_sleep, "nobody arrives asleep")
	check_eq(kinds, "rrsss", "returned in entry order")
	check(arrived[0].global_position.distance_to(points[0]) < 0.001, "the first stands on the first point")
	check(arrived[1].global_position.distance_to(points[1]) < 0.001, "the second on the second, however near the target")
	var spread := _tuned(&"wave/spawn_spread")
	for i in [2, 3, 4]:
		var point := points[i % 2]
		var from_point := arrived[i].global_position.distance_to(point)
		check(from_point > 0.1 and from_point <= spread * 2.0 + 0.001, "extra enemy %d is spread around its point" % i)
		check(_is_free_floor(arrived[i].global_position), "on free floor")
		for j in i:
			check(arrived[i].global_position.distance_to(arrived[j].global_position) > 0.5, "apart from enemy %d" % j)

	_kill(_director.get_enemies()[0])
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.5)
	check_eq(cleared_count[0], 0, "the floor is not cleared while an arrival lives")
	for node in arrived:
		_kill(node)
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "cleared once they are dead")
	return true


func _is_free_floor(world_point: Vector3) -> bool:
	var local := _arena.to_local(world_point)
	return _arena.layout.is_free(Vector2(local.x, local.z), WaveDirector.ENEMY_RADIUS)


func test_reinforce_at_does_nothing_outside_a_fight() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var extra := _wave(_stub_scene(&"r"), 2)
	var points: Array[Vector3] = [Vector3(3.0, 0.0, 0.0), Vector3(-3.0, 0.0, 0.0)]
	check_eq(_director.reinforce_at(extra, points).size(), 0, "nothing before start()")

	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.reinforce_at(null, points).size(), 0, "a null wave brings nobody")
	check_eq(_director.reinforce_at(WaveDef.new(), points).size(), 0, "an empty wave brings nobody")
	var no_points: Array[Vector3] = []
	check_eq(_director.reinforce_at(extra, no_points).size(), 0, "nobody appears without points")
	check_eq(_director.alive_count(), 1, "only the wave enemy is there")
	_kill_all()
	_director.advance(DT)
	check_eq(_director.reinforce_at(extra, points).size(), 0, "nothing during the clear beat")
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(_director.reinforce_at(extra, points).size(), 0, "nothing on a cleared floor")
	check_eq(_director.alive_count(), 0, "the cleared floor stays empty")

	_director.start(waves, _arena, _target, _rng(1))
	(_target.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_BULLET))
	check_eq(_director.reinforce_at(extra, points).size(), 0, "nothing once the target is dead")
	_director.stop()
	check_eq(_director.reinforce_at(extra, points).size(), 0, "nothing after stop()")
	return true


func test_reinforce_at_does_nothing_when_the_target_is_gone() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var extra := _wave(_stub_scene(&"r"), 2)
	var points: Array[Vector3] = [Vector3(3.0, 0.0, 0.0), Vector3(-3.0, 0.0, 0.0)]
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	_target.free()
	check_eq(_director.reinforce_at(extra, points).size(), 0, "nothing when the target is gone")
	check_eq(_director.alive_count(), 1, "nobody was spawned for a missing target")
	return true


## Enough points for everybody: the floor's generator is not touched, so what
## the seed gives afterwards does not depend on who arrived by lift.
func test_reinforce_at_with_enough_points_leaves_the_seed_alone() -> bool:
	var with_arrival := _record_after_arrival(true)
	var without := _record_after_arrival(false)
	check_eq(with_arrival.size(), 4, "the later reinforcement spawned")
	check_eq(with_arrival, without, "the same later layout with and without the arrival")
	return true


func _record_after_arrival(arrive: bool) -> Array[String]:
	_setup(Vector3(0.0, 0.0, 4.5))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 2)]
	_director.start(waves, _arena, _target, _rng(55))
	if arrive:
		var points: Array[Vector3] = [Vector3(3.0, 0.0, 0.0), Vector3(-3.0, 0.0, 0.0)]
		_director.reinforce_at(_wave(_stub_scene(&"lift"), 2), points)
	_director.reinforce(_wave(_stub_scene(&"r"), 4))
	var record: Array[String] = []
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"r":
			record.append("%.3f,%.3f" % [node.global_position.x, node.global_position.z])
	return record


## A hall arranged by hand: enemy i of the group stands on post i.
func test_garrison_keeps_its_post_order_when_told() -> bool:
	_setup_halls()
	var def := WaveDef.new()
	for kind: StringName in [&"a", &"b", &"c", &"d", &"e"]:
		def.add(_sleeper_scene(kind), 1)
	def.zone = WEST
	def.posts = PackedVector3Array(WEST_POSTS)
	check(not def.keep_post_order, "posts are shuffled unless told otherwise")
	def.keep_post_order = true
	var rng := _rng(5)
	var floor_waves: Array[WaveDef] = [def]
	_director.start(floor_waves, _arena, _target, rng)
	var members := _director.get_garrison_enemies(0)
	check_eq(members.size(), 5, "the whole group stands")
	var kinds := ""
	for node in members:
		kinds += String(node.get_meta(&"kind"))
	check_eq(kinds, "abcde", "members are listed in group order")
	for i in 3:
		check(members[i].global_position.distance_to(WEST_POSTS[i]) < 0.001, "enemy %d stands on post %d" % [i, i])
	var spread := _tuned(&"wave/spawn_spread")
	for i in [3, 4]:
		var from_post := members[i].global_position.distance_to(WEST_POSTS[i - 3])
		check(from_post > 0.1 and from_post <= spread * 2.0 + 0.001, "extra enemy %d goes round post %d" % [i, i - 3])
	check(_dormant_count(0) == 5, "they sleep like any garrison")

	# Three enemies on three posts: nothing random is needed at all.
	_director.stop()
	var exact := WaveDef.new()
	for kind: StringName in [&"a", &"b", &"c"]:
		exact.add(_sleeper_scene(kind), 1)
	exact.zone = WEST
	exact.posts = PackedVector3Array(WEST_POSTS)
	exact.keep_post_order = true
	var exact_waves: Array[WaveDef] = [exact]
	var state_before := rng.state
	_director.start(exact_waves, _arena, _target, rng)
	check_eq(rng.state, state_before, "the floor's generator is not used")
	return true


## Without the flag the same group is shuffled: some seed puts somebody on another post.
func test_garrison_posts_are_shuffled_by_default() -> bool:
	var moved := false
	for seed_value in [1, 2, 3, 4, 5, 6]:
		_setup_halls()
		var def := WaveDef.new()
		for kind: StringName in [&"a", &"b", &"c"]:
			def.add(_sleeper_scene(kind), 1)
		def.zone = WEST
		def.posts = PackedVector3Array(WEST_POSTS)
		var floor_waves: Array[WaveDef] = [def]
		_director.start(floor_waves, _arena, _target, _rng(seed_value))
		var members := _director.get_garrison_enemies(0)
		for i in members.size():
			moved = moved or members[i].global_position.distance_to(WEST_POSTS[i]) > 0.001
		_director.stop()
	check(moved, "posts are taken in a seeded random order")
	return true
