## Plays the short sound effects of a fight. It only listens to Events (and to
## the RunDirector for the implant sound) and owns no game rules.
##
## The effects are synthesized once in _ready() by SfxSynth. A small pool of
## players limits how many sound at once, and the same effect is never started
## twice in one frame (five enemies hit by one swing give one hit sound).
##
## A loudspeaker call (the hunt) is a row of short beeps that come faster as the
## call runs out. They are ordinary effects started on a game-time schedule, so
## the call pauses with the game and there is no looping voice to stop.
##
## The wait for a lift ticks the same way: once a second of game time, twice a
## second when the doors are about to open.
##
## A weak slab reports only that it broke; the crack of every bullet before that
## is found by a SlabWatch at each shot.
##
## The voices keep sounding while the tree is paused: an effect that has started
## plays to its end (the case clicks open as the choice of an implant comes up).
## Nothing new starts on pause: the schedules above stand still with the game.
##
## With the Dummy audio driver (headless runs, a machine with no sound device)
## nothing is mixed, so a started voice would never be released. There the
## director starts no voice at all and only keeps its own books: which slot is
## busy and until when. Every rule above works the same either way.
class_name AudioDirector
extends Node

const BUS := &"SFX"
const SILENT_DRIVER := "Dummy"
const MAX_VOICES := 10
## Random pitch offset per play, so repeated hits do not sound stamped.
const PITCH_SPREAD := 0.06
## These carry a melody: their pitch is never varied.
const FIXED_PITCH: Array[StringName] = [
	&"room_cleared", &"implant", &"hunt_beep", &"hunt_arrive", &"hall_alert",
	&"lift_call", &"lift_tick", &"lift_open", &"case_drop", &"case_take",
]
## Beeps of a call never come closer together than this, whatever the Tuning says.
const MIN_BEEP_GAP := 0.05
## Seconds between the ticks of a lift on its way, and in its last seconds.
const LIFT_TICK_GAP := 1.0
const LIFT_TICK_RUSH_GAP := 0.5
const LIFT_TICK_RUSH_SEC := 3.0

## The one place where the defaults of the audio Tuning keys live. `audio/<sound>`
## is a level: 0 is silent, 1 is full.
const TUNING_DEFAULTS: Dictionary[StringName, float] = {
	&"audio/master": 0.8,
	&"audio/swing": 0.45,
	&"audio/melee_hit": 0.9,
	&"audio/bullet_hit": 0.6,
	&"audio/shot": 0.85,
	&"audio/dry": 0.6,
	&"audio/dash": 0.5,
	&"audio/player_hit": 1.0,
	&"audio/enemy_death": 0.7,
	&"audio/player_death": 1.0,
	&"audio/room_cleared": 0.7,
	&"audio/implant": 0.7,
	&"audio/hunt_beep": 0.55,
	&"audio/hunt_interrupt": 0.8,
	&"audio/hunt_arrive": 0.9,
	&"audio/hall_alert": 0.6,
	&"audio/hunt_runner": 0.75,
	&"audio/lift_call": 0.8,
	&"audio/lift_tick": 0.4,
	&"audio/lift_open": 0.8,
	&"audio/lift_cargo": 0.9,
	&"audio/lift_depart": 0.7,
	&"audio/hole_fall": 0.8,
	&"audio/slab_crack": 0.7,
	&"audio/slab_break": 1.0,
	&"audio/carrier_death": 0.8,
	&"audio/case_drop": 0.7,
	&"audio/case_take": 0.7,
	## Seconds between the beeps of a call: at its start and at its end.
	&"audio/hunt_beep_gap_start": 0.6,
	&"audio/hunt_beep_gap_end": 0.16,
}

var _streams: Dictionary[StringName, AudioStreamWAV] = {}
var _voices: Array[AudioStreamPlayer] = []
## Order in which each voice was started; the oldest is reused when all are busy.
var _voice_order: Array[int] = []
var _next_order: int = 0
## True when the audio driver mixes nothing; decided once in _ready().
var _silent: bool = false
## Silent driver only: seconds of game time, and when each slot's effect would have ended.
var _clock: float = 0.0
var _voice_ends_at: Array[float] = []
var _last_frame: Dictionary[StringName, int] = {}
var _play_counts: Dictionary[StringName, int] = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## The loudspeaker call that is sounding: game seconds left and until the next beep.
var _call_active: bool = false
var _call_duration: float = 0.0
var _call_left: float = 0.0
var _beep_in: float = 0.0
## The lift that is on its way: game seconds until its doors open and until the next tick.
var _lift_ticking: bool = false
var _lift_wait_left: float = 0.0
var _tick_in: float = 0.0
var _slabs: SlabWatch = SlabWatch.new()


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	_silent = AudioServer.get_driver_name() == SILENT_DRIVER
	_update_processing()
	_ensure_bus()
	_streams = SfxSynth.make_all()
	for i in MAX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Voice%d" % i
		voice.bus = BUS
		# A sound that has started is heard to its end, pause or not.
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(voice)
		_voices.append(voice)
		_voice_order.append(0)
		_voice_ends_at.append(0.0)

	Events.player_swung.connect(play.bind(&"swing"))
	Events.player_shot.connect(_on_player_shot)
	Events.player_dry_fired.connect(play.bind(&"dry"))
	Events.player_dashed.connect(play.bind(&"dash"))
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.enemy_died.connect(_on_enemy_died)
	Events.player_hit.connect(_on_player_hit)
	Events.player_died.connect(_on_player_died)
	Events.room_cleared.connect(play.bind(&"room_cleared"))
	Events.hunt_call_started.connect(_on_hunt_call_started)
	Events.hunt_call_interrupted.connect(_on_hunt_call_interrupted)
	Events.hunt_reinforcements_called.connect(_on_hunt_reinforcements_called)
	Events.hunt_stopped.connect(_stop_call)
	Events.hunt_runner_started.connect(_on_hunt_runner_started)
	Events.exit_lift_called.connect(_on_exit_lift_called)
	Events.exit_lift_opened.connect(_on_exit_lift_opened)
	Events.exit_lift_left.connect(_on_exit_lift_left)
	Events.exit_slab_broken.connect(_on_exit_slab_broken)
	Events.exit_taken.connect(_on_exit_taken)
	Events.carrier_died.connect(_on_carrier_died)
	Events.implant_case_dropped.connect(_on_implant_case_dropped)
	Events.implant_case_taken.connect(_on_implant_case_taken)


