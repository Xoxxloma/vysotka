extends TestCase

const SOURCE := &"test_run_director"
const StubEnemy := preload("res://tests/stubs/stub_enemy.gd")
const MAIN_SCENE := preload("res://main.tscn")

var _director: RunDirector
var _waves: WaveDirector
var _arena: Arena
var _player: PlayerStub
var _states: Array[RunDirector.State] = []
var _rooms: Array[Dictionary] = []
var _ended: Array[Dictionary] = []
var _restarts: Array[int] = []


## Stand-in for the player: a body with Health and the control switch.
class PlayerStub:
	extends CharacterBody3D

	var control_enabled: bool = true
	var health: Health

	func _init() -> void:
		health = Health.new()
		health.name = "Health"
		health.max_hp = 100.0
		add_child(health)


func _build() -> void:
	# No waiting in tests: enemies are killable at once and rooms clear at once.
	Tuning.add_modifier(SOURCE, &"wave/spawn_telegraph", Tuning.Op.SET, 0.0)
	Tuning.add_modifier(SOURCE, &"wave/clear_beat", Tuning.Op.SET, 0.0)
	_arena = Arena.new()
	add_node(_arena)
	_player = PlayerStub.new()
	add_node(_player)
	_waves = WaveDirector.new()
	add_node(_waves)
	_director = RunDirector.new()
	add_node(_director)
	var scenes: Dictionary[StringName, PackedScene] = {
		RunDirector.CREEP: StubEnemy.make_scene(&"creep", "Крип"),
		RunDirector.BRUTE: StubEnemy.make_scene(&"brute", "Громила"),
		RunDirector.SUPPORT: StubEnemy.make_scene(&"support", "Поддержка"),
	}
	_director.setup(_arena, _player, _waves, scenes)
	_states = []
	_rooms = []
	_ended = []
	_restarts = []
	_director.state_changed.connect(_on_state)
	_director.room_started.connect(_on_room)
	_director.run_ended.connect(_on_ended)
	_director.restart_requested.connect(_on_restart)


# Methods, not lambdas stored on the test: a lambda that captures the test would
# keep it alive in a reference cycle.
func _on_state(state: RunDirector.State) -> void:
	_states.append(state)


func _on_room(info: Dictionary) -> void:
	_rooms.append(info)


func _on_ended(summary: Dictionary) -> void:
	_ended.append(summary)


func _on_restart(run_seed: int) -> void:
	_restarts.append(run_seed)


func _teardown() -> void:
	Tuning.remove_modifiers(SOURCE)


func _roles() -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	for enemy in _waves.get_enemies():
		var role: StringName = enemy.get(&"role")
		out[role] = out.get(role, 0) + 1
	return out


func _kill_wave() -> int:
	var killed := 0
	for enemy in _waves.get_enemies():
		var health := enemy.get_node(^"Health") as Health
		if health.apply_hit(HitInfo.make(999.0, HitInfo.KIND_MELEE)):
			killed += 1
	return killed


