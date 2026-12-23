## Rules §13.11: the menu's theme, the fight's music in and out with the waves (tier 2's, a boss's),
## the shelter's calm, 12 dB under the pause, spoilt by psychosis, silent at «Музыка» 0 or no file.
## The director is stepped by hand (its own frames off): the fades in seconds.
extends TestCase

const Contracts := preload("res://tests/stubs/contracts.gd")


func _music() -> MusicDirector:
	var music := add_node(MusicDirector.new()) as MusicDirector
	music.set_process(false)
	return music


func _step(music: MusicDirector, seconds: float) -> void:
	music.call(&"_process", seconds)


## The director's own tracks, the tiers' first fight tracks and the bosses' own (MusicDirector.all_tracks but the
## variants).
static func _named() -> Array[StringName]:
	var out: Array[StringName] = MusicDirector.TRACKS.duplicate()
	out.append_array([&"tier1_fight", &"tier2_fight", &"tier3_fight", &"trio_boss", &"brigade_boss", &"kadrovik_boss"] as Array[StringName])
	return out


func test_the_tracks_are_there_looped_on_the_music_bus() -> bool:
	var made: Array[StringName] = [MusicDirector.MENU, MusicDirector.SHELTER, &"tier1_fight", &"tier2_fight"]
	for id: StringName in _named():
		check(MusicDirector.is_there(id) or not made.has(id), "§13.11 `%s`: its MP3 (the author's pick)" % id)
		var stream := load(MusicDirector.DIR % id) as AudioStreamMP3 if MusicDirector.is_there(id) else null
		if stream != null:
			# A comic's own is cut to its panels, once (test_intro_music49).
			var once := MusicDirector.COMIC_TRACKS.values().has(id)
			check(stream.loop != once, "`%s` %s (its import)" % [id, "once" if once else "looped"])
			check(stream.get_length() > 60.0, "`%s` its 75 s (%.0f)" % [id, stream.get_length()])
	return true


func test_the_menu_plays_its_theme_and_it_fades_as_the_game_comes() -> bool:
	var music := _music()
	await frames(1)
	_step(music, 0.1)
	check_eq(music.playing(), &"", "control: no menu, no fight - silence")
	var menu := add_node(MainMenu.new())
	_step(music, 0.75)
	check_eq(music.playing(), MusicDirector.MENU, "§13.11 the main menu: menu_theme")
	var player := music.player_of(MusicDirector.MENU)
	check(player != null and player.bus == AudioBuses.MUSIC, "on the Music bus")
	check_near(music.fade_of(MusicDirector.MENU), 0.75 / MusicDirector.tuned(&"music/fade_in"), "coming in", 0.01)
	_step(music, 1.0)
	check_near(music.fade_of(MusicDirector.MENU), 1.0, "full", 0.001)
	check_near(player.volume_db, MusicDirector.level_db(MusicDirector.MENU), "at its level (48.2)", 0.01)
	menu.queue_free()
	await frames(1)
	_step(music, 0.75)
	check_eq(music.playing(), &"", "the game: the theme going")
	check_near(music.fade_of(MusicDirector.MENU), 1.0 - 0.75 / MusicDirector.MENU_OUT_SEC, "§13.11 out over 1.5 s", 0.01)
	_step(music, 0.8)
	check(music.player_of(MusicDirector.MENU) == null, "gone")
	return true


