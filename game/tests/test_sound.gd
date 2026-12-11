## The recorded sounds of task 11 (rules §13): the files in the game are the
## assets' (SOURCES.csv), the buses and psychosis on them, the variants, the
## limits, the dip under a drum's shot, the position of the enemies' sounds,
## the events of §13.8, the cursed chamber's loop and the synth off. Headless
## (the Dummy driver) the players keep their books instead of sounding.
extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const CREEP_SCENE := preload("res://enemies/creep.tscn")
const SOURCE := &"test_sound"


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	Tuning.set_value(&"drum/preset", 1.0)
	DrumController.numbers_of = -99


func _director() -> AudioDirector:
	var audio := AudioDirector.new()
	add_node(audio)
	return audio


## Rules §13.1 (47.7, the lead): the generated sounds live in game/audio alone (their
## record assets/audio/SOURCES_47*.csv); a sound's variants whatever of <id>_01 to _06
## lie there - the author's replacements came in other numbers.
func test_the_files_in_the_game_are_the_assets() -> bool:
	for id: StringName in SfxPlayer.SOUNDS:
		var paths := SfxPlayer.paths_of(id)
		check_eq(paths.size(), SfxPlayer.VARIANTS_MAX, "`%s`: _01 to _%02d looked for" % [id, SfxPlayer.VARIANTS_MAX])
		var lying := 0
		var gap := false
		for path in paths:
			if ResourceLoader.exists(path):
				lying += 1
				gap = gap or lying < paths.find(path) + 1
		check(lying > 0, "§13.1 `%s`: a file of it in the game" % id)
		check(not gap, "`%s`: its files from _01 on, none missing between" % id)
	# §8г.14 (task 12): the click of the dash's end came to the 17; §8яб.8 (task 23)
	# the chambers' own shots, 9 more; §8ял.2 (task 31.1) the welder's sizzle;
	# §8ян.11 (task 33.12a) the kamikaze's blast; task 35.6 the bottle.
	check_eq(SfxPlayer.SOUNDS.size(), 18 + 9 + 1 + 1 + 1, "§13.8 the 18 sounds of priority 1, task 23's 9, task 31's sizzle, task 33's blast and task 35's bottle")
	return true


func test_the_buses_and_psychosis_on_them() -> bool:
	AudioBuses.ensure()
	for pair: Array in AudioBuses.LAYOUT:
		var index := AudioServer.get_bus_index(pair[0])
		check(index != -1, "§13.2 the bus %s" % pair[0])
		check_eq(AudioServer.get_bus_send(index), pair[1], "%s -> %s" % pair)
	AudioBuses.apply_psychosis(30.0, false, 0.0)
	check_eq(AudioBuses.psychosis_effects(), [false, false, false] as Array[bool], "§13.6 below 40: nothing")
	AudioBuses.apply_psychosis(50.0, false, 0.0)
	check_eq(AudioBuses.psychosis_effects(), [true, false, false] as Array[bool], "40+: the reverb")
	var reverb := AudioServer.get_bus_effect(AudioServer.get_bus_index(AudioBuses.SFX), AudioBuses.FX_REVERB) as AudioEffectReverb
	var room := reverb.room_size
	AudioBuses.apply_psychosis(50.0, false, AudioBuses.REVERB_FLOAT_SEC * 0.25)
	check(absf(reverb.room_size - room) > 0.05, "§13.6 its time floats: %.2f -> %.2f" % [room, reverb.room_size])
	AudioBuses.apply_psychosis(80.0, false, 0.0)
	check_eq(AudioBuses.psychosis_effects(), [true, true, false] as Array[bool], "70+: the doubling and the detune too")
	AudioBuses.apply_psychosis(100.0, true, 0.0)
	check_eq(AudioBuses.psychosis_effects(), [true, true, true] as Array[bool], "the breakdown: the low-pass too")
	AudioBuses.apply_psychosis(0.0, false, 0.0)
	return true


