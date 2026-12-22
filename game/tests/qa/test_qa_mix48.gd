## Acceptance, rules 13.4 as of 13c49406 (task 48.2, the author on build task-48: «сейчас будто бы вообще
## все звучит на одном уровне», «звуки комнат слишком громкие», «ни разу не слышал звуков урона по ГГ»,
## «бег ГГ тоже с какими-то то ли щелчками»; the code of cd130ba1, 1923f131; before it task 47.7's mix).
## - Levels by class: each sound heard at its class's loudness (its files' loudest 400 ms, K-weighted as
##   LUFS, the mean of its variants, brought there by its `sfx/<id>` default; a quiet file +6 dB at most):
##   bosses' blows and voices, the hit on the hero (`hurt`), the whistle -16; blows, deaths, the drum's
##   shots -19; the hero's heal -22; the psychosis' threshold, the keys' flight -20; windups, telegraphs,
##   throws, the creep's lunge -25 (the creep's windup -27); the interface, pick-ups, the rest's sigh -26;
##   the drum's clicks and the marks -30 (the charge's tick and the dash's mark -34); steps -31; the
##   effects' loops -24. Measured here on the files themselves, not read from the levels' table.
## - No windup dipped on its own (`WINDUP_DB` 0). `hurt` at any damage to the hero, with the enemy's
##   blow's sound; never dipped under a drum's shot, its voice never taken.
## - The hero's step a stride: 1.6 m at a run, 0.9 m at the shelter's walk; its pitch within ±6 %.
## - The places' loops (files at -20): -17 dB out of a fight, -25 dB in one.
## - The music to its kind's loudness: a fight -18 (49.P1; -23 before), the shelter -27, the menu -18 LUFS
##   (its fades and places: test_qa_music47).
## - Task 49.P1 (26a63dfe; the author: «музыку нужно чуть громче, эффекты боя чуть тише»; code 0c1f51fb):
##   the fight's sounds 2 dB under their class (`audio/fight_db` -2) - blows and deaths, the drum's shots
##   and clicks, windups and telegraphs, spawn marks, steps, fires and auras; not the interface, pick-ups
##   and purchases, the rest and the heal, the psychosis' signals, doors and «room clear», the lift, the
##   places' loops; `hurt` not shifted - it dips the music `music/hurt_duck_db` -6 while it sounds (soft in
##   and out), ~7 dB over the fight track's loud part.
## - Kept from 47.7: an enemy's id at most once in 0.08 s; no windup or step farther than 12 m; short of
##   voices the lowest priority gives way.
## Read by the code's names: SfxPlayer (TUNING, KEPT, SHOTS, FLAT_VOICES, GROUPS, entry, level, play,
## play_count, playing, streams_of, last_played, voice, ambience, is_ducking), EnemySfx (SOUNDS, WINDUP_OF,
## WINDUP_DB, priority_of, HERO_HITS, SMALL), HeroWorldSounds.TUNING, MusicDirector.TUNING.
extends "res://tests/qa/qa_base.gd"

const ENEMY := preload("res://audio/enemy_sfx.gd")
const MORE := preload("res://audio/more_sfx.gd")
const CALM := {
	&"creep/damage": 0.0, &"shooter/rivet_damage": 0.0, &"brute/damage": 0.0, &"player/max_hp": 100000.0,
	&"wave/spawn_telegraph": 0.0,
}
const STEP := 1.0 / 60.0
## §13.4's targets, dB (LUFS-like).
const BIG := -16.0
const BLOWS := -19.0
const WINDUPS := -25.0
const STEPS := -31.0
const LOOPS := -24.0
## §13.4's own targets by name.
const OWN := {
	&"hurt": -16.0, &"whistle": -16.0, &"creep_windup": -27.0, &"creep_lunge": -25.0, &"charge_tick": -34.0,
	&"dash_appear": -34.0, &"hero_heal": -22.0, &"psy_threshold": -20.0, &"keys_flight": -20.0, &"rest_sigh": -26.0,
}
const BOOST_MAX := 6.0
## How near my measure must land on the target (the tool's and mine: one recipe).
const SLACK_DB := 1.0
const WINDOW_SEC := 0.4
const HOP_SEC := 0.1

var files: SfxPlayer


func _setup(run_seed: int, knobs: Dictionary = {}) -> void:
	await start_main(run_seed, CALM.merged(knobs, true))
	no_hit_stop()
	files = main.get_node(^"AudioDirector").get(&"files") as SfxPlayer


func _has_files(id: StringName) -> bool:
	return not files.streams_of(id).is_empty()


func _length(id: StringName) -> float:
	var longest := 0.0
	for stream: AudioStream in files.streams_of(id):
		longest = maxf(longest, stream.get_length())
	return longest


# --- the files' loudness, measured here ----------------------------------------------------------

