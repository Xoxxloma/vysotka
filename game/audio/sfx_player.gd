## The recorded sounds of task 11 (rules §13): the files of game/audio/sfx
## (copies of assets/audio, its SOURCES.csv), played by AudioDirector on the
## events of §13.8.
## - Variants (§13.3): a sound of several files plays one at random, never the
##   same twice running, its pitch within `audio/variant_pitch` and its
##   loudness within `audio/variant_db`.
## - Limits (§13.4): no more than LIMITS of a sound at once; more are not played.
## - Position (§13.7): the sounds of enemies sound where they are, the
##   listener on the hero turned as the camera looks.
## - The drum's shot (§13.5): the other sounds dip `audio/drum_duck_db` for
##   `audio/drum_duck_sec`.
## - The cursed chamber next (§13.8): a quiet loop while it is under the hammer.
## With the Dummy driver (headless) no voice starts, the books are kept: which
## voice is busy and till when (as AudioDirector does).
class_name SfxPlayer
extends Node

const DIR := "res://audio/sfx"
## id -> [group folder, variants, bus, positional, level (linear, the `sfx/<id>` knob's default)].
const SOUNDS: Dictionary[StringName, Array] = {
	&"fist_swing": ["hero", 3, AudioBuses.HERO, false, 0.5],
	&"fist_hit": ["hero", 4, AudioBuses.HERO, false, 1.0],
	&"strike_uncharged": ["hero", 3, AudioBuses.HERO, false, 0.9],
	&"dash": ["hero", 3, AudioBuses.HERO, false, 0.55],
	# Rules §8г.14: the click of his appearance at the dash's end.
	&"dash_appear": ["hero", 3, AudioBuses.HERO, false, 0.55],
	&"hurt": ["hero", 3, AudioBuses.HERO, false, 0.9],
	# Quieter than the rest (§13.8).
	&"charge_tick": ["drum", 3, AudioBuses.HERO, false, 0.3],
	&"drum_ready": ["drum", 1, AudioBuses.HERO, false, 0.6],
	&"shot_wave": ["drum", 2, AudioBuses.HERO, false, 1.0],
	&"misfire": ["drum", 2, AudioBuses.HERO, false, 0.8],
	&"q_spin": ["drum", 1, AudioBuses.HERO, false, 0.7],
	&"cursed_next": ["drum", 1, AudioBuses.HERO, false, 0.18],
	&"cursed_shot": ["drum", 2, AudioBuses.HERO, false, 1.0],
	# Rules §8яб.8 (task 23): each active chamber's own shot (tools/sfx/p23_recipe.json).
	&"lunge_shot": ["drum", 1, AudioBuses.HERO, false, 0.9],
	&"jam_shot": ["drum", 1, AudioBuses.HERO, false, 0.8],
	&"bolt_shot": ["drum", 1, AudioBuses.HERO, false, 0.9],
	&"casing_shot": ["drum", 1, AudioBuses.HERO, false, 0.9],
	&"synth_shot": ["drum", 1, AudioBuses.HERO, false, 0.9],
	&"synth_blast": ["drum", 1, AudioBuses.HERO, false, 1.0],
	&"canister_shot": ["drum", 1, AudioBuses.HERO, false, 0.9],
	&"ram_shot": ["drum", 1, AudioBuses.HERO, false, 1.0],
	&"coupling_shot": ["drum", 1, AudioBuses.HERO, false, 0.9],
	&"spawn_mark": ["enemies", 1, AudioBuses.WORLD, true, 0.55],
	&"creep_death": ["enemies", 4, AudioBuses.ENEMIES, true, 0.8],
	&"shooter_burst": ["enemies", 2, AudioBuses.ENEMIES, true, 0.7],
	&"brute_armor_hit": ["enemies", 3, AudioBuses.ENEMIES, true, 0.9],
	&"brute_armor_break": ["enemies", 1, AudioBuses.ENEMIES, true, 1.0],
	# Rules §8ял.2 (task 31.1): the hero in a welder's beam sizzles (tools/sfx/p31_recipe.json).
	&"welder_sizzle": ["enemies", 1, AudioBuses.ENEMIES, true, 0.6],
	# Task 33.12a (rules §8ян.11): the kamikaze's blast, its own - not «Синтез»'s (tools/sfx/p33_recipe.json).
	&"kamikaze_blast": ["enemies", 1, AudioBuses.ENEMIES, true, 1.0],
	# Task 35.6 (rules §8яп.5): the shooter's bottle - its glass, its fire's whoosh (tools/sfx/p35_recipe.json).
	&"bottle_break": ["enemies", 1, AudioBuses.ENEMIES, true, 0.85],
}
## Rules §13.4: at once no more than this many of a sound.
const LIMITS: Dictionary[StringName, int] = {&"creep_death": 4, &"fist_hit": 3, &"shooter_burst": 2, &"welder_sizzle": 2}
## The drum's shots: the others dip under them (§13.5).
const SHOTS: Array[StringName] = [
	&"shot_wave", &"cursed_shot", &"lunge_shot", &"jam_shot", &"bolt_shot", &"casing_shot",
	&"synth_shot", &"synth_blast", &"canister_shot", &"ram_shot", &"coupling_shot",
]
const LOOP := &"cursed_next"
const FLAT_VOICES := 12
const SPACE_VOICES := 12
## Positional voices: full within UNIT_SIZE metres of the hero, gone past MAX_DISTANCE.
const UNIT_SIZE := 9.0
const MAX_DISTANCE := 45.0
const TUNING: Dictionary[StringName, float] = {
	&"audio/variant_pitch": 0.05,
	&"audio/variant_db": 1.5,
	&"audio/drum_duck_sec": 0.15,
	&"audio/drum_duck_db": -9.0,
}

