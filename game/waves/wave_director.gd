## Runs the waves of one floor: spawns enemies at the room's spawn points, moves
## to the next wave when the current one is dead or timed out, and reports the
## floor as cleared after a short beat.
##
## All randomness comes from the RandomNumberGenerator passed to start(), so one
## seed always gives the same spawn points and order.
class_name WaveDirector
extends Node

signal wave_started(index: int, total: int)
## Last wave is dead and the clear beat has passed. Emitted once per start().
signal cleared

enum State { IDLE, FIGHTING, CLEAR_BEAT, CLEARED, TARGET_DEAD }

## The one place where the defaults of the wave Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"wave/spawn_telegraph": 0.7,
	&"wave/timeout": 25.0,
	&"wave/clear_beat": 0.8,
	&"wave/min_spawn_distance": 5.0,
	&"wave/spawn_spread": 1.2,
}
## Free space an enemy needs around its spawn position.
const ENEMY_RADIUS := 0.5
const SPREAD_TRIES := 8

## Where enemies are added. Empty: they become children of the director.
@export var spawn_parent: Node

## Index of the current wave, -1 before start().
var wave_index: int = -1
var wave_count: int = 0

var _state: State = State.IDLE
var _waves: Array[WaveDef] = []
var _arena: Arena
var _target: Node3D
var _target_health: Health
var _rng: RandomNumberGenerator
var _alive: Array[Node3D] = []
var _wave_time: float = 0.0
var _beat_left: float = 0.0


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)


func _physics_process(delta: float) -> void:
	advance(delta)


## Starts the floor. Stops and removes whatever was running before.
func start(
	waves: Array[WaveDef], arena: Arena, target: Node3D, rng: RandomNumberGenerator
) -> void:
	stop()
	_waves = waves
	_arena = arena
	_target = target
	_rng = rng
	wave_count = waves.size()
	_target_health = target.get_node_or_null(^"Health") as Health
	if _target_health != null:
		if _target_health.is_dead():
			_state = State.TARGET_DEAD
			return
		_target_health.died.connect(_on_target_died)
	if wave_count == 0:
		_begin_clear_beat()
	else:
		_begin_wave(0)


## Removes living enemies and forgets the floor (restart, floor change). Emits nothing.
func stop() -> void:
	_drop_freed_enemies()
	for enemy in _alive.duplicate():
		if is_instance_valid(enemy):
			enemy.queue_free()
	_alive.clear()
	if _target_health != null and _target_health.died.is_connected(_on_target_died):
		_target_health.died.disconnect(_on_target_died)
	_target_health = null
	_state = State.IDLE
	wave_index = -1
	wave_count = 0


## One step of game time. Called from _physics_process; tests call it directly.
func advance(delta: float) -> void:
	match _state:
		State.FIGHTING:
			if not is_instance_valid(_target):
				_state = State.TARGET_DEAD
				return
			_wave_time += delta
			_drop_freed_enemies()
			var is_last := wave_index >= wave_count - 1
			if _alive.is_empty():
				if is_last:
					_begin_clear_beat()
				else:
					_begin_wave(wave_index + 1)
			elif not is_last and _wave_time >= _tuned(&"wave/timeout"):
				_begin_wave(wave_index + 1)
		State.CLEAR_BEAT:
			_beat_left -= delta
			if _beat_left <= 0.0:
				_state = State.CLEARED
				cleared.emit()
				Events.room_cleared.emit()


## Adds enemies to the floor in progress. Returns how many were spawned.
##
## Works only while a wave is being fought; at any other time it does nothing and
## returns 0. The enemies are placed by the rules of a normal wave and with the
## floor's generator, so one seed still gives one layout. It is not a wave: the
## wave index, the wave count and the wave timer stay as they are and no
## wave_started is sent. The floor is not cleared while a reinforcement lives.
func reinforce(wave: WaveDef) -> int:
	if _state != State.FIGHTING or not is_instance_valid(_target):
		return 0
	return _spawn_wave(wave)


## Enemies spawned by this director that are still alive, from every wave.
func alive_count() -> int:
	return _alive.size()


func get_enemies() -> Array[Node3D]:
	return _alive.duplicate()


## Counts an enemy this director did not spawn (a summon) like one of its own:
## the floor is not cleared while it lives. The enemy may not be in the tree yet.
func adopt(enemy: Node3D) -> void:
	if enemy == null or _alive.has(enemy) or not is_running():
		return
	var health := enemy.get_node_or_null(^"Health") as Health
	if health == null:
		push_error("WaveDirector: %s has no Health child, the wave will not wait for it" % enemy.name)
		return
	if health.is_dead():
		return
	_alive.append(enemy)
	health.died.connect(_on_enemy_died.bind(enemy), CONNECT_ONE_SHOT)
	# One shot is not enough here: a summon enters the tree after it is adopted.
	enemy.tree_exited.connect(_on_enemy_gone.bind(enemy))


## True from start() until the floor is cleared, stopped or the target dies.
func is_running() -> bool:
	return _state == State.FIGHTING or _state == State.CLEAR_BEAT


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _begin_clear_beat() -> void:
	_state = State.CLEAR_BEAT
	_beat_left = _tuned(&"wave/clear_beat")