func test_variants_never_twice_running_and_spread() -> bool:
	var files := _director().files
	# The sound of the most variants (the author's replacements come in other numbers).
	var id := &"fist_hit"
	for each: StringName in SfxPlayer.SOUNDS:
		if files.streams_of(each).size() > files.streams_of(id).size():
			id = each
	var count := files.streams_of(id).size()
	check(count >= 2, "control: a sound of several variants (`%s`, %d)" % [id, count])
	var last := -1
	var pitches: Array[float] = []
	var dbs: Array[float] = []
	var seen := {}
	for i in 60:
		check(files.play(id), "played")
		var played := files.last_played()
		check(int(played["variant"]) != last, "§13.3 never the same twice running")
		last = int(played["variant"])
		seen[last] = true
		pitches.append(float(played["pitch"]))
		dbs.append(float(played["db"]))
		await frames(30)
	check_eq(seen.size(), count, "all its %d variants heard" % count)
	check(pitches.min() >= 0.95 - 0.0001 and pitches.max() <= 1.05 + 0.0001 and pitches.max() - pitches.min() > 0.03, "§13.3 pitch within ±5 %%: %.3f-%.3f" % [pitches.min(), pitches.max()])
	# Its own as it plays: its level and, a fight's sound, audio/fight_db (49.P1).
	var own := files.heard_db(id)
	check(dbs.min() >= own - 1.5 - 0.0001 and dbs.max() <= own + 1.5 + 0.0001 and dbs.max() - dbs.min() > 1.0, "§13.3 loudness within ±1.5 dB")
	return true


func test_the_limits() -> bool:
	var files := _director().files
	var started := 0
	for i in 6:
		if files.play(&"creep_death", Vector3(float(i), 0.0, 0.0)):
			started += 1
	check_eq(started, 4, "§13.4 creeps' deaths: 4 at once")
	started = 0
	for i in 4:
		if files.play(&"fist_hit"):
			started += 1
		await frames(1)
	check_eq(files.playing(&"fist_hit"), 3, "§13.4 fists' hits: 3 at once")
	started = 0
	for i in 3:
		if files.play(&"shooter_burst", Vector3(float(i), 0.0, 3.0)):
			started += 1
	check_eq(started, 2, "§13.4 shooters' bursts: 2 at once")
	return true


func test_the_drum_s_shot_dips_the_others() -> bool:
	var files := _director().files
	check(files.play(&"creep_death", Vector3(2.0, 0.0, 0.0)), "an enemy's sound")
	var enemy_voice: int = files.last_played()["voice"]
	var own: float = files.last_played()["db"]
	check(files.play(&"shot_wave"), "the shot")
	var shot_voice: int = files.last_played()["voice"]
	check(files.is_ducking(), "§13.5 the others dip")
	check_near(float(files.voice(enemy_voice).get(&"volume_db")), own + files.tune(&"audio/drum_duck_db"), "dipped by audio/drum_duck_db", 0.01)
	check_near(float(files.voice(shot_voice).get(&"volume_db")), float(files.last_played()["db"]), "the shot itself not", 0.01)
	check_near(files.tune(&"audio/drum_duck_sec"), 0.15, "§13.5 for 0.15 s", 0.0001)
	await frames(15)
	check(not files.is_ducking(), "0.15 s on: back")
	check_near(float(files.voice(enemy_voice).get(&"volume_db")), own, "the enemy's sound as it was", 0.01)
	return true