func test_stub_run_is_one_room_of_two_waves() -> bool:
	_build()
	check_eq(_director.state, RunDirector.State.IDLE, "idle before a run")
	_director.begin(42)
	check_eq(_director.state, RunDirector.State.FIGHT, "a run starts in a fight")
	check_eq(_rooms.size(), 1, "room_started once")
	if _rooms.size() == 1:
		var info := _rooms[0]
		check_eq(info["level"], 1, "level 1")
		check_eq(info["room"], 1, "room 1")
		check_eq(info["rooms"], 1, "of 1")
		check_eq(info["fight"], true, "a fight room")
		check_eq(info["waves"], 2, "two waves")
		var id := String(info["layout"]).trim_suffix("_mirrored")
		check(RoomTemplates.FIGHT_IDS.has(StringName(id)), "the room is one of the fight templates, got %s" % info["layout"])
		check(_arena.layout.has_shaft(), "and has a lift shaft")
		check_eq(_arena.layout.id, info["layout"], "and the arena was built from it")
	check_eq(_director.room_info(), _rooms[0] if _rooms.size() == 1 else {}, "room_info() repeats the announcement")
	check(_player.global_position.is_equal_approx(_arena.get_player_spawn()), "the player stands on the room's spawn")

	# Wave 1: three creeps.
	check_eq(_waves.wave_count, 2, "the wave director got two waves")
	check_eq(str(_roles()), str({&"creep": 3}), "wave 1 is three creeps")
	var kills := _kill_wave()
	await physics_frames(2)
	# Wave 2: a brute, a support and three creeps.
	check_eq(_waves.wave_index, 1, "the second wave came when the first was dead")
	var second := _roles()
	check_eq(second.get(&"brute", 0), 1, "wave 2 has one brute")
	check_eq(second.get(&"support", 0), 1, "one support")
	check_eq(second.get(&"creep", 0), 3, "and three creeps")
	check_eq(_director.state, RunDirector.State.FIGHT, "still fighting")
	kills += _kill_wave()
	await physics_frames(3)

	check_eq(kills, 8, "eight enemies in the room")
	check_eq(_director.state, RunDirector.State.VICTORY, "clearing the room wins the stub run")
	check_eq(_states, [RunDirector.State.FIGHT, RunDirector.State.CLEARED, RunDirector.State.VICTORY] as Array[RunDirector.State],
		"the states go FIGHT, CLEARED, VICTORY")
	check_eq(_ended.size(), 1, "run_ended is emitted once")
	if _ended.size() == 1:
		check(_ended[0]["victory"], "summary says victory")
		check_eq(_ended[0]["level"], 1, "summary level")
		check_eq(_ended[0]["room"], 1, "summary room")
		check_eq(_ended[0]["seed"], 42, "summary seed")
		check_eq(_ended[0]["kills"], 8, "summary kills")
		check_eq(_ended[0]["scrap"], 0, "summary scrap")
	check(not _player.control_enabled, "the player stands still on the end screen")
	_teardown()
	return true


func test_states_are_named_as_the_architecture_says() -> bool:
	for state_name: String in ["FIGHT", "CLEARED", "INSTALL", "DEAD", "VICTORY"]:
		check(RunDirector.State.has(state_name), "state %s exists" % state_name)
	var director := RunDirector.new()
	for signal_name: StringName in [&"room_started", &"run_ended", &"state_changed"]:
		check(director.has_signal(signal_name), "signal %s exists" % signal_name)
	director.free()
	return true


func test_player_death_ends_the_run_with_the_killer() -> bool:
	_build()
	_director.begin(7)
	await physics_frames(2)
	var enemies := _waves.get_enemies()
	check_eq(enemies.size(), 3, "the first wave is on the floor")
	var killer: Node = enemies[0] if not enemies.is_empty() else null
	var hit := HitInfo.make(999.0, HitInfo.KIND_CONTACT, killer)
	_player.health.apply_hit(hit)
	Events.player_died.emit(hit)
	await physics_frames(2)

	check_eq(_director.state, RunDirector.State.DEAD, "the run is over")
	check_eq(_ended.size(), 1, "run_ended is emitted once")
	if _ended.size() == 1:
		check(not _ended[0]["victory"], "summary says defeat")
		check_eq(_ended[0]["seed"], 7, "summary keeps the seed")
		check_eq(_ended[0]["killer"], "Крип", "summary names the killer by its display name")
		check_eq(_ended[0]["level"], 1, "summary level")
		check_eq(_ended[0]["room"], 1, "summary room")
	check(not _waves.is_running(), "the waves are stopped")
	check(not _player.control_enabled, "a dead player has no control")
	Events.player_died.emit(hit)
	check_eq(_ended.size(), 1, "a second death report changes nothing")
	_waves.cleared.emit()
	check_eq(_director.state, RunDirector.State.DEAD, "and a dead run is never won")
	_teardown()
	return true


func test_killer_without_a_name_is_the_kind_of_the_hit() -> bool:
	_build()
	_director.begin(7)
	var hit := HitInfo.make(999.0, HitInfo.KIND_GLITCH)
	_player.health.apply_hit(hit)
	Events.player_died.emit(hit)
	check_eq(_ended.size(), 1, "the run ended")
	if _ended.size() == 1:
		check_eq(_ended[0]["killer"], "glitch", "nobody to blame: the kind of the hit")
	_teardown()
	return true


