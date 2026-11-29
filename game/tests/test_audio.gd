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


func test_hunt_call_beeps_faster_towards_its_end() -> bool:
	var audio := _audio()
	var speaker := Node3D.new()
	add_node(speaker)
	check(not audio.is_call_sounding(), "no call at start")
	Events.hunt_call_started.emit(speaker, 4.0)
	check(audio.is_call_sounding(), "a started call sounds")
	check_eq(audio.play_count(&"hunt_beep"), 1, "the first beep comes at once")
	check_near(audio.beep_gap(), Tuning.f(&"audio/hunt_beep_gap_start", 0.0), "the call starts with the slow gap")
	check(Tuning.f(&"audio/hunt_beep_gap_end", 9.0) < Tuning.f(&"audio/hunt_beep_gap_start", 0.0), "the default gaps shrink")

	await frames(120)  # the first half of the call at the fixed 60 fps of the test run
	var first_half := audio.play_count(&"hunt_beep")
	await frames(110)
	var second_half := audio.play_count(&"hunt_beep") - first_half
	check(first_half >= 3, "several beeps in the first half (%d)" % first_half)
	check(second_half >= first_half + 2, "clearly more in the second half (%d after %d)" % [second_half, first_half])
	check(audio.is_call_sounding(), "still sounding just before the end")

	await frames(20)
	check(not audio.is_call_sounding(), "the beeps never outlast their call, even with no outcome signal")
	var total := audio.play_count(&"hunt_beep")
	await frames(60)
	check_eq(audio.play_count(&"hunt_beep"), total, "and no beep comes after it")
	check_eq(audio.is_processing(), audio.is_silent_driver(), "per-frame work is back to what the driver needs")
	check_eq(audio.play_count(&"hunt_interrupt") + audio.play_count(&"hunt_arrive"), 0, "the outcome sounds wait for their signals")
	return true


func test_hunt_call_outcomes_stop_the_beeps() -> bool:
	var audio := _audio()
	var speaker := Node3D.new()
	add_node(speaker)

	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(1)
	Events.hunt_call_interrupted.emit(speaker)
	check(not audio.is_call_sounding(), "a shot speaker stops the call")
	check_eq(audio.play_count(&"hunt_interrupt"), 1, "and plays the interrupt sound")
	var beeps := audio.play_count(&"hunt_beep")
	await frames(60)
	check_eq(audio.play_count(&"hunt_beep"), beeps, "no beep after the interrupt")

	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(1)
	Events.hunt_reinforcements_called.emit(speaker, 3)
	check(not audio.is_call_sounding(), "arriving reinforcements stop the call")
	check_eq(audio.play_count(&"hunt_arrive"), 1, "and play the arrival sound")
	beeps = audio.play_count(&"hunt_beep")
	await frames(60)
	check_eq(audio.play_count(&"hunt_beep"), beeps, "no beep after the arrival")

	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(1)
	Events.hunt_stopped.emit()
	check(not audio.is_call_sounding(), "hunt_stopped silences the call")
	check_eq(audio.play_count(&"hunt_interrupt"), 1, "without an interrupt sound")
	check_eq(audio.play_count(&"hunt_arrive"), 1, "and without an arrival sound")
	beeps = audio.play_count(&"hunt_beep")
	await frames(60)
	check_eq(audio.play_count(&"hunt_beep"), beeps, "no beep after hunt_stopped")
	return true


func test_hunt_call_pauses_with_the_game() -> bool:
	var audio := _audio()
	var speaker := Node3D.new()
	add_node(speaker)
	Events.hunt_call_started.emit(speaker, 4.0)
	await frames(2)
	var beeps := audio.play_count(&"hunt_beep")
	tree.paused = true
	await frames(90)
	tree.paused = false
	check_eq(audio.play_count(&"hunt_beep"), beeps, "no beep while the game is paused")
	check(audio.is_call_sounding(), "the call is still on after the pause")
	await frames(60)
	check(audio.play_count(&"hunt_beep") > beeps, "and goes on beeping")
	Events.hunt_stopped.emit()
	return true


func test_waking_hall_plays_its_alert() -> bool:
	var audio := _audio()
	var waves := WaveDirector.new()
	add_node(waves)
	audio.bind_waves(waves)
	check_eq(audio.play_count(&"hall_alert"), 0, "silent until a hall wakes")
	waves.garrison_woken.emit(0)
	check_eq(audio.play_count(&"hall_alert"), 1, "a waking hall plays the alert")
	waves.garrison_cleared.emit(0)
	check_eq(audio.play_count(&"hall_alert"), 1, "a cleared hall does not")
	return true


