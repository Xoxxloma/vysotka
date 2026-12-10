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


## A stub that steps in from the world as Enemy.enter_from does: it only notes where from.
class WaveEnteringStub:
	extends WaveStubEnemy

	var entered_from: Dictionary = {}
	var enter_seconds: float = -1.0
	var at_step_in: Vector3 = Vector3.INF

	func enter_from(entry: Dictionary, seconds: float) -> void:
		entered_from = entry
		enter_seconds = seconds
		at_step_in = global_position


var _arena: Arena
var _target: Node3D
var _director: WaveDirector


func _stub_node(kind: StringName, entering: bool = false) -> WaveStubEnemy:
	var root: WaveStubEnemy = WaveEnteringStub.new() if entering else WaveStubEnemy.new()
	root.name = "Stub"
	root.set_meta(&"kind", kind)
	var health := Health.new()
	health.name = "Health"
	health.max_hp = 1.0
	root.add_child(health)
	health.owner = root
	return root


func _stub_scene(kind: StringName, entering: bool = false) -> PackedScene:
	var root := _stub_node(kind, entering)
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


## What the director said about the wave when wave_started went out, on itself and on the bus.
var _reasons: PackedStringArray = []


func _on_reason(index: int, _total: int) -> void:
	_reasons.append("%d:%s" % [index, _director.last_start_reason])


func _on_bus_reason(index: int, _total: int) -> void:
	_reasons.append("bus %d:%s" % [index, _director.last_start_reason])


func test_each_wave_says_why_it_began() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	_reasons = PackedStringArray()
	check_eq(_director.last_start_reason, &"", "no reason before the first wave")
	_director.wave_started.connect(_on_reason)
	Events.wave_started.connect(_on_bus_reason)
	var waves: Array[WaveDef] = [
		_wave(_stub_scene(&"a"), 1), _wave(_stub_scene(&"b"), 1), _wave(_stub_scene(&"c"), 1),
	]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.last_start_reason, WaveDirector.REASON_START, "the first wave of the room: start")
	_kill_all()
	_director.advance(DT)
	check_eq(_director.last_start_reason, WaveDirector.REASON_CLEARED, "the wave before it died: cleared")
	_director.advance(_tuned(&"wave/timeout") + 0.1)
	check_eq(_director.wave_index, 2, "control: the third wave came by timeout")
	check_eq(_director.last_start_reason, WaveDirector.REASON_TIMEOUT, "the wave before it ran out of time: timeout")
	Events.wave_started.disconnect(_on_bus_reason)
	check_eq(_reasons, PackedStringArray([
		"0:start", "bus 0:start", "1:cleared", "bus 1:cleared", "2:timeout", "bus 2:timeout",
	]), "the reason is set before wave_started goes out, on the director and on Events")
	check_eq([String(WaveDirector.REASON_START), String(WaveDirector.REASON_CLEARED), String(WaveDirector.REASON_TIMEOUT)],
		["start", "cleared", "timeout"], "the names the run log reads")
	_director.stop()
	check_eq(_director.last_start_reason, &"", "stop() forgets it")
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
	(_target.get_node(^"Health") as Health).apply_hit(HitInfo.make(999.0, HitInfo.KIND_AREA))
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


func test_wave_timeout_follows_the_rules() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	# Rules, section 8.2: the next wave comes when the previous one is dead, or after 45 s.
	check_near(_tuned(&"wave/timeout"), 45.0, "wave/timeout")
	check_near(_tuned(&"wave/spawn_telegraph"), 0.7, "wave/spawn_telegraph")
	return true


func test_room_without_waves_is_cleared_after_the_beat() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var cleared_count := [0]
	_director.cleared.connect(func() -> void: cleared_count[0] += 1)
	var waves: Array[WaveDef] = []
	_director.start(waves, _arena, _target, _rng(1))
	check(_director.is_running(), "an empty room still runs its clear beat")
	check_eq(_director.wave_index, -1, "no wave was started")
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared_count[0], 1, "cleared once the beat has passed")
	return true