## A WAV file's samples: {rate, channels, frames: [PackedFloat32Array per channel]}; {} if unread.
static func _read_wav(path: String) -> Dictionary:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() < 44 or bytes.slice(0, 4).get_string_from_ascii() != "RIFF":
		return {}
	var at := 12
	var format := 0
	var channels := 0
	var rate := 0
	var bits := 0
	var data_at := -1
	var data_size := 0
	while at + 8 <= bytes.size():
		var tag := bytes.slice(at, at + 4).get_string_from_ascii()
		var size := bytes.decode_u32(at + 4)
		if tag == "fmt ":
			format = bytes.decode_u16(at + 8)
			channels = bytes.decode_u16(at + 10)
			rate = bytes.decode_u32(at + 12)
			bits = bytes.decode_u16(at + 22)
			if format == 0xFFFE and size >= 26:
				format = bytes.decode_u16(at + 32)
		elif tag == "data":
			data_at = at + 8
			data_size = mini(size, bytes.size() - data_at)
		at += 8 + size + (size & 1)
	if data_at < 0 or channels <= 0 or rate <= 0 or not (format == 1 and bits in [16, 24] or format == 3 and bits == 32):
		return {}
	var width := bits / 8
	var count := data_size / (width * channels)
	var out: Array[PackedFloat32Array] = []
	for c in channels:
		var samples := PackedFloat32Array()
		samples.resize(count)
		out.append(samples)
	var index := data_at
	for frame in count:
		for c in channels:
			var value := 0.0
			if bits == 16:
				value = bytes.decode_s16(index) / 32768.0
			elif bits == 24:
				var raw := bytes[index] | (bytes[index + 1] << 8) | (bytes[index + 2] << 16)
				if raw & 0x800000:
					raw -= 0x1000000
				value = raw / 8388608.0
			else:
				value = bytes.decode_float(index)
			out[c][frame] = value
			index += width
	return {"rate": rate, "channels": channels, "frames": out}


## BS.1770's K-weighting at `rate` (the shelf and the high pass), [[b0, b1, b2, a1, a2] x 2].
static func _k_filter(rate: float) -> Array:
	var gain := 3.99984385397
	var q := 0.7071752369554193
	var fc := 1681.9744509555319
	var a := pow(10.0, gain / 40.0)
	var w0 := TAU * fc / rate
	var alpha := sin(w0) / (2.0 * q)
	var c := cos(w0)
	var sb := [a * ((a + 1.0) + (a - 1.0) * c + 2.0 * sqrt(a) * alpha), -2.0 * a * ((a - 1.0) + (a + 1.0) * c), a * ((a + 1.0) + (a - 1.0) * c - 2.0 * sqrt(a) * alpha)]
	var sa := [(a + 1.0) - (a - 1.0) * c + 2.0 * sqrt(a) * alpha, 2.0 * ((a - 1.0) - (a + 1.0) * c), (a + 1.0) - (a - 1.0) * c - 2.0 * sqrt(a) * alpha]
	q = 0.5003270373253953
	fc = 38.13547087613982
	w0 = TAU * fc / rate
	alpha = sin(w0) / (2.0 * q)
	c = cos(w0)
	var pb := [(1.0 + c) / 2.0, -(1.0 + c), (1.0 + c) / 2.0]
	var pa := [1.0 + alpha, -2.0 * c, 1.0 - alpha]
	return [
		[sb[0] / sa[0], sb[1] / sa[0], sb[2] / sa[0], sa[1] / sa[0], sa[2] / sa[0]],
		[pb[0] / pa[0], pb[1] / pa[0], pb[2] / pa[0], pa[1] / pa[0], pa[2] / pa[0]],
	]


## A file's loudest 400 ms, LUFS-like: K-weighted mean square over the channels' sum, -0.691 dB.
static func _loudness(path: String, window_sec: float = WINDOW_SEC) -> float:
	var wav := _read_wav(path)
	if wav.is_empty():
		return NAN
	var rate := float(wav["rate"])
	var filters := _k_filter(rate)
	var frames: Array = wav["frames"]
	var count := (frames[0] as PackedFloat32Array).size()
	var power := PackedFloat64Array()
	power.resize(count)
	for samples: PackedFloat32Array in frames:
		for f: Array in filters:
			var x1 := 0.0
			var x2 := 0.0
			var y1 := 0.0
			var y2 := 0.0
			var b0: float = f[0]
			var b1: float = f[1]
			var b2: float = f[2]
			var a1: float = f[3]
			var a2: float = f[4]
			for i in count:
				var x := samples[i]
				var y := b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
				x2 = x1
				x1 = x
				y2 = y1
				y1 = y
				samples[i] = y
		for i in count:
			power[i] += samples[i] * samples[i]
	var window := int(window_sec * rate)
	var hop := int(minf(HOP_SEC, window_sec * 0.25) * rate)
	if count < window:
		power.resize(window)
		count = window
	var sums := PackedFloat64Array()
	sums.resize(count + 1)
	for i in count:
		sums[i + 1] = sums[i] + power[i]
	var loudest := 0.0
	var start := 0
	while start + window <= count:
		loudest = maxf(loudest, (sums[start + window] - sums[start]) / float(window))
		start += hop
	return -0.691 + 10.0 * log(maxf(loudest, 1e-12)) / log(10.0)


