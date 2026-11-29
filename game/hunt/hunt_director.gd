## The house hunts the player: a loudspeaker calls for reinforcements. A bullet
## in the calling loudspeaker stops the call. A call that runs out brings a wave,
## and the next wave on this floor is bigger.
##
## What starts a call depends on the floor:
##  - a big floor: a snitch who reached a loudspeaker (Events.hunt_call_requested).
##    The call lasts only while he lives and stays at it;
##  - one arena (the first design): a meter that fills with time.
## Rules and numbers: docs/features/hunt/design.md.
##
## Owns no visuals and no sound: the loudspeaker shows its own call, the HUD and
## the audio listen to Events.hunt_*.
##
## A loudspeaker is any Node3D scene with start_call(duration_sec), cancel_call()
## and the signals call_interrupted and call_finished (enemies/loudspeaker.tscn).
class_name HuntDirector
extends Node

enum State {
	## No hunt on this floor: boss floor, a room without loudspeakers, floor over.
	OFF,
	## Between calls: the meter is filling (arena) or the house waits for a snitch (big floor).
	RISING,
	## A loudspeaker is counting down.
	CALLING,
}

## The one place where the defaults of the hunt Tuning keys live.
const TUNING: Dictionary[StringName, float] = {
	&"hunt/enabled": 1.0,
	&"hunt/fill_time": 14.0,
	&"hunt/call_duration": 3.0,
	&"hunt/wave_budget": 2.0,
	&"hunt/wave_growth": 1.0,
}
## A caller pushed farther than this from his loudspeaker has dropped the call.
const CALLER_REACH := 2.5

var state: State = State.OFF
## 0..1: how close the next call is.
var level: float = 0.0
## Calls on this floor that ran out and brought enemies.
var calls_completed: int = 0
## Calls on this floor the player stopped with a shot.
var calls_interrupted: int = 0

var _arena: Arena
var _waves: WaveDirector
var _speaker_scene: PackedScene
var _enemy_scenes: Dictionary[StringName, PackedScene] = {}
var _speakers: Array[Node3D] = []
var _calling: Node3D
## Who holds the call in progress (a snitch), or null for a call the meter started.
var _caller: Node3D
## True for a call a caller holds; false for one the meter started.
var _held: bool = false
## False: calls start only on request, the meter stays empty.
var _timed: bool = true
## The hunt switch as the last step saw it.
var _was_enabled: bool = true
## Which loudspeaker calls next.
var _rng: RandomNumberGenerator
## Who comes. A stream of its own: stopping a call must not change which loudspeaker calls next.
var _wave_rng: RandomNumberGenerator
var _floor_index: int = 0
## Who comes on this floor when the floor itself says so (a level); empty: by budget.
var _call_crew: Array[StringName] = []
## A level: the house answers one call, and the hunt on the floor is over.
var _single_call: bool = false
## On a level the house sends its people by lift.
var _exits: ExitDirector


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING:
		_tuned(key)
	Events.hunt_call_requested.connect(request_call)


func _physics_process(delta: float) -> void:
	advance(delta)


func _exit_tree() -> void:
	_free_speakers()


## `enemy_scenes` maps the archetype ids used by RunPlanner to scenes.
func setup(
	arena: Arena, waves: WaveDirector, speaker_scene: PackedScene,
	enemy_scenes: Dictionary[StringName, PackedScene]
) -> void:
	_arena = arena
	_waves = waves
	_speaker_scene = speaker_scene
	_enemy_scenes = enemy_scenes


## With exits bound, a call that goes through on a floor with a lift brings the
## lift: the reinforcements step out of its doors.
func bind_exits(exits: ExitDirector) -> void:
	_exits = exits


## Follows a run: the hunt starts with every floor and stops when the fight does.
func bind(director: RunDirector) -> void:
	director.floor_started.connect(start_floor)
	director.state_changed.connect(_on_run_state_changed)


## Puts the room's loudspeakers on the walls and starts the meter from zero.
## The arena must already be built for `plan`.
func start_floor(plan: FloorPlan) -> void:
	stop()
	_free_speakers()
	_rng = plan.rng(FloorPlan.STREAM_HUNT)
	_wave_rng = plan.rng(FloorPlan.STREAM_REINFORCEMENTS)
	_floor_index = RunPlanner.FIRST_FLOOR - plan.number
	_call_crew = plan.call_crew.duplicate()
	_single_call = plan.is_level()
	calls_completed = 0
	calls_interrupted = 0
	_timed = not plan.is_big()
	if plan.is_boss or _speaker_scene == null:
		return
	var layout := _arena.layout
	for index in layout.speakers.size():
		var point := layout.speakers[index]
		var normal := layout.speaker_normal(index)
		if normal == Vector2.ZERO:
			push_error("HuntDirector: loudspeaker %s of room `%s` is not on a wall" % [point, layout.id])
			continue
		_add_speaker(point, normal)
	if _speakers.is_empty():
		return
	state = State.RISING
	# A hunt that is off when the floor starts has nothing to take back.
	_was_enabled = _tuned(&"hunt/enabled") >= 0.5


## Ends the hunt on this floor: the call in progress is dropped without a wave.
## The loudspeakers stay on the walls until the next floor.
func stop() -> void:
	if state == State.OFF:
		return
	state = State.OFF
	_calm()