func test_enemy_under_its_spawn_mark_holds_the_wave() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var scene := load("res://enemies/creep.tscn") as PackedScene
	var waves: Array[WaveDef] = [_wave(scene, 1), _wave(_stub_scene(&"b"), 1)]
	_director.start(waves, _arena, _target, _rng(1))
	var creep := _director.get_enemies()[0] as Enemy
	check(not creep.is_active(), "the creep is under its spawn mark")
	check_eq(_director.alive_count(), 1, "and is counted as alive")
	_director.advance(DT)
	check_eq(_director.wave_index, 0, "the next wave does not come while it appears")
	return true


func test_elite_entries_make_elites_before_they_enter_the_tree() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var creep := load("res://enemies/creep.tscn") as PackedScene
	var wave := WaveDef.new().add(creep, 3, 1).add(_stub_scene(&"b"), 2, 1)
	check_eq(wave.expand_elites(), [true, false, false, true, false] as Array[bool], "the first of each entry is the elite")
	var announced: Array[Node3D] = []
	var on_elite := func(enemy: Node3D) -> void: announced.append(enemy)
	Events.elite_spawned.connect(on_elite)
	var waves: Array[WaveDef] = [wave]
	_director.start(waves, _arena, _target, _rng(1))
	Events.elite_spawned.disconnect(on_elite)
	var elites: Array[Node3D] = []
	for node in _director.get_enemies():
		var enemy := node as Enemy
		if enemy != null and enemy.is_elite:
			elites.append(enemy)
			# Rules: an elite has twice the health of its role.
			check_near(enemy.health.max_hp, 60.0, "the elite creep has 60 hp")
	check_eq(elites.size(), 1, "one creep of the three is an elite")
	check_eq(announced, elites, "and it announced itself on entering the tree")
	check_eq(_director.alive_count(), 5, "an enemy without make_elite() is spawned as usual")
	var plain := WaveDef.new().add(creep, 2)
	check_eq(plain.expand_elites(), [false, false] as Array[bool], "no elites unless asked for")
	return true


# --- the author's knobs: twice the enemies, the next wave at half -------------------

const KNOB_SOURCE := &"test_waves_knobs"


func _knob(key: StringName, value: float) -> void:
	Tuning.add_modifier(KNOB_SOURCE, key, Tuning.Op.SET, value)


func test_wave_knobs_are_neutral_by_default() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	Tuning.remove_modifiers(KNOB_SOURCE)
	check_near(_tuned(&"wave/count_scale"), 1.0, "count_scale is 1 by default")
	check_near(_tuned(&"wave/next_at_alive_share"), 0.0, "next_at_alive_share is off by default")
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 4), _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 4, "a wave of 4 brings 4")
	var first := _director.get_enemies()
	for i in 3:
		_kill(first[i])
	_director.advance(5.0)
	check_eq(_director.wave_index, 0, "off: one survivor of four still holds the wave")
	return true


func test_count_scale_doubles_every_entry_and_keeps_the_elites() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	_knob(&"wave/count_scale", 2.0)
	var creep := load("res://enemies/creep.tscn") as PackedScene
	var wave := WaveDef.new().add(creep, 3, 1).add(_stub_scene(&"b"), 1)
	var waves: Array[WaveDef] = [wave]
	_director.start(waves, _arena, _target, _rng(1))
	var creeps := 0
	var stubs := 0
	var elites := 0
	for node in _director.get_enemies():
		var enemy := node as Enemy
		if enemy != null:
			creeps += 1
			if enemy.is_elite:
				elites += 1
		else:
			stubs += 1
	check_eq(creeps, 6, "2.0: three creeps are six")
	check_eq(stubs, 2, "one of the other kind is two")
	check_eq(elites, 1, "the elite stays one, as the table says")
	check_eq(_director.wave_size(), 8, "the wave brought 8")
	_director.stop()
	Tuning.remove_modifiers(KNOB_SOURCE)
	check_eq(WaveDirector.scaled_count(3, 1.0), 3, "1.0 changes nothing")
	check_eq(WaveDirector.scaled_count(3, 1.5), 5, "1.5 of 3 rounds up to 5")
	check_eq(WaveDirector.scaled_count(1, 1.2), 2, "1.2 of 1 rounds up to 2")
	check_eq(WaveDirector.scaled_count(3, 0.5), 2, "0.5 of 3 rounds up to 2")
	check_eq(WaveDirector.scaled_count(3, -1.0), 0, "a negative scale brings nobody")
	return true