## The id's files measured, the mean of its variants (dB), NAN with none read.
func _measured(id: StringName, window_sec: float = WINDOW_SEC) -> float:
	var total := 0.0
	var read := 0
	for stream: AudioStream in files.streams_of(id):
		var value := _loudness(stream.resource_path, window_sec)
		if not is_nan(value):
			total += value
			read += 1
	return total / read if read > 0 else NAN


## The rule's class target of `id` - only for the ids the rule names plainly, NAN for the rest.
static func _rule_target(id: StringName) -> float:
	if OWN.has(id):
		return float(OWN[id])
	var name := String(id)
	if name.begins_with("step_") or name.ends_with("_step"):
		return STEPS
	if ENEMY.WINDUP_OF.has(id) or name.ends_with("_windup"):
		return WINDUPS
	if ENEMY.SOUNDS.has(id) and String(ENEMY.SOUNDS[id][3]) == "loops":
		return LOOPS
	# «взрывы» -16; the enemies' blows (their hits on the hero too) -19 - «удар по герою» is hurt (OWN).
	if name.contains("blast"):
		return BIG
	if ENEMY.HERO_HITS.has(id):
		return BLOWS
	if name.ends_with("_death") and ENEMY.SOUNDS.has(id) and String(ENEMY.SOUNDS[id][3]) != "bosses":
		return BLOWS
	if id in [&"fist_hit", &"finisher_hit"] or SfxPlayer.SHOTS.has(id):
		return BLOWS
	return NAN


## 1: the knobs as §13.4 has them.
func test_the_mix_knobs() -> bool:
	var tuning: Dictionary = SfxPlayer.TUNING
	check_near(float(tuning.get(&"audio/merge_sec", -1.0)), 0.08, "§13.4 audio/merge_sec 0.08 s", 0.0001)
	check_near(float(tuning.get(&"audio/far_m", -1.0)), 12.0, "§13.4 audio/far_m 12 m", 0.0001)
	check_near(float(tuning.get(&"audio/amb_fight_db", 0.0)), -25.0, "§13.4 audio/amb_fight_db -25 dB", 0.0001)
	check_near(float(tuning.get(&"audio/amb_calm_db", 0.0)), -17.0, "§13.4 audio/amb_calm_db -17 dB", 0.0001)
	check_near(float(tuning.get(&"steps/pitch", -1.0)), 0.06, "§13.4 steps/pitch ±6 %", 0.0001)
	check_near(float(tuning.get(&"audio/drum_duck_sec", -1.0)), 0.15, "§13.5 audio/drum_duck_sec 0.15 s", 0.0001)
	check_near(ENEMY.WINDUP_DB, 0.0, "§13.4 WINDUP_DB 0: no windup dipped on its own", 0.0001)
	var steps: Dictionary = (load("res://audio/hero_world_sounds.gd") as GDScript).get_script_constant_map().get("TUNING", {})
	check_near(float(steps.get(&"steps/stride_run_m", -1.0)), 1.6, "§13.4 steps/stride_run_m 1.6 m", 0.0001)
	check_near(float(steps.get(&"steps/stride_walk_m", -1.0)), 0.9, "§13.4 steps/stride_walk_m 0.9 m", 0.0001)
	var music: Dictionary = MusicDirector.TUNING
	# Task 49.P1 (the lead, the author: «музыку нужно чуть громче»): -18, was -23 (game-developer's edit).
	check_near(float(music.get(&"music/fight_lufs", 0.0)), -18.0, "§13.4 music/fight_lufs -18 (49.P1)", 0.0001)
	check_near(float(music.get(&"music/shelter_lufs", 0.0)), -27.0, "§13.4 music/shelter_lufs -27", 0.0001)
	check_near(float(music.get(&"music/menu_lufs", 0.0)), -18.0, "§13.4 music/menu_lufs -18", 0.0001)
	check_near(float(tuning.get(&"audio/fight_db", 0.0)), -2.0, "§13.4 (49.P1) audio/fight_db -2 dB", 0.0001)
	check_near(float(music.get(&"music/hurt_duck_db", 0.0)), -6.0, "§13.4 (49.P1) music/hurt_duck_db -6 dB", 0.0001)
	return true


## 2: each sound the rule names plainly heard at its class's loudness: my measure of its files plus its
## `sfx/<id>` default lands on the target (or the +6 dB of a quiet file).
func test_each_sound_at_its_class_s_loudness() -> bool:
	await _setup(48201)
	var ids: Array[StringName] = []
	for id: StringName in SfxPlayer.SOUNDS.keys() + MORE.SOUNDS.keys() + ENEMY.SOUNDS.keys():
		if not ids.has(id) and not is_nan(_rule_target(id)) and _has_files(id):
			ids.append(id)
	check(ids.size() >= 20, "control: sounds the rule names, with files: %d" % ids.size())
	for id: StringName in OWN:
		check(ids.has(id) or not _has_files(id), "control: %s measured" % id)
	var off: Array[String] = []
	var measured := 0
	for id in ids:
		var loud := _measured(id)
		if is_nan(loud):
			off.append("%s: no file read" % id)
			continue
		measured += 1
		var target := _rule_target(id)
		var gain_db := linear_to_db(maxf(float(files.level(id)), 1e-6))
		var heard := loud + gain_db
		var capped := target - loud > BOOST_MAX and absf(gain_db - BOOST_MAX) <= 0.1
		if absf(heard - target) > SLACK_DB and not capped:
			off.append("%s %.1f (files %.1f, level %+.1f dB) not %.0f" % [id, heard, loud, gain_db, target])
	print("NOTE §13.4 measured %d sounds by their files" % measured)
	check(off.is_empty(), "§13.4 each sound at its class's loudness ±%.0f dB: %s" % [SLACK_DB, off])
	await finish()
	return true