## One step of game time. Called from _physics_process; tests call it directly.
func advance(delta: float) -> void:
	if state == State.OFF:
		return
	if _tuned(&"hunt/enabled") < 0.5:
		# Switched off in the debug HUD: quiet, and ready to start over when switched on.
		# Said once, also when nothing was in progress: a snitch may be on his way,
		# and whatever shows him must go.
		if _was_enabled or state == State.CALLING or level > 0.0:
			state = State.RISING
			_calm()
		_was_enabled = false
		return
	_was_enabled = true
	# With nobody left to fight the floor is as good as cleared: the house stops
	# counting and a call in progress is dropped.
	if not _waves.is_running() or _waves.alive_count() == 0:
		if state == State.CALLING:
			state = State.RISING
			_calm()
		return
	if state == State.CALLING and _held and not _caller_holds():
		_interrupt(_calling)
		return
	if state != State.RISING or not _timed:
		return
	level = minf(level + delta / maxf(_tuned(&"hunt/fill_time"), 0.01), 1.0)
	Events.hunt_level_changed.emit(level)
	if level >= 1.0:
		_begin_call()


## `caller` stands at `speaker` and calls the house. True when the call began;
## false when the hunt is off, another call is in progress or the loudspeaker is
## not one of this floor. The call is dropped when the caller dies or is pushed
## away from the loudspeaker.
func request_call(caller: Node3D, speaker: Node3D) -> bool:
	if state != State.RISING or _tuned(&"hunt/enabled") < 0.5:
		return false
	if not is_instance_valid(caller) or not _speakers.has(speaker):
		return false
	if not _waves.is_running():
		return false
	_caller = caller
	_held = true
	_start_call(speaker)
	return true


## The loudspeaker that is counting down right now, or null.
func calling_speaker() -> Node3D:
	return _calling if state == State.CALLING and is_instance_valid(_calling) else null


func get_speakers() -> Array[Node3D]:
	return _speakers.duplicate()


## Enemy budget of the next wave the house sends to this floor.
func next_wave_budget() -> int:
	return maxi(roundi(_tuned(&"hunt/wave_budget") + _tuned(&"hunt/wave_growth") * calls_completed), 1)


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


func _add_speaker(point: Vector2, normal: Vector2) -> void:
	var speaker := _speaker_scene.instantiate() as Node3D
	if speaker == null:
		push_error("HuntDirector: the loudspeaker scene is not a Node3D")
		return
	# On the wall face at floor level, local -Z looking into the room. Placed before
	# add_child, so physics interpolation starts in place.
	speaker.position = Vector3(point.x, 0.0, point.y)
	speaker.rotation.y = atan2(-normal.x, -normal.y)
	_arena.add_child(speaker)
	speaker.connect(&"call_interrupted", _on_call_interrupted.bind(speaker))
	speaker.connect(&"call_finished", _on_call_finished.bind(speaker))
	_speakers.append(speaker)


func _free_speakers() -> void:
	for speaker in _speakers:
		if is_instance_valid(speaker):
			speaker.queue_free()
	_speakers.clear()
	_calling = null


func _begin_call() -> void:
	_caller = null
	_held = false
	_start_call(_speakers[_rng.randi() % _speakers.size()])


func _start_call(speaker: Node3D) -> void:
	var duration := maxf(_tuned(&"hunt/call_duration"), 0.0)
	_calling = speaker
	state = State.CALLING
	Events.hunt_call_started.emit(_calling, duration)
	# Last: a zero duration finishes the call inside start_call().
	_calling.call(&"start_call", duration)


## Drops the call in progress and empties the meter, and says so once.
func _calm() -> void:
	if is_instance_valid(_calling):
		_calling.call(&"cancel_call")
	_calling = null
	_caller = null
	_held = false
	level = 0.0
	Events.hunt_level_changed.emit(level)
	Events.hunt_stopped.emit()


func _restart_meter() -> void:
	_calling = null
	_caller = null
	_held = false
	level = 0.0
	state = State.RISING
	Events.hunt_level_changed.emit(level)


func _on_call_interrupted(speaker: Node3D) -> void:
	if state != State.CALLING or speaker != _calling:
		return
	calls_interrupted += 1
	_restart_meter()
	Events.hunt_call_interrupted.emit(speaker)


## Stops the call in progress from this side: the caller is gone.
func _interrupt(speaker: Node3D) -> void:
	if is_instance_valid(speaker):
		speaker.call(&"cancel_call")
	_on_call_interrupted(speaker)


## True while the snitch who started the call is alive and at his loudspeaker.
func _caller_holds() -> bool:
	if not is_instance_valid(_caller) or not _caller.is_inside_tree() or not is_instance_valid(_calling):
		return false
	var health := _caller.get_node_or_null(^"Health") as Health
	if health != null and health.is_dead():
		return false
	var offset := _caller.global_position - _calling.global_position
	offset.y = 0.0
	return offset.length() <= CALLER_REACH


func _on_call_finished(speaker: Node3D) -> void:
	if state != State.CALLING or speaker != _calling:
		return
	var ids := _call_crew.duplicate()
	if ids.is_empty():
		ids = RunPlanner.reinforcement(_wave_rng, _floor_index, next_wave_budget())
	var count := 0
	if _exits != null and _exits.has_lift():
		count = _exits.bring_lift(ids)
	else:
		var wave := WaveDef.new()
		for id in ids:
			var scene: PackedScene = _enemy_scenes.get(id)
			if scene == null:
				push_error("HuntDirector has no scene for enemy `%s`" % id)
				continue
			wave.add(scene, 1)
		count = _waves.reinforce(wave)
	if count <= 0:
		# The fight ended while the loudspeaker was counting: nobody comes.
		stop()
		return
	calls_completed += 1
	_restart_meter()
	Events.hunt_reinforcements_called.emit(speaker, count)
	if _single_call:
		# The house has heard: the snitch has nobody left to call.
		stop()


func _on_run_state_changed(run_state: RunDirector.State) -> void:
	# A choice of implant in the middle of a level is a pause: the hunt goes on after it.
	if run_state == RunDirector.State.CHOOSING and _waves.is_running():
		return
	if run_state != RunDirector.State.FIGHT:
		stop()
