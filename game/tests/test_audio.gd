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
	check_eq(str(SfxSynth.render(&"dash")), str(SfxSynth.render(&"dash")), "rendering is deterministic")
	return true


func test_events_play_their_sounds() -> bool:
	var audio := _audio()
	var enemy := Node3D.new()
	add_node(enemy)
	Events.player_swung.emit()
	Events.player_dashed.emit()
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_MELEE))
	Events.enemy_died.emit(enemy, _hit(HitInfo.KIND_MELEE))
	Events.player_hit.emit(_hit(HitInfo.KIND_CONTACT))
	Events.player_died.emit(_hit(HitInfo.KIND_CONTACT))
	Events.room_cleared.emit()
	for sound: StringName in [
		&"swing", &"dash", &"melee_hit", &"enemy_death", &"player_hit", &"player_death", &"room_cleared",
	]:
		check_eq(audio.play_count(sound), 1, "`%s` played once for its event" % sound)

	await frames(1)
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_AREA))
	Events.enemy_hit.emit(enemy, _hit(HitInfo.KIND_DRUM))
	check_eq(audio.play_count(&"melee_hit"), 1, "only a punch sounds like a punch")
	return true


func test_sounds_of_the_old_game_are_gone() -> bool:
	var audio := _audio()
	for sound: StringName in [&"shot", &"dry", &"bullet_hit", &"implant", &"hunt_beep", &"lift_call", &"slab_break"]:
		check(not SfxSynth.SOUNDS.has(sound), "`%s` is not synthesized" % sound)
		check(audio.get_stream(sound) == null, "`%s` has no stream" % sound)
		check(not Tuning.has_key(StringName("audio/%s" % sound)) or not AudioDirector.TUNING_DEFAULTS.has(StringName("audio/%s" % sound)), "`%s` has no volume key" % sound)
	return true


func test_same_sound_is_not_stacked_in_one_frame() -> bool:
	var audio := _audio()
	check(audio.play(&"melee_hit"), "the first play starts")
	check(not audio.play(&"melee_hit"), "the same sound in the same frame is skipped")
	check(audio.play(&"dash"), "a different sound in the same frame is fine")
	check_eq(audio.play_count(&"melee_hit"), 1, "counted once")
	await frames(1)
	check(audio.play(&"melee_hit"), "the next frame plays it again")
	check(not audio.play(&"no_such_sound"), "an unknown sound does not play")
	return true


func test_voices_are_limited() -> bool:
	var audio := _audio()
	check_eq(audio.get_child_count(), AudioDirector.MAX_VOICES, "a fixed pool of players")
	check_eq(audio.playing_voices(), 0, "silent at start")
	check(SfxSynth.SOUNDS.size() * 2 > AudioDirector.MAX_VOICES, "two rounds of every sound are more than the pool for this test")
	var started := 0
	for sound in SfxSynth.SOUNDS:
		if audio.play(sound):
			started += 1
	check_eq(started, SfxSynth.SOUNDS.size(), "every different sound starts in the same frame")
	if audio.is_silent_driver():
		check_eq(audio.playing_voices(), mini(SfxSynth.SOUNDS.size(), AudioDirector.MAX_VOICES), "each took a voice of its own while there were voices")
		# The same sounds again a frame later: there are not enough free voices for all of them.
		await frames(1)
		for sound in SfxSynth.SOUNDS:
			audio.play(sound)
		check_eq(audio.playing_voices(), AudioDirector.MAX_VOICES, "the pool is full and the extra sounds took the oldest voices")
	for child in audio.get_children():
		check_eq((child as AudioStreamPlayer).bus, AudioDirector.BUS, "%s is routed to the SFX bus" % child.name)
	check(AudioServer.get_bus_index(AudioDirector.BUS) != -1, "the SFX bus exists")
	return true


func test_voices_free_up_when_their_sound_ends() -> bool:
	var audio := _audio()
	if not audio.is_silent_driver():
		check(true, "needs the silent driver's own clock; with a real driver the mixer decides")
		return true
	audio.play(&"swing")         # 0.14 s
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
		check_eq(audio.playing_voices(), mini(SfxSynth.SOUNDS.size(), AudioDirector.MAX_VOICES), "but the voice bookkeeping still runs")
		check_eq(audio.play_count(&"swing"), 1, "and so do the play counters")
	else:
		check(really_playing > 0, "with a real driver the players do start")
	return true


