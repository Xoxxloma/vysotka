## The crowd under the music (rules §13.4): an enemy's sound never over its level however near, quieter
## farther; the crowd within its voices; the same sound again quieter; the sum of a dense crowd under the music.
extends TestCase

const SOURCE := &"test_crowd_mix"
## A dense 20 s of a real run's log (tier 2): each sound of the enemies and the things,
## how many times it was called for and how far off, metres (the median).
const CROWD: Dictionary[StringName, Vector2] = {
	&"enemy_stun": Vector2(91, 3.0), &"metal_knock": Vector2(64, 1.6), &"spawn_mark": Vector2(39, 8.7),
	&"enemy_rise": Vector2(39, 8.7), &"bodies_collide": Vector2(26, 4.2), &"creep_death": Vector2(23, 1.7),
	&"creep_lunge": Vector2(15, 1.9), &"creep_windup": Vector2(13, 2.9), &"loader_aim": Vector2(11, 10.8),
	&"loader_ram": Vector2(11, 9.8), &"welder_death": Vector2(9, 2.6), &"loader_death": Vector2(8, 3.2),
	&"brute_piston_windup": Vector2(7, 6.9), &"brute_piston_hit": Vector2(7, 5.9), &"wall_slam": Vector2(7, 4.2),
	&"phantom_death": Vector2(5, 3.0), &"welder_ignite": Vector2(4, 6.2), &"welder_sizzle": Vector2(4, 5.2),
	&"inspector_death": Vector2(4, 3.9), &"shock_hit": Vector2(1, 1.5), &"loader_hit": Vector2(1, 1.5),
}
const CROWD_SEC := 20.0
## The rule: the crowd's sum this far under the music.
const UNDER_DB := 3.0


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _files() -> SfxPlayer:
	Tuning.add_modifier(SOURCE, &"audio/variant_db", Tuning.Op.SET, 0.0)
	return (add_node(AudioDirector.new()) as AudioDirector).files


## A positional voice as the engine plays it `metres` off (AudioStreamPlayer3D: the inverse distance, up to max_db).
static func _heard(voice: AudioStreamPlayer3D, metres: float) -> float:
	return minf(voice.volume_db + 20.0 * log(voice.unit_size / metres) / log(10.0), voice.max_db)


## The last sound started: its own level (dB) and its voice.
func _last_db(files: SfxPlayer) -> float:
	var db: float = files.last_played()["db"]
	return db


func _last_voice(files: SfxPlayer) -> AudioStreamPlayer3D:
	var index: int = files.last_played()["voice"]
	return files.voice(index) as AudioStreamPlayer3D


func _placed(files: SfxPlayer) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in SfxPlayer.SOUNDS.keys() + SfxPlayer.ENEMY.SOUNDS.keys() + SfxPlayer.MORE.SOUNDS.keys():
		var is_placed: bool = SfxPlayer.entry(id)[3]
		if is_placed and not files.streams_of(id).is_empty():
			out.append(id)
	return out


func test_a_near_enemy_is_no_louder_than_its_level() -> bool:
	var files := _files()
	await frames(1)
	var ids := _placed(files)
	check(ids.size() > 100, "control: the positional sounds with files (%d)" % ids.size())
	var loud: Array[String] = []
	for id in ids:
		if not files.play(id, Vector3(2.0, 0.0, 0.0)):
			await seconds(0.7)
			files.play(id, Vector3(2.0, 0.0, 0.0))
		if files.last_played().get("id", &"") != id:
			loud.append("%s: not played" % id)
			continue
		var voice := _last_voice(files)
		var over := _heard(voice, 1.0) - files.heard_db(id)
		if over > 0.01:
			loud.append("%s +%.1f dB" % [id, over])
		if _heard(voice, 20.0) > files.heard_db(id) - 6.0:
			loud.append("%s as loud 20 m off" % id)
	check(loud.is_empty(), "§13.4 1 m from the hero at its level, 20 m off far under it: %s" % [loud])
	var owner := add_node(Node3D.new()) as Node3D
	check(files.start_loop(&"fire_loop", owner), "control: a fire's loop")
	var loop := owner.get_node(^"Loop_fire_loop") as AudioStreamPlayer3D
	check(_heard(loop, 1.0) <= files.heard_db(&"fire_loop") + 0.01, "§13.4 a loop at the hero's feet at its level")
	return true


