extends TestCase


func _audio() -> AudioDirector:
	Tuning.remove_modifiers(&"test")
	var audio := AudioDirector.new()
	add_node(audio)
	return audio


func _hit(kind: StringName) -> HitInfo:
	return HitInfo.make(1.0, kind)


func test_tuning_keys_are_registered_on_ready() -> bool:
	_audio()
	for key: StringName in AudioDirector.TUNING_DEFAULTS:
		check(Tuning.has_key(key), "`%s` is registered in _ready" % key)
	for sound in SfxSynth.SOUNDS:
		check(AudioDirector.TUNING_DEFAULTS.has(StringName("audio/%s" % sound)), "`%s` has a volume key" % sound)
	return true


func test_every_sound_is_synthesized() -> bool:
	var audio := _audio()
	for sound in SfxSynth.SOUNDS:
		var samples := SfxSynth.render(sound)
		var duration := SfxSynth.duration_of(samples)
		check(duration >= 0.05 and duration <= 1.0, "`%s` is a short effect (%.2f s)" % [sound, duration])
		var peak := SfxSynth.peak_of(samples)
		check(peak > 0.5, "`%s` is not silent (peak %.2f)" % [sound, peak])
		check(peak <= 0.86, "`%s` leaves headroom (peak %.2f)" % [sound, peak])
		check(absf(samples[samples.size() - 1]) < 0.05, "`%s` ends near zero, without a click" % sound)
		var stream := audio.get_stream(sound)
		check(stream != null, "`%s` has a stream" % sound)
		if stream != null:
			check_eq(stream.data.size(), samples.size() * 2, "`%s` stream holds 16-bit mono samples" % sound)
			check_eq(stream.mix_rate, SfxSynth.MIX_RATE, "`%s` mix rate" % sound)
	check_eq(SfxSynth.render(&"no_such_sound").size(), 0, "an unknown sound renders nothing")
	check_eq(str(SfxSynth.render(&"shot")), str(SfxSynth.render(&"shot")), "rendering is deterministic")
	return true


func test_events_play_their_sounds() -> bool:
	var audio := _audio()
	var enemy := Node3D.new()
	add_node(enemy)
	Events.player_swung.emit()
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	Events.player_dry_fired.emit()
	Events.player_dashed.emit()
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_MELEE))
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_BULLET))
	Events.enemy_died.emit(enemy, _hit(HitInfo.KIND_MELEE))
	Events.player_hit.emit(_hit(HitInfo.KIND_CONTACT))
	Events.player_died.emit(_hit(HitInfo.KIND_CONTACT))
	Events.room_cleared.emit()
	for sound: StringName in [
		&"swing", &"shot", &"dry", &"dash", &"melee_hit", &"bullet_hit",
		&"enemy_death", &"player_hit", &"player_death", &"room_cleared",
	]:
		check_eq(audio.play_count(sound), 1, "`%s` played once for its event" % sound)
	check_eq(audio.play_count(&"implant"), 0, "the implant sound waits for the director")

	await frames(1)
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_DASH))
	check_eq(audio.play_count(&"melee_hit"), 2, "a dash hit sounds like a melee hit")
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_AREA))
	check_eq(audio.play_count(&"melee_hit"), 2, "other hit kinds are silent")
	return true


func test_implant_sound_comes_from_the_director() -> bool:
	var audio := _audio()
	var director := RunDirector.new()
	add_node(director)
	audio.bind(director)
	director.implant_taken.emit(ImplantDb.all()[0])
	check_eq(audio.play_count(&"implant"), 1, "taking an implant plays its sound")
	return true


func test_same_sound_is_not_stacked_in_one_frame() -> bool:
	var audio := _audio()
	check(audio.play(&"melee_hit"), "the first play starts")
	check(not audio.play(&"melee_hit"), "the same sound in the same frame is skipped")
	check(audio.play(&"shot"), "a different sound in the same frame is fine")
	check_eq(audio.play_count(&"melee_hit"), 1, "counted once")
	await frames(1)
	check(audio.play(&"melee_hit"), "the next frame plays it again")
	check(not audio.play(&"no_such_sound"), "an unknown sound does not play")
	return true


func test_voices_are_limited() -> bool:
	var audio := _audio()
	check_eq(audio.get_child_count(), AudioDirector.MAX_VOICES, "a fixed pool of players")
	check(SfxSynth.SOUNDS.size() > AudioDirector.MAX_VOICES, "there are more sounds than voices for this test")
	check_eq(audio.playing_voices(), 0, "silent at start")
	var started := 0
	for sound in SfxSynth.SOUNDS:
		if audio.play(sound):
			started += 1
	check_eq(started, SfxSynth.SOUNDS.size(), "every different sound starts in the same frame")
	check_eq(audio.playing_voices(), AudioDirector.MAX_VOICES, "the pool is full and the extra sound took the oldest voice")
	for child in audio.get_children():
		check_eq((child as AudioStreamPlayer).bus, AudioDirector.BUS, "%s is routed to the SFX bus" % child.name)
	check(AudioServer.get_bus_index(AudioDirector.BUS) != -1, "the SFX bus exists")
	return true


func test_voices_free_up_when_their_sound_ends() -> bool:
	var audio := _audio()
	if not audio.is_silent_driver():
		check(true, "needs the silent driver's own clock; with a real driver the mixer decides")
		return true
	audio.play(&"dry")           # 0.07 s
	audio.play(&"player_death")  # 0.9 s
	check_eq(audio.playing_voices(), 2, "two voices are busy")
	await frames(12)             # 0.2 s at the fixed 60 fps of the test run
	check_eq(audio.playing_voices(), 1, "the short sound has ended, the long one has not")
	await frames(60)
	check_eq(audio.playing_voices(), 0, "all voices are free after the longest sound")
	return true


func test_silent_driver_starts_no_voice() -> bool:
	var audio := _audio()
	var dummy := AudioServer.get_driver_name() == AudioDirector.SILENT_DRIVER
	check_eq(audio.is_silent_driver(), dummy, "the driver is read from the AudioServer")
	for sound in SfxSynth.SOUNDS:
		audio.play(sound)
	var really_playing := 0
	for child in audio.get_children():
		if (child as AudioStreamPlayer).playing:
			really_playing += 1
	if dummy:
		# The Dummy driver never mixes, so a started player would never be released.
		check_eq(really_playing, 0, "no AudioStreamPlayer is started with the Dummy driver")
		check_eq(audio.playing_voices(), AudioDirector.MAX_VOICES, "but the voice bookkeeping still runs")
		check_eq(audio.play_count(&"shot"), 1, "and so do the play counters")
	else:
		check(really_playing > 0, "with a real driver the players do start")
	return true


func test_volume_comes_from_tuning() -> bool:
	var audio := _audio()
	var own: float = Tuning.f(&"audio/shot", 0.0)
	var master: float = Tuning.f(&"audio/master", 0.0)
	check_near(audio.volume_of(&"shot"), own * master * master, "gain is the sound level times master squared")
	Tuning.add_modifier(&"test", &"audio/shot", Tuning.Op.SET, 0.0)
	check_near(audio.volume_of(&"shot"), 0.0, "a zero level is silent")
	check(not audio.play(&"shot"), "and a silent sound is not started")
	Tuning.remove_modifiers(&"test")
	Tuning.add_modifier(&"test", &"audio/master", Tuning.Op.SET, 0.0)
	check(not audio.play(&"dash"), "master at zero mutes everything")
	Tuning.remove_modifiers(&"test")
	await frames(1)
	check(audio.play(&"dash"), "with the levels back it plays")
	return true