func test_volume_comes_from_tuning() -> bool:
	var audio := _audio()
	var own: float = Tuning.f(&"audio/swing", 0.0)
	var master: float = Tuning.f(&"audio/master", 0.0)
	check_near(audio.volume_of(&"swing"), own * master * master, "gain is the sound level times master squared")
	Tuning.add_modifier(&"test", &"audio/swing", Tuning.Op.SET, 0.0)
	check_near(audio.volume_of(&"swing"), 0.0, "a zero level is silent")
	check(not audio.play(&"swing"), "and a silent sound is not started")
	Tuning.remove_modifiers(&"test")
	Tuning.add_modifier(&"test", &"audio/master", Tuning.Op.SET, 0.0)
	check(not audio.play(&"dash"), "master at zero mutes everything")
	Tuning.remove_modifiers(&"test")
	await frames(1)
	check(audio.play(&"dash"), "with the levels back it plays")
	return true


func test_started_sounds_play_on_through_a_pause() -> bool:
	var audio := _audio()
	for child in audio.get_children():
		var voice := child as AudioStreamPlayer
		if voice != null:
			check_eq(voice.process_mode, Node.PROCESS_MODE_ALWAYS, "%s is not cut by a pause" % voice.name)
	check_eq(audio.process_mode, Node.PROCESS_MODE_INHERIT, "the director itself stops with the game")
	return true


func test_brawl_events_play_their_sounds() -> bool:
	var audio := _audio()
	var enemy := Node3D.new()
	add_node(enemy)
	var finisher := _hit(HitInfo.KIND_MELEE)
	finisher.tag = Fists.FINISHER_TAG
	Events.enemy_hit.emit(enemy, finisher)
	Events.grab_started.emit(enemy)
	Events.enemy_thrown.emit(enemy)
	Events.throw_hit.emit(enemy, enemy)
	Events.grab_refused.emit(enemy)
	Events.enemy_fell.emit(enemy, Vector3.ZERO)
	Events.elite_spawned.emit(enemy)
	Events.player_stunned.emit(0.5)
	Events.brute_charge_windup.emit(enemy)
	for sound: StringName in [
		&"finisher_hit", &"grab", &"throw", &"throw_hit", &"grab_refused", &"shaft_fall", &"elite", &"stun", &"hiss",
	]:
		check_eq(audio.play_count(sound), 1, "`%s` played once for its event" % sound)
	check_eq(audio.play_count(&"melee_hit"), 0, "the third punch has its own sound, not the usual one")
	Events.grab_ended.emit(enemy, &"timeout")
	check_eq(audio.play_count(&"grab"), 1, "letting go is silent")
	return true


## §8яу.1 (task 50): no glitch of a shot any more - three outcomes, three sounds.
func test_drum_events_play_three_different_sounds() -> bool:
	var audio := _audio()
	var by_outcome: Dictionary[StringName, StringName] = {
		&"module": &"drum_module", &"misfire": &"drum_misfire", &"skip": &"drum_skip",
	}
	for outcome: StringName in by_outcome:
		Events.drum_fired.emit({"outcome": outcome, "module": &"", "chamber": 0})
	var streams: Array[String] = []
	for outcome: StringName in by_outcome:
		var sound := by_outcome[outcome]
		check_eq(audio.play_count(sound), 1, "outcome `%s` plays `%s`" % [outcome, sound])
		var rendered := str(SfxSynth.render(sound).size())
		check(not streams.has(rendered), "`%s` is not the same sound as another outcome" % sound)
		streams.append(rendered)
	Events.drum_ready.emit()
	Events.drum_denied.emit()
	Events.drum_spun.emit()
	for sound: StringName in [&"drum_ready", &"drum_denied", &"drum_spin"]:
		check_eq(audio.play_count(sound), 1, "`%s` played once for its event" % sound)
	check(SfxSynth.duration_of(SfxSynth.render(&"drum_ready")) <= 0.25, "the ready sound is short")
	return true
