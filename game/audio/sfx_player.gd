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
## - Task 47.7 (QA's list, rules §13.4 by the lead): the enemies' sounds by id
##   (ENEMY: audio/enemy_sfx.gd) - an id whose file is not there is silent (a
##   stand-in where the list names one), its files found as they come
##   (<id>_01.wav to _06); the positional voices by group (GROUPS), the frequent
##   never cutting the rare - the per-sound limits within them; looped sounds on
##   their owners (start_loop), ended by stop_loop, the owner's death or its going.
## - The author's mix (§13.4, 47.7): a windup or a step under its blow and
##   none farther than `audio/far_m` from the hero; an enemy's id at most once in
##   `audio/merge_sec` (at once they merge); short of voices the lowest priority gives
##   way (EnemySfx.priority_of); the ambience's loops `audio/amb_fight_db` under a
##   fight, `audio/amb_calm_db` out of one.
## - Task 48.2 (the author: «звуки комнат слишком громкие», «очень много однообразных
##   звуков по типу щелчков»): each sound's default level by its class
##   (audio/sfx_levels.gd, written by tools/audio/levels.py from its files'
##   loudness); the steps' pitch within `steps/pitch`; the hero's hurt (KEPT) never
##   dipped under a shot, its voice never taken by a later sound.
## - Task 49.P1 (the author: «музыку нужно чуть громче, эффекты боя чуть тише»): the
##   fight's sounds (LEVEL_TABLE.FIGHT: blows, deaths, the drum, windups, telegraphs,
##   steps, the fight's loops - not the interface, the ambience, the shelter's)
##   `audio/fight_db` under their level; the hero's hurt (KEPT) not, over the music.
## With the Dummy driver (headless) no voice starts, the books are kept: which
## voice is busy and till when (as AudioDirector does).
class_name SfxPlayer
extends Node

## Task 49.P1: a KEPT sound (the hero's hurt) started, `seconds` long - the music dips
## under it (AudioDirector -> MusicDirector.duck).
signal kept_played(id: StringName, seconds: float)