func test_a_fight_comes_in_with_its_waves_and_goes_after_the_clear() -> bool:
	var music := _music()
	await frames(1)
	Events.wave_started.emit(0, 3)
	_step(music, 0.75)
	check_eq(music.playing(), &"tier1_fight", "§13.11 the waves: tier1_fight")
	check_near(MusicDirector.tuned(&"music/fade_in"), 1.5, "its come-in 1.5 s", 0.0001)
	check_near(music.fade_of(&"tier1_fight"), 0.5, "half in at 0.75 s", 0.01)
	_step(music, 1.0)
	Events.wave_started.emit(1, 3)
	_step(music, 0.1)
	check_near(music.fade_of(&"tier1_fight"), 1.0, "the next wave: on as it was", 0.001)
	Events.room_cleared.emit()
	_step(music, 1.5)
	check_eq(music.playing(), &"", "§13.11 the clear: going")
	check_near(MusicDirector.tuned(&"music/fade_out"), 3.0, "its fade 3 s", 0.0001)
	check_near(music.fade_of(&"tier1_fight"), 0.5, "half out at 1.5 s", 0.01)
	_step(music, 1.6)
	check(music.player_of(&"tier1_fight") == null, "out of the fight no music")
	Events.wave_started.emit(0, 2)
	_step(music, 1.0)
	Events.tier_room_started.emit(Contracts.room({}))
	_step(music, 0.1)
	check_eq(music.playing(), &"", "the next room before its waves: going too")
	return true


func test_the_track_by_the_place() -> bool:
	var basement := RoomLayout.new()
	basement.id = Basement.ID
	var hall := RoomLayout.new()
	hall.id = &"pillar_hall_v2"
	var tier_1 := Contracts.room({"level": 1, "type": Tiers.FIGHT, "layout": hall.id})
	var tier_2 := Contracts.room({"level": 2, "type": Tiers.FIGHT, "layout": &"t2_foundry"})
	check_eq(MusicDirector.track_for(false, true, hall, tier_1), &"tier1_fight", "§13.11 tier 1's fight")
	check_eq(MusicDirector.track_for(false, true, hall, tier_2), &"tier2_fight", "tier 2's its own")
	check_eq(MusicDirector.track_for(false, false, hall, tier_1), &"", "out of a fight: none (the place's ambience)")
	check_eq(MusicDirector.track_for(false, false, basement, Contracts.room({})), MusicDirector.SHELTER, "the basement: the shelter's calm")
	check_eq(MusicDirector.track_for(false, false, hall, Contracts.room({"level": 1, "type": Tiers.EVENT})), MusicDirector.SHELTER, "a neighbour's room the same")
	check_eq(MusicDirector.track_for(true, true, hall, tier_1), MusicDirector.MENU, "the menu's over all")
	# The bosses' own (as their rooms tell them) once their files come; till then their tier's.
	var trio := Contracts.room({"level": 1, "type": Tiers.BOSS, "layout": &"boss_hall", "boss_track": TierDef.boss_def(TierDef.TRIO).track})
	var brigade := Contracts.room({"level": 2, "type": Tiers.BOSS, "layout": AssemblyHall.ID, "boss_track": TierDef.boss_def(TierDef.BRIGADE).track})
	var stand_in := Contracts.room({"level": 2, "type": Tiers.BOSS, "layout": RoomTemplates.TIER2_BOSS})
	check_eq(MusicDirector.track_for(false, true, hall, trio), &"trio_boss" if MusicDirector.is_there(&"trio_boss") else &"tier1_fight", "the Triple-Faced")
	check_eq(MusicDirector.track_for(false, true, hall, brigade), &"brigade_boss" if MusicDirector.is_there(&"brigade_boss") else &"tier2_fight", "the Brigade")
	check_eq(MusicDirector.track_for(false, true, hall, stand_in), &"tier2_fight", "tier 2's stand-in: the tier's")
	return true


func test_the_shelter_quiet_in_a_neighbour_s_room() -> bool:
	var music := _music()
	await frames(1)
	Events.tier_room_started.emit(Contracts.room({"level": 1, "type": Tiers.EVENT}))
	_step(music, 2.0)
	check_eq(music.playing(), MusicDirector.SHELTER, "§13.11 a neighbour's room: the shelter's calm")
	check_near(music.player_of(MusicDirector.SHELTER).volume_db, MusicDirector.level_db(MusicDirector.SHELTER), "at its level (48.2)", 0.01)
	Events.wave_started.emit(0, 1)
	_step(music, 0.1)
	check_eq(music.playing(), &"tier1_fight", "a fight there: the fight's")
	return true