## 3: a creep's blow on the hero - `hurt` with the creep's blow's sound; a drum's shot - the others dip,
## `hurt` not; voices full - `hurt` still gets one.
func test_hurt_with_the_blow_never_dipped_never_out() -> bool:
	await _setup(48203, {&"creep/damage": 5.0})
	await stage()
	check(_has_files(&"hurt"), "control: hurt's files")
	var hurt := files.play_count(&"hurt")
	var blows := {}
	for id: StringName in ENEMY.SOUNDS:
		blows[id] = files.play_count(id)
	var creep := spawn(&"creep", player.global_position + Vector3(1.4, 0.0, 0.0), true)
	var until := clock.now + 8.0
	while clock.now < until and player_hits.is_empty():
		await physics_frames(1)
	check(not player_hits.is_empty(), "control: the creep hit the hero")
	await physics_frames(2)
	check_eq(files.play_count(&"hurt") - hurt, player_hits.size(), "§13.4 hurt at every hit on the hero")
	var with_it: Array[String] = []
	for id: StringName in blows:
		if files.play_count(id) > int(blows[id]) and String(id).begins_with("creep"):
			with_it.append(String(id))
	check(not with_it.is_empty(), "§13.4 the creep's blow's own sound with it: %s" % [with_it])
	kill(creep)
	await physics_frames(3)
	# A shot of the drum: the others dip for 0.15 s, hurt not.
	var shot: StringName = &""
	for id: StringName in SfxPlayer.SHOTS:
		if _has_files(id):
			shot = id
			break
	var other: StringName = &""
	for id: StringName in [&"fist_hit", &"pickup", &"room_clear"]:
		if _has_files(id) and not SfxPlayer.entry(id).is_empty() and not bool(SfxPlayer.entry(id)[3]):
			other = id
			break
	check(shot != &"" and other != &"", "control: a shot (%s) and a flat sound (%s) with files" % [shot, other])
	if shot != &"" and other != &"":
		check(files.play(shot), "control: the shot played")
		check(files.is_ducking(), "control: the shot dips the others")
		check(files.play(other), "control: %s played under the shot" % other)
		var under: Dictionary = files.last_played()
		var dipped := (files.voice(int(under["voice"])) as Node).get(&"volume_db") as float - float(under["db"])
		check(dipped <= -1.0, "control: %s dipped under the shot: %.1f dB" % [other, dipped])
		check(files.play(&"hurt"), "§13.4 hurt played under the shot")
		var got: Dictionary = files.last_played()
		var hurt_dip := (files.voice(int(got["voice"])) as Node).get(&"volume_db") as float - float(got["db"])
		check(absf(hurt_dip) <= 0.01, "§13.4 hurt never dipped under a shot: %.2f dB" % hurt_dip)
	await game_seconds(0.5)
	# The flat voices full of the longest flat sounds: hurt still gets one, none of them takes it.
	var longest: StringName = &""
	for id: StringName in SfxPlayer.SOUNDS:
		var row := SfxPlayer.entry(id)
		if not row.is_empty() and not bool(row[3]) and id != &"hurt" and _has_files(id) and (longest == &"" or _length(id) > _length(longest)):
			longest = id
	if longest != &"" and _length(longest) > 1.0:
		for i in SfxPlayer.FLAT_VOICES:
			files.play(longest)
			await frames(1)
		check(files.play(&"hurt"), "§13.4 the voices full: hurt still gets one")
		var played := files.playing(&"hurt")
		files.play(longest)
		check_eq(files.playing(&"hurt"), played, "§13.4 hurt's voice never taken by a later sound")
	await finish()
	return true


