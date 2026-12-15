## Task 48.2 (the author: «настроить баланс звука», «ОЧЕНЬ МНОГО однообразных звуков
## по типу щелчков», «ни разу не слышал звуков урона по ГГ»): each sound's default level
## by its class (audio/sfx_levels.gd, tools/audio/levels.py from its files' loudness;
## the lead's classes and own targets), the rooms' ambience 7 dB under, the hero's hurt
## at every blow on him - with the enemy's own sound, never dipped by a shot, its voice
## never taken by a later sound.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const BRUTE_SCENE := preload("res://enemies/brute.tscn")
const SOURCE := &"test_levels48"


func cleanup() -> void:
	Tuning.remove_modifiers(SOURCE)
	super()


func _director() -> AudioDirector:
	return add_node(AudioDirector.new()) as AudioDirector


func test_every_sound_with_files_has_its_level() -> bool:
	var levels: Dictionary = SfxPlayer.LEVEL_TABLE.LEVELS
	var ids: Array[StringName] = []
	ids.append_array(SfxPlayer.SOUNDS.keys())
	ids.append_array(SfxPlayer.MORE.SOUNDS.keys())
	ids.append_array(SfxPlayer.ENEMY.SOUNDS.keys())
	var with_files := 0
	for id in ids:
		var row := SfxPlayer.entry(id)
		if not ResourceLoader.exists("%s/%s/%s_01.wav" % [SfxPlayer.DIR, row[0], row[6]]):
			continue
		with_files += 1
		check(levels.has(id), "48.2 `%s` has files and a level (rerun tools/audio/levels.py --write)" % id)
	check(with_files > 150, "control: the sounds with files (%d)" % with_files)
	var audio := _director()
	await frames(1)
	check_near(audio.files.level(&"fist_hit"), float(levels[&"fist_hit"]), "its `sfx/<id>` knob's default the table's", 0.0001)
	return true


func test_the_classes_in_their_order() -> bool:
	var target: Dictionary = SfxPlayer.LEVEL_TABLE.TARGET
	check_near(float(target[&"hurt"]), -16.0, "48.2 a blow on the hero -16", 0.01)
	check_near(float(target[&"fist_hit"]), -19.0, "the hero's blows -19", 0.01)
	check_near(float(target[&"fist_swing"]), -25.0, "a swing, a windup -25", 0.01)
	check_near(float(target[&"step_concrete"]), -31.0, "a step -31", 0.01)
	check(float(target[&"step_concrete"]) <= float(target[&"fist_hit"]) - 10.0, "the steps 10-12 dB under the blows")
	check_near(float(target[&"spawn_mark"]), -30.0, "a mark -30", 0.01)
	# The lead's own (11 Dec).
	var own := {&"creep_windup": -27.0, &"creep_lunge": -25.0, &"charge_tick": -34.0, &"dash_appear": -34.0,
		&"hero_heal": -22.0, &"psy_threshold": -20.0, &"whistle": -16.0, &"keys_flight": -20.0, &"fire_loop": -24.0}
	for id: StringName in own:
		check_near(float(target[id]), float(own[id]), "the lead's `%s`" % id, 0.01)
	for id: StringName in [&"amb_house_hum_loop", &"amb_flats_loop", &"amb_workshops_loop"]:
		check_near(float(target[id]), -20.0, "`%s` levelled with the others" % id, 0.01)
	check_near(SfxPlayer.TUNING[&"audio/amb_calm_db"], -17.0, "the rooms 7 dB under out of a fight", 0.001)
	check_near(SfxPlayer.TUNING[&"audio/amb_fight_db"], -25.0, "and in one", 0.001)
	check_near(SfxPlayer.TUNING[&"steps/pitch"], 0.06, "a step's pitch ±6 %", 0.0001)
	return true


## The real hero hurt by a creep's, a brute's and a boss's blow: his hurt each time,
## the boss's charge its own sound too.
func test_a_blow_on_the_hero_his_hurt_with_its_own() -> bool:
	Tuning.add_modifier(SOURCE, &"player/hurt_invuln", Tuning.Op.SET, 0.0)
	var audio := _director()
	var player := add_node(PLAYER_SCENE.instantiate()) as Player
	var creep := add_node(CREEP_SCENE.instantiate()) as Node3D
	var brute := add_node(BRUTE_SCENE.instantiate()) as Node3D
	var boss := add_node(Node3D.new()) as Node3D
	creep.position = Vector3(1.0, 0.0, 0.0)
	brute.position = Vector3(-1.0, 0.0, 0.0)
	boss.position = Vector3(0.0, 0.0, 2.0)
	await frames(2)
	var files := audio.files
	var hits := [[creep, &""], [brute, &""], [boss, Boss.CHARGE_TAG]]
	for each: Array in hits:
		var hurts := files.play_count(&"hurt")
		var charge := files.play_count(&"cleaner_charge_hit")
		player.hurtbox.take_hit(HitInfo.make(5.0, HitInfo.KIND_MELEE, each[0], Vector3.ZERO, 0.0, each[1]))
		await frames(1)
		check_eq(files.play_count(&"hurt"), hurts + 1, "48.2 %s's blow: his hurt" % (each[0] as Node).name)
		if each[1] == Boss.CHARGE_TAG:
			check_eq(files.play_count(&"cleaner_charge_hit"), charge + 1, "the boss's charge: its own sound with it")
	return true


func test_hurt_never_dipped_nor_its_voice_taken() -> bool:
	var files := _director().files
	await frames(1)
	check(files.play(&"shot_wave"), "the drum's shot")
	check(files.play(&"creep_death", Vector3(2.0, 0.0, 0.0)), "control: an enemy's sound")
	var other: Dictionary = files.last_played()
	check_near(float(files.voice(other["voice"]).get(&"volume_db")), float(other["db"]) + files.tune(&"audio/drum_duck_db"), "control: it dips under the shot", 0.01)
	check(files.play(&"hurt"), "his hurt under the shot")
	var hurt: Dictionary = files.last_played()
	check_near(float(files.voice(hurt["voice"]).get(&"volume_db")), float(hurt["db"]), "48.2: his hurt never dipped", 0.01)
	# More flat sounds than flat voices after it: none takes the hurt's.
	for i in SfxPlayer.FLAT_VOICES + 3:
		files.play(&"fist_swing")
		await frames(1)
	check_eq(files.get(&"_sound_of")[hurt["voice"]], &"hurt", "its voice kept through %d later sounds" % (SfxPlayer.FLAT_VOICES + 3))
	return true
