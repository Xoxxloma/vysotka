## Runs the waves of one floor: spawns enemies at the room's spawn points, moves
## to the next wave when the current one is dead or timed out, and reports the
## floor as cleared after a short beat.
##
## A wave with a zone is a garrison (see WaveDef). All garrisons are placed at
## start(), asleep at their posts. A garrison wakes as a whole when the target
## enters its zone or when one of its members is hurt. Garrisons are not part of
## the wave order: the ordinary waves follow each other as if they were alone,
## and the floor is cleared when they are over and nobody is alive, asleep or not.
##
## A floor the player leaves instead of clearing sets `keep_open`: it stays in
## the fight with nobody alive, and whoever arrives later (reinforce_at()) is
## fought on the same floor.
##
## All randomness comes from the RandomNumberGenerator passed to start(), so one
## seed always gives the same spawn points and order.
class_name WaveDirector
extends Node

## start() has placed the floor: every garrison stands and the first wave, if
## there is one, has begun. Not sent when the target was already dead.
signal started
signal wave_started(index: int, total: int)
## Last wave is dead and the clear beat has passed. Emitted once per start().
signal cleared
## A sleeping garrison woke up. `index` counts the garrisons of this floor from 0.
## Not sent for a garrison that is awake from the start.
signal garrison_woken(index: int)
## The last living member of a garrison is gone.
signal garrison_cleared(index: int)

enum State { IDLE, FIGHTING, CLEAR_BEAT, CLEARED, TARGET_DEAD }

## The one place where the defaults of the wave Tuning keys live.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"wave/spawn_telegraph": 0.7,
	&"wave/timeout": 25.0,
	&"wave/clear_beat": 0.8,
	&"wave/min_spawn_distance": 5.0,
	&"wave/spawn_spread": 1.2,
	## Seconds between a garrison noticing the player and its enemies starting to fight.
	&"wave/alert_delay": 0.5,
}
## Free space an enemy needs around its spawn position.
const ENEMY_RADIUS := 0.5
const SPREAD_TRIES := 8

## Where enemies are added. Empty: they become children of the director.
@export var spawn_parent: Node
## True: the floor is never cleared. With nobody alive it stays in the fight:
## is_running() stays true, `cleared` and Events.room_cleared are not sent.
## stop() and the death of the target work as usual. Set it before start();
## start() and stop() leave it as it is.
@export var keep_open: bool = false

## One garrison of the floor in progress.
class GarrisonState:
	extends RefCounted
	var def: WaveDef
	## Living members only.
	var members: Array[Node3D] = []
	var awake: bool = false


## Index of the current ordinary wave, -1 before start() and on a floor of garrisons only.
var wave_index: int = -1
## Ordinary waves of the floor; garrisons are not counted.
var wave_count: int = 0

var _state: State = State.IDLE
var _waves: Array[WaveDef] = []
var _arena: Arena
var _target: Node3D
var _target_health: Health
var _rng: RandomNumberGenerator
var _alive: Array[Node3D] = []
var _garrisons: Array[GarrisonState] = []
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
	_waves = []
	var garrison_defs: Array[WaveDef] = []
	for wave in waves:
		if wave != null and wave.is_garrison():
			garrison_defs.append(wave)
		else:
			_waves.append(wave)
	_arena = arena
	_target = target
	_rng = rng
	wave_count = _waves.size()
	_target_health = target.get_node_or_null(^"Health") as Health
	if _target_health != null:
		if _target_health.is_dead():
			_state = State.TARGET_DEAD
			return
		_target_health.died.connect(_on_target_died)
	# Running from here on: adopt() takes the garrison members.
	_state = State.FIGHTING
	_wave_time = 0.0
	for def in garrison_defs:
		_place_garrison(def)
	if wave_count > 0:
		_begin_wave(0)
	elif _alive.is_empty() and not keep_open:
		_begin_clear_beat()
	started.emit()


## Removes living enemies and forgets the floor (restart, floor change). Emits nothing.
func stop() -> void:
	# Forgotten first: enemies removed by a stop do not report their garrison as cleared.
	_garrisons.clear()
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
			_wake_entered_garrisons()
			var is_last := wave_index >= wave_count - 1
			# Garrison members never hold the next wave back, and the wave timeout
			# is counted for ordinary waves only.
			if _wave_alive_count() == 0:
				if not is_last:
					_begin_wave(wave_index + 1)
				elif _alive.is_empty() and not keep_open:
					_begin_clear_beat()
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