## 4: the hero's step a stride - 1.6 m at a run (a straight run of ~12 m in an open room), 0.9 m at the
## shelter's walk; the steps' pitch within ±6 %.
func test_a_step_a_stride_at_a_run_and_a_walk() -> bool:
	await _setup(48204)
	await stage()
	# The grey room (open_room): the scene measured on its floor, its block and its shaft.
	await open_room()
	var centre := arena.nav.nearest_open(Vector2.ZERO)
	var run := await _steps_over(arena.to_global(Vector3(centre.x, 0.0, centre.y)))
	print("NOTE §13.4 the run: %d steps over %.1f m, strides %s, pitches %s" % [run[0], run[1], run[3], run[2]])
	check((run[3] as Array).size() >= 3, "control: 4 steps and more at a run: %d over %.1f m" % [run[0], run[1]])
	if (run[3] as Array).size() >= 3:
		check_near(_median(run[3]), 1.6, "§13.4 a step every 1.6 m at a run: strides %s" % [run[3]], 0.15)
	for pitch: float in run[2]:
		check(absf(pitch - 1.0) <= 0.06 + 0.0001, "§13.4 a step's pitch within ±6 %%: %.3f" % pitch)
	await finish()
	await _setup(48205, {&"run/basement": 1.0, &"story/intro": 0.0})
	await physics_frames(5)
	check(director.in_basement(), "control: the shelter (its walk)")
	var walk := await _steps_over(player.global_position)
	print("NOTE §13.4 the shelter's walk: %d steps over %.1f m, strides %s" % [walk[0], walk[1], walk[3]])
	check((walk[3] as Array).size() >= 2, "control: 3 steps and more at the shelter's walk: %d over %.1f m" % [walk[0], walk[1]])
	if (walk[3] as Array).size() >= 2:
		check_near(_median(walk[3]), 0.9, "§13.4 a step every 0.9 m at the shelter's walk: strides %s" % [walk[3]], 0.15)
	await finish()
	return true


## Steps while the hero goes the longest open way from `from` for up to 3 s: [steps, metres, pitches].
func _steps_over(from: Vector3) -> Array:
	place_player(from)
	await physics_frames(3)
	var best := &"move_right"
	var best_free := 0.0
	var space := player.get_world_3d().direct_space_state
	for action: StringName in MOVES:
		var to := from + MOVES[action] * 14.0
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.5, to + Vector3.UP * 0.5, Layers.WORLD))
		var free := 14.0 if hit.is_empty() else from.distance_to(hit["position"])
		if free > best_free:
			best_free = free
			best = action
	var counts := {}
	for id: StringName in SfxPlayer.SOUNDS.keys() + MORE.SOUNDS.keys():
		if String(id).begins_with("step_"):
			counts[id] = files.play_count(id)
	var pitches: Array[float] = []
	var strides: Array[float] = []
	var at := player.global_position
	var metres := 0.0
	var steps := 0
	var step_at := -1.0
	hold(best)
	var t := 0.0
	while t < 3.0 and player.global_position.distance_to(from) < best_free - 1.0:
		await physics_frames(1)
		t += STEP
		metres += Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length()
		at = player.global_position
		var now := 0
		for id: StringName in counts:
			now += files.play_count(id) - int(counts[id])
		if now > steps:
			# The strides between steps (the first step's distance from the start is no stride).
			if step_at >= 0.0:
				strides.append(metres - step_at)
			step_at = metres
			steps = now
			var last := files.last_played()
			if String(last.get("id", "")).begins_with("step_"):
				pitches.append(float(last["pitch"]))
	release(best)
	return [steps, metres, pitches, strides]


static func _median(values: Array) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2]) if not sorted.is_empty() else NAN


## 5: an enemy's windup farther than 12 m from the hero not played, nearer played.
func test_no_windup_farther_than_12_m() -> bool:
	await _setup(48206)
	var windup := &""
	for id: StringName in ENEMY.WINDUP_OF:
		if _has_files(id):
			windup = id
			break
	check(windup != &"", "control: a windup with its files")
	if windup != &"":
		var hero := player.global_position
		var count := files.play_count(windup)
		check(not files.play(windup, hero + Vector3(13.0, 0.0, 0.0)), "§13.4 %s 13 m from the hero: not played" % windup)
		await frames(8)
		check(files.play(windup, hero + Vector3(11.0, 0.0, 0.0)), "§13.4 %s 11 m from the hero: played" % windup)
		check_eq(files.play_count(windup) - count, 1, "§13.4 only the near one counted")
	await finish()
	return true


## 6: an enemy's id twice within 0.08 s - one; again after it - played.
func test_an_enemy_s_id_merges_within_0_08_s() -> bool:
	await _setup(48207)
	var id := &""
	for each: StringName in ENEMY.SOUNDS:
		if _has_files(each) and not ENEMY.WINDUP_OF.has(each) and _length(each) > 0.2 and not SfxPlayer.LIMITS.has(each):
			id = each
			break
	check(id != &"", "control: an enemy's sound with its files")
	var at := player.global_position + Vector3(2.0, 0.0, 0.0)
	if id != &"":
		var count := files.play_count(id)
		check(files.play(id, at), "control: %s played" % id)
		await frames(2)
		check(not files.play(id, at + Vector3(0.5, 0.0, 0.0)), "§13.4 %s again 2 frames on (0.03 s): merged" % id)
		await frames(6)
		check(files.play(id, at), "§13.4 %s after 0.08 s: played again" % id)
		check_eq(files.play_count(id) - count, 2, "§13.4 two of %s, not three" % id)
	await finish()
	return true


