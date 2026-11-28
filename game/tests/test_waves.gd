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


var _arena: Arena
var _target: Node3D
var _director: WaveDirector


func _stub_node(kind: StringName, summoner: bool = false) -> WaveStubEnemy:
	var root: WaveStubEnemy = SummonerStub.new() if summoner else WaveStubEnemy.new()
	root.name = "Stub"
	root.set_meta(&"kind", kind)
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	root.add_child(health)
	health.owner = root
	return root


func _stub_scene(kind: StringName, summoner: bool = false) -> PackedScene:
	var root := _stub_node(kind, summoner)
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
