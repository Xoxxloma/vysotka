## Task 49.P1 (the author: «музыку нужно чуть громче, эффекты боя чуть тише; сейчас я
## музыку не слышу вообще, а она задаёт ритм боя»; the lead's numbers): the fight's music
## at -18 LUFS (the menu's, -23 before); the fight's sounds - blows, deaths, the drum,
## windups, telegraphs, steps, the fight's loops (tools/audio/levels.py's classes) -
## `audio/fight_db` -2 dB under their level; the hero's hurt not (over the music); the
## interface, the shelter's, the ambience and the menu as they were.
extends TestCase

const SOURCE := &"test_fight_mix49"
## The fight's (each class the lead named) and the others'.
const FIGHT: Array[StringName] = [&"fist_hit", &"creep_death", &"shot_wave", &"q_spin", &"fist_swing", &"spawn_mark", &"step_concrete", &"fire_loop", &"brute_step"]
const CALM: Array[StringName] = [&"menu_ok", &"card_hover", &"module_pick", &"rest_sigh", &"hero_heal", &"room_clear", &"lift_hum", &"amb_shelter_loop"]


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


func test_a_fight_s_sound_2_db_under_its_level_hurt_and_the_interface_at_theirs() -> bool:
	check_near(SfxPlayer.TUNING[&"audio/fight_db"], -2.0, "49.P1 audio/fight_db -2 dB", 0.0001)
	var audio := _director()
	await frames(1)
	var files := audio.files
	# No variant's spread: the level as it plays.
	Tuning.add_modifier(SOURCE, &"audio/variant_db", Tuning.Op.SET, 0.0)
	for id: StringName in [&"fist_hit", &"step_concrete", &"q_spin"]:
		var db: float = await _played_db(files, id)
		check(not is_nan(db), "control: `%s` played" % id)
		if not is_nan(db):
			check_near(db, linear_to_db(files.level(id)) - 2.0, "49.P1 `%s` 2 dB under its level" % id, 0.01)
	var hurt: float = await _played_db(files, &"hurt")
	check(not is_nan(hurt), "control: hurt played")
	if not is_nan(hurt):
		check_near(hurt, linear_to_db(files.level(&"hurt")), "49.P1 hurt at its level: over the music", 0.01)
	for id: StringName in [&"menu_ok", &"module_pick"]:
		var db: float = await _played_db(files, id)
		if not is_nan(db):
			check_near(db, linear_to_db(files.level(id)), "`%s` at its level, as it was" % id, 0.01)
	# The knob moves it (F1).
	Tuning.add_modifier(SOURCE, &"audio/fight_db", Tuning.Op.SET, -5.0)
	var moved: float = await _played_db(files, &"fist_hit")
	if not is_nan(moved):
		check_near(moved, linear_to_db(files.level(&"fist_hit")) - 5.0, "audio/fight_db -5: 5 dB under", 0.01)
	return true


func test_a_fight_s_loop_2_db_under_too() -> bool:
	var audio := _director()
	await frames(1)
	var files := audio.files
	var owner := add_node(Node3D.new()) as Node3D
	var id := &"fire_loop"
	check(files.start_loop(id, owner), "control: a fire's loop on its owner")
	var player := owner.get_node_or_null(NodePath("Loop_%s" % id)) as AudioStreamPlayer3D
	check(player != null, "control: its player")
	if player != null:
		check_near(player.volume_db, linear_to_db(files.level(id)) - 2.0, "49.P1 the fight's loop 2 dB under its level", 0.01)
	files.stop_loop(id, owner)
	return true


func test_the_fight_s_music_at_the_menu_s_loudness() -> bool:
	check_near(MusicDirector.tuned(&"music/fight_lufs"), -18.0, "49.P1 the fight's music -18 LUFS (-23 before)", 0.0001)
	check_near(MusicDirector.tuned(&"music/fight_lufs"), MusicDirector.tuned(&"music/menu_lufs"), "the menu's", 0.0001)
	check_near(MusicDirector.tuned(&"music/shelter_lufs"), -27.0, "the shelter's as it was", 0.0001)
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	for id: StringName in [MusicDirector.FIGHT, MusicDirector.FIGHT_2, MusicDirector.TRIO, MusicDirector.BRIGADE]:
		if own.has(id):
			check_near(float(own[id]) + MusicDirector.level_db(id), -18.0, "`%s` at -18" % id, 0.01)
	# Hurt (-16, its class's, not under the fight's -2) stays over the fight's -18.
	var target: Dictionary = SfxPlayer.LEVEL_TABLE.TARGET
	check(float(target[&"hurt"]) > MusicDirector.tuned(&"music/fight_lufs"), "hurt's -16 over the music's -18")
	return true