var _streams: Dictionary[StringName, Array] = {}
var _last_variant: Dictionary[StringName, int] = {}
var _flat: Array[AudioStreamPlayer] = []
var _space: Array[AudioStreamPlayer3D] = []
## Per voice (flat first, then the positional ones): the sound, its own volume
## (dB, before a dip), when it ends (silent books) and when it was started.
var _sound_of: Array[StringName] = []
var _base_db: Array[float] = []
var _ends_at: Array[float] = []
var _order: Array[int] = []
var _next_order: int = 0
var _loop: AudioStreamPlayer
var _loop_on: bool = false
var _listener: AudioListener3D
var _silent: bool = false
## Unscaled seconds (a hit-stop slows the game's time, not the sound's).
var _clock: float = 0.0
var _duck_left: float = 0.0
var _rng := RandomNumberGenerator.new()
var _counts: Dictionary[StringName, int] = {}
## The frame a flat sound last started: one punch over five enemies is one sound.
var _last_frame: Dictionary[StringName, int] = {}
## The last sound started: {id, variant, pitch, db, voice, positional}.
var _last: Dictionary = {}


func _ready() -> void:
	name = "SfxPlayer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key: StringName in TUNING:
		tune(key)
	for id: StringName in SOUNDS:
		level(id)
	_silent = AudioServer.get_driver_name() == AudioDirector.SILENT_DRIVER
	AudioBuses.ensure()
	_rng.randomize()
	for id: StringName in SOUNDS:
		_streams[id] = _load(id)
	for i in FLAT_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Flat%d" % i
		add_child(voice)
		_flat.append(voice)
	for i in SPACE_VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.name = "Space%d" % i
		voice.unit_size = UNIT_SIZE
		voice.max_distance = MAX_DISTANCE
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(voice)
		_space.append(voice)
	for i in FLAT_VOICES + SPACE_VOICES:
		_sound_of.append(&"")
		_base_db.append(0.0)
		_ends_at.append(0.0)
		_order.append(0)
	_loop = AudioStreamPlayer.new()
	_loop.name = "CursedNext"
	_loop.bus = SOUNDS[LOOP][2]
	add_child(_loop)
	var looped := _looped(LOOP)
	if looped != null:
		_loop.stream = looped
	_listener = AudioListener3D.new()
	_listener.name = "Listener"
	add_child(_listener)
	_listener.make_current()


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.0001)
	_clock += real
	if _duck_left > 0.0:
		_duck_left = maxf(_duck_left - real, 0.0)
		if _duck_left <= 0.0:
			_apply_duck(false)
	_follow_hero()


func _exit_tree() -> void:
	for voice in _flat:
		voice.stop()
	for voice in _space:
		voice.stop()
	_loop.stop()


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The level of a sound, 0-1 (`sfx/<id>`).
func level(id: StringName) -> float:
	return Tuning.f(StringName("sfx/%s" % id), float(SOUNDS[id][4]))


