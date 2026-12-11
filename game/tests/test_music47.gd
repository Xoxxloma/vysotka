## Rules §13.11 (task 47.8, the author: «тема и бой звучат хорошо»): the music - the
## menu's theme in the main menu fading as the game comes, the fight's coming in as
## the waves start and going after the clear, none out of a fight nor in the
## basement, 12 dB under the pause, untouched by the drum's shot, spoilt by
## psychosis as the effects are, silent at the «Музыка» slider's 0 and with no file.
## The director is stepped by hand (its own frames off): the fades in seconds.
extends TestCase


func _music() -> MusicDirector:
	var music := add_node(MusicDirector.new()) as MusicDirector
	music.set_process(false)
	return music


func _step(music: MusicDirector, seconds: float) -> void:
	music.call(&"_process", seconds)


func test_the_tracks_are_there_looped_on_the_music_bus() -> bool:
	for id: StringName in MusicDirector.TRACKS:
		var stream := load(MusicDirector.DIR % id) as AudioStreamMP3
		check(stream != null, "§13.11 `%s`: its MP3" % id)
		if stream != null:
			check(stream.loop, "`%s` looped (its import)" % id)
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
	check_near(player.volume_db, 0.0, "as made", 0.01)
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
	check_eq(music.playing(), MusicDirector.FIGHT, "§13.11 the waves: tier1_fight")
	check_near(MusicDirector.tuned(&"music/fade_in"), 1.5, "its come-in 1.5 s", 0.0001)
	check_near(music.fade_of(MusicDirector.FIGHT), 0.5, "half in at 0.75 s", 0.01)
	_step(music, 1.0)
	Events.wave_started.emit(1, 3)
	_step(music, 0.1)
	check_near(music.fade_of(MusicDirector.FIGHT), 1.0, "the next wave: on as it was", 0.001)
	Events.room_cleared.emit()
	_step(music, 1.5)
	check_eq(music.playing(), &"", "§13.11 the clear: going")
	check_near(MusicDirector.tuned(&"music/fade_out"), 3.0, "its fade 3 s", 0.0001)
	check_near(music.fade_of(MusicDirector.FIGHT), 0.5, "half out at 1.5 s", 0.01)
	_step(music, 1.6)
	check(music.player_of(MusicDirector.FIGHT) == null, "out of the fight no music")
	Events.wave_started.emit(0, 2)
	_step(music, 1.0)
	Events.tier_room_started.emit({})
	_step(music, 0.1)
	check_eq(music.playing(), &"", "the next room before its waves: going too")
	return true


func test_the_basement_and_out_of_a_fight_silent() -> bool:
	var basement := RoomLayout.new()
	basement.id = Basement.ID
	var hall := RoomLayout.new()
	hall.id = &"pillar_hall_v2"
	check_eq(MusicDirector.track_for(false, true, hall), MusicDirector.FIGHT, "control: a tier's fight")
	check_eq(MusicDirector.track_for(false, true, basement), &"", "§13.11 the basement: none")
	check_eq(MusicDirector.track_for(false, false, hall), &"", "out of a fight: none (the place's ambience)")
	check_eq(MusicDirector.track_for(true, true, hall), MusicDirector.MENU, "the menu's over all")
	return true


func test_the_pause_dips_it_12_db_and_the_drum_s_shot_never() -> bool:
	var audio := add_node(AudioDirector.new()) as AudioDirector
	var music := _music()
	var pause := add_node(PauseOverlay.new()) as PauseOverlay
	pause.leaves = false
	await frames(1)
	Events.wave_started.emit(0, 3)
	_step(music, 2.0)
	var player := music.player_of(MusicDirector.FIGHT)
	check_near(player.volume_db, 0.0, "control: full", 0.01)
	pause.set_paused(true)
	_step(music, 0.1)
	check_near(MusicDirector.tuned(&"music/pause_db"), -12.0, "§13.11 the pause: -12 dB", 0.0001)
	check_near(player.volume_db, -12.0, "under the pause", 0.01)
	check_eq(music.playing(), MusicDirector.FIGHT, "still on")
	pause.set_paused(false)
	_step(music, 0.1)
	check_near(player.volume_db, 0.0, "back", 0.01)
	check(audio.files.play(&"shot_wave"), "the drum's shot")
	check(audio.files.is_ducking(), "control: the effects dip under it")
	_step(music, 0.05)
	check_near(player.volume_db, 0.0, "§13.11 the music not", 0.01)
	return true


func test_psychosis_spoils_it_and_the_slider_silences_it() -> bool:
	AudioBuses.ensure()
	var bus := AudioServer.get_bus_index(AudioBuses.MUSIC)
	AudioBuses.apply_psychosis(100.0, true, 0.0)
	var on: Array[bool] = []
	for index in 3:
		on.append(AudioServer.get_bus_effect_count(bus) >= 3 and AudioServer.is_bus_effect_enabled(bus, index))
	check_eq(on, [true, true, true] as Array[bool], "§13.11 psychosis spoils the music by the effects' own")
	AudioBuses.apply_psychosis(0.0, false, 0.0)
	check(not AudioServer.is_bus_effect_enabled(bus, AudioBuses.FX_REVERB), "and lets it go")
	Settings.set_volume(AudioBuses.MUSIC, 0)
	check(AudioServer.is_bus_mute(bus), "§13.11 the «Музыка» slider at 0: silence")
	Settings.reset_all()
	check(not AudioServer.is_bus_mute(bus), "the defaults back")
	return true


func test_a_track_with_no_file_is_silent_not_an_error() -> bool:
	var music := _music()
	await frames(1)
	music.call(&"_want", &"tier2_fight", true)
	check(music.player_of(&"tier2_fight") == null, "§13.11 no file: nothing, no ERROR")
	return true
