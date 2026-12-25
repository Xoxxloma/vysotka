## The fight's mix: the fight's music at -15 LUFS; the fight's sounds (blows, deaths, the drum, windups, steps,
## loops - tools/audio/levels.py's classes) `audio/fight_db` under their level; the hero's hurt not (over the
## music); the interface, the shelter's, the ambience and the menu untouched.
extends TestCase

const SOURCE := &"test_fight_mix49"
## A minute of frames.
const FRAMES := 3600
## The fight's classes and the others'.
const FIGHT: Array[StringName] = [&"fist_hit", &"creep_death", &"shot_wave", &"q_spin", &"fist_swing", &"spawn_mark", &"step_concrete", &"fire_loop", &"brute_step"]
const CALM: Array[StringName] = [&"menu_ok", &"card_hover", &"casing_absorb", &"rest_sigh", &"hero_heal", &"room_clear", &"lift_hum", &"amb_shelter_loop"]


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _director() -> AudioDirector:
	return add_node(AudioDirector.new()) as AudioDirector


func _played_db(files: SfxPlayer, id: StringName) -> float:
	await frames(2)
	if not files.play(id):
		return NAN
	return float(files.last_played()["db"])


func test_the_fight_s_sounds_by_their_class_the_rest_not() -> bool:
	var fight: Dictionary = SfxPlayer.LEVEL_TABLE.FIGHT
	check(fight.size() > 120, "control: the fight's sounds listed (%d)" % fight.size())
	for id in FIGHT:
		check(fight.has(id), "49.P1 `%s` a fight's sound" % id)
	for id in CALM:
		check(not fight.has(id), "`%s` not (the interface, the shelter, the place)" % id)
	check(fight.has(&"hurt"), "control: hurt a fight's sound too (kept over the music by KEPT)")
	return true


func test_a_fight_s_sound_under_its_level_hurt_and_the_interface_at_theirs() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	var under := files.tune(&"audio/fight_db")
	check(under < -1.0, "control: the fight under its level (%.0f dB)" % under)
	# No variant's spread: the level as it plays.
	Tuning.add_modifier(SOURCE, &"audio/variant_db", Tuning.Op.SET, 0.0)
	for id: StringName in [&"fist_hit", &"step_concrete", &"q_spin"]:
		var db: float = await _played_db(files, id)
		check(not is_nan(db), "control: `%s` played" % id)
		if not is_nan(db):
			check_near(db, linear_to_db(files.level(id)) + under, "§13.4 `%s` %.0f dB under its level" % [id, -under], 0.01)
	var hurt: float = await _played_db(files, &"hurt")
	check(not is_nan(hurt), "control: hurt played")
	if not is_nan(hurt):
		check_near(hurt, linear_to_db(files.level(&"hurt")), "49.P1 hurt at its level: over the music", 0.01)
	for id: StringName in [&"menu_ok", &"casing_absorb"]:
		var db: float = await _played_db(files, id)
		if not is_nan(db):
			check_near(db, linear_to_db(files.level(id)), "`%s` at its level, as it was" % id, 0.01)
	# The knob moves it (F1).
	Tuning.add_modifier(SOURCE, &"audio/fight_db", Tuning.Op.SET, -5.0)
	var moved: float = await _played_db(files, &"fist_hit")
	if not is_nan(moved):
		check_near(moved, linear_to_db(files.level(&"fist_hit")) - 5.0, "audio/fight_db -5: 5 dB under", 0.01)
	return true


func test_a_fight_s_loop_under_too() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	var owner := add_node(Node3D.new()) as Node3D
	var id := &"fire_loop"
	check(files.start_loop(id, owner), "control: a fire's loop on its owner")
	var player := owner.get_node_or_null(NodePath("Loop_%s" % id)) as AudioStreamPlayer3D
	check(player != null, "control: its player")
	if player != null:
		check_near(player.volume_db, linear_to_db(files.level(id)) + files.tune(&"audio/fight_db"), "§13.4 the fight's loop as far under its level", 0.01)
	files.stop_loop(id, owner)
	return true


func test_the_fight_s_music_at_its_loudness() -> bool:
	var lufs := MusicDirector.tuned(&"music/fight_lufs")
	check(lufs > MusicDirector.tuned(&"music/menu_lufs") and lufs > MusicDirector.tuned(&"music/shelter_lufs"), "§13.4 the fight's music the loudest (%.0f)" % lufs)
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	for id: StringName in [&"tier1_fight", &"tier2_fight", &"trio_boss", &"brigade_boss"]:
		if own.has(id):
			check_near(float(own[id]) + MusicDirector.level_db(id), lufs, "`%s` at %.0f" % [id, lufs], 0.01)
	return true