## The files of a sound: res://audio/sfx/<group>/<id>_01.wav ... (as many as SOUNDS says).
static func paths_of(id: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	if not SOUNDS.has(id):
		return out
	for n in int(SOUNDS[id][1]):
		out.append("%s/%s/%s_%02d.wav" % [DIR, SOUNDS[id][0], id, n + 1])
	return out


## The streams of a sound that are there (a clone with no LFS has none).
func streams_of(id: StringName) -> Array:
	return _streams.get(id, [])


## How many times `id` was played since this player came.
func play_count(id: StringName) -> int:
	return _counts.get(id, 0)


## Voices of `id` sounding now (with the silent driver: that would be sounding).
func playing(id: StringName) -> int:
	var count := 0
	for index in _sound_of.size():
		if _sound_of[index] == id and _busy(index):
			count += 1
	return count


## Unscaled seconds since it came (the reverb's float runs on it).
func clock() -> float:
	return _clock


## True while the others dip under a shot of the drum.
func is_ducking() -> bool:
	return _duck_left > 0.0


func is_loop_on() -> bool:
	return _loop_on


## Plays `id`: a variant of it, at `at` for a positional one (where it is
## heard from); the others dip under a shot of the drum. False when it has no
## file, is muted or is at its limit.
func play(id: StringName, at: Vector3 = Vector3.INF) -> bool:
	var streams := streams_of(id)
	if streams.is_empty():
		return false
	var gain := level(id)
	if gain <= 0.001:
		return false
	if LIMITS.has(id) and playing(id) >= LIMITS[id]:
		return false
	var frame := Engine.get_process_frames()
	if not SOUNDS[id][3] and _last_frame.get(id, -1) == frame:
		return false
	_last_frame[id] = frame
	var variant := _pick_variant(id, streams.size())
	var stream: AudioStream = streams[variant]
	var spread := tune(&"audio/variant_db")
	var db := linear_to_db(gain) + _rng.randf_range(-spread, spread)
	var pitch := 1.0 + _rng.randf_range(-1.0, 1.0) * tune(&"audio/variant_pitch")
	var positional: bool = SOUNDS[id][3] and at != Vector3.INF
	var index := _pick_voice(positional)
	_next_order += 1
	_order[index] = _next_order
	_sound_of[index] = id
	_base_db[index] = db
	var ducked := SHOTS.has(id)
	if ducked:
		_duck_left = tune(&"audio/drum_duck_sec")
	var dip := tune(&"audio/drum_duck_db") if _duck_left > 0.0 and not ducked else 0.0
	_counts[id] = play_count(id) + 1
	if positional:
		var voice := _space[index - FLAT_VOICES]
		voice.stream = stream
		voice.bus = SOUNDS[id][2]
		voice.volume_db = db + dip
		voice.pitch_scale = pitch
		voice.global_position = at
		if not _silent:
			voice.play()
	else:
		var voice := _flat[index]
		voice.stream = stream
		voice.bus = SOUNDS[id][2]
		voice.volume_db = db + dip
		voice.pitch_scale = pitch
		if not _silent:
			voice.play()
	_ends_at[index] = _clock + stream.get_length() / pitch
	_last = {"id": id, "variant": variant, "pitch": pitch, "db": db, "voice": index, "positional": positional}
	if ducked:
		_apply_duck(true)
	return true


## The last sound started: {id, variant, pitch, db (its own, before a dip),
## voice, positional}; empty before the first.
func last_played() -> Dictionary:
	return _last.duplicate()


## The player of voice `index` (flat ones first, then the positional ones).
func voice(index: int) -> Node:
	return _flat[index] if index < FLAT_VOICES else _space[index - FLAT_VOICES]


func listener() -> AudioListener3D:
	return _listener


## The cursed chamber's quiet loop, on while `on` (§13.8: it stops at the shot
## or the turn of the drum).
func set_loop(on: bool) -> void:
	if on == _loop_on:
		return
	_loop_on = on
	if _loop.stream == null:
		return
	_loop.volume_db = linear_to_db(maxf(level(LOOP), 0.0001))
	if on:
		_counts[LOOP] = play_count(LOOP) + 1
		if not _silent:
			_loop.play()
	else:
		_loop.stop()


func _pick_variant(id: StringName, count: int) -> int:
	if count <= 1:
		return 0
	var last: int = _last_variant.get(id, -1)
	var pick := _rng.randi_range(0, count - 2)
	if pick >= last and last >= 0:
		pick += 1
	_last_variant[id] = pick
	return pick


## A free voice of the kind, else the one started longest ago.
func _pick_voice(positional: bool) -> int:
	var from := FLAT_VOICES if positional else 0
	var to := FLAT_VOICES + SPACE_VOICES if positional else FLAT_VOICES
	var oldest := from
	for index in range(from, to):
		if not _busy(index):
			return index
		if _order[index] < _order[oldest]:
			oldest = index
	return oldest


func _busy(index: int) -> bool:
	if _silent:
		return _clock < _ends_at[index]
	if index < FLAT_VOICES:
		return _flat[index].playing
	return _space[index - FLAT_VOICES].playing


## The voices sounding that are no shot dip (or come back).
func _apply_duck(on: bool) -> void:
	var dip := tune(&"audio/drum_duck_db") if on else 0.0
	for index in _sound_of.size():
		if SHOTS.has(_sound_of[index]) or not _busy(index):
			continue
		var voice: Node = _flat[index] if index < FLAT_VOICES else _space[index - FLAT_VOICES]
		voice.set(&"volume_db", _base_db[index] + dip)


## The listener on the hero, turned as the camera looks: left and right as on screen.
func _follow_hero() -> void:
	if not is_inside_tree():
		return
	var hero := get_tree().get_first_node_in_group(&"player") as Node3D
	var camera := get_viewport().get_camera_3d() if get_viewport() != null else null
	if hero == null:
		return
	var basis := camera.global_basis if camera != null else Basis.IDENTITY
	_listener.global_transform = Transform3D(basis, hero.global_position)


func _load(id: StringName) -> Array:
	var out: Array = []
	for path in paths_of(id):
		if ResourceLoader.exists(path):
			var stream := load(path) as AudioStream
			if stream != null:
				out.append(stream)
	return out


## The loop's stream: its file set to loop over the whole of it.
func _looped(id: StringName) -> AudioStream:
	var streams := streams_of(id)
	if streams.is_empty():
		return null
	var wav := (streams[0] as AudioStreamWAV)
	if wav == null:
		return streams[0]
	var copy := wav.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(wav.get_length() * wav.mix_rate)
	return copy