func _begin_wave(index: int) -> void:
	_state = State.FIGHTING
	wave_index = index
	_wave_time = 0.0
	_spawn_wave(_waves[index])
	wave_started.emit(index, wave_count)
	Events.wave_started.emit(index, wave_count)


## Returns how many enemies were added to the tree.
func _spawn_wave(wave: WaveDef) -> int:
	if wave == null:
		return 0
	var scenes := wave.expand()
	if scenes.is_empty():
		return 0
	var spawned := 0
	var points := _pick_spawn_points()
	var used_per_point: Dictionary[int, int] = {}
	var placed: Array[Vector3] = []
	for i in scenes.size():
		var slot := i % points.size()
		var already: int = used_per_point.get(slot, 0)
		used_per_point[slot] = already + 1
		var at := _spread(points[slot], already, placed)
		placed.append(at)
		if _spawn_enemy(scenes[i], at):
			spawned += 1
	return spawned


## Room spawn points not closer than wave/min_spawn_distance to the target, in a
## seeded random order. When none qualifies: only the farthest one.
func _pick_spawn_points() -> Array[Vector3]:
	var all := _arena.get_enemy_spawns()
	if all.is_empty():
		push_warning("WaveDirector: the room has no enemy spawn points, using its centre")
		return [_arena.global_position]
	var target_position := _target.global_position
	var min_distance := _tuned(&"wave/min_spawn_distance")
	var valid: Array[Vector3] = []
	var farthest := all[0]
	var farthest_distance := -1.0
	for point in all:
		var distance := Vector2(point.x - target_position.x, point.z - target_position.z).length()
		if distance >= min_distance:
			valid.append(point)
		if distance > farthest_distance:
			farthest_distance = distance
			farthest = point
	if valid.is_empty():
		return [farthest]
	for i in range(valid.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap := valid[i]
		valid[i] = valid[j]
		valid[j] = swap
	return valid


## The first enemy of a point stands on it; the next ones go around it on rings,
## on free floor and away from enemies already placed in this wave.
func _spread(point: Vector3, already_here: int, placed: Array[Vector3]) -> Vector3:
	if already_here == 0:
		return point
	var spread := _tuned(&"wave/spawn_spread")
	@warning_ignore("integer_division")
	var ring := 1 + (already_here - 1) / SPREAD_TRIES
	var base_angle := _rng.randf() * TAU
	for i in SPREAD_TRIES:
		var angle := base_angle + TAU * float(i) / float(SPREAD_TRIES)
		var candidate := point + Vector3(cos(angle), 0.0, sin(angle)) * spread * float(ring)
		if _is_free(candidate) and _is_apart(candidate, placed, spread * 0.9):
			return candidate
	return point


func _is_free(world_point: Vector3) -> bool:
	var local := _arena.to_local(world_point)
	return _arena.layout.is_free(Vector2(local.x, local.z), ENEMY_RADIUS)


func _is_apart(point: Vector3, others: Array[Vector3], min_distance: float) -> bool:
	for other in others:
		if point.distance_to(other) < min_distance:
			return false
	return true


func _spawn_enemy(scene: PackedScene, at: Vector3) -> bool:
	var node := scene.instantiate()
	var enemy := node as Node3D
	if enemy == null:
		push_error("WaveDirector: %s is not a Node3D scene" % scene.resource_path)
		node.free()
		return false
	if enemy.has_method(&"setup"):
		enemy.call(&"setup", _target, _arena.nav)
	else:
		push_warning("WaveDirector: %s has no setup(target, nav)" % enemy.name)
	var parent: Node = spawn_parent if spawn_parent != null else self
	var parent_3d := parent as Node3D
	# Placed before add_child, so physics interpolation starts at the spawn point.
	enemy.position = parent_3d.to_local(at) if parent_3d != null else at
	parent.add_child(enemy)
	if enemy.has_method(&"spawn_in"):
		enemy.call(&"spawn_in", _tuned(&"wave/spawn_telegraph"))
	else:
		push_warning("WaveDirector: %s has no spawn_in(duration)" % enemy.name)
	adopt(enemy)
	# An enemy that calls reinforcements (the mini-boss) announces them with
	# summoned(enemy) before it adds them to the tree.
	if enemy.has_signal(&"summoned"):
		enemy.connect(&"summoned", adopt)
	return true


## An adopted enemy that was freed before it ever entered the tree leaves no signal behind.
func _drop_freed_enemies() -> void:
	for i in range(_alive.size() - 1, -1, -1):
		if not is_instance_valid(_alive[i]):
			_alive.remove_at(i)


func _on_enemy_died(_hit: HitInfo, enemy: Node3D) -> void:
	_alive.erase(enemy)


## An enemy removed without dying (freed by other code) must not hold the wave forever.
func _on_enemy_gone(enemy: Node3D) -> void:
	_alive.erase(enemy)
	if is_instance_valid(enemy) and enemy.tree_exited.is_connected(_on_enemy_gone):
		enemy.tree_exited.disconnect(_on_enemy_gone)


func _on_target_died(_hit: HitInfo) -> void:
	if is_running():
		_state = State.TARGET_DEAD