## 7: short of voices the lowest gives way - in the marks' group: full of steps, a windup takes a voice;
## full of windups, a step gives way.
func test_the_lowest_priority_gives_way() -> bool:
	await _setup(48208)
	var low := &""
	var high := &""
	var group := &""
	for each: StringName in SfxPlayer.GROUPS:
		var by_priority := {}
		for id: StringName in ENEMY.SOUNDS:
			var row := SfxPlayer.entry(id)
			if row.is_empty() or StringName(row[5]) != each or not _has_files(id) or _length(id) <= 0.8 or SfxPlayer.LIMITS.has(id):
				continue
			var p := int(ENEMY.priority_of(id, row[5]))
			if not by_priority.has(p) or _length(id) > _length(by_priority[p]):
				by_priority[p] = id
		var levels: Array = by_priority.keys()
		levels.sort()
		if levels.size() >= 2 and (group == &"" or int(SfxPlayer.GROUPS[each]) < int(SfxPlayer.GROUPS[group])):
			group = each
			low = by_priority[levels[0]]
			high = by_priority[levels[levels.size() - 1]]
	check(group != &"", "control: a group with a lower and a higher priority, files over 0.8 s")
	if group != &"":
		print("NOTE §13.4 the priorities in «%s» (%d voices): %s under %s" % [group, SfxPlayer.GROUPS[group], low, high])
		var near := player.global_position
		var voices := int(SfxPlayer.GROUPS[group])
		for i in voices:
			files.play(low, near + Vector3(float(i % 5), 0.0, 1.0 + float(i / 5)))
			await frames(6)
		check_eq(files.playing(low), voices, "control: «%s» full of %s" % [group, low])
		check(files.play(high, near + Vector3(0.0, 0.0, 3.0)), "§13.4 the group full of the lower: %s takes a voice" % high)
		check_eq(files.playing(low), voices - 1, "§13.4 a %s gave way to it" % low)
		await frames(int(_length(low) / STEP) + 10)
		for i in voices:
			files.play(high, near + Vector3(float(i % 5), 0.0, 4.0 + float(i / 5)))
			await frames(6)
		check(not files.play(low, near + Vector3(0.0, 0.0, 6.0)), "§13.4 the group full of the higher: %s gives way" % low)
	await finish()
	return true


## 8: the place's loop - in a fight 25 dB under its level, out of one 17 dB.
func test_the_ambience_under_a_fight_and_calm() -> bool:
	await _setup(48209)
	var until := clock.now + 3.0
	while clock.now < until and files.ambience().is_empty():
		await physics_frames(1)
	var on := files.ambience()
	check(not on.is_empty(), "control: the place's ambience on")
	if on.is_empty():
		await finish()
		return true
	var id: StringName = on[0]
	await game_seconds(1.5)
	check(bool(drum.combat_active), "control: a fight")
	var level_db := linear_to_db(maxf(files.level(id), 0.0001))
	var amb := files.get_node_or_null(NodePath("Ambience_%s" % id)) as AudioStreamPlayer
	check(amb != null, "control: the ambience's player")
	if amb != null:
		check_near(amb.volume_db - level_db, -25.0, "§13.4 %s in a fight: 25 dB under its level" % id, 0.3)
	await clear_room(120.0)
	await game_seconds(2.0)
	amb = files.get_node_or_null(NodePath("Ambience_%s" % id)) as AudioStreamPlayer
	if amb != null:
		check_near(amb.volume_db - level_db, -17.0, "§13.4 %s out of a fight: 17 dB under its level" % id, 0.3)
	await finish()
	return true


## 49.P1 (§13.4, 26a63dfe): 1 - a fight's sound by the rule (blows and deaths, the drum's shots and
## clicks, windups and telegraphs, spawn marks, steps, fires and auras); 0 - one the rule keeps at its
## class (hurt; the interface, pick-ups and purchases, the rest and the heal, the psychosis' signals,
## doors and «room clear», the lift, the places' loops); -1 - one the rule does not name plainly.
static func _fight_by_rule(id: StringName) -> int:
	var name := String(id)
	if id in [&"hurt", &"hero_heal", &"rest_sigh", &"psy_threshold", &"room_clear", &"shop_buy", &"shop_denied"]:
		return 0
	for head: String in ["amb_", "door_", "lift_", "menu_", "card_"]:
		if name.begins_with(head):
			return 0
	if name.ends_with("_pick"):
		return 0
	# The keys' flight shares its class with the psychosis' threshold: not plain either way.
	if id == &"keys_flight":
		return -1
	if not is_nan(_rule_target(id)) or name.begins_with("drum_"):
		return 1
	if ENEMY.SOUNDS.has(id) and String(ENEMY.SOUNDS[id][3]) == "marks":
		return 1
	return -1


## The voice of `id` played now by the player of the game's sounds, its volume over its level (dB);
## NAN when it did not play (voices busy: tried again after 0.3 s).
func _shift_of(id: StringName) -> float:
	while files.is_ducking():
		await physics_frames(1)
	var at := player.global_position
	var played := files.play(id, at)
	if not played:
		await game_seconds(0.3)
		played = files.play(id, at)
	var got := files.last_played()
	if not played or got.get("id") != id:
		return NAN
	var voice := files.voice(int(got["voice"]))
	return float(voice.get(&"volume_db")) - linear_to_db(maxf(files.level(id), 1e-6))