const DIR := "res://audio/sfx"
## id -> [group folder, bus, positional, level (linear, the `sfx/<id>` knob's default)];
## its files whatever of <id>_01.wav to _06 lie there (47.7, the lead: the author's
## replacements came in other numbers).
const SOUNDS: Dictionary[StringName, Array] = {
	&"fist_swing": ["hero", AudioBuses.HERO, false, 0.5],
	&"fist_hit": ["hero", AudioBuses.HERO, false, 1.0],
	&"strike_uncharged": ["hero", AudioBuses.HERO, false, 0.9],
	&"dash": ["hero", AudioBuses.HERO, false, 0.55],
	# Rules §8г.14: the click of his appearance at the dash's end.
	&"dash_appear": ["hero", AudioBuses.HERO, false, 0.55],
	&"hurt": ["hero", AudioBuses.HERO, false, 0.9],
	# Quieter than the rest (§13.8).
	&"charge_tick": ["drum", AudioBuses.HERO, false, 0.3],
	&"drum_ready": ["drum", AudioBuses.HERO, false, 0.6],
	&"shot_wave": ["drum", AudioBuses.HERO, false, 1.0],
	&"misfire": ["drum", AudioBuses.HERO, false, 0.8],
	&"q_spin": ["drum", AudioBuses.HERO, false, 0.7],
	&"cursed_next": ["drum", AudioBuses.HERO, false, 0.18],
	&"cursed_shot": ["drum", AudioBuses.HERO, false, 1.0],
	# Rules §8яб.8 (task 23): each active chamber's own shot (tools/sfx/p23_recipe.json).
	&"lunge_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"jam_shot": ["drum", AudioBuses.HERO, false, 0.8],
	&"bolt_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"casing_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"synth_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"synth_blast": ["drum", AudioBuses.HERO, false, 1.0],
	&"canister_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"ram_shot": ["drum", AudioBuses.HERO, false, 1.0],
	&"coupling_shot": ["drum", AudioBuses.HERO, false, 0.9],
	&"spawn_mark": ["enemies", AudioBuses.WORLD, true, 0.55],
	&"creep_death": ["enemies", AudioBuses.ENEMIES, true, 0.8],
	&"shooter_burst": ["enemies", AudioBuses.ENEMIES, true, 0.7],
	&"brute_armor_hit": ["enemies", AudioBuses.ENEMIES, true, 0.9],
	&"brute_armor_break": ["enemies", AudioBuses.ENEMIES, true, 1.0],
	# Rules §8ял.2 (task 31.1): the hero in a welder's beam sizzles (tools/sfx/p31_recipe.json).
	&"welder_sizzle": ["enemies", AudioBuses.ENEMIES, true, 0.6],
	# Task 33.12a (rules §8ян.11): the kamikaze's blast, its own - not «Синтез»'s (tools/sfx/p33_recipe.json).
	&"kamikaze_blast": ["enemies", AudioBuses.ENEMIES, true, 1.0],
	# Task 35.6 (rules §8яп.5): the shooter's bottle - its glass, its fire's whoosh (tools/sfx/p35_recipe.json).
	&"bottle_break": ["enemies", AudioBuses.ENEMIES, true, 0.85],
}
## Rules §13.4: at once no more than this many of a sound (47.7: the enemies'
## frequent ones too).
const LIMITS: Dictionary[StringName, int] = {
	&"creep_death": 4, &"fist_hit": 3, &"shooter_burst": 2, &"welder_sizzle": 2,
	&"creep_windup": 2, &"creep_lunge": 2, &"creep_hit": 3, &"enemy_rise": 3, &"metal_knock": 2,
	&"brute_step": 2, &"rivet_hit": 3, &"chain_lash": 2, &"wet_steps": 1, &"knife_hit": 3,
	&"entry_knock": 2, &"phantom_appear": 2, &"enemy_stun": 3, &"copy_hit": 3,
}
## Task 47.7: the enemies' sounds waiting for their files (EnemySfx).
const ENEMY := preload("res://audio/enemy_sfx.gd")
## Task 47.7b: the hero's, the drum's, the world's, the interface's, the psychosis'
## and the ambience's (MoreSfx).
const MORE := preload("res://audio/more_sfx.gd")
## §13.4 (the lead, 47.7b): a room's ambience comes in and goes out over this long.
const AMBIENCE_FADE := 1.0
## Rules §13.4 (47.7, the lead): the positional voices by group - the spawns'
## marks, the enemies' blows, the deaths, the bosses' voices - each at most this
## many at once; short of voices the lowest priority gives way (_pick_voice).
const GROUPS: Dictionary[StringName, int] = {&"marks": 4, &"blows": 10, &"deaths": 6, &"bosses": 6}
## The positional sounds of SOUNDS by group (ENEMY's name their own).
const GROUP_OF: Dictionary[StringName, StringName] = {
	&"spawn_mark": &"marks", &"creep_death": &"deaths", &"brute_armor_break": &"deaths", &"kamikaze_blast": &"deaths",
	&"shooter_burst": &"blows", &"brute_armor_hit": &"blows", &"welder_sizzle": &"blows", &"bottle_break": &"blows",
}
## Looped sounds at once in all, and of one id.
const LOOP_VOICES := 8
const LOOP_LIMIT := 2
## An enemy's sound is looked for in this many files at most.
const VARIANTS_MAX := 6
## The drum's shots: the others dip under them (§13.5).
const SHOTS: Array[StringName] = [
	&"shot_wave", &"cursed_shot", &"lunge_shot", &"jam_shot", &"bolt_shot", &"casing_shot",
	&"synth_shot", &"synth_blast", &"canister_shot", &"ram_shot", &"coupling_shot",
]
const LOOP := &"cursed_next"
const FLAT_VOICES := 12
## GROUPS' voices in all.
const SPACE_VOICES := 26
## Positional voices: full within UNIT_SIZE metres of the hero, gone past MAX_DISTANCE.
const UNIT_SIZE := 9.0
const MAX_DISTANCE := 45.0
const TUNING: Dictionary[StringName, float] = {
	&"audio/variant_pitch": 0.05,
	&"audio/variant_db": 1.5,
	&"audio/drum_duck_sec": 0.15,
	&"audio/drum_duck_db": -9.0,
	&"audio/merge_sec": 0.08,
	&"audio/far_m": 12.0,
	## Task 48.2 (the lead): the rooms' ambience 7 dB under what it was.
	&"audio/amb_fight_db": -25.0,
	&"audio/amb_calm_db": -17.0,
	## Task 48.2 (the lead): a step's pitch within ±6 % (the others' audio/variant_pitch).
	&"steps/pitch": 0.06,
	## Task 49.P1 (the lead): the fight's sounds this much under their level (fight_db()).
	&"audio/fight_db": -2.0,
}
## Task 48.2 (tools/audio/levels.py): each sound's default level by its class.
const LEVEL_TABLE := preload("res://audio/sfx_levels.gd")
## Task 48.2 (the lead: the author never heard his hurt): the sounds no shot dips and
## whose voice no later sound takes.
const KEPT: Array[StringName] = [&"hurt"]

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
## The looped sounds on: {id, owner (weakref), player (weakref)}.
var _loops: Array[Dictionary] = []
## Per voice: its sound's priority and voice group (§13.4, the positional ones').
var _priority: Array[int] = []
var _group_of: Array[StringName] = []
## When an enemy's id last started (unscaled seconds): at once they merge.
var _last_at: Dictionary[StringName, float] = {}
## A fight on (AudioDirector's, the drum's combat): the ambience's loops under it.
var _fight: bool = false
## The ambience's loops: id -> {player, fade (0..1), out (fading away)}.
var _ambience: Dictionary[StringName, Dictionary] = {}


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
	# The enemies' sounds there are now; their knobs come with their files.
	for table: Dictionary in [ENEMY.SOUNDS, MORE.SOUNDS]:
		for id: StringName in table:
			_streams[id] = _load(id)
			if not _streams[id].is_empty():
				level(id)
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
		_priority.append(0)
		_group_of.append(&"")
	_loop = AudioStreamPlayer.new()
	_loop.name = "CursedNext"
	_loop.bus = SOUNDS[LOOP][1]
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
	_duck_ambience(real)