## Runs only with the silent driver (its clock), during a loudspeaker call (its
## beeps) or while a lift is on its way (its ticks).
func _process(delta: float) -> void:
	_clock += delta
	if _call_active:
		_advance_call(delta)
	if _lift_ticking:
		_advance_lift(delta)


func _exit_tree() -> void:
	# A voice still sounding when the scene goes away would be left to the audio server.
	for voice in _voices:
		voice.stop()


## Hooks the sounds that come from the run itself (an implant was taken).
func bind(director: RunDirector) -> void:
	director.implant_taken.connect(_on_implant_taken)
	director.floor_started.connect(_on_floor_started)
	director.run_ended.connect(_on_run_ended)


## Hooks the sounds that come from the floor itself (a sleeping hall woke up).
func bind_waves(waves: WaveDirector) -> void:
	waves.garrison_woken.connect(_on_garrison_woken)


## Starts an effect. False when it is unknown, muted, or already started this frame.
func play(sound: StringName) -> bool:
	if not _streams.has(sound):
		push_warning("AudioDirector: unknown sound `%s`" % sound)
		return false
	var frame := Engine.get_process_frames()
	if _last_frame.get(sound, -1) == frame:
		return false
	var gain := volume_of(sound)
	if gain <= 0.001:
		return false
	_last_frame[sound] = frame
	_play_counts[sound] = play_count(sound) + 1

	var index := _pick_voice()
	var voice := _voices[index]
	_next_order += 1
	_voice_order[index] = _next_order
	voice.stream = _streams[sound]
	voice.volume_linear = gain
	voice.pitch_scale = 1.0
	if not FIXED_PITCH.has(sound):
		voice.pitch_scale = 1.0 + _rng.randf_range(-PITCH_SPREAD, PITCH_SPREAD)
	if _silent:
		_voice_ends_at[index] = _clock + _streams[sound].get_length() / voice.pitch_scale
	else:
		voice.play()
	return true


## Linear gain of an effect: its own level times the master level squared, so the
## master slider changes loudness evenly along its travel.
func volume_of(sound: StringName) -> float:
	var key := StringName("audio/%s" % sound)
	if not TUNING_DEFAULTS.has(key):
		return 0.0
	var master := clampf(_tuned(&"audio/master"), 0.0, 1.0)
	return clampf(_tuned(key), 0.0, 1.0) * master * master


func get_stream(sound: StringName) -> AudioStreamWAV:
	return _streams.get(sound)


## How many times an effect was started since this director was created.
func play_count(sound: StringName) -> int:
	return _play_counts.get(sound, 0)


## Voices that are sounding now (with the silent driver: that would be sounding).
func playing_voices() -> int:
	var count := 0
	for index in _voices.size():
		if _is_busy(index):
			count += 1
	return count


## True while the beeps of a loudspeaker call are being played.
func is_call_sounding() -> bool:
	return _call_active


## Seconds from one beep of the call to the next, for the time that is left now.
func beep_gap() -> float:
	var progress := 1.0 - clampf(_call_left / _call_duration, 0.0, 1.0) if _call_duration > 0.0 else 1.0
	var gap := lerpf(_tuned(&"audio/hunt_beep_gap_start"), _tuned(&"audio/hunt_beep_gap_end"), progress)
	return maxf(gap, MIN_BEEP_GAP)


## True while the ticks of a lift on its way are being played.
func is_lift_ticking() -> bool:
	return _lift_ticking


## Seconds from one tick of the lift to the next, for the wait that is left now.
func lift_tick_gap() -> float:
	# A little slack: the tick that falls exactly on the border already hurries.
	return LIFT_TICK_RUSH_GAP if _lift_wait_left <= LIFT_TICK_RUSH_SEC + 0.01 else LIFT_TICK_GAP