## Like reinforce(), but the enemies stand at `points` (world positions) in turn,
## in the order given. More enemies than points: the extra ones are spread around
## the points as in a wave. They appear with the usual spawn telegraph. Returns
## the enemies that appeared; outside a fight, or without points, an empty array.
func reinforce_at(wave: WaveDef, points: Array[Vector3]) -> Array[Node3D]:
	var none: Array[Node3D] = []
	if _state != State.FIGHTING or not is_instance_valid(_target) or wave == null:
		return none
	var scenes := wave.expand()
	if scenes.is_empty():
		return none
	if points.is_empty():
		push_warning("WaveDirector: reinforce_at() was given no points, nobody appears")
		return none
	return _spawn_at(scenes, points, false)


## Enemies spawned by this director that are still alive, from every wave and
## garrison, sleeping ones included.
func alive_count() -> int:
	return _alive.size()


func get_enemies() -> Array[Node3D]:
	return _alive.duplicate()


## Garrisons of the floor in progress; 0 on a floor of ordinary waves.
func garrison_count() -> int:
	return _garrisons.size()


## Garrisons with no living member left.
func garrisons_cleared() -> int:
	var count := 0
	for garrison in _garrisons:
		if garrison.members.is_empty():
			count += 1
	return count


## True once the garrison has noticed the target (or was awake from the start).
func is_garrison_awake(index: int) -> bool:
	return index >= 0 and index < _garrisons.size() and _garrisons[index].awake


## Living members of one garrison.
func get_garrison_enemies(index: int) -> Array[Node3D]:
	if index < 0 or index >= _garrisons.size():
		return []
	return _garrisons[index].members.duplicate()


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
	return _spawn_at(scenes, _pick_spawn_points(), false).size()


## One enemy per scene on `points` in turn; the ones that share a point are
## spread around it. Returns the enemies that were added to the tree.
func _spawn_at(scenes: Array[PackedScene], points: Array[Vector3], dormant: bool) -> Array[Node3D]:
	var spawned: Array[Node3D] = []
	var used_per_point: Dictionary[int, int] = {}
	var placed: Array[Vector3] = []
	for i in scenes.size():
		var slot := i % points.size()
		var already: int = used_per_point.get(slot, 0)
		used_per_point[slot] = already + 1
		var at := _spread(points[slot], already, placed)
		placed.append(at)
		var enemy := _spawn_enemy(scenes[i], at, dormant)
		if enemy != null:
			spawned.append(enemy)
	return spawned


## Puts a garrison at its posts, asleep unless it is awake from the start.
func _place_garrison(def: WaveDef) -> void:
	var garrison := GarrisonState.new()
	garrison.def = def
	garrison.awake = def.awake_at_start
	var index := _garrisons.size()
	_garrisons.append(garrison)
	var scenes := def.expand()
	if scenes.is_empty():
		return
	var spawned := _spawn_at(scenes, _garrison_posts(def), not def.awake_at_start)
	var cannot_sleep := false
	for enemy in spawned:
		if not _alive.has(enemy):
			continue  # no Health, or dead on arrival: adopt() did not take it
		garrison.members.append(enemy)
		var health := enemy.get_node(^"Health") as Health
		health.damaged.connect(_on_garrison_member_damaged.bind(garrison))
		if not def.awake_at_start and not enemy.has_method(&"spawn_dormant"):
			cannot_sleep = true
	if cannot_sleep:
		push_warning("WaveDirector: garrison %d has enemies without spawn_dormant(), it starts awake" % index)
		_wake_garrison(garrison, false)