## 10 (49.P1): every sound the rule names plainly, played as the game plays it - a fight's 2 dB under
## its level (its class), the rest at it; hurt at it.
func test_the_fight_s_sounds_two_db_under_their_class_the_rest_at_it() -> bool:
	await _setup(49101, {&"audio/variant_db": 0.0})
	await stage()
	var ids: Array[StringName] = []
	for id: StringName in SfxPlayer.SOUNDS.keys() + MORE.SOUNDS.keys() + ENEMY.SOUNDS.keys():
		if not ids.has(id) and _fight_by_rule(id) >= 0 and _has_files(id) and not String(id).begins_with("amb_"):
			ids.append(id)
	var fights := ids.filter(func(id: StringName) -> bool: return _fight_by_rule(id) == 1).size()
	check(fights >= 60 and ids.size() - fights >= 10, "control: the rule's fight sounds %d, the rest %d" % [fights, ids.size() - fights])
	check(ids.has(&"hurt") and ids.has(&"fist_hit"), "control: hurt and fist_hit among them")
	var off: Array[String] = []
	var unplayed: Array[String] = []
	for id in ids:
		var shift: float = await _shift_of(id)
		await physics_frames(1)
		if is_nan(shift):
			unplayed.append(String(id))
			continue
		var want := -2.0 if _fight_by_rule(id) == 1 else 0.0
		if absf(shift - want) > 0.01:
			off.append("%s %+.2f dB (not %+.0f)" % [id, shift, want])
	print("NOTE 49.P1 played %d of %d; not played: %s" % [ids.size() - unplayed.size(), ids.size(), unplayed])
	check(unplayed.size() <= float(ids.size()) * 0.05, "control: nearly all played: %d not" % unplayed.size())
	check(off.is_empty(), "§13.4 (49.P1) a fight's sound 2 dB under its class, the rest and hurt at theirs: %s" % [off])
	await finish()
	return true


## 11 (49.P1): a fight's loop as the game starts it - a healer's aura hum - 2 dB under its level; the
## fight's track at -18 LUFS (from its own, the levels' table).
func test_a_fight_s_loop_two_db_under_and_its_music_at_minus_18() -> bool:
	await _setup(49102, {})
	var music := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	var until := clock.now + 5.0
	while music != null and clock.now < until and (music.playing() == &"" or music.fade_of(music.playing()) < 0.99):
		await physics_frames(1)
	# The track comes with the room; the fight with its first wave out of the spawn marks.
	until = clock.now + 5.0
	while clock.now < until and not bool(drum.combat_active):
		await physics_frames(1)
	var track := music.playing() if music != null else &""
	var plays := music.player_of(track) if track != &"" else null
	check(plays != null and bool(drum.combat_active), "control: a fight and its track (%s)" % track)
	if plays != null:
		var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
		check(own.has(track), "control: %s's loudness measured" % track)
		var want := -18.0 - float(own.get(track, -18.0))
		check_near(plays.volume_db - linear_to_db(maxf(music.fade_of(track), 0.0001)), want, "§13.4 (49.P1) %s at -18 LUFS: %+.1f dB" % [track, want], 0.3)
	await stage()
	var healer := spawn(&"support", player.global_position + Vector3(3.0, 0.0, 0.0))
	until = clock.now + 2.0
	var hum: AudioStreamPlayer3D = null
	while clock.now < until and hum == null:
		await physics_frames(1)
		hum = healer.find_child("Loop_support_aura_loop", true, false) as AudioStreamPlayer3D
	check(hum != null, "control: the healer's aura hums (Loop_support_aura_loop)")
	if hum != null:
		var level_db := linear_to_db(maxf(files.level(&"support_aura_loop"), 1e-6))
		check_near(hum.volume_db - level_db, -2.0, "§13.4 (49.P1) an aura's loop 2 dB under its level", 0.01)
	await finish()
	return true


## The music's level now over its own (dB): `track`'s player less its fade; NAN when it does not sound.
static func _music_db(music: MusicDirector, track: StringName) -> float:
	var plays := music.player_of(track)
	return plays.volume_db - linear_to_db(maxf(music.fade_of(track), 0.0001)) if plays != null else NAN


## Two blows on the hero, the second `second` s after the first: the music's dip (dB, its level less
## `base`) each frame after the first for 2.2 s - [[seconds after the first, dip], ...].
func _dips_after_two_blows(music: MusicDirector, track: StringName, base: float, second: float) -> Array:
	var out: Array = []
	var start := clock.now
	player.health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
	var struck := false
	while clock.now < start + 2.2:
		await physics_frames(1)
		if not struck and clock.now - start >= second:
			struck = true
			player.health.apply_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE))
		out.append([clock.now - start, _music_db(music, track) - base])
	return out