func _exit_tree() -> void:
	for voice in _flat:
		voice.stop()
	for voice in _space:
		voice.stop()
	_loop.stop()
	for loop in _loops:
		var player := (loop["player"] as WeakRef).get_ref() as Node
		if player != null:
			player.queue_free()
	_loops.clear()


func tune(key: StringName) -> float:
	return Tuning.f(key, TUNING[key])


## The level of a sound, 0-1 (`sfx/<id>`).
func level(id: StringName) -> float:
	return Tuning.f(StringName("sfx/%s" % id), float(LEVEL_TABLE.LEVELS.get(id, entry(id)[4])))


## Task 49.P1: `id`'s step under its level (dB) - `audio/fight_db` for a fight's
## sound (LEVEL_TABLE.FIGHT), none for the rest and for KEPT.
func fight_db(id: StringName) -> float:
	return tune(&"audio/fight_db") if LEVEL_TABLE.FIGHT.has(id) and not KEPT.has(id) else 0.0


## `id` as it plays (dB), before its variant's spread and a dip: its level and its
## fight_db().
func heard_db(id: StringName) -> float:
	return linear_to_db(maxf(level(id), 0.0001)) + fight_db(id)


## A sound's row: [group folder, variants, bus, positional, level, voice group,
## the id of its files] - SOUNDS' or ENEMY's (an enemy's: VARIANTS_MAX files
## looked for, or the files of the hero's sound it borrows); [] for none.
static func entry(id: StringName) -> Array:
	if SOUNDS.has(id):
		var own: Array = SOUNDS[id]
		return [own[0], VARIANTS_MAX, own[1], own[2], own[3], GROUP_OF.get(id, &""), id]
	if MORE.SOUNDS.has(id):
		var more: Array = MORE.SOUNDS[id]
		return [more[0], VARIANTS_MAX, more[1], more[2], more[3], more[4], id]
	if not ENEMY.SOUNDS.has(id):
		return []
	var row: Array = ENEMY.SOUNDS[id]
	var files := StringName(row[4]) if not String(row[4]).is_empty() else id
	# §13.4: a windup's or a step's level its blow's, WINDUP_DB under it.
	var gain: float = row[2]
	if ENEMY.WINDUP_OF.has(id) and not entry(ENEMY.WINDUP_OF[id]).is_empty():
		gain = float(entry(ENEMY.WINDUP_OF[id])[4]) * db_to_linear(ENEMY.WINDUP_DB)
	if SOUNDS.has(files):
		return [SOUNDS[files][0], VARIANTS_MAX, row[1], true, gain, row[3], files]
	return ["enemies", VARIANTS_MAX, row[1], true, gain, row[3], id]