func test_enemies_sound_where_they_are_heard_by_the_hero() -> bool:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.global_position = Vector3(3.0, 0.0, 4.0)
	var audio := _director()
	await frames(2)
	var at := Vector3(-6.0, 0.0, 1.0)
	check(audio.files.play(&"spawn_mark", at), "a mark")
	var played := audio.files.last_played()
	check(played["positional"], "§13.7 an enemy's sound is positional")
	var voice := audio.files.voice(played["voice"]) as AudioStreamPlayer3D
	check(voice != null and voice.global_position.is_equal_approx(at), "where it is")
	check(audio.files.listener().global_position.is_equal_approx(player.global_position), "§13.7 heard from the hero")
	check(audio.files.play(&"fist_hit"), "the hero's own")
	check(not audio.files.last_played()["positional"], "flat")
	return true


func test_the_events_of_13_8() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	var audio := _director()
	await frames(2)
	var files := audio.files
	var expect := {}
	var fire := func(id: StringName, emit: Callable) -> void:
		emit.call()
		expect[id] = int(expect.get(id, 0)) + 1
		await frames(1)
		check_eq(files.play_count(id), expect[id], "§13.8 `%s` on its event" % id)
	await fire.call(&"fist_swing", func() -> void: Events.player_swung.emit())
	await fire.call(&"fist_swing", func() -> void: Events.player_dash_struck.emit(1))
	await fire.call(&"dash", func() -> void: Events.player_dashed.emit())
	await fire.call(&"dash_appear", func() -> void: Events.player_dash_ended.emit())
	await fire.call(&"hurt", func() -> void: Events.player_hit.emit(HitInfo.make(5.0, HitInfo.KIND_MELEE)))
	await fire.call(&"drum_ready", func() -> void: Events.drum_ready.emit())
	# Rules §8яб.8 (task 23): each chamber's own shot in the loop, «Импульс» the wave's.
	await fire.call(&"bolt_shot", func() -> void: Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": &"chain"}))
	await fire.call(&"shot_wave", func() -> void: Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": &"wave"}))
	for pair: Array in [[&"lunge", &"lunge_shot"], [&"stun", &"jam_shot"], [&"casing", &"casing_shot"], [&"arson", &"canister_shot"], [&"ram_drive", &"ram_shot"], [&"coupling", &"coupling_shot"]]:
		await fire.call(pair[1], func() -> void: Events.drum_fired.emit({"outcome": Drum.OUT_MODULE, "module": pair[0]}))
	# «Синтез»'s: test_more_sfx47 (task 47.7, its pull as its core lands).
	check_eq(audio.shot_sound(&"kinetic"), &"shot_wave", "a passive's (never fired) the wave's")
	await fire.call(&"misfire", func() -> void: Events.drum_fired.emit({"outcome": Drum.OUT_MISFIRE, "module": &"kinetic", "misfire_reason": Drum.REASON_PASSIVE}))
	await fire.call(&"cursed_shot", func() -> void: Events.drum_fired.emit({"outcome": Drum.OUT_GLITCH, "module": ModuleDb.NONE}))
	await fire.call(&"q_spin", func() -> void: Events.drum_fired.emit({"outcome": Drum.OUT_STEP, "module": ModuleDb.NONE}))
	await fire.call(&"charge_tick", func() -> void: rig.drum.charged.emit(0.4))
	var creep := CREEP_SCENE.instantiate() as Enemy
	creep.setup(null, null)
	creep.position = Vector3(4.0, 0.0, 0.0)
	add_node(creep)
	await frames(1)
	await fire.call(&"fist_hit", func() -> void: Events.enemy_hit.emit(creep, HitInfo.make(10.0, HitInfo.KIND_MELEE, player)))
	await fire.call(&"spawn_mark", func() -> void: Events.enemy_spawning.emit(creep, 0.7))
	await fire.call(&"shooter_burst", func() -> void: Events.shooter_burst.emit(creep))
	await fire.call(&"creep_death", func() -> void: Events.enemy_died.emit(creep, HitInfo.make(10.0, HitInfo.KIND_MELEE, player)))
	await fire.call(&"brute_armor_break", func() -> void: Events.guard_broken.emit(creep, Guards.ARMOR, &"shot"))
	var strike := player.get_node_or_null(^"WeaponMount/Strike") as Strike
	check(strike != null, "the hero's strike")
	if strike != null:
		await fire.call(&"strike_uncharged", func() -> void: strike.struck.emit(1, 0, false, false))
		var hits := files.play_count(&"fist_hit")
		strike.struck.emit(1, 0, true, false)
		await frames(1)
		check_eq(files.play_count(&"fist_hit"), hits + 1, "§13.8 charged: the fist's hit (and the shot's own)")
		strike.struck.emit(0, 0, true, true)
		await frames(1)
		check_eq(files.play_count(&"fist_hit"), hits + 1, "a module that carries the hero: its own")
		var by_strike := files.play_count(&"fist_hit")
		Events.enemy_hit.emit(creep, HitInfo.make(20.0, HitInfo.KIND_MELEE, player, Vector3.FORWARD, 16.0, Strike.TAG))
		await frames(1)
		check_eq(files.play_count(&"fist_hit"), by_strike, "the strike's hit is the strike's sound, not twice")
	# A brute whose armour holds rings the steel, not the fist.
	var brute := (load("res://enemies/brute.tscn") as PackedScene).instantiate() as Enemy
	brute.setup(null, null)
	brute.position = Vector3(-4.0, 0.0, 0.0)
	add_node(brute)
	await frames(2)
	var armour := brute.guard_of(BruteArmor) as BruteArmor
	check(armour != null and armour.is_intact(), "control: the loop's brute is armoured")
	var fists := files.play_count(&"fist_hit")
	Events.enemy_hit.emit(brute, HitInfo.make(2.5, HitInfo.KIND_MELEE, player))
	await frames(1)
	check_eq(files.play_count(&"brute_armor_hit"), 1, "§13.8 a fist on the armoured brute: the steel")
	check_eq(files.play_count(&"fist_hit"), fists, "not the fist's hit")
	return true


func test_the_cursed_loop_while_it_is_under_the_hammer() -> bool:
	Tuning.set_value(&"drum/enabled", 1.0)
	Tuning.set_value(&"drum/preset", 7.0)
	DrumController.numbers_of = -99
	Tuning.add_modifier(SOURCE, &"run/rewards", Tuning.Op.SET, 1.0)
	Tuning.add_modifier(SOURCE, &"drum/cursed_unseal", Tuning.Op.SET, 2.0)
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	var holder := Node.new()
	add_node(holder)
	var rig := Stage.add_drum(holder, player)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	rig.drum.setup(rng)
	rig.drum.combat_active = true
	var audio := _director()
	await frames(2)
	check(not audio.files.is_loop_on(), "sealed: no loop")
	rig.drum.install(1, &"stun")
	rig.drum.drum.hammer = rig.drum.drum.black_chamber()
	await frames(2)
	check(audio.files.is_loop_on(), "§13.8 the cursed one under the hammer: its quiet loop")
	rig.drum.strike_shot()
	await frames(2)
	check(not audio.files.is_loop_on(), "gone at the shot (the drum turned on)")
	rig.drum.drum.hammer = rig.drum.drum.black_chamber()
	await frames(2)
	check(audio.files.is_loop_on(), "on again")
	rig.drum.combat_active = false
	await frames(2)
	check(not audio.files.is_loop_on(), "no fight: quiet")
	return true


func test_the_synth_is_off_by_default() -> bool:
	check_near(AudioDirector.TUNING_DEFAULTS[&"audio/synth"], 0.0, "§13.9 audio/synth 0", 0.0001)
	var audio := _director()
	check(not audio.synth_on(), "off")
	check(audio.play(&"melee_hit"), "an event with no file: counted")
	var booked: Array = audio.get(&"_booked")
	check(booked.has(true), "kept in the books, not heard")
	for child in audio.get_children():
		check(not (child as AudioStreamPlayer).playing, "no synth voice sounds")
	return true