## 12 (49.P1): the hero's hurt dips the fight's music 6 dB while it sounds - in over 0.03 s, held its
## length, out over 0.5 s after it; a second blow during the dip holds it longer.
func test_hurt_dips_the_fight_s_music_6_db_while_it_sounds() -> bool:
	await _setup(49103, {&"audio/variant_pitch": 0.0})
	var music := tree.root.get_node_or_null(^"MusicDirector") as MusicDirector
	var until := clock.now + 5.0
	while music != null and clock.now < until and (music.playing() == &"" or music.fade_of(music.playing()) < 0.999):
		await physics_frames(1)
	var track := music.playing() if music != null else &""
	var lengths: Array = files.streams_of(&"hurt").map(func(s: AudioStream) -> float: return s.get_length())
	check(track != &"" and not lengths.is_empty(), "control: a fight's track full (%s), hurt's files" % track)
	if track == &"" or lengths.is_empty():
		await finish()
		return true
	await stage()
	var base := _music_db(music, track)
	var hits := player_hits.size()
	var hurts := files.play_count(&"hurt")
	var short: float = lengths.min()
	var dips := await _dips_after_two_blows(music, track, base, short * 0.8)
	check(player_hits.size() - hits == 2 and files.play_count(&"hurt") - hurts == 2, "control: two blows, two hurts")
	var first: float = dips[0][1]
	var full_at := INF
	var held_to := -INF
	for row: Array in dips:
		if row[1] <= -5.9:
			full_at = minf(full_at, row[0])
			held_to = maxf(held_to, row[0])
	print("NOTE 49.P1 the dip: first frame %.2f dB, full at %.3f s, held to %.3f s (hurt %.3f-%.3f s)" % [first, full_at, held_to, short, lengths.max()])
	check(first < -0.1 and first > -5.9, "§13.4 (49.P1) in soft, not at once: the first frame %.2f dB" % first)
	check(full_at <= 0.06, "§13.4 (49.P1) -6 dB within 0.03 s: full at %.3f s" % full_at)
	var gaps := dips.filter(func(row: Array) -> bool: return row[0] >= full_at and row[0] <= held_to and row[1] > -5.9)
	check(gaps.is_empty(), "§13.4 (49.P1) held all along: %s" % [gaps])
	# The second blow at 0.8 of the shortest: held to its end - past where the first's would have let go.
	check(held_to >= short * 1.8 - 0.03 and held_to <= short * 0.8 + float(lengths.max()) + 0.03, "§13.4 (49.P1) a blow during it holds it: to %.3f s" % held_to)
	_check_the_dip_out(dips, held_to)
	await finish()
	return true


## The dip out over 0.5 s from `held_to`: halfway (-3) at 0.25 s, none at 0.5, no frame's step past 0.5 dB.
func _check_the_dip_out(dips: Array, held_to: float) -> void:
	var half := NAN
	var gone_at := INF
	var step := 0.0
	var last := -6.0
	for row: Array in dips:
		if row[0] <= held_to:
			continue
		step = maxf(step, absf(row[1] - last))
		last = row[1]
		if is_nan(half) and row[0] >= held_to + 0.25:
			half = row[1]
		if row[1] >= -0.05:
			gone_at = minf(gone_at, row[0])
	check(not is_nan(half) and absf(half + 3.0) <= 0.4, "§13.4 (49.P1) out over 0.5 s: halfway %.2f dB" % half)
	check(absf(gone_at - held_to - 0.5) <= 0.05, "§13.4 (49.P1) gone 0.5 s after: %.3f s" % (gone_at - held_to))
	check(step <= 0.5, "§13.4 (49.P1) out soft: a frame's step %.2f dB at most" % step)
	check(absf(float(dips[-1][1])) <= 0.05, "§13.4 (49.P1) back to its level: %.2f dB" % float(dips[-1][1]))


## 13 (49.P1): hurt (its loudest 100 ms, measured here, at its level) over each fight track's loud
## tenth (the levels' table: an mp3 is not read here) at -18 LUFS with the dip: 8-10 dB.
func test_hurt_8_to_10_db_over_the_fight_s_loud_part() -> bool:
	await _setup(49104)
	var peak := _measured(&"hurt", 0.1) + linear_to_db(maxf(files.level(&"hurt"), 1e-6))
	var loud: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LOUD
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	var over: Array[String] = []
	for track: StringName in [&"tier1_fight", &"tier2_fight", &"trio_boss", &"brigade_boss"]:
		check(loud.has(track) and own.has(track), "control: %s measured" % track)
		if not loud.has(track) or not own.has(track):
			continue
		var heard := float(loud[track]) + (-18.0 - float(own[track])) + float(MusicDirector.TUNING[&"music/hurt_duck_db"])
		var margin := peak - heard
		over.append("%s %+.1f" % [track, margin])
		check(margin >= 7.5 and margin <= 10.5, "§13.4 (49.P1) hurt 8-10 dB over %s's loud part with the dip: %+.1f" % [track, margin])
	print("NOTE 49.P1 hurt at its level %.1f dB (loudest 100 ms); over the fight's loud parts: %s" % [peak, over])
	await finish()
	return true