func test_running_snitch_has_its_own_signal() -> bool:
	var audio := _audio()
	var runner := Node3D.new()
	add_node(runner)
	var speaker := Node3D.new()
	add_node(speaker)
	check_eq(audio.play_count(&"hunt_runner"), 0, "silent until a snitch runs")
	Events.hunt_runner_started.emit(runner, speaker)
	check_eq(audio.play_count(&"hunt_runner"), 1, "a snitch setting off plays its signal")
	check_eq(audio.play_count(&"hunt_beep") + audio.play_count(&"hall_alert"), 0, "and no other alarm sound")
	check(not audio.is_call_sounding(), "a running snitch is not a call")
	await frames(1)
	Events.hunt_runner_started.emit(runner, speaker)
	check_eq(audio.play_count(&"hunt_runner"), 2, "the next loudspeaker is announced too")
	check(str(SfxSynth.render(&"hunt_runner")) != str(SfxSynth.render(&"hall_alert")), "it is not the hall alert")
	return true


## A weak slab as the SlabWatch sees it.
class SlabStub:
	extends Node3D

	var hits: int = 0
	var broken: bool = false

	func hits_taken() -> int:
		return hits

	func is_broken() -> bool:
		return broken


func _slab() -> SlabStub:
	var slab := SlabStub.new()
	slab.add_to_group(SlabWatch.GROUP)
	add_node(slab)
	return slab


func _lift() -> Node3D:
	var lift := Node3D.new()
	add_node(lift)
	return lift


func test_called_lift_rings_and_ticks_the_wait() -> bool:
	var audio := _audio()
	var lift := _lift()
	check(not audio.is_lift_ticking(), "no ticks at start")
	Events.exit_lift_called.emit(lift, 8.0)
	check_eq(audio.play_count(&"lift_call"), 1, "calling the lift rings its bell")
	check(audio.is_lift_ticking(), "and the wait starts ticking")
	check_eq(audio.play_count(&"lift_tick"), 0, "the first second belongs to the bell")
	check_near(audio.lift_tick_gap(), AudioDirector.LIFT_TICK_GAP, "a tick a second at first")
	await frames(240)  # four of the eight seconds at the fixed 60 fps of the test run
	var calm := audio.play_count(&"lift_tick")
	check(calm >= 3 and calm <= 4, "a tick for every second of the calm part (%d in 4 s)" % calm)
	await frames(60)
	await frames(170)
	var rush := audio.play_count(&"lift_tick") - calm
	check(rush >= 6, "the last seconds tick twice as fast (%d ticks in the last 4 s)" % rush)
	check_near(audio.lift_tick_gap(), AudioDirector.LIFT_TICK_RUSH_GAP, "the rush gap is in use")
	check(audio.is_lift_ticking(), "still ticking just before the doors")
	await frames(20)
	check(not audio.is_lift_ticking(), "the ticks never outlast the wait, even with no doors signal")
	var total := audio.play_count(&"lift_tick")
	await frames(90)
	check_eq(audio.play_count(&"lift_tick"), total, "and no tick comes after it")
	check_eq(audio.is_processing(), audio.is_silent_driver(), "per-frame work is back to what the driver needs")
	check_eq(audio.play_count(&"lift_open"), 0, "the doors sound waits for its signal")

	Events.exit_lift_called.emit(lift, 0.0)
	check_eq(audio.play_count(&"lift_call"), 2, "a lift that is there at once still rings")
	check(not audio.is_lift_ticking(), "but has nothing to tick")
	return true


