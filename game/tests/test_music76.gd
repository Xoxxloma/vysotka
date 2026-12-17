## Rules §13.11 (task 76, the author: «нужно сгенерить три музыкальные темы на этот
## уровень / более подходящий бумагам и тд»): tier 3 («Учреждение») has its own three
## fight tracks - tier3_fight, tier3_fight_industrial, tier3_fight_synth - in place of
## tier 2's it played. Picked as the run comes to tier 3, by the run's seed, kept for
## the tier, no kind twice in a row, the room's info names it; a fight there goes on
## from where its track stopped. The Kadrovik's hall plays tier3_fight till his own
## theme comes; the roof's stairs and the roof keep tier 2's. Each file there, looped,
## 75 s, brought to the fight's -18; hurt stands over its loud part (§13.4, 49.P1).
extends TestCase

const SOURCE := &"test_music76"
const SEEDS := 60
const NEW: Array[StringName] = [&"tier3_fight", &"tier3_fight_industrial", &"tier3_fight_synth"]


## The variants on (TestCase pins 0) and a run of three tiers (TestCase pins 1).
func pinned() -> Dictionary:
	return {&"music/variants": 1.0, &"run/tiers": 3.0}


func cleanup() -> void:
	super.cleanup()
	Tuning.remove_modifiers(SOURCE)
	MusicVariants.forget()


func _music() -> MusicDirector:
	var music := add_node(MusicDirector.new()) as MusicDirector
	music.set_process(false)
	return music


func _step(music: MusicDirector, seconds: float) -> void:
	music.call(&"_process", seconds)


func _run(seed: int, level: int) -> RunState:
	var run := RunState.start(seed)
	run.level = level
	return run


func test_tier_3_s_three_tracks_are_there_looped_and_at_the_fight_s_loudness() -> bool:
	var own: Dictionary = SfxPlayer.LEVEL_TABLE.MUSIC_LUFS
	check_eq(MusicVariants.of_tier(3), NEW, "§13.11 (76) tier 3's three, its first tier3_fight")
	check_eq(MusicVariants.of_tier(3)[0], MusicDirector.FIGHT_3, "MusicDirector's FIGHT_3 the same")
	for id: StringName in NEW:
		check(MusicDirector.all_tracks().has(id), "`%s` among the tracks that may sound" % id)
		check(MusicDirector.is_there(id), "§13.11 (76) `%s`: its MP3" % id)
		if not MusicDirector.is_there(id):
			continue
		var stream := load(MusicDirector.DIR % id) as AudioStreamMP3
		check(stream != null, "`%s` reads as an MP3 stream" % id)
		if stream == null:
			continue
		check(stream.loop, "`%s` looped (its import)" % id)
		check_near(stream.get_length(), 75.0, "`%s` 75 s, as the tiers' before" % id, 1.0)
		check(own.has(id), "`%s` measured (tools/audio/levels.py --write)" % id)
		check_near(float(own.get(id, 0.0)) + MusicDirector.level_db(id), -18.0, "`%s` brought to the fight's -18" % id, 0.01)
	return true


func test_tier_3_s_track_is_one_of_its_three_by_the_seed_and_kept() -> bool:
	var met := {}
	for seed in range(1, SEEDS + 1):
		MusicVariants.forget()
		var run := _run(seed, 3)
		var id := MusicVariants.enter(run)
		check(NEW.has(id), "§13.11 (76) seed %d, tier 3: one of its own (%s)" % [seed, id])
		met[id] = true
		check_eq(MusicVariants.enter(run), id, "seed %d: kept for the tier" % seed)
		MusicVariants.forget()
		check_eq(MusicVariants.enter(_run(seed, 3)), id, "seed %d: the same seed, the same track" % seed)
	check_eq(met.size(), 3, "over %d seeds tier 3 met all three" % SEEDS)
	return true


func test_a_run_up_three_tiers_never_the_same_kind_twice_in_a_row() -> bool:
	var last := -1
	var last_of := {1: -1, 2: -1, 3: -1}
	for seed in range(1, SEEDS + 1):
		var run := _run(seed, 1)
		var heard: Array[StringName] = []
		for level: int in [1, 2, 3]:
			run.level = level
			var id := MusicVariants.enter(run)
			heard.append(id)
			check(MusicVariants.of_tier(level).has(id), "seed %d tier %d: the tier's own (%s)" % [seed, level, id])
			var kind := MusicVariants.of_tier(level).find(id)
			check(kind != last, "§13.11 (76) seed %d tier %d: not the kind before (%d)" % [seed, level, kind])
			check(kind != int(last_of[level]), "seed %d tier %d: not this tier's of the run before (%d)" % [seed, level, kind])
			last = kind
			last_of[level] = kind
		check(not MusicVariants.TIER_2.has(heard[2]), "seed %d: tier 3 plays none of tier 2's (%s)" % [seed, heard[2]])
		check_eq(run.music.get(2, &""), heard[1], "seed %d: tier 2's kept apart from tier 3's" % seed)
	return true


func test_the_knob_off_plays_tier3_fight() -> bool:
	Tuning.add_modifier(SOURCE, &"music/variants", Tuning.Op.SET, 0.0)
	for seed in range(1, 21):
		check_eq(MusicVariants.enter(_run(seed, 3)), MusicDirector.FIGHT_3, "§13.11 (76) `music/variants` 0, seed %d: tier3_fight" % seed)
	var named := {"level": 3, "type": TierPlan.FIGHT, "music": NEW[2]}
	check_eq(MusicDirector.track_for(false, true, null, named), MusicDirector.FIGHT_3, "a room naming a variant: the first all the same")
	return true