func _record(run_seed: int) -> String:
	_build()
	_director.begin(run_seed)
	var parts := PackedStringArray([String(_arena.layout.id)])
	for enemy in _waves.get_enemies():
		parts.append("%.2f,%.2f" % [enemy.global_position.x, enemy.global_position.z])
	_waves.stop()
	_teardown()
	return "|".join(parts)


func test_same_seed_gives_the_same_room_and_spawns() -> bool:
	seed(1)
	var first := _record(1234)
	seed(2)  # the global generator must not matter
	check_eq(_record(1234), first, "the same seed gives the same room and the same spawn points")
	var different := false
	for other in [1235, 1236, 1237, 1238, 1239]:
		different = different or _record(other) != first
	check(different, "other seeds change the room or the spawns")
	return true


func test_clock_runs_only_while_fighting() -> bool:
	_build()
	_director.begin(42)
	await physics_frames(10)
	var fighting := _director.elapsed
	check(fighting > 0.0, "the clock runs during a fight")
	_kill_wave()
	await physics_frames(2)
	_kill_wave()
	await physics_frames(3)
	check_eq(_director.state, RunDirector.State.VICTORY, "the run is won")
	var at_end := _director.elapsed
	await physics_frames(10)
	check_near(_director.elapsed, at_end, "the clock stops when the run is over")
	_teardown()
	return true


func test_restart_is_asked_with_the_same_seed_or_a_fresh_one() -> bool:
	_build()
	_director.begin(555)
	_director.request_restart(false)
	_director.request_restart(true)
	check_eq(_restarts, [555, 0] as Array[int], "the same run again keeps its seed; a new run asks for a seed of the scene's choice")
	_teardown()
	return true


func test_main_scene_assembles_the_stub_run() -> bool:
	var main_script: GDScript = load("res://main.gd")
	main_script.set(&"pending_seed", 31337)
	var scene := MAIN_SCENE.instantiate()
	add_node(scene)
	await physics_frames(3)
	var director: RunDirector = scene.get(&"director")
	var waves: WaveDirector = scene.get(&"waves")
	var player: Player = scene.get(&"player")
	var overlay: RunOverlay = scene.get(&"overlay")
	check_eq(main_script.get(&"pending_seed"), 0, "the pending seed is taken once")
	check_eq(director.run.run_seed, 31337, "and the run uses it")
	check_eq(director.state, RunDirector.State.FIGHT, "the run starts in a fight")
	check_near(player.health.max_hp, 100.0, "the player has 100 hp")
	check(player.weapon_mount.get_node_or_null(^"Fists") is Fists, "and fists")
	check_eq(waves.alive_count(), 3, "the first wave is three enemies")
	var elites := 0
	for enemy in waves.get_enemies():
		check(enemy is Creep, "%s is a creep" % enemy.name)
		if (enemy as Enemy).is_elite:
			elites += 1
	check_eq(elites, 1, "one of them is an elite")
	check(player.weapon_mount.get_node_or_null(^"Grab") is Grab, "the player has the grab")
	check(scene.get(&"arena").layout.has_shaft(), "the room has a lift shaft")
	for enemy in waves.get_enemies():
		check(not (enemy as Enemy).is_active(), "under its spawn mark at first")
	check_eq(overlay.hud.get_room_text(), "Ярус 1 · комната 1/1 · волна 1/2", "the room line")
	check_eq(overlay.hud.get_health_text(), "100 / 100", "the health bar shows the number")
	for gone: String in ["loadout", "exits", "hunt"]:
		check(scene.get(gone) == null, "main has no `%s` any more" % gone)
	# A new run is asked through the director; the scene answers by keeping the seed for its reload.
	var asked: Array[int] = []
	director.restart_requested.disconnect(scene.restart)
	director.restart_requested.connect(func(run_seed: int) -> void: asked.append(run_seed))
	director.request_restart(false)
	check_eq(asked, [31337] as Array[int], "a restart of the same run carries its seed")
	return true