## True when the audio driver mixes nothing and no AudioStreamPlayer is ever started.
func is_silent_driver() -> bool:
	return _silent


func _is_busy(index: int) -> bool:
	if _silent:
		return _clock < _voice_ends_at[index]
	return _voices[index].playing


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


func _update_processing() -> void:
	set_process(_silent or _call_active or _lift_ticking)


func _advance_call(delta: float) -> void:
	_call_left -= delta
	if _call_left <= 0.0:
		# The HuntDirector reports the outcome; the beeps just never outlast their call.
		_stop_call()
		return
	_beep_in -= delta
	if _beep_in <= 0.0:
		play(&"hunt_beep")
		_beep_in = maxf(_beep_in + beep_gap(), 0.0)


func _stop_call() -> void:
	_call_active = false
	_update_processing()


func _advance_lift(delta: float) -> void:
	_lift_wait_left -= delta
	if _lift_wait_left <= 0.0:
		# The ExitDirector reports the doors; the ticks just never outlast the wait.
		_stop_lift_ticks()
		return
	_tick_in -= delta
	if _tick_in <= 0.0:
		play(&"lift_tick")
		_tick_in = maxf(_tick_in + lift_tick_gap(), 0.0)


func _stop_lift_ticks() -> void:
	_lift_ticking = false
	_update_processing()


## The bus lives in the AudioServer, so it survives scene reloads: add it once.
func _ensure_bus() -> void:
	if AudioServer.get_bus_index(BUS) != -1:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, BUS)
	AudioServer.set_bus_send(index, &"Master")


## A silent voice if there is one, otherwise the one that has played the longest.
func _pick_voice() -> int:
	var oldest := 0
	for i in _voices.size():
		if not _is_busy(i):
			return i
		if _voice_order[i] < _voice_order[oldest]:
			oldest = i
	return oldest


func _on_player_shot(_from: Vector3, _to: Vector3) -> void:
	play(&"shot")
	# The round has landed by now: a weak slab that took it cracks.
	if _slabs.take_cracks(get_tree()) > 0:
		play(&"slab_crack")


func _on_enemy_hit(_enemy: Node3D, hit: HitInfo) -> void:
	match hit.kind:
		HitInfo.KIND_MELEE, HitInfo.KIND_DASH:
			play(&"melee_hit")
		HitInfo.KIND_BULLET:
			play(&"bullet_hit")


func _on_enemy_died(_enemy: Node3D, _hit: HitInfo) -> void:
	play(&"enemy_death")


func _on_player_hit(_hit: HitInfo) -> void:
	play(&"player_hit")


func _on_player_died(_hit: HitInfo) -> void:
	play(&"player_death")


func _on_implant_taken(_implant: ImplantDef) -> void:
	play(&"implant")


## Each time a snitch sets off, the first loudspeaker or the next one.
func _on_hunt_runner_started(_runner: Node3D, _speaker: Node3D) -> void:
	play(&"hunt_runner")


func _on_garrison_woken(_index: int) -> void:
	play(&"hall_alert")


## The bell of the call button, then a tick for every second of the wait.
func _on_exit_lift_called(_lift: Node3D, wait_sec: float) -> void:
	play(&"lift_call")
	_lift_ticking = wait_sec > 0.0
	_lift_wait_left = wait_sec
	_tick_in = lift_tick_gap()
	_update_processing()


func _on_exit_lift_opened(_lift: Node3D, cargo_count: int) -> void:
	_stop_lift_ticks()
	play(&"lift_open")
	if cargo_count > 0:
		play(&"lift_cargo")


func _on_exit_lift_left(_lift: Node3D) -> void:
	_stop_lift_ticks()
	play(&"lift_depart")


func _on_exit_slab_broken(_slab: Node3D) -> void:
	play(&"slab_break")


func _on_exit_taken(kind: StringName) -> void:
	_stop_lift_ticks()
	play(&"hole_fall" if kind == ExitSpot.HOLE else &"lift_depart")


func _on_carrier_died(_enemy: Node3D, _at: Vector3) -> void:
	play(&"carrier_death")


func _on_implant_case_dropped(_case: Node3D) -> void:
	play(&"case_drop")


func _on_implant_case_taken(_case: Node3D) -> void:
	play(&"case_take")


## A lift called on the floor above does not tick on this one.
func _on_floor_started(_plan: FloorPlan) -> void:
	_stop_lift_ticks()


func _on_run_ended(_summary: Dictionary) -> void:
	_stop_lift_ticks()


func _on_hunt_call_started(_speaker: Node3D, duration_sec: float) -> void:
	if duration_sec <= 0.0:
		return
	_call_active = true
	_call_duration = duration_sec
	_call_left = duration_sec
	play(&"hunt_beep")
	_beep_in = beep_gap()
	_update_processing()


func _on_hunt_call_interrupted(_speaker: Node3D) -> void:
	_stop_call()
	play(&"hunt_interrupt")


func _on_hunt_reinforcements_called(_speaker: Node3D, _count: int) -> void:
	_stop_call()
	play(&"hunt_arrive")