func test_the_track_by_the_room_on_tier_3() -> bool:
	var industrial_3 := NEW[1]
	var synth_2 := MusicVariants.TIER_2[2]
	check_eq(MusicDirector.track_for(false, true, null, {"level": 3, "type": TierPlan.FIGHT, "music": industrial_3}), industrial_3, "§13.11 (76) tier 3's fight: the room's variant")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 3, "type": TierPlan.HORDE}), MusicDirector.FIGHT_3, "a room naming none: tier3_fight, not tier 2's")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 3, "type": TierPlan.FIGHT, "music": synth_2}), MusicDirector.FIGHT_3, "tier 2's variant named on tier 3: tier3_fight")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 2, "type": TierPlan.FIGHT, "music": industrial_3}), MusicDirector.FIGHT_2, "tier 3's variant named on tier 2: tier2_fight")
	check_eq(MusicDirector.track_for(false, true, null, {"level": 2, "type": TierPlan.FIGHT, "music": synth_2}), synth_2, "tier 2 as before")
	var kadrovik := {"level": 3, "type": TierPlan.BOSS, "layout": OfficeRooms.BOSS_HALL_ID, "music": industrial_3}
	check_eq(MusicDirector.track_for(false, true, null, kadrovik), MusicDirector.FIGHT_3, "§13.11 (76) the Kadrovik's hall: tier3_fight till his own theme")
	# The roof past three tiers (run/roof 1: level 4) and its stairs: tier 2's, as before.
	Tuning.add_modifier(SOURCE, &"run/roof", Tuning.Op.SET, 1.0)
	var roof_level := Tiers.roof_level()
	check_eq(roof_level, 4, "control: the roof is level 4 past three tiers")
	check_eq(MusicDirector.track_for(false, true, null, {"level": roof_level, "type": TierPlan.BOSS, "layout": &"roof"}), MusicDirector.FIGHT_2, "the roof: tier2_fight, as before")
	check_eq(MusicVariants.of_tier(roof_level), MusicVariants.TIER_2, "the roof's stairs: tier 2's tracks, as before")
	# Two tiers only (run/tiers 2): level 3 is the roof's, tier 2's.
	Tuning.add_modifier(SOURCE, &"run/tiers", Tuning.Op.SET, 2.0)
	check_eq(MusicVariants.of_tier(3), MusicVariants.TIER_2, "run/tiers 2: level 3 is the roof's, tier 2's tracks")
	return true


func test_a_tier_3_fight_plays_its_variant_and_goes_on_from_where_it_stopped() -> bool:
	Tuning.add_modifier(SOURCE, &"music/room_entry", Tuning.Op.SET, 1.0)
	var music := _music()
	await frames(1)
	var synth := NEW[2]
	for id: StringName in NEW:
		check(MusicEntry.follows(id), "§13.11 (76) `%s`'s place kept as the tiers' before" % id)
	Events.tier_room_started.emit({"level": 3, "type": TierPlan.FIGHT, "music": synth, "music_at": 0.0})
	Events.wave_started.emit(0, 3)
	_step(music, 0.75)
	check_eq(music.playing(), synth, "§13.11 (76) tier 3's waves: the room's variant")
	check(music.player_of(MusicDirector.FIGHT_2) == null, "not tier 2's with it")
	var player := music.player_of(synth)
	check(player != null and player.bus == AudioBuses.MUSIC, "on the Music bus")
	_step(music, 30.0)
	Events.room_cleared.emit()
	_step(music, 3.1)
	check(music.player_of(synth) == null, "the clear: out")
	var stopped := MusicEntry.place(synth)
	check(stopped > 30.0, "control: the place kept (%.1f s)" % stopped)
	var at := MusicEntry.enter(synth)
	check_near(at, stopped, "§13.11 (52.2, 76) the next room of tier 3 goes on from there", 0.05)
	return true


## Hurt's loudest 100 ms over tier 3's loud tenths at the fight's loudness with the dip:
## no less than over the tracks before (test_fight_mix49: 7 dB).
func test_hurt_stands_over_tier_3_s_loud_part() -> bool:
	var table := SfxPlayer.LEVEL_TABLE
	var audio := add_node(AudioDirector.new()) as AudioDirector
	await frames(1)
	var hurt := float(table.CUE_PEAK.get(&"hurt", 0.0)) + audio.files.heard_db(&"hurt")
	var margins: Array[String] = []
	for id: StringName in NEW:
		check(table.MUSIC_LOUD.has(id), "`%s`'s loud tenth measured" % id)
		var loud := float(table.MUSIC_LOUD.get(id, 0.0)) + MusicDirector.level_db(id)
		var over := hurt - (loud + MusicDirector.tuned(&"music/hurt_duck_db"))
		margins.append("%s %+.1f" % [id, over])
		check(over >= 7.0, "§13.4 (49.P1) hurt %.1f dB over `%s`'s loud tenth with the dip" % [over, id])
	print("NOTE 76 hurt over tier 3's tracks at -18 with the dip: %s" % ", ".join(margins))
	return true