func test_next_wave_at_half_of_the_current_one() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	_knob(&"wave/next_at_alive_share", 0.5)
	var waves: Array[WaveDef] = [
		_wave(_stub_scene(&"a"), 4), _wave(_stub_scene(&"b"), 3), _wave(_stub_scene(&"c"), 2),
	]
	_director.start(waves, _arena, _target, _rng(1))
	var telegraph := _tuned(&"wave/spawn_telegraph")
	var first := _director.get_enemies()
	# Half dead at once: the next wave still waits for the spawn telegraph.
	_kill(first[0])
	_kill(first[1])
	_director.advance(telegraph * 0.5)
	check_eq(_director.wave_index, 0, "not before wave/spawn_telegraph after the wave appeared")
	_director.advance(telegraph * 0.5 + DT)
	check_eq(_director.wave_index, 1, "half of the first wave dead: the second comes")
	check_eq(_director.last_start_reason, WaveDirector.REASON_SHARE, "and says why")
	check_eq(_director.alive_count(), 2 + 3, "the two survivors stay next to the new wave")
	check_eq(_director.wave_alive_count(), 3, "the second wave counts its own")
	# The second wave: 3 brought, two alive is more than half; one alive is not.
	_director.advance(telegraph + DT)
	var second: Array[Node3D] = []
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"b":
			second.append(node)
	_kill(second[0])
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "2 of 3 alive: more than half, the wave holds")
	_kill(second[1])
	_director.advance(DT)
	check_eq(_director.wave_index, 2, "1 of 3 alive: the last wave comes")
	# The last wave waits for everybody, the survivors of earlier waves included.
	var cleared := [0]
	_director.cleared.connect(func() -> void: cleared[0] += 1)
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == &"c":
			_kill(node)
	var waited := 0.0
	while waited < _tuned(&"wave/spawn_telegraph") + _tuned(&"wave/clear_beat") + 1.0:
		_director.advance(DT)
		waited += DT
	check_eq(cleared[0], 0, "the last wave dead, survivors of earlier ones alive: not cleared")
	check(_director.is_running(), "the room still runs")
	_kill_all()
	_director.advance(DT)
	_director.advance(_tuned(&"wave/clear_beat") + 0.1)
	check_eq(cleared[0], 1, "cleared once everybody is dead")
	Tuning.remove_modifiers(KNOB_SOURCE)
	return true


func test_both_knobs_together_and_the_timeout_stays() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	_knob(&"wave/count_scale", 2.0)
	_knob(&"wave/next_at_alive_share", 0.5)
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"a"), 3), _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.wave_size(), 6, "3 times 2: six")
	var first := _director.get_enemies()
	for i in 2:
		_kill(first[i])
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	check_eq(_director.wave_index, 0, "4 of 6 alive: the wave holds")
	_kill(first[2])
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "3 of 6 alive: half, the next wave")
	check_eq(_director.wave_size(), 4, "2 times 2: four")
	_director.stop()
	# Nobody killed: the timeout still brings the next wave.
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/timeout") + 0.1)
	check_eq(_director.wave_index, 1, "the timeout stays")
	check_eq(_director.last_start_reason, WaveDirector.REASON_TIMEOUT, "and says so")
	Tuning.remove_modifiers(KNOB_SOURCE)
	return true


# --- task 2 step 4: waves with rules of their own --------------------------------------

