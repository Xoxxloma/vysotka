## Plays the short sound effects of a fight. It only listens to Events (and to
## the RunDirector for the implant sound) and owns no game rules.
##
## The effects are synthesized once in _ready() by SfxSynth. A small pool of
## players limits how many sound at once, and the same effect is never started
## twice in one frame (five enemies hit by one swing give one hit sound).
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
const FIXED_PITCH: Array[StringName] = [&"room_cleared", &"implant"]

## The one place where the defaults of the audio Tuning keys live: 0 is silent, 1 is full.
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


func _ready() -> void:
	# Register every key now so the debug HUD lists them from the first frame.
	for key in TUNING_DEFAULTS:
		_tuned(key)
	_silent = AudioServer.get_driver_name() == SILENT_DRIVER
	set_process(_silent)
	_ensure_bus()
	_streams = SfxSynth.make_all()
	for i in MAX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Voice%d" % i
		voice.bus = BUS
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


func _process(delta: float) -> void:
	_clock += delta  # runs only with the silent driver


func _exit_tree() -> void:
	# A voice still sounding when the scene goes away would be left to the audio server.
	for voice in _voices:
		voice.stop()


## Hooks the sounds that come from the run itself (an implant was taken).
func bind(director: RunDirector) -> void:
	director.implant_taken.connect(_on_implant_taken)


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


## True when the audio driver mixes nothing and no AudioStreamPlayer is ever started.
func is_silent_driver() -> bool:
	return _silent


func _is_busy(index: int) -> bool:
	if _silent:
		return _clock < _voice_ends_at[index]
	return _voices[index].playing


func _tuned(key: StringName) -> float:
	return Tuning.f(key, TUNING_DEFAULTS[key])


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