func test_the_crowd_within_its_voices_a_boss_apart() -> bool:
	var files := _files()
	await frames(1)
	var ids := _placed(files)
	var played: Array[StringName] = []
	for id in ids:
		var group: StringName = SfxPlayer.entry(id)[5]
		if group != SfxPlayer.ENEMY.BOSSES and SfxPlayer.ENEMY.priority_of(id, group) < SfxPlayer.ENEMY.TOLD:
			files.play(id, Vector3(3.0, 0.0, 0.0))
			played.append(id)
	var sounding := 0
	for id in played:
		sounding += files.playing(id)
	check(sounding >= 4 and sounding <= SfxPlayer.CROWD_VOICES, "§13.4 %d sounds at once: %d heard, %d at most" % [played.size(), sounding, SfxPlayer.CROWD_VOICES])
	for id: StringName in [&"creep_hit", &"brute_slam_windup", &"conductor_lunge"]:
		check(files.play(id, Vector3(3.0, 0.0, 0.0)), "§13.4 the crowd full: `%s` is heard" % id)
	return true


func test_the_same_sound_again_is_quieter() -> bool:
	var files := _files()
	await frames(1)
	var each := files.tune(&"audio/repeat_db")
	var most := files.tune(&"audio/repeat_max_db")
	var heard: Array[float] = []
	for i in 5:
		check(files.play(&"break_wood", Vector3(2.0, 0.0, 0.0)), "control: played (%d)" % i)
		heard.append(_last_db(files) - files.heard_db(&"break_wood"))
		await seconds(0.2)
	for i in heard.size():
		check_near(heard[i], maxf(each * i, most), "§13.4 the %d. in a row %.0f dB under" % [i + 1, -maxf(each * i, most)], 0.01)
	await seconds(files.tune(&"audio/repeat_sec") + 0.1)
	check(files.play(&"break_wood", Vector3(2.0, 0.0, 0.0)), "control: a pause, again")
	check_near(_last_db(files), files.heard_db(&"break_wood"), "after a pause at its level", 0.01)
	for i in 3:
		files.play(&"creep_hit", Vector3(2.0, 0.0, 0.0))
		check_near(_last_db(files), files.heard_db(&"creep_hit"), "§13.4 a hit on the hero never quieter", 0.01)
		await seconds(0.2)
	return true


## A boss's volley fades like a crowd's; the windups before his blows do not.
func test_a_boss_s_volley_is_quieter_his_warnings_are_not() -> bool:
	var files := _files()
	await frames(1)
	var each := files.tune(&"audio/repeat_db")
	for id: StringName in [&"folder_hit", &"kadr_stamp"]:
		for i in 3:
			check(files.play(id, Vector3(2.0, 0.0, 0.0)), "control: `%s` played (%d)" % [id, i])
			check_near(_last_db(files) - files.heard_db(id), each * i, "§13.4 `%s`, the %d. in a row" % [id, i + 1], 0.01)
			await seconds(0.2)
	for i in 3:
		check(files.play(&"kadr_stamp_windup", Vector3(2.0, 0.0, 0.0)), "control: the windup played (%d)" % i)
		check_near(_last_db(files), files.heard_db(&"kadr_stamp_windup"), "§13.4 a boss's windup never quieter", 0.01)
		await seconds(0.2)
	return true


## The energy of all the crowd's sounds against the music's loudness: each sound for its loudest 0.4 s (what its level
## is measured by), its voice as the engine plays it.
func test_a_dense_crowd_s_sum_is_under_the_music() -> bool:
	var files := _files()
	await frames(1)
	var table := SfxPlayer.LEVEL_TABLE
	var called: Dictionary[StringName, int] = {}
	var energy := 0.0
	var played := 0
	for tick in int(CROWD_SEC / 0.05):
		for id: StringName in CROWD:
			# Evenly over the time, each from its own beat.
			var beat := absf(sin(id.hash() * 0.001))
			if called.get(id, 0) + beat >= tick * 0.05 / CROWD_SEC * CROWD[id].x:
				continue
			called[id] = called.get(id, 0) + 1
			var metres := CROWD[id].y
			if not files.play(id, Vector3(metres, 0.0, 0.0)):
				continue
			played += 1
			var voice := _last_voice(files)
			var loudness := float(table.TARGET[id]) - linear_to_db(files.level(id)) + _heard(voice, metres)
			energy += pow(10.0, loudness / 10.0) * 0.4
		await seconds(0.05)
	check(played > CROWD_SEC * 5.0, "control: a dense fight (%d sounds in %.0f s)" % [played, CROWD_SEC])
	var sum := 10.0 * log(energy / CROWD_SEC) / log(10.0)
	var music := MusicDirector.tuned(&"music/fight_lufs")
	check(sum <= music - UNDER_DB, "§13.4 the crowd's sum %.1f dB, the music %.1f: %.0f dB under it at least" % [sum, music, UNDER_DB])
	return true