## The files a sound looks for: res://audio/sfx/<group>/<id>_01.wav to _06
## (VARIANTS_MAX); those that lie there are its variants.
static func paths_of(id: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	var row := entry(id)
	if row.is_empty():
		return out
	for n in int(row[1]):
		out.append("%s/%s/%s_%02d.wav" % [DIR, row[0], row[6], n + 1])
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
## file (its stand-in played, if it has one), is muted or is at its limit.
func play(id: StringName, at: Vector3 = Vector3.INF) -> bool:
	var streams := streams_of(id)
	if streams.is_empty():
		var stand_in: StringName = ENEMY.STAND_INS.get(id, &"")
		return play(stand_in, at) if stand_in != &"" else false
	var row := entry(id)
	var gain := level(id)
	if gain <= 0.001:
		return false
	if LIMITS.has(id) and playing(id) >= LIMITS[id]:
		return false
	var frame := Engine.get_process_frames()
	if not row[3] and _last_frame.get(id, -1) == frame:
		return false
	# §13.4 (the author's mix): an enemy's id at once merges into one; a windup or a
	# step far from the hero is not heard.
	var merges := ENEMY.SOUNDS.has(id) or MORE.SOUNDS.has(id)
	if merges and _clock - _last_at.get(id, -INF) < tune(&"audio/merge_sec"):
		return false
	if ENEMY.WINDUP_OF.has(id) and at != Vector3.INF and at.distance_to(_listener.global_position) > tune(&"audio/far_m"):
		return false
	var positional: bool = row[3] and at != Vector3.INF
	var priority := ENEMY.priority_of(id, row[5])
	var index := _pick_voice(positional, row[5], priority)
	if index < 0:
		return false
	_last_frame[id] = frame
	if merges:
		_last_at[id] = _clock
	var variant := _pick_variant(id, streams.size())
	var stream: AudioStream = streams[variant]
	var spread := tune(&"audio/variant_db")
	var db := linear_to_db(gain) + fight_db(id) + _rng.randf_range(-spread, spread)
	var pitch := 1.0 + _rng.randf_range(-1.0, 1.0) * tune(&"steps/pitch" if String(id).begins_with("step_") else &"audio/variant_pitch")
	_next_order += 1
	_order[index] = _next_order
	_sound_of[index] = id
	_priority[index] = priority
	_group_of[index] = row[5] if GROUPS.has(row[5]) else &"blows"
	_base_db[index] = db
	var ducked := SHOTS.has(id)
	if ducked:
		_duck_left = tune(&"audio/drum_duck_sec")
	var dip := tune(&"audio/drum_duck_db") if _duck_left > 0.0 and not ducked and not KEPT.has(id) else 0.0
	_counts[id] = play_count(id) + 1
	if positional:
		var voice := _space[index - FLAT_VOICES]
		voice.stream = stream
		voice.bus = row[2]
		voice.volume_db = db + dip
		voice.pitch_scale = pitch
		voice.global_position = at
		if not _silent:
			voice.play()
	else:
		var voice := _flat[index]
		voice.stream = stream
		voice.bus = row[2]
		voice.volume_db = db + dip
		voice.pitch_scale = pitch
		if not _silent:
			voice.play()
	_ends_at[index] = _clock + stream.get_length() / pitch
	_last = {"id": id, "variant": variant, "pitch": pitch, "db": db, "voice": index, "positional": positional}
	if ducked:
		_apply_duck(true)
	if KEPT.has(id):
		kept_played.emit(id, stream.get_length() / pitch)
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
	_loop.volume_db = heard_db(LOOP)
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


## A voice for a sound: a flat one - a free one, else the one started longest ago.
## A positional one of `group` (the blows' by default) at `priority` (§13.4): its
## group at its GROUPS' many takes its own group's lowest and oldest, if no higher;
## else a free voice; else the lowest and oldest of all, if no higher; -1: none,
## the sound gives way.
func _pick_voice(positional: bool, group: StringName = &"", priority: int = 3) -> int:
	if positional:
		var own: StringName = group if GROUPS.has(group) else &"blows"
		var held := 0
		for index in range(FLAT_VOICES, FLAT_VOICES + SPACE_VOICES):
			if _busy(index) and _group_of[index] == own:
				held += 1
		if held >= GROUPS[own]:
			return _lowest(priority, own)
		for index in range(FLAT_VOICES, FLAT_VOICES + SPACE_VOICES):
			if not _busy(index):
				return index
		return _lowest(priority, &"")
	# A flat one: a free voice, else the oldest - not a KEPT one's while another is there.
	var oldest := -1
	var oldest_of_all := 0
	for index in FLAT_VOICES:
		if not _busy(index):
			return index
		if _order[index] < _order[oldest_of_all]:
			oldest_of_all = index
		if not KEPT.has(_sound_of[index]) and (oldest == -1 or _order[index] < _order[oldest]):
			oldest = index
	return oldest if oldest != -1 else oldest_of_all


## The busy positional voice (of `group`, &"" any) of the lowest priority and the
## oldest among those - if its priority is no higher than `priority`; else -1.
func _lowest(priority: int, group: StringName) -> int:
	var found := -1
	for index in range(FLAT_VOICES, FLAT_VOICES + SPACE_VOICES):
		if not _busy(index) or (group != &"" and _group_of[index] != group):
			continue
		if found < 0 or _priority[index] < _priority[found] or (_priority[index] == _priority[found] and _order[index] < _order[found]):
			found = index
	return found if found >= 0 and _priority[found] <= priority else -1


## §13.4: a fight on or off (AudioDirector): the ambience's loops under it.
func set_fight(on: bool) -> void:
	_fight = on


## Task 47.7b (the lead): the room's ambience - `ids` loop (a variant at random each
## time), the others go; each comes in and goes out over AMBIENCE_FADE. An id with no
## file is left out.
func set_ambience(ids: Array[StringName]) -> void:
	for id in _ambience:
		_ambience[id]["out"] = not ids.has(id)
	for id in ids:
		var streams := streams_of(id)
		if _ambience.has(id) or streams.is_empty():
			continue
		var player := AudioStreamPlayer.new()
		player.name = "Ambience_%s" % id
		player.bus = entry(id)[2]
		player.stream = _looped_stream(streams[_rng.randi_range(0, streams.size() - 1)])
		player.volume_db = -80.0
		add_child(player)
		if not _silent:
			player.play()
		_ambience[id] = {"player": player, "fade": 0.0, "out": false}
		_counts[id] = play_count(id) + 1
	_duck_ambience(0.0)


## The ambience's loops on now (fading out ones not).
func ambience() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _ambience:
		if not _ambience[id]["out"]:
			out.append(id)
	return out


## The ambience's loops at their level, `audio/amb_fight_db` or `audio/amb_calm_db`
## under it, faded in or out over AMBIENCE_FADE; one faded out goes.
func _duck_ambience(delta: float = 0.0) -> void:
	var dip := tune(&"audio/amb_fight_db") if _fight else tune(&"audio/amb_calm_db")
	for id in _ambience.keys():
		var one: Dictionary = _ambience[id]
		var step := delta / AMBIENCE_FADE
		one["fade"] = clampf(float(one["fade"]) + (-step if one["out"] else step), 0.0, 1.0)
		var player := one["player"] as AudioStreamPlayer
		if one["out"] and float(one["fade"]) <= 0.0:
			player.queue_free()
			_ambience.erase(id)
			continue
		player.volume_db = linear_to_db(maxf(level(id), 0.0001)) + dip + linear_to_db(maxf(float(one["fade"]), 0.0001))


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
		if SHOTS.has(_sound_of[index]) or KEPT.has(_sound_of[index]) or not _busy(index):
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


## Task 47.7: plays `id` looped on `owner` - it follows it and goes with it; the
## same id on the same owner once. False with no file, muted, LOOP_LIMIT of it on
## or LOOP_VOICES in all.
func start_loop(id: StringName, owner: Node3D) -> bool:
	_drop_ended_loops()
	var streams := streams_of(id)
	if streams.is_empty() or not is_instance_valid(owner) or not owner.is_inside_tree() or looping_on(id, owner):
		return false
	var gain := level(id)
	if gain <= 0.001 or looping(id) >= LOOP_LIMIT or _loops.size() >= LOOP_VOICES:
		return false
	var player := AudioStreamPlayer3D.new()
	player.name = "Loop_%s" % id
	player.stream = _looped_stream(streams[0])
	player.bus = entry(id)[2]
	player.volume_db = linear_to_db(gain) + fight_db(id)
	player.unit_size = UNIT_SIZE
	player.max_distance = MAX_DISTANCE
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	owner.add_child(player)
	if not _silent:
		player.play()
	_loops.append({"id": id, "owner": weakref(owner), "player": weakref(player)})
	_counts[id] = play_count(id) + 1
	return true


## Stops the loop `id` on `owner` (&"" every one of its).
func stop_loop(id: StringName, owner: Node3D) -> void:
	for loop in _loops:
		if (loop["owner"] as WeakRef).get_ref() == owner and (id == &"" or loop["id"] == id):
			var player := (loop["player"] as WeakRef).get_ref() as Node
			if player != null:
				player.queue_free()
			loop["stopped"] = true
	_drop_ended_loops()


## The loops of `id` on now.
func looping(id: StringName) -> int:
	_drop_ended_loops()
	return _loops.filter(func(loop: Dictionary) -> bool: return loop["id"] == id).size()


## True while `id` loops on `owner`.
func looping_on(id: StringName, owner: Node3D) -> bool:
	_drop_ended_loops()
	return _loops.any(func(loop: Dictionary) -> bool: return loop["id"] == id and (loop["owner"] as WeakRef).get_ref() == owner)


## The loops whose player or owner is gone (it went with its owner) out of the books.
func _drop_ended_loops() -> void:
	_loops = _loops.filter(func(loop: Dictionary) -> bool:
		var player := (loop["player"] as WeakRef).get_ref() as Node
		return not loop.get("stopped", false) and player != null and not player.is_queued_for_deletion() and (loop["owner"] as WeakRef).get_ref() != null)


## The loop's stream: its file set to loop over the whole of it.
func _looped(id: StringName) -> AudioStream:
	var streams := streams_of(id)
	if streams.is_empty():
		return null
	return _looped_stream(streams[0])


## A copy of `stream` looped over the whole of it.
func _looped_stream(stream: AudioStream) -> AudioStream:
	var wav := stream as AudioStreamWAV
	if wav == null:
		return stream
	var copy := wav.duplicate() as AudioStreamWAV
	copy.loop_mode = AudioStreamWAV.LOOP_FORWARD
	copy.loop_begin = 0
	copy.loop_end = int(wav.get_length() * wav.mix_rate)
	return copy