func test_lift_outcomes_stop_the_ticks() -> bool:
	var audio := _audio()
	var director := RunDirector.new()
	add_node(director)
	audio.bind(director)
	var lift := _lift()

	Events.exit_lift_called.emit(lift, 8.0)
	await frames(1)
	Events.exit_lift_opened.emit(lift, 0)
	check(not audio.is_lift_ticking(), "open doors stop the ticks")
	check_eq(audio.play_count(&"lift_open"), 1, "and sound")
	check_eq(audio.play_count(&"lift_cargo"), 0, "an empty cabin is quiet")
	await frames(1)
	Events.exit_lift_opened.emit(lift, 3)
	check_eq(audio.play_count(&"lift_open"), 2, "doors opened by the house sound the same")
	check_eq(audio.play_count(&"lift_cargo"), 1, "and whoever steps out is heard")

	Events.exit_lift_called.emit(lift, 8.0)
	await frames(1)
	Events.exit_lift_left.emit(lift)
	check(not audio.is_lift_ticking(), "a lift that left does not tick")
	check_eq(audio.play_count(&"lift_depart"), 1, "it is heard leaving")

	Events.exit_lift_called.emit(lift, 8.0)
	await frames(1)
	Events.exit_taken.emit(ExitSpot.LIFT)
	check(not audio.is_lift_ticking(), "leaving the floor stops the ticks")
	check_eq(audio.play_count(&"lift_depart"), 2, "the lift takes the player down")
	check_eq(audio.play_count(&"hole_fall"), 0, "nobody fell")
	await frames(1)
	Events.exit_taken.emit(ExitSpot.HOLE)
	check_eq(audio.play_count(&"hole_fall"), 1, "the hole is a fall")
	check_eq(audio.play_count(&"lift_depart"), 2, "not a ride")

	var silent_before := audio.play_count(&"lift_depart") + audio.play_count(&"lift_open")
	Events.exit_lift_called.emit(lift, 8.0)
	director.floor_started.emit(FloorPlan.new())
	check(not audio.is_lift_ticking(), "a new floor does not inherit the ticks")
	Events.exit_lift_called.emit(lift, 8.0)
	director.run_ended.emit({"victory": false})
	check(not audio.is_lift_ticking(), "the end of the run stops them")
	check_eq(audio.play_count(&"lift_depart") + audio.play_count(&"lift_open"), silent_before, "both without a sound of their own")
	var ticks := audio.play_count(&"lift_tick")
	await frames(90)
	check_eq(audio.play_count(&"lift_tick"), ticks, "no tick afterwards")
	return true


func test_lift_ticks_pause_with_the_game() -> bool:
	var audio := _audio()
	Events.exit_lift_called.emit(_lift(), 8.0)
	await frames(70)
	var ticks := audio.play_count(&"lift_tick")
	check_eq(ticks, 1, "one tick after the first second")
	tree.paused = true
	await frames(150)
	tree.paused = false
	check_eq(audio.play_count(&"lift_tick"), ticks, "no tick while the game is paused")
	check(audio.is_lift_ticking(), "the wait is still on after the pause")
	await frames(70)
	check(audio.play_count(&"lift_tick") > ticks, "and goes on ticking")
	Events.exit_taken.emit(ExitSpot.LIFT)
	return true


func test_started_sounds_play_on_through_a_pause() -> bool:
	var audio := _audio()
	for child in audio.get_children():
		var voice := child as AudioStreamPlayer
		if voice != null:
			check_eq(voice.process_mode, Node.PROCESS_MODE_ALWAYS, "%s is not cut by a pause" % voice.name)
	check_eq(audio.process_mode, Node.PROCESS_MODE_INHERIT, "the director itself stops with the game: nothing new is scheduled")
	return true


func test_weak_slab_cracks_and_breaks() -> bool:
	var audio := _audio()
	var slab := _slab()
	var other := _slab()
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_eq(audio.play_count(&"slab_crack"), 0, "a shot that hits no slab cracks nothing")
	await frames(1)
	slab.hits = 1
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_eq(audio.play_count(&"slab_crack"), 1, "a bullet in the slab cracks it")
	await frames(1)
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_eq(audio.play_count(&"slab_crack"), 1, "the next shot elsewhere does not crack it again")
	await frames(1)
	slab.hits = 2
	other.hits = 1
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_eq(audio.play_count(&"slab_crack"), 2, "the second bullet cracks it again")
	await frames(1)
	slab.hits = 3
	slab.broken = true
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_eq(audio.play_count(&"slab_crack"), 2, "the bullet that breaks the slab is not a crack")
	check_eq(audio.play_count(&"slab_break"), 0, "the break waits for its signal")
	Events.exit_slab_broken.emit(slab)
	check_eq(audio.play_count(&"slab_break"), 1, "a broken slab crashes")

	# A new floor: the slab is another node with a count of its own.
	slab.queue_free()
	other.queue_free()
	await frames(2)
	var next := _slab()
	next.hits = 1
	Events.player_shot.emit(Vector3.ZERO, Vector3.FORWARD)
	check_eq(audio.play_count(&"slab_crack"), 3, "the slab of the next floor cracks from its first bullet")
	return true


func test_carrier_and_case_have_their_sounds() -> bool:
	var audio := _audio()
	var body := Node3D.new()
	add_node(body)
	Events.carrier_died.emit(body, Vector3.ZERO)
	check_eq(audio.play_count(&"carrier_death"), 1, "a carrier dies with its own sound")
	Events.implant_case_dropped.emit(body)
	check_eq(audio.play_count(&"case_drop"), 1, "the case is heard dropping")
	check_eq(audio.play_count(&"case_take"), 0, "and not yet taken")
	Events.implant_case_taken.emit(body)
	check_eq(audio.play_count(&"case_take"), 1, "taking the case is heard")
	check_eq(audio.play_count(&"implant"), 0, "the implant sound waits for the choice")
	return true