## The posts of a garrison: in a seeded random order, or as given when the
## garrison keeps its post order (the floor's generator is then not used).
## Without posts: the centre of its zone.
func _garrison_posts(def: WaveDef) -> Array[Vector3]:
	var posts: Array[Vector3] = []
	for post in def.posts:
		posts.append(post)
	if posts.is_empty():
		push_warning("WaveDirector: a garrison has no posts, using the centre of its zone")
		var centre := def.zone.get_center()
		return [Vector3(centre.x, _arena.global_position.y, centre.y)]
	if def.keep_post_order:
		return posts
	for i in range(posts.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var swap := posts[i]
		posts[i] = posts[j]
		posts[j] = swap
	return posts


## Living enemies that belong to no garrison: waves, reinforcements, summons.
func _wave_alive_count() -> int:
	var count := _alive.size()
	for garrison in _garrisons:
		count -= garrison.members.size()
	return count


## A sleeping garrison wakes when the target stands inside its zone.
func _wake_entered_garrisons() -> void:
	if _garrisons.is_empty():
		return
	var at := _target.global_position
	var on_floor := Vector2(at.x, at.z)
	for garrison in _garrisons:
		if not garrison.awake and not garrison.members.is_empty() and garrison.def.zone.has_point(on_floor):
			_wake_garrison(garrison, true)


func _wake_garrison(garrison: GarrisonState, announce: bool) -> void:
	garrison.awake = true
	var delay := _tuned(&"wave/alert_delay")
	for enemy in garrison.members.duplicate():
		if is_instance_valid(enemy) and enemy.has_method(&"wake"):
			enemy.call(&"wake", delay)
	if announce:
		garrison_woken.emit(_garrisons.find(garrison))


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


## `dormant`: the enemy is put to sleep at its post instead of telegraphing in.
## Returns the enemy, or null when the scene could not be used.
func _spawn_enemy(scene: PackedScene, at: Vector3, dormant: bool) -> Node3D:
	var node := scene.instantiate()
	var enemy := node as Node3D
	if enemy == null:
		push_error("WaveDirector: %s is not a Node3D scene" % scene.resource_path)
		node.free()
		return null
	if enemy.has_method(&"setup"):
		enemy.call(&"setup", _target, _arena.nav)
	else:
		push_warning("WaveDirector: %s has no setup(target, nav)" % enemy.name)
	var parent: Node = spawn_parent if spawn_parent != null else self
	var parent_3d := parent as Node3D
	# Placed before add_child, so physics interpolation starts at the spawn point.
	enemy.position = parent_3d.to_local(at) if parent_3d != null else at
	parent.add_child(enemy)
	if dormant and enemy.has_method(&"spawn_dormant"):
		enemy.call(&"spawn_dormant")
	elif enemy.has_method(&"spawn_in"):
		enemy.call(&"spawn_in", _tuned(&"wave/spawn_telegraph"))
	else:
		push_warning("WaveDirector: %s has no spawn_in(duration)" % enemy.name)
	adopt(enemy)
	# An enemy that calls reinforcements (the mini-boss) announces them with
	# summoned(enemy) before it adds them to the tree.
	if enemy.has_signal(&"summoned"):
		enemy.connect(&"summoned", adopt)
	return enemy


## An adopted enemy that was freed before it ever entered the tree leaves no signal behind.
func _drop_freed_enemies() -> void:
	for i in range(_alive.size() - 1, -1, -1):
		if not is_instance_valid(_alive[i]):
			_alive.remove_at(i)
	for index in _garrisons.size():
		var members := _garrisons[index].members
		var had := members.size()
		for i in range(members.size() - 1, -1, -1):
			if not is_instance_valid(members[i]):
				members.remove_at(i)
		if had > 0 and members.is_empty():
			garrison_cleared.emit(index)


## The enemy no longer counts: dead, or removed from the game.
func _forget(enemy: Node3D) -> void:
	_alive.erase(enemy)
	for index in _garrisons.size():
		var members := _garrisons[index].members
		if members.has(enemy):
			members.erase(enemy)
			if members.is_empty():
				garrison_cleared.emit(index)


func _on_enemy_died(_hit: HitInfo, enemy: Node3D) -> void:
	_forget(enemy)


## One hurt member wakes its whole garrison.
func _on_garrison_member_damaged(_hit: HitInfo, garrison: GarrisonState) -> void:
	# A garrison of an earlier floor may still have members waiting to be freed.
	if _state == State.FIGHTING and not garrison.awake and _garrisons.has(garrison):
		_wake_garrison(garrison, true)


## An enemy removed without dying (freed by other code) must not hold the wave forever.
func _on_enemy_gone(enemy: Node3D) -> void:
	_forget(enemy)
	if is_instance_valid(enemy) and enemy.tree_exited.is_connected(_on_enemy_gone):
		enemy.tree_exited.disconnect(_on_enemy_gone)


func _on_target_died(_hit: HitInfo) -> void:
	if is_running():
		_state = State.TARGET_DEAD