func _music() -> MusicDirector:
	var music := add_node(MusicDirector.new()) as MusicDirector
	music.set_process(false)
	return music


func _step(music: MusicDirector, seconds: float) -> void:
	music._process(seconds)


## The music `music/hurt_duck_db` lower as hurt begins, softly in and out, back before hurt has ended.
func test_the_music_dips_under_hurt_softly() -> bool:
	var dip := MusicDirector.tuned(&"music/hurt_duck_db")
	var music := _music()
	await frames(1)
	Events.wave_started.emit(0, 3)
	_step(music, 2.0)
	var player := music.player_of(&"tier1_fight")
	check(player != null, "control: the fight's music on")
	if player == null:
		return true
	var full := player.volume_db
	music.duck()
	_step(music, 1.0 / 60.0)
	var first := player.volume_db - full
	check(first < -0.5 and first > dip, "49.P1 in softly: %.1f dB after a frame" % first)
	_step(music, MusicDirector.DUCK_IN_SEC)
	check_near(player.volume_db - full, dip, "down within %.2f s (hurt's loudest in its first 0.1 s)" % MusicDirector.DUCK_IN_SEC, 0.01)
	_step(music, 0.1)
	check_near(player.volume_db - full, dip, "held over hurt's loudest part", 0.01)
	_step(music, 0.15)
	var half := player.volume_db - full
	check(half < dip * 0.25 and half > dip * 0.75, "out softly: %.1f dB halfway" % half)
	_step(music, 0.11)
	check_near(player.volume_db, full, "§13.4 back 0.4 s after the blow", 0.01)
	return true


## A series of blows on him - at any pace - leaves the music at its level three quarters of the time.
func test_a_series_of_blows_does_not_hold_the_music_down() -> bool:
	var audio := _director()
	await frames(1)
	var music := MusicDirector.ensure(tree)
	music.set_process(false)
	_step(music, 5.0)
	for every: int in [6, 18, 30, 60, 90, 96, 100]:
		var low := 0
		for frame: int in FRAMES:
			if frame % every == 0:
				audio.files.kept_played.emit(&"hurt")
			_step(music, 1.0 / 60.0)
			low += 1 if music.duck_db() < -0.05 else 0
		var share := float(low) / FRAMES
		check(share > 0.1, "control: a blow each %.1f s dips it (%.0f %%)" % [every / 60.0, share * 100.0])
		check(share <= 0.25, "§13.4 a blow each %.1f s: the music down %.0f %% of the time" % [every / 60.0, share * 100.0])
	music.set_process(true)
	return true


func test_hurt_sets_it_off() -> bool:
	var audio := _director()
	await frames(1)
	var heard: Array = []
	audio.files.kept_played.connect(func(id: StringName) -> void: heard.append(id))
	check(audio.files.play(&"hurt"), "control: hurt played")
	check_eq(heard.size(), 1, "49.P1 hurt tells the music")
	check(audio.files.play(&"fist_hit"), "control: a blow played")
	check_eq(heard.size(), 1, "a blow dips nothing")
	await frames(3)
	check(MusicDirector.ensure(tree).duck_db() < -1.0, "49.P1 the game's music dips: %.1f dB" % MusicDirector.ensure(tree).duck_db())
	return true


## Hurt's loudest 100 ms (its level on) against each fight track's loud tenth with the dip: 5 dB and more
## over it (measured by tools/audio/levels.py).
func test_hurt_5_db_over_the_fight_s_loud_part() -> bool:
	var table := SfxPlayer.LEVEL_TABLE
	check(table.CUE_PEAK.has(&"hurt"), "control: hurt measured")
	if not table.CUE_PEAK.has(&"hurt"):
		return true
	var audio := _director()
	await frames(1)
	var hurt := float(table.CUE_PEAK[&"hurt"]) + audio.files.heard_db(&"hurt")
	for id: StringName in [&"tier1_fight", &"tier2_fight", &"trio_boss", &"brigade_boss"]:
		if not table.MUSIC_LOUD.has(id):
			continue
		var loud := float(table.MUSIC_LOUD[id]) + MusicDirector.level_db(id)
		var over := hurt - (loud + MusicDirector.tuned(&"music/hurt_duck_db"))
		check(over >= 5.0, "49.P1 hurt %.1f dB over `%s`'s loud tenth with the dip" % [over, id])
		if id == &"tier1_fight":
			check(hurt - loud < 5.0, "control: without it %.1f dB (the dip makes it)" % (hurt - loud))
	return true