func _members(kind: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for node in _director.get_enemies():
		if node.get_meta(&"kind") == kind:
			out.append(node)
	return out


func test_a_wave_with_a_share_of_its_own() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var first := _wave(_stub_scene(&"a"), 4)
	first.next_share = 0.5
	var waves: Array[WaveDef] = [first, _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var a := _members(&"a")
	_kill(a[0])
	_director.advance(DT)
	check_eq(_director.wave_index, 0, "3 of 4 alive: more than its half")
	_kill(a[1])
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "half of it dead: the next comes, though the knob is off")
	Tuning.remove_modifiers(KNOB_SOURCE)
	return true


func test_the_third_waits_for_three_and_no_shooter() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var shooter := _stub_scene(&"shooter")
	var second := WaveDef.new().add(_stub_scene(&"creep"), 5).add(shooter, 1)
	second.next_alive_max = 3
	second.next_without.append(shooter)
	var waves: Array[WaveDef] = [second, _wave(_stub_scene(&"third"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var creeps := _members(&"creep")
	for i in 4:
		_kill(creeps[i])
	_director.advance(DT)
	check_eq(_director.wave_alive_count(), 2, "control: a creep and the shooter alive")
	check_eq(_director.wave_index, 0, "2 alive, but one is a shooter: the third waits")
	_kill(_members(&"shooter")[0])
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "the shooter dead: the third comes, one creep of the second still alive")
	return true


## The author's demo: the shooters are killed last and the third wave came only to
## an empty room. With a shooter among the last 3 it waits wave/shooter_grace at most.
func test_a_shooter_holds_the_third_no_longer_than_its_grace() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	check_near(Tuning.default_of(&"wave/shooter_grace"), 3.0, "wave/shooter_grace is 3 s")
	var shooter := _stub_scene(&"shooter")
	var second := WaveDef.new().add(_stub_scene(&"creep"), 5).add(shooter, 1)
	second.next_alive_max = 3
	second.next_without.append(shooter)
	var waves: Array[WaveDef] = [second, _wave(_stub_scene(&"third"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var creeps := _members(&"creep")
	for i in 3:
		_kill(creeps[i])
	_director.advance(DT)
	check_eq(_director.wave_alive_count(), 3, "control: two creeps and the shooter left")
	for i in roundi(2.9 / DT):
		_director.advance(DT)
	check_eq(_director.wave_index, 0, "the shooter alive: the third waits, 2.9 s")
	_director.advance(0.15)
	check_eq(_director.wave_index, 1, "3 s after the second fell to 3: the third comes anyway")
	check_eq(_director.last_start_reason, WaveDirector.REASON_SHARE, "on the rule of the wave, not cleared")
	return true


func test_a_late_one_comes_after_its_delay() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var wave := WaveDef.new().add(_stub_scene(&"brute"), 1).add(_stub_scene(&"brute"), 1, 0, true, 5.0)
	var waves: Array[WaveDef] = [wave]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 1, "the first brute at once")
	check_eq(_director.wave_size(), 2, "the wave counts the late one")
	check_eq(_director.wave_alive_count(), 2, "and waits for it")
	_kill_all()
	for i in roundi(4.9 / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 0, "nobody before 5 s")
	check(_director.is_running(), "the room is not cleared while one is still to come")
	_director.advance(0.2)
	check_eq(_director.alive_count(), 1, "the second brute 5 s after the first")
	return true


func test_the_apart_ones_come_from_the_points_farthest_apart() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var wave := WaveDef.new().add(_stub_scene(&"creep"), 3).add(_stub_scene(&"shooter"), 2, 0, false, 0.0, true)
	var waves: Array[WaveDef] = [wave]
	_director.start(waves, _arena, _target, _rng(7))
	var points: Array[Vector3] = []
	var target_at := _target.global_position
	for point in _arena.get_enemy_spawns():
		if Vector2(point.x - target_at.x, point.z - target_at.z).length() >= _tuned(&"wave/min_spawn_distance"):
			points.append(point)
	var widest := 0.0
	for a in points:
		for b in points:
			widest = maxf(widest, a.distance_to(b))
	var shooters := _members(&"shooter")
	check_eq(shooters.size(), 2, "two shooters")
	if shooters.size() == 2:
		var between := shooters[0].global_position.distance_to(shooters[1].global_position)
		check(between >= widest - 2.0 * _tuned(&"wave/spawn_spread") - 0.1, "as far apart as the room's spawn points go: %.1f of %.1f m" % [between, widest])
	return true


## Q-10: a member of the wave killed and freed (as a real enemy is) must not be
## looked for in the typed arrays: that printed an engine error every step.
func test_a_freed_member_of_the_wave_is_forgotten_quietly() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	var first := _wave(_stub_scene(&"a"), 4)
	first.next_share = 0.5
	var waves: Array[WaveDef] = [first, _wave(_stub_scene(&"b"), 2)]
	_director.start(waves, _arena, _target, _rng(1))
	_director.advance(_tuned(&"wave/spawn_telegraph") + DT)
	var a := _members(&"a")
	_kill(a[0])
	a[0].free()
	_director.advance(DT)
	check_eq(_director.wave_alive_count(), 3, "three of the wave alive, the freed one not counted")
	_kill(a[1])
	a[1].free()
	_director.advance(DT)
	check_eq(_director.wave_index, 1, "half of it gone: the next wave")
	return true


## The ways in of the test arena, by the layout order (as Arena.announce_entry counts them).
func _ways() -> Array[EntryPoint]:
	return EntryPoints.of(_arena)


func _lit_ways() -> Array[EntryPoint]:
	var out: Array[EntryPoint] = []
	for way in _ways():
		if way.is_lit():
			out.append(way)
	return out


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _from_world(scene: PackedScene, count: int) -> WaveDef:
	var wave := _wave(scene, count)
	wave.from_world = true
	return wave


## Task 2, B2 (rules §8): a wave of the stream comes in from the world. Its ways
## in light up wave/entry_warning before anyone steps out, none of them nearer to
## the hero than wave/entry_min_distance; every enemy steps out of a way in
## (Enemy.enter_from), none from a mark on the floor; the wave waits for them.
func test_a_wave_from_the_world_comes_through_the_ways_in() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var ways := _ways()
	check(ways.size() >= 4, "control: the room has its ways in (%d)" % ways.size())
	# The hero 1.5 m in front of one of them.
	if not ways.is_empty():
		_target.global_position = ways[0].as_entry()["at"] + ways[0].inward_3d() * 1.5
	var near := 0
	for way in ways:
		if _flat_distance(way.as_entry()["at"], _target.global_position) < _tuned(&"wave/entry_min_distance"):
			near += 1
	check(near >= 1, "control: a way in is near the hero")
	var waves: Array[WaveDef] = [_from_world(_stub_scene(&"creep", true), 5)]
	_director.start(waves, _arena, _target, _rng(3))
	check_eq(_director.alive_count(), 0, "nobody at once")
	check_eq(_director.wave_size(), 5, "the wave counts the five to come")
	check_eq(_director.wave_alive_count(), 5, "and waits for them")
	var lit := _lit_ways()
	check(not lit.is_empty(), "their ways in light up at once")
	for way in lit:
		check(_flat_distance(way.as_entry()["at"], _target.global_position) >= _tuned(&"wave/entry_min_distance"),
			"a lit way %s m from the hero, no nearer than wave/entry_min_distance" % snappedf(_flat_distance(way.as_entry()["at"], _target.global_position), 0.1))
	for i in roundi((_tuned(&"wave/entry_warning") - 0.05) / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 0, "nobody steps out before the warning is over")
	var known := {}
	var most_at_once := 0
	for i in roundi(3.0 / DT):
		_director.advance(DT)
		var fresh := {}
		for enemy in _director.get_enemies():
			var stub := enemy as WaveEnteringStub
			if known.has(enemy) or stub == null or stub.entered_from.is_empty():
				continue
			known[enemy] = true
			var key: Vector3 = stub.entered_from["at"]
			fresh[key] = fresh.get(key, 0) + 1
		for key: Vector3 in fresh:
			most_at_once = maxi(most_at_once, fresh[key])
	check_eq(_director.alive_count(), 5, "all five out within 3 s after it")
	check_eq(most_at_once, 1, "the ones that share a way step out of it one by one")
	var used: Dictionary = {}
	for enemy in _director.get_enemies():
		var stub := enemy as WaveEnteringStub
		check(stub != null and not stub.entered_from.is_empty(), "%s stepped in from a way in" % enemy.name)
		if stub == null or stub.entered_from.is_empty():
			continue
		var at: Vector3 = stub.entered_from["at"]
		used[at] = true
		check(stub.at_step_in.distance_to(at) < 0.01, "and stood at it as it stepped in")
		check(not _is_room_spawn(stub.at_step_in), "not on a mark on the floor")
		check_near(stub.enter_seconds, _tuned(&"wave/spawn_telegraph"), "it walks in for wave/spawn_telegraph")
		check(_flat_distance(at, _target.global_position) >= _tuned(&"wave/entry_min_distance"), "its way is far enough from the hero")
	check(used.size() >= mini(2, ways.size() - near), "more than one way in is used: %d" % used.size())
	check(used.size() < 5, "control: some of the five share a way (%d ways for five)" % used.size())
	check_eq(_director.wave_alive_count(), 5, "the five are the wave")
	return true


## The lead after dev1's find on build task-35 (seed 31, tier 2's horde: three
## bodies built in one frame, 28-39 ms): one steps out a tick at most - those
## whose time came together (the first of each way) the next ticks; all out.
func test_one_steps_out_a_tick() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var waves: Array[WaveDef] = [_from_world(_stub_scene(&"creep", true), 4)]
	_director.start(waves, _arena, _target, _rng(3))
	var most := 0
	var before := 0
	for i in roundi(4.0 / DT):
		_director.advance(DT)
		var now := _director.alive_count()
		most = maxi(most, now - before)
		before = now
	check_eq(_director.alive_count(), 4, "control: all four out within 4 s")
	check_eq(most, WaveDirector.SPAWNS_PER_TICK, "one a tick at most (the first of each way together before)")
	return true


## 2.1: the two shooters of a wave from the world come out of opposite walls.
func test_the_apart_ones_from_the_world_come_from_opposite_walls() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var walls: Dictionary = {}
	for way in _ways():
		walls[way.wall()] = true
	check(walls.has(&"east") and walls.has(&"west"), "control: the room has ways in on both side walls")
	for seed_value in [1, 2, 3, 4]:
		_director.stop()
		var wave := WaveDef.new().add(_stub_scene(&"creep", true), 3).add(_stub_scene(&"shooter", true), 2, 0, false, 0.0, true)
		wave.from_world = true
		var waves: Array[WaveDef] = [wave]
		_director.start(waves, _arena, _target, _rng(seed_value))
		for i in roundi(3.0 / DT):
			_director.advance(DT)
		var shooter_walls: Array[StringName] = []
		for enemy in _members(&"shooter"):
			var stub := enemy as WaveEnteringStub
			if stub != null and not stub.entered_from.is_empty():
				shooter_walls.append(stub.entered_from["wall"])
		check_eq(shooter_walls.size(), 2, "seed %d: two shooters stepped in" % seed_value)
		if shooter_walls.size() == 2:
			check_eq(WaveDirector.OPPOSITE_WALLS.get(shooter_walls[0], &""), shooter_walls[1],
				"seed %d: from opposite walls (%s, %s)" % [seed_value, shooter_walls[0], shooter_walls[1]])
	return true


## A late one of a wave from the world (the second brute, +5 s): its way lights
## up when its delay is over, it steps out after the warning.
func test_a_late_one_from_the_world_is_announced_at_its_way_in() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var wave := WaveDef.new().add(_stub_scene(&"brute", true), 1).add(_stub_scene(&"brute", true), 1, 0, true, 5.0)
	wave.from_world = true
	var waves: Array[WaveDef] = [wave]
	var announced: Array[Vector3] = []
	var on_announced := func(at: Vector3, _kind: StringName) -> void: announced.append(at)
	Events.entry_announced.connect(on_announced)
	_director.start(waves, _arena, _target, _rng(5))
	check_eq(announced.size(), 1, "the first brute's way in is announced at once")
	for i in roundi((_tuned(&"wave/entry_warning") + 0.1) / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 1, "the first brute out after the warning")
	_kill_all()
	for i in roundi((4.95 - _tuned(&"wave/entry_warning") - 0.1) / DT):
		_director.advance(DT)
	check_eq(announced.size(), 1, "no other way announced before the second is due")
	for i in roundi(0.1 / DT):
		_director.advance(DT)
	check_eq(announced.size(), 2, "at 5 s its way in is announced")
	check_eq(_director.alive_count(), 0, "and nobody is out yet")
	Events.entry_announced.disconnect(on_announced)
	check(_director.is_running(), "the room waits for it")
	for i in roundi((_tuned(&"wave/entry_warning") + 0.1) / DT):
		_director.advance(DT)
	check_eq(_director.alive_count(), 1, "the second brute steps out after the warning")
	var stub := _director.get_enemies()[0] as WaveEnteringStub if _director.alive_count() == 1 else null
	check(stub != null and not stub.entered_from.is_empty(), "out of a way in")
	return true


## A room with no ways in (the grey test room): a wave from the world comes on
## the marks as any other.
func test_a_room_without_ways_in_takes_a_wave_from_the_world_on_its_marks() -> bool:
	_setup(Vector3(0.0, 0.0, 4.5))
	check(_ways().is_empty(), "control: the grey room has no ways in")
	var waves: Array[WaveDef] = [_from_world(_stub_scene(&"creep", true), 3)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 3, "all three at once")
	for enemy in _director.get_enemies():
		check(_is_room_spawn(enemy.global_position) or enemy.global_position.distance_to(_arena.get_enemy_spawns()[0]) < 5.0, "%s on or round a mark" % enemy.name)
		check((enemy as WaveEnteringStub).entered_from.is_empty(), "%s did not step in from a way" % enemy.name)
	return true


## A wave not from the world (sets 0 and 1) keeps its marks in a room with ways in.
func test_a_wave_of_the_marks_ignores_the_ways_in() -> bool:
	_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
	var waves: Array[WaveDef] = [_wave(_stub_scene(&"creep", true), 3)]
	_director.start(waves, _arena, _target, _rng(1))
	check_eq(_director.alive_count(), 3, "all three at once")
	check(_lit_ways().is_empty(), "no way in lights up")
	for enemy in _director.get_enemies():
		check((enemy as WaveEnteringStub).entered_from.is_empty(), "%s came on a mark" % enemy.name)
	return true


## The second brute comes 5 s after the first steps out, though the first waits
## its turn at its way behind the creeps (53836a9's rooms: it was 4.2 s).
func test_a_late_one_from_the_world_comes_its_delay_after_the_first_of_its_kind() -> bool:
	var queued_seen := false
	for seed_value in [1, 2, 3, 4, 5]:
		_setup(Vector3(0.0, 0.0, 3.0), RoomTemplates.make(&"open"))
		var brute := _stub_scene(&"brute", true)
		var wave := WaveDef.new().add(_stub_scene(&"creep", true), 6).add(brute, 1).add(brute, 1, 0, true, 5.0)
		wave.from_world = true
		var waves: Array[WaveDef] = [wave]
		_director.start(waves, _arena, _target, _rng(seed_value))
		var out_at: Array[float] = []
		var known := {}
		var clock := 0.0
		for i in roundi(9.0 / DT):
			_director.advance(DT)
			clock += DT
			for enemy in _director.get_enemies():
				if known.has(enemy):
					continue
				known[enemy] = true
				if enemy.get_meta(&"kind") == &"brute":
					out_at.append(clock)
		check_eq(out_at.size(), 2, "seed %d: both brutes came" % seed_value)
		if out_at.size() == 2:
			queued_seen = queued_seen or out_at[0] > _tuned(&"wave/entry_warning") + 0.05
			check_near(out_at[1] - out_at[0], 5.0, "seed %d: the second 5 s after the first stepped out (it at %.2f s)" % [seed_value, out_at[0]], DT * 2.5)
		_director.stop()
	check(queued_seen, "control: in some room the first brute waited its turn at its way")
	return true