func test_the_pause_dips_it_12_db_and_the_drum_s_shot_never() -> bool:
	var audio := add_node(AudioDirector.new()) as AudioDirector
	var music := _music()
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.leaves = false
	await frames(1)
	Events.wave_started.emit(0, 3)
	_step(music, 2.0)
	var player := music.player_of(&"tier1_fight")
	var full := MusicDirector.level_db(&"tier1_fight")
	check_near(player.volume_db, full, "control: full", 0.01)
	pause.set_paused(true)
	_step(music, 0.1)
	check_near(MusicDirector.tuned(&"music/pause_db"), -12.0, "§13.11 the pause: -12 dB", 0.0001)
	check_near(player.volume_db, full - 12.0, "under the pause", 0.01)
	check_eq(music.playing(), &"tier1_fight", "still on")
	pause.set_paused(false)
	_step(music, 0.1)
	check_near(player.volume_db, full, "back", 0.01)
	check(audio.files.play(&"shot_wave"), "the drum's shot")
	check(audio.files.is_ducking(), "control: the effects dip under it")
	_step(music, 0.05)
	check_near(player.volume_db, full, "§13.11 the music not", 0.01)
	return true


func test_psychosis_spoils_it_and_the_slider_silences_it() -> bool:
	AudioBuses.ensure()
	var bus := AudioServer.get_bus_index(AudioBuses.MUSIC)
	AudioDirector.apply_psychosis(100.0, true, 0.0)
	var on: Array[bool] = []
	for index in 3:
		on.append(AudioServer.get_bus_effect_count(bus) >= 3 and AudioServer.is_bus_effect_enabled(bus, index))
	check_eq(on, [true, true, true] as Array[bool], "§13.11 psychosis spoils the music by the effects' own")
	AudioDirector.apply_psychosis(0.0, false, 0.0)
	check(not AudioServer.is_bus_effect_enabled(bus, AudioBuses.FX_REVERB), "and lets it go")
	Settings.set_volume(AudioBuses.MUSIC, 0)
	check(AudioServer.is_bus_mute(bus), "§13.11 the «Музыка» slider at 0: silence")
	Settings.reset_all()
	check(not AudioServer.is_bus_mute(bus), "the defaults back")
	return true


func test_a_track_with_no_file_is_silent_not_an_error() -> bool:
	var music := _music()
	await frames(1)
	music.call(&"_want", &"no_such_track", true)
	check(music.player_of(&"no_such_track") == null, "§13.11 no file: nothing, no ERROR")
	return true


## Each track at its kind's loudness from its own - a fight's -18, the shelter's -27, the menu's
## -18 (integrated LUFS) - under the blows' -19; the prologue's as the menu's.
func test_each_track_at_its_kind_s_loudness() -> bool:
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	check_near(MusicDirector.tuned(&"music/fight_lufs"), -18.0, "49.P1 a fight's -18 (-23 before: the author never heard it)", 0.0001)
	check_near(MusicDirector.tuned(&"music/shelter_lufs"), -27.0, "the shelter's -27", 0.0001)
	check_near(MusicDirector.tuned(&"music/menu_lufs"), -18.0, "the menu's -18", 0.0001)
	check_near(MusicDirector.tuned(&"music/intro_lufs"), -18.0, "49 the prologue's -18, the menu's", 0.0001)
	for id: StringName in _named():
		if not MusicDirector.is_there(id):
			continue
		check(own.has(id), "`%s` measured (tools/audio/levels.py --write)" % id)
		var kind := -18.0
		if id == MusicDirector.MENU or id == MusicDirector.INTRO:
			kind = -18.0
		elif id == MusicDirector.SHELTER:
			kind = -27.0
		check_near(float(own.get(id, 0.0)) + MusicDirector.level_db(id), kind, "`%s` brought to its kind's" % id, 0.01)
	check(float(own[&"tier1_fight"]) > -20.0, "control: the fight's own louder than that (%.1f)" % float(own[&"tier1_fight"]))
	return true
