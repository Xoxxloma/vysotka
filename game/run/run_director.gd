## Drives one run: room -> waves -> cleared -> the next room, and the two
## endings (death, victory). It owns no visuals: the interface listens to its
## signals and calls its methods.
##
## Stub: the run is one fight room from RoomTemplates with two waves that have
## every role and an elite; clearing it is the victory. Levels, doors, rest and
## modules come on top of this.
##
## The scene that composes the game (main.gd) creates the arena, the player and
## the wave director and hands them over with setup().
class_name RunDirector
extends Node

signal state_changed(state: State)
## A room begins. Keys of `info`: level, room, rooms (in the level), fight (false
## for a room of rest), layout (the id of its RoomLayout), waves (how many).
signal room_started(info: Dictionary)
## Death or victory. See summary() for the keys.
signal run_ended(summary: Dictionary)
## Somebody asked for a new run: the scene that owns the run reloads itself with
## `run_seed` (0: a seed of its own choice).
signal restart_requested(run_seed: int)

enum State { IDLE, FIGHT, CLEARED, INSTALL, DEAD, VICTORY }

const CREEP := &"creep"
const BRUTE := &"brute"
const SUPPORT := &"support"
## The scenes of the roles; setup() may replace any of them.
const DEFAULT_SCENES: Dictionary[StringName, PackedScene] = {
	CREEP: preload("res://enemies/creep.tscn"),
	BRUTE: preload("res://enemies/brute.tscn"),
	SUPPORT: preload("res://enemies/support.tscn"),
}
## Streams of RunState.rng().
const STREAM_ROOM := 1
const STREAM_SPAWNS := 2
## The waves of the stub room. A row is [role, count, how many of them are elites].
const STUB_WAVES: Array[Array] = [
	[[CREEP, 3, 1]],
	[[BRUTE, 1, 0], [SUPPORT, 1, 0], [CREEP, 3, 0]],
]
const STUB_ROOMS := 1

var state: State = State.IDLE
var run: RunState
## Seconds of fighting so far.
var elapsed: float = 0.0

var _arena: Arena
var _player: Node3D
var _waves: WaveDirector
var _enemy_scenes: Dictionary[StringName, PackedScene] = {}
var _killer: String = ""
var _room_info: Dictionary = {}


func _ready() -> void:
	Events.player_died.connect(_on_player_died)
	Events.enemy_died.connect(_on_enemy_died)


func _physics_process(delta: float) -> void:
	if state == State.FIGHT:
		elapsed += delta


## `enemy_scenes` maps enemy roles to scenes; a role it does not name gets its DEFAULT_SCENES one.
func setup(
	arena: Arena, player: Node3D, waves: WaveDirector,
	enemy_scenes: Dictionary[StringName, PackedScene]
) -> void:
	_arena = arena
	_player = player
	_waves = waves
	_enemy_scenes = DEFAULT_SCENES.duplicate()
	_enemy_scenes.merge(enemy_scenes, true)
	_waves.cleared.connect(_on_room_cleared)


## Starts a new run in its first room.
func begin(run_seed: int) -> void:
	run = RunState.start(run_seed)
	elapsed = 0.0
	_killer = ""
	_start_room()


## The room in progress, as it was announced by room_started.
func room_info() -> Dictionary:
	return _room_info.duplicate()


## Asks the scene for a new run: with the same seed, or with a fresh one.
func request_restart(fresh_seed: bool) -> void:
	restart_requested.emit(0 if fresh_seed or run == null else run.run_seed)


## What the end screens show.
func summary() -> Dictionary:
	return {
		"victory": state == State.VICTORY,
		"level": run.level,
		"room": run.room,
		"rooms": STUB_ROOMS,
		"seed": run.run_seed,
		"killer": _killer,
		"time_sec": elapsed,
		"kills": run.kills,
		"scrap": run.scrap,
	}


func _start_room() -> void:
	var pick := run.rng(STREAM_ROOM)
	var id := RoomTemplates.FIGHT_IDS[pick.randi() % RoomTemplates.FIGHT_IDS.size()]
	var layout := RoomTemplates.make(id, pick.randi() % 2 == 1)
	_arena.build(layout)
	if _player.has_method(&"teleport"):
		# The player's own hard cut: clears velocity, dash and interpolation.
		_player.call(&"teleport", _arena.get_player_spawn())
	else:
		_player.global_position = _arena.get_player_spawn()
	var waves := _make_waves(STUB_WAVES)
	_room_info = {
		"level": run.level,
		"room": run.room,
		"rooms": STUB_ROOMS,
		"fight": true,
		"layout": layout.id,
		"waves": waves.size(),
	}
	_set_state(State.FIGHT)
	room_started.emit(_room_info.duplicate())
	_waves.start(waves, _arena, _player, run.rng(STREAM_SPAWNS))


func _make_waves(rows: Array[Array]) -> Array[WaveDef]:
	var waves: Array[WaveDef] = []
	for row: Array in rows:
		var wave := WaveDef.new()
		for entry: Array in row:
			var role: StringName = entry[0]
			var scene: PackedScene = _enemy_scenes.get(role)
			if scene == null:
				push_error("RunDirector: no scene for the enemy role `%s`" % role)
				continue
			wave.add(scene, entry[1], entry[2])
		waves.append(wave)
	return waves


func _on_room_cleared() -> void:
	if state != State.FIGHT:
		return
	_set_state(State.CLEARED)
	# The stub has one room: clearing it is the end of the run.
	_set_state(State.VICTORY)
	run_ended.emit(summary())


func _on_player_died(hit: HitInfo) -> void:
	if state == State.DEAD or state == State.VICTORY or run == null:
		return
	_killer = _killer_name(hit)
	_waves.stop()
	_set_state(State.DEAD)
	run_ended.emit(summary())


## The name of whoever landed the hit; the kind of the hit when nobody is to blame.
func _killer_name(hit: HitInfo) -> String:
	if is_instance_valid(hit.source):
		var shown: Variant = hit.source.get(&"display_name")
		if shown is String and not (shown as String).is_empty():
			return shown
	return String(hit.kind)


func _on_enemy_died(_enemy: Node3D, _hit: HitInfo) -> void:
	if state == State.FIGHT and run != null:
		run.kills += 1


func _set_state(new_state: State) -> void:
	if state == new_state:
		return
	state = new_state
	# The player acts in a room, fought or cleared; every screen takes control away.
	if is_instance_valid(_player) and &"control_enabled" in _player:
		var alive := true
		var health := _player.get_node_or_null(^"Health") as Health
		if health != null:
			alive = not health.is_dead()
		_player.set(&"control_enabled", alive and (state == State.FIGHT or state == State.CLEARED))
	state_changed.emit(state)
